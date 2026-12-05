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

local get_recipe_experience = Entity.get_recipe_experience

--- Evaluates everything that drives a manufactory's performance.
--- @param entry Entry
--- @return number worker_performance
--- @return number worker_happiness
--- @return integer? mining_productivity_bonus in percent, nil when the building doesn't profit from it
--- @return RecipeExperienceDefinition? experience the experience definition of the running recipe
--- @return number experience_count
--- @return integer experience_bonus in percent
local function evaluate(entry)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local mining_productivity_bonus = nil
    if get_building_details(entry).profits_from_mining_productivity then
        mining_productivity_bonus = math.floor(entry[EK.entity].force.mining_drill_productivity_bonus * 100)
    end
    local experience, experience_count, experience_bonus = get_recipe_experience(entry)

    return worker_performance, worker_happiness, mining_productivity_bonus, experience, experience_count, experience_bonus
end

--- Combines the evaluated values into the speed performance and the productivity bonus.
local function combine(worker_performance, worker_happiness, mining_productivity_bonus, experience, experience_bonus)
    local speed = worker_performance * worker_happiness
    local productivity = mining_productivity_bonus

    if experience then
        if experience.dimension == Dim.speed then
            speed = speed * (1 + experience_bonus / 100)
        else
            productivity = (productivity or 0) + experience_bonus
        end
    end

    return speed, productivity
end

local function update_manufactory(entry)
    local worker_performance, worker_happiness, mining_productivity_bonus, experience, _, experience_bonus = evaluate(entry)
    local speed, productivity = combine(worker_performance, worker_happiness, mining_productivity_bonus, experience, experience_bonus)

    set_crafting_machine_performance(
        entry,
        speed,
        productivity,
        get_bottleneck_status(
            worker_performance, Entity.no_workers_status,
            worker_happiness, Entity.unhappy_workers_status
        )
    )
end
Register.set_entity_updater(Type.manufactory, update_manufactory)

local function build_manufactory_report(entry)
    local worker_performance, worker_happiness, mining_productivity_bonus, experience, experience_count, experience_bonus = evaluate(entry)
    local speed, productivity = combine(worker_performance, worker_happiness, mining_productivity_bonus, experience, experience_bonus)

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

    if experience then
        local is_speed = experience.dimension == Dim.speed
        effects[#effects + 1] = {
            [PK.effect] = PE.experience,
            [PK.value] = is_speed and (1 + experience_bonus / 100) or experience_bonus,
            [PK.dimension] = experience.dimension,
            [PK.combination] = is_speed and Comb.multiplier or Comb.flat,
            [PK.detail] = {"sosciencity.show-experience", experience_count, experience.item, prototypes.item[experience.item].localised_name}
        }
    end

    return {
        [PK.effects] = effects,
        [PK.results] = {[Dim.speed] = speed, [Dim.productivity] = productivity}
    }
end
Entity.set_performance_report_builder(Type.manufactory, build_manufactory_report)

local function create_manufactory(entry)
    entry[EK.performance] = 1
end
Register.set_entity_creation_handler(Type.manufactory, create_manufactory)
