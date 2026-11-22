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
local Utils = Tirislib.Utils
local min = math.min

local function count_trees(entity, range)
    local area = Utils.get_range_bounding_box(entity.position, range)
    return entity.surface.count_entities_filtered {area = area, type = "tree"}
end

local function get_tree_count(entry, building_details)
    local cached_value = entry[EK.tree_count]
    if not cached_value or storage.last_entity_update > entry[EK.last_update] then
        local trees = count_trees(entry[EK.entity], building_details.range)

        entry[EK.tree_count] = trees
        return trees
    else
        return cached_value
    end
end

local different_recipe_weight = 0.3

local function get_hunting_competition(entry)
    local recipe = entry[EK.entity].get_recipe()
    local recipe_name = recipe and recipe.name

    local same_count = 0
    local other_count = 0

    for _, neighbor_entry in Neighborhood.iterate_type(entry, Type.hunting_hut) do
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
--- Share of the needed trees that are in range. More trees than needed don't make the hut faster.
local function get_forest_performance(tree_count, building_details)
    return min(1, tree_count / building_details.tree_count)
end

--- Shown while the hunting hut finds (almost) no trees in range.
local no_trees_status = {
    diode = defines.entity_status_diode.red,
    label = {"sosciencity-custom-status.no-trees"}
}

local function update_hunting_hut(entry)
    local building_details = get_building_details(entry)
    local tree_count = get_tree_count(entry, building_details)
    entry[EK.tree_count] = tree_count

    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local forest_performance = get_forest_performance(tree_count, building_details)
    local competition, _, _ = get_hunting_competition(entry)

    set_crafting_machine_performance(
        entry,
        min(worker_performance, forest_performance) * competition * worker_happiness,
        nil,
        get_bottleneck_status(
            forest_performance, no_trees_status,
            worker_performance, Entity.no_workers_status,
            worker_happiness, Entity.unhappy_workers_status
        )
    )
end
Register.set_entity_updater(Type.hunting_hut, update_hunting_hut)

local function build_hunting_hut_report(entry)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local building_details = get_building_details(entry)
    local tree_count = entry[EK.tree_count] or 0
    local forest_performance = get_forest_performance(tree_count, building_details)
    local competition, same_count, other_count = get_hunting_competition(entry)
    local performance = min(worker_performance, forest_performance) * competition * worker_happiness

    return {
        [PK.effects] = {
            {
                [PK.effect] = PE.workforce,
                [PK.value] = worker_performance,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.bottleneck
            },
            {
                [PK.effect] = PE.trees,
                [PK.value] = forest_performance,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.bottleneck,
                [PK.detail] = {
                    "sosciencity.value-with-unit",
                    {"sosciencity.fraction", tree_count, building_details.tree_count},
                    {"sosciencity.trees"}
                }
            },
            {
                [PK.effect] = PE.hunting_competition,
                [PK.value] = competition,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.multiplier,
                [PK.detail] = {"sosciencity.show-hunting-competition-count", same_count, other_count}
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
Entity.set_performance_report_builder(Type.hunting_hut, build_hunting_hut_report)

local function create_hunting_hut(entry)
    entry[EK.performance] = 1
end
Register.set_entity_creation_handler(Type.hunting_hut, create_hunting_hut)

local function build_hunting_hut_site_report(entity, building_details)
    local trees = count_trees(entity, building_details.range)
    local needed = building_details.tree_count

    return {
        {caption = {"sosciencity.site-trees", trees, needed}, ok = trees >= needed},
        Entity.build_workforce_site_line(entity, building_details),
        Entity.build_competition_site_line(entity, building_details)
    }
end
Entity.set_site_report_builder(Type.hunting_hut, build_hunting_hut_site_report)
