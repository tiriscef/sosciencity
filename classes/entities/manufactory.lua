local Comb = require("enums.performance-combination")
local Dim = require("enums.performance-dimension")
local EK = require("enums.entry-key")
local PE = require("enums.performance-effect")
local PK = require("enums.performance-key")
local Type = require("enums.type")
local Buildings = require("constants.buildings")

local Entity = require("classes.entity")
local Inhabitants = require("classes.inhabitants")
local Register = require("classes.register")
local Workforce = require("classes.inhabitants.workforce")

local evaluate_workforce = Workforce.evaluate
local evaluate_worker_happiness = Workforce.evaluate_worker_happiness
local get_building_details = Buildings.get
local set_crafting_machine_performance = Entity.set_crafting_machine_performance
local get_bottleneck_status = Entity.get_bottleneck_status

local function update_manufactory(entry)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local mining_productivity_bonus = nil
    if get_building_details(entry).profits_from_mining_productivity then
        mining_productivity_bonus = math.floor(entry[EK.entity].force.mining_drill_productivity_bonus * 100)
    end
    set_crafting_machine_performance(
        entry,
        worker_performance * worker_happiness,
        mining_productivity_bonus,
        get_bottleneck_status(
            worker_performance, Entity.no_workers_status,
            worker_happiness, Entity.unhappy_workers_status
        )
    )
end
Register.set_entity_updater(Type.manufactory, update_manufactory)

local function build_manufactory_report(entry)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local mining_productivity_bonus = nil
    if get_building_details(entry).profits_from_mining_productivity then
        mining_productivity_bonus = math.floor(entry[EK.entity].force.mining_drill_productivity_bonus * 100)
    end

    local effects = {
        {
            [PK.effect] = PE.workforce,
            [PK.value] = worker_performance,
            [PK.dimension] = Dim.speed,
            [PK.combination] = Comb.bottleneck
        },
        {
            [PK.effect] = PE.worker_happiness,
            [PK.value] = worker_happiness,
            [PK.dimension] = Dim.speed,
            [PK.combination] = Comb.multiplier
        }
    }

    if mining_productivity_bonus then
        effects[#effects + 1] = {
            [PK.effect] = PE.mining_productivity,
            [PK.value] = mining_productivity_bonus,
            [PK.dimension] = Dim.productivity,
            [PK.combination] = Comb.flat
        }
    end

    return {
        [PK.effects] = effects,
        [PK.results] = {[Dim.speed] = worker_performance * worker_happiness, [Dim.productivity] = mining_productivity_bonus}
    }
end
Entity.set_performance_report_builder(Type.manufactory, build_manufactory_report)

local function create_manufactory(entry)
    entry[EK.performance] = 1
end
Register.set_entity_creation_handler(Type.manufactory, create_manufactory)
