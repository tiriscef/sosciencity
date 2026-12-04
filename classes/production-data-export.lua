--- Exports the data a production planner needs (recipes, crafting machines, workforce, what each science tier
--- makes available) as JSON, for the Python scripts in balancing-scripts/. Part of the progression snapshot
--- (generate-snapshot.sh). Raw data only: expected amounts, machine counts and the like are worked out on the
--- Python side. Availability comes from the progression graph, so the planner and the progression checks agree.

local Type = require("enums.type")
local Building = require("constants.buildings")
local Castes = require("constants.castes")
local DrinkingWater = require("constants.drinking-water")
local Food = require("constants.food")
local Housing = require("constants.housing")
local InhabitantsConstants = require("constants.inhabitants")
local ItemConstants = require("constants.item-constants")
local ScriptedProducts = require("constants.scripted-products")
local ProgressionGraph = require("classes.progression-graph")

local ProductionDataExport = {}

--- Version of the file format, raise it on changes that break readers.
ProductionDataExport.format_version = 3

local type_names = {}
for name, id in pairs(Type) do
    type_names[id] = name
end

local function is_sosciencity(proto)
    return proto.subgroup ~= nil and Tirislib.String.begins_with(proto.subgroup.name, "sosciencity-")
end

local function set_to_array(set)
    local array = {}
    for key in pairs(set or {}) do
        array[#array + 1] = key
    end
    table.sort(array)
    return array
end

local function caste_names(caste_ids)
    local names = {}
    for _, id in pairs(caste_ids) do
        names[#names + 1] = Castes.values[id] and Castes.values[id].name or type_names[id]
    end
    return names
end

local function export_ingredient(ingredient)
    return {
        type = ingredient.type,
        name = ingredient.name,
        amount = ingredient.amount
    }
end

local function export_product(product)
    return {
        type = product.type,
        name = product.name,
        amount = product.amount,
        amount_min = product.amount_min,
        amount_max = product.amount_max,
        independent_probability = product.independent_probability,
        shared_probability = product.shared_probability,
        extra_count_fraction = product.extra_count_fraction,
        ignored_by_productivity = product.ignored_by_productivity
    }
end

local function get_unlocking_techs()
    local unlocked_by = {}
    for tech_name, tech in pairs(prototypes.technology) do
        for _, effect in pairs(tech.effects) do
            if effect.type == "unlock-recipe" then
                unlocked_by[effect.recipe] = unlocked_by[effect.recipe] or {}
                table.insert(unlocked_by[effect.recipe], tech_name)
            end
        end
    end
    return unlocked_by
end

local function export_recipes()
    local unlocked_by = get_unlocking_techs()
    local recipes = {}

    for name, recipe in pairs(prototypes.recipe) do
        if not recipe.parameter then
            local ingredients = {}
            for _, ingredient in pairs(recipe.ingredients) do
                ingredients[#ingredients + 1] = export_ingredient(ingredient)
            end
            local products = {}
            for _, product in pairs(recipe.products) do
                products[#products + 1] = export_product(product)
            end
            local education = ScriptedProducts.get_education(recipe)

            recipes[name] = {
                categories = recipe.categories,
                energy = recipe.energy,
                ingredients = ingredients,
                products = products,
                main_product = recipe.main_product and recipe.main_product.name,
                hidden = recipe.hidden,
                enabled = recipe.enabled,
                unlocked_by = unlocked_by[name] or {},
                maximum_productivity = recipe.maximum_productivity,
                allowed_effects = recipe.allowed_effects,
                sosciencity = is_sosciencity(recipe),
                required_module = ScriptedProducts.required_modules[name],
                educates = education and caste_names({education.result})[1]
            }
        end
    end

    return recipes
end

local function export_workforce(workforce)
    if not workforce then
        return nil
    end
    return {
        count = workforce.count,
        castes = caste_names(workforce.castes),
        happiness_weight = workforce.happiness_weight
    }
end

local function export_machines()
    local machines = {}

    for name, entity in pairs(prototypes.get_entity_filtered({{filter = "crafting-machine"}})) do
        local building = Building.values[name]
        local effect_receiver = entity.effect_receiver

        machines[name] = {
            type = entity.type,
            crafting_speed = entity.get_crafting_speed(),
            crafting_categories = set_to_array(entity.crafting_categories),
            module_slots = entity.module_inventory_size or 0,
            base_effect = effect_receiver and effect_receiver.base_effect,
            allowed_effects = entity.allowed_effects,
            energy_usage = entity.energy_usage,
            fixed_recipe = entity.fixed_recipe and entity.fixed_recipe.name,
            hidden = entity.hidden,
            sosciencity = is_sosciencity(entity),
            building_type = building and type_names[building.type],
            workforce = building and export_workforce(building.workforce),
            profits_from_mining_productivity = building and building.profits_from_mining_productivity
        }
    end

    return machines
end

--- Per tier (a set of science packs, see ProgressionGraph.get_all_tiers), what the progression graph says a player
--- can use there: the recipes that are unlocked and craftable (ingredients obtainable, a working machine for one
--- of the categories), the crafting machines that work (placed and staffed) and the obtainable goods.
local function export_tiers()
    local recipe_models = ProgressionGraph.get_model().recipes
    local crafting_machines = prototypes.get_entity_filtered({{filter = "crafting-machine"}})
    local tiers = {}

    for _, tier in pairs(ProgressionGraph.get_all_tiers()) do
        local state = tier.state

        local recipes = {}
        for name in pairs(state.added_recipes) do
            local recipe = recipe_models[name]
            if recipe and not recipe.parameter and next(state:missing_for_recipe(name)) == nil then
                recipes[name] = true
            end
        end

        local machines = {}
        for name in pairs(crafting_machines) do
            if state:has(ProgressionGraph.working_fact(name)) then
                machines[name] = true
            end
        end

        local goods = {}
        local castes = {}
        for fact in pairs(state.facts) do
            local name = fact:match("^item:(.+)$") or fact:match("^fluid:(.+)$")
            if name then
                goods[name] = true
            end
            local caste = fact:match("^inhabitants:(.+)$")
            if caste then
                castes[caste] = true
            end
        end

        tiers[#tiers + 1] = {
            packs = tier.packs,
            recipes = set_to_array(recipes),
            machines = set_to_array(machines),
            goods = set_to_array(goods),
            castes = set_to_array(castes)
        }
    end

    return tiers
end

local function export_goods()
    local goods = {}
    for name, item in pairs(prototypes.item) do
        if not item.parameter then
            goods[name] = {
                type = "item",
                sosciencity = is_sosciencity(item),
                hidden = item.hidden,
                stack_size = item.stack_size
            }
        end
    end
    for name, fluid in pairs(prototypes.fluid) do
        if not fluid.parameter then
            goods[name] = {type = "fluid", sosciencity = is_sosciencity(fluid), hidden = fluid.hidden}
        end
    end
    return goods
end

--- Items and fluids that come from the world: mined resources, hand-minable autoplaced entities (trees, plants,
--- rocks) and tiles an offshore pump can pump from. Like the world items of the balancing pages, without their
--- availability.
local function export_world_sources()
    local sources = {}

    local function add(kind, entity, product, extra)
        local source = {kind = kind, entity = entity.name, product = export_product(product)}
        for key, value in pairs(extra or {}) do
            source[key] = value
        end
        sources[#sources + 1] = source
    end

    for _, entity in pairs(prototypes.entity) do
        local props = entity.mineable_properties
        local minable = props and props.minable and props.products
        if entity.type == "resource" and minable then
            for _, product in pairs(props.products) do
                add("resource", entity, product, {
                    resource_category = entity.resource_category,
                    required_fluid = props.required_fluid,
                    fluid_amount = props.fluid_amount
                })
            end
        elseif entity.autoplace_specification and minable then
            for _, product in pairs(props.products) do
                add("hand-mined", entity, product)
            end
        end
    end

    -- offshore pumps take the fluid of the tile they stand on
    for _, tile in pairs(prototypes.tile) do
        if tile.fluid then
            add("tile", tile, {type = "fluid", name = tile.fluid.name, amount = 1})
        end
    end

    return sources
end

--- The producer entities that exist as prototypes (the constants also list the test buildings of sosciencity-debug).
local function get_existing_producers(definition)
    local existing = {}
    for _, name in pairs(ScriptedProducts.get_producer_entities(definition)) do
        if prototypes.entity[name] then
            existing[#existing + 1] = name
        end
    end
    table.sort(existing)
    return existing
end

local function export_scripted_products()
    local products = {}
    for _, definition in pairs(ScriptedProducts.values) do
        products[#products + 1] = {
            item = definition.item,
            producers = get_existing_producers(definition),
            needs_inhabitants = definition.needs_inhabitants or false
        }
    end

    local categories = {}
    for _, definition in pairs(ScriptedProducts.crafting_categories) do
        categories[definition.category] = get_existing_producers(definition)
    end

    return products, categories
end

local function export_castes()
    local castes = {}
    for _, caste in pairs(Castes.values) do
        castes[caste.name] = {
            enabled = caste.enabled,
            tech_name = caste.tech_name,
            efficiency_tech = caste.efficiency_tech
        }
    end
    return castes
end

--- What inhabitants need and leave behind (housing-update.lua, consumption.lua), per tick.
local function export_upkeep()
    local castes = {}
    for _, caste in pairs(Castes.all) do
        castes[caste.name] = {
            calories_per_tick = caste.calorific_demand,
            water_per_tick = caste.water_demand,
            garbage_per_tick = caste.garbage_coefficient
        }
    end

    local foods = {}
    for name, food in pairs(Food.values) do
        if prototypes.item[name] then
            foods[name] = {calories = food.calories, consumption_weight = food.consumption_weight}
        end
    end

    local drinking_waters = {}
    for name, water in pairs(DrinkingWater.values) do
        if prototypes.fluid[name] then
            drinking_waters[name] = {healthiness = water.healthiness}
        end
    end

    local houses = {}
    for name, house in pairs(Housing.values) do
        local entity = prototypes.entity[name]
        if entity then
            local capacity = {}
            for _, caste in pairs(Castes.all) do
                if Housing.allows_caste(house, caste) then
                    capacity[caste.name] = Housing.get_capacity(house, caste)
                end
            end
            local items = {}
            for _, item in pairs(entity.items_to_place_this or {}) do
                items[#items + 1] = item.name
            end
            houses[name] = {capacity = capacity, items = items}
        end
    end

    return {
        castes = castes,
        foods = foods,
        drinking_waters = drinking_waters,
        houses = houses,
        food_leftovers_chance = InhabitantsConstants.food_leftovers_chance,
        garbage_item = "garbage",
        food_leftovers_item = "food-leftovers"
    }
end

--- How composters turn compostable items into humus (composter.lua).
local function export_composting()
    local composters = {}
    for name, building in pairs(Building.values) do
        local entity = prototypes.entity[name]
        if building.type == Type.composter and entity then
            composters[name] = {inventory_size = entity.get_inventory_size(defines.inventory.chest)}
        end
    end

    local compost_values = {}
    for name, value in pairs(ItemConstants.compost_values) do
        if prototypes.item[name] then
            compost_values[name] = value
        end
    end

    local necrofall = prototypes.entity[ItemConstants.necrofall_entity]
    local necrofall_products = {}
    if necrofall and necrofall.mineable_properties.products then
        for _, product in pairs(necrofall.mineable_properties.products) do
            necrofall_products[#necrofall_products + 1] = export_product(product)
        end
    end

    return {
        composters = composters,
        compost_values = compost_values,
        mold_producers = set_to_array(ItemConstants.mold_producers),
        mold_item = "mold",
        humus_item = "humus",
        coefficient = ItemConstants.composting_coefficient,
        necrofall_per_tick = ItemConstants.necrofall_per_tick,
        necrofall_products = necrofall_products
    }
end

--- Builds the export table.
--- @return table
function ProductionDataExport.build()
    local scripted_products, scripted_categories = export_scripted_products()

    return {
        format_version = ProductionDataExport.format_version,
        mods = script.active_mods,
        recipes = export_recipes(),
        machines = export_machines(),
        goods = export_goods(),
        world_sources = export_world_sources(),
        tiers = export_tiers(),
        sosciencity = {
            castes = export_castes(),
            scripted_products = scripted_products,
            scripted_categories = scripted_categories,
            upkeep = export_upkeep(),
            composting = export_composting()
        }
    }
end

--- Writes the export as JSON into script-output.
--- @param filename string path relative to script-output
function ProductionDataExport.write(filename)
    helpers.write_file(filename, helpers.table_to_json(ProductionDataExport.build()), false)
end

return ProductionDataExport
