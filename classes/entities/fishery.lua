local Comb = require("enums.performance-combination")
local Dim = require("enums.performance-dimension")
local EK = require("enums.entry-key")
local PE = require("enums.performance-effect")
local PK = require("enums.performance-key")
local Type = require("enums.type")

local Buildings = require("constants.buildings")

local Entity = require("classes.entity")
local Inhabitants = require("classes.inhabitants")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")
local Workforce = require("classes.inhabitants.workforce")

local get_building_details = Buildings.get
local evaluate_workforce = Workforce.evaluate
local evaluate_worker_happiness = Workforce.evaluate_worker_happiness
local set_crafting_machine_performance = Entity.set_crafting_machine_performance
local get_bottleneck_status = Entity.get_bottleneck_status
local get_water_tiles = Entity.get_water_tiles
local min = math.min

local Fishery = {}

local different_recipe_weight = 0.3

local function get_fishing_competition(entry)
    local recipe = entry[EK.entity].get_recipe()
    local recipe_name = recipe and recipe.name

    local same_count = 0
    local other_count = 0

    for _, neighbor_entry in Neighborhood.iterate_type(entry, Type.fishery) do
        local neighbor_recipe = neighbor_entry[EK.entity].get_recipe()
        if neighbor_recipe then
            if recipe_name and neighbor_recipe.name == recipe_name then
                same_count = same_count + 1
            else
                other_count = other_count + 1
            end
        end
    end

    local effective_count = same_count + different_recipe_weight * other_count
    return (effective_count + 1) ^ (-0.35), same_count, other_count
end
Fishery.get_fishing_competition = get_fishing_competition

--- Share of the needed water tiles that are in range. More water than needed doesn't make the fishery faster.
local function get_water_performance(water_tiles, building_details)
    return min(1, water_tiles / building_details.water_tiles)
end

--- Shown while the fishery finds (almost) no water in range.
local no_water_status = {
    diode = defines.entity_status_diode.red,
    label = {"sosciencity-custom-status.no-water"}
}

local function update_fishery(entry)
    local building_details = get_building_details(entry)
    local water_tiles = get_water_tiles(entry, building_details)
    local water_performance = get_water_performance(water_tiles, building_details)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local competition, _, _ = get_fishing_competition(entry)
    set_crafting_machine_performance(
        entry,
        min(worker_performance, water_performance) * competition * worker_happiness,
        nil,
        get_bottleneck_status(
            water_performance, no_water_status,
            worker_performance, Entity.no_workers_status,
            worker_happiness, Entity.unhappy_workers_status
        )
    )
end
Register.set_entity_updater(Type.fishery, update_fishery)

local function build_fishery_report(entry)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local building_details = get_building_details(entry)
    local water_tiles = entry[EK.water_tiles] or 0
    local water_performance = get_water_performance(water_tiles, building_details)
    local competition, same_count, other_count = get_fishing_competition(entry)
    local performance = min(worker_performance, water_performance) * competition * worker_happiness

    return {
        [PK.effects] = {
            {
                [PK.effect] = PE.workforce,
                [PK.value] = worker_performance,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.bottleneck
            },
            {
                [PK.effect] = PE.water_tiles,
                [PK.value] = water_performance,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.bottleneck,
                [PK.detail] = {
                    "sosciencity.value-with-unit",
                    {"sosciencity.fraction", water_tiles, building_details.water_tiles},
                    {"sosciencity.tiles"}
                }
            },
            {
                [PK.effect] = PE.fishing_competition,
                [PK.value] = competition,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.multiplier,
                [PK.detail] = {"sosciencity.show-fishing-competition-count", same_count, other_count}
            },
            {
                [PK.effect] = PE.worker_happiness,
                [PK.value] = worker_happiness,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.multiplier
            }
        },
        [PK.results] = {[Dim.speed] = performance}
    }
end
Entity.set_performance_report_builder(Type.fishery, build_fishery_report)

local function create_fishery(entry)
    entry[EK.performance] = 1
end
Register.set_entity_creation_handler(Type.fishery, create_fishery)

local function build_fishery_site_report(entity, building_details)
    local water_tiles = Entity.count_water_tiles(entity, building_details.range)
    local needed = building_details.water_tiles

    return {
        {caption = {"sosciencity.site-water-tiles", water_tiles, needed}, ok = water_tiles >= needed},
        Entity.build_workforce_site_line(entity, building_details),
        Entity.build_competition_site_line(entity, building_details)
    }
end
Entity.set_site_report_builder(Type.fishery, build_fishery_site_report)

return Fishery
