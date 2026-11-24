--- TEMPORARY (control-stage port of the progression graph): builds the model of classes/prototype-model.lua
--- from data.raw, with the semantics the data-stage graph had. The reference for PrototypeModel.from_runtime.

local PrototypeModel = require("classes.prototype-model")

local goods = PrototypeModel.goods
local sorted = PrototypeModel.sorted
local name_of = PrototypeModel.name_of

local function iterate_prototypes(base_type, fn)
    for type_name in pairs(defines.prototypes[base_type]) do
        for _, prototype in pairs(data.raw[type_name] or {}) do
            fn(prototype)
        end
    end
end

local function minable_products(minable)
    if not minable then
        return {}
    end
    if minable.results then
        return goods(minable.results)
    end
    if minable.result then
        return {{type = "item", name = minable.result}}
    end
    return {}
end

local function data_recipes()
    local recipes = {}
    for name, recipe in pairs(data.raw.recipe) do
        recipes[name] = {
            name = name,
            categories = sorted(recipe.categories or {recipe.category or "crafting"}),
            ingredients = goods(recipe.ingredients),
            results = goods(recipe.results),
            enabled = recipe.enabled ~= false,
            parameter = recipe.parameter == true,
            subgroup = recipe.subgroup
        }
    end
    return recipes
end

local function data_technologies()
    local technologies = {}
    for name, technology in pairs(data.raw.technology) do
        local packs = {}
        for _, ingredient in pairs(technology.unit and technology.unit.ingredients or {}) do
            packs[#packs + 1] = ingredient.name or ingredient[1]
        end
        local unlocked_recipes = {}
        local mining_with_fluid = false
        for _, effect in pairs(technology.effects or {}) do
            if effect.type == "unlock-recipe" then
                unlocked_recipes[#unlocked_recipes + 1] = effect.recipe
            elseif effect.type == "mining-with-fluid" then
                mining_with_fluid = true
            end
        end
        technologies[name] = {
            name = name,
            prerequisites = sorted(technology.prerequisites),
            packs = sorted(packs),
            unlocked_recipes = sorted(unlocked_recipes),
            mining_with_fluid = mining_with_fluid,
            trigger = PrototypeModel.trigger_of(technology.research_trigger),
            enabled = technology.enabled ~= false,
            hidden = technology.hidden == true
        }
    end
    return technologies
end

local function data_items()
    local items = {}
    iterate_prototypes("item", function(item)
        if not item.parameter then
            items[item.name] = {
                name = item.name,
                place_result = item.place_result,
                spoil_result = item.spoil_result,
                burnt_result = item.burnt_result,
                rocket_launch_products = goods(item.rocket_launch_products)
            }
        end
    end)
    return items
end

local function data_entity(entity)
    local model = {name = entity.name, type = entity.type, autoplace = entity.autoplace ~= nil}

    if entity.crafting_categories and entity.type ~= "character" then
        model.crafting_categories = sorted(entity.crafting_categories)
        model.fluid_inputs, model.fluid_outputs = PrototypeModel.count_fluid_boxes(entity.fluid_boxes or {})
    end

    if entity.type == "mining-drill" then
        model.resource_categories = sorted(entity.resource_categories)
        model.input_fluid_box = entity.input_fluid_box ~= nil
    elseif entity.type == "boiler" then
        model.boiler_input = entity.fluid_box and entity.fluid_box.filter
        model.boiler_output = entity.output_fluid_box and entity.output_fluid_box.filter
    end

    if (entity.type == "resource" or model.autoplace) and entity.minable then
        model.minable_products = minable_products(entity.minable)
        if entity.type == "resource" then
            model.resource_category = entity.category or "basic-solid"
            model.required_fluid = entity.minable.required_fluid
        end
    end

    return model
end

local function data_tile_fluids()
    local fluids = {}
    for _, tile in pairs(data.raw.tile) do
        if tile.fluid and tile.autoplace then
            fluids[tile.fluid] = true
        end
    end
    return PrototypeModel.sorted_keys(fluids)
end

return function()
    local entities = {}
    iterate_prototypes("entity", function(entity)
        entities[entity.name] = data_entity(entity)
    end)

    local character = data.raw.character and data.raw.character.character
    return {
        recipes = data_recipes(),
        technologies = data_technologies(),
        items = data_items(),
        entities = entities,
        tile_fluids = data_tile_fluids(),
        character = character and {
            crafting_categories = sorted(character.crafting_categories),
            mining_categories = sorted(character.mining_categories)
        }
    }
end
