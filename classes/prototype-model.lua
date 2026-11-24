--- The prototype data the progression graph (classes/progression-graph.lua) works on, as plain tables with
--- names instead of prototype objects. Built from the runtime prototypes, so it sees the final prototypes
--- after every mod's data stage.
---
--- Shape (lists are sorted, so two models can be compared with a plain diff):
---   recipes[name]      = {name, categories, ingredients, results, enabled, parameter, subgroup}
---                        ingredients and results as {type = "item"|"fluid", name}
---   technologies[name] = {name, prerequisites, packs, unlocked_recipes, mining_with_fluid, trigger, enabled, hidden}
---                        trigger = {type, item?, fluid?, entity?} or nil
---   items[name]        = {name, place_result?, spoil_result?, burnt_result?, rocket_launch_products}
---   entities[name]     = {name, type, autoplace, crafting_categories?, fluid_inputs?, fluid_outputs?,
---                         resource_categories?, input_fluid_box?, resource_category?, minable_products?,
---                         required_fluid?, boiler_input?, boiler_output?}
---   tile_fluids        = names of the fluids of autoplaced tiles (offshore pumps pump them)
---   character          = {crafting_categories, mining_categories} or nil

local PrototypeModel = {}

--- The name of a prototype object (userdata at runtime), an ID table like {name = ...}, or a name.
local function name_of(prototype_or_name)
    if prototype_or_name == nil or type(prototype_or_name) == "string" then
        return prototype_or_name
    end
    return prototype_or_name.name
end
PrototypeModel.name_of = name_of

local function by_name(a, b)
    if a.name ~= b.name then
        return a.name < b.name
    end
    return a.type < b.type
end

--- Normalises a list of ingredients or products to sorted {type, name} entries.
function PrototypeModel.goods(list)
    local ret = {}
    for _, entry in pairs(list or {}) do
        ret[#ret + 1] = {type = entry.type == "fluid" and "fluid" or "item", name = entry.name}
    end
    table.sort(ret, by_name)
    return ret
end

--- A sorted array of the strings in the array.
function PrototypeModel.sorted(list)
    local ret = {}
    for _, value in pairs(list or {}) do
        ret[#ret + 1] = value
    end
    table.sort(ret)
    return ret
end

--- A sorted array of the keys of the set or dictionary.
function PrototypeModel.sorted_keys(set)
    local ret = {}
    for key in pairs(set or {}) do
        ret[#ret + 1] = key
    end
    table.sort(ret)
    return ret
end

local goods = PrototypeModel.goods
local sorted = PrototypeModel.sorted
local sorted_keys = PrototypeModel.sorted_keys

local function trigger_of(trigger)
    if not trigger then
        return nil
    end
    return {type = trigger.type, item = name_of(trigger.item), fluid = name_of(trigger.fluid), entity = name_of(trigger.entity)}
end
PrototypeModel.trigger_of = trigger_of

local function count_fluid_boxes(fluid_boxes)
    local inputs = 0
    local outputs = 0
    for _, fluid_box in pairs(fluid_boxes) do
        if fluid_box.production_type == "input" or fluid_box.production_type == "input-output" then
            inputs = inputs + 1
        elseif fluid_box.production_type == "output" then
            outputs = outputs + 1
        end
    end
    return inputs, outputs
end
PrototypeModel.count_fluid_boxes = count_fluid_boxes

---------------------------------------------------------------------------------------------------
-- << runtime >>

local function runtime_recipes()
    local recipes = {}
    for name, recipe in pairs(prototypes.recipe) do
        recipes[name] = {
            name = name,
            categories = sorted(recipe.categories),
            ingredients = goods(recipe.ingredients),
            results = goods(recipe.products),
            enabled = recipe.enabled,
            parameter = recipe.parameter,
            subgroup = recipe.subgroup and recipe.subgroup.name
        }
    end
    return recipes
end

local function runtime_technologies()
    local technologies = {}
    for name, technology in pairs(prototypes.technology) do
        local packs = {}
        for _, ingredient in pairs(technology.research_unit_ingredients) do
            packs[#packs + 1] = ingredient.name
        end
        local unlocked_recipes = {}
        local mining_with_fluid = false
        for _, effect in pairs(technology.effects) do
            if effect.type == "unlock-recipe" then
                unlocked_recipes[#unlocked_recipes + 1] = effect.recipe
            elseif effect.type == "mining-with-fluid" then
                mining_with_fluid = true
            end
        end
        technologies[name] = {
            name = name,
            prerequisites = sorted_keys(technology.prerequisites),
            packs = sorted(packs),
            unlocked_recipes = sorted(unlocked_recipes),
            mining_with_fluid = mining_with_fluid,
            trigger = trigger_of(technology.research_trigger),
            enabled = technology.enabled,
            hidden = technology.hidden
        }
    end
    return technologies
end

local function runtime_items()
    local items = {}
    for name, item in pairs(prototypes.item) do
        if not item.parameter then
            items[name] = {
                name = name,
                place_result = name_of(item.place_result),
                spoil_result = name_of(item.spoil_result),
                burnt_result = name_of(item.burnt_result),
                rocket_launch_products = goods(item.rocket_launch_products)
            }
        end
    end
    return items
end

--- The fluid boxes of the entity without those of its fluid energy source, which data.raw keeps apart.
local function get_own_fluid_boxes(entity)
    local energy_source_boxes = {}
    local energy_source = entity.fluid_energy_source_prototype
    if energy_source then
        for _, fluid_box in pairs({energy_source.fluid_box, energy_source.output_fluid_box}) do
            energy_source_boxes[fluid_box.index] = true
        end
    end
    local own = {}
    for _, fluid_box in pairs(entity.fluidbox_prototypes) do
        if not energy_source_boxes[fluid_box.index] then
            own[#own + 1] = fluid_box
        end
    end
    return own
end

--- The filter of the first fluid box of one of the production types that has one.
local function get_fluid_box_filter(fluid_boxes, production_types)
    for _, fluid_box in pairs(fluid_boxes) do
        if production_types[fluid_box.production_type] and fluid_box.filter then
            return fluid_box.filter.name
        end
    end
end

local function runtime_entity(name, entity)
    local model = {name = name, type = entity.type, autoplace = entity.autoplace_specification ~= nil}

    if entity.crafting_categories and entity.type ~= "character" then
        local categories = entity.crafting_categories
        -- the engine gives every crafting machine its internal category for blueprint parameters
        categories["parameters"] = nil
        model.crafting_categories = sorted_keys(categories)
        model.fluid_inputs, model.fluid_outputs = count_fluid_boxes(get_own_fluid_boxes(entity))
    end

    if entity.type == "mining-drill" then
        model.resource_categories = sorted_keys(entity.resource_categories)
        -- the input fluid box of a drill has no production type ("none" at runtime), a pumpjack has an output one
        model.input_fluid_box = false
        for _, fluid_box in pairs(get_own_fluid_boxes(entity)) do
            if fluid_box.production_type ~= "output" then
                model.input_fluid_box = true
            end
        end
    elseif entity.type == "boiler" then
        local fluid_boxes = get_own_fluid_boxes(entity)
        model.boiler_input = get_fluid_box_filter(fluid_boxes, {["input"] = true, ["input-output"] = true})
        model.boiler_output = get_fluid_box_filter(fluid_boxes, {["output"] = true})
    end

    local mineable = entity.mineable_properties
    if (entity.type == "resource" or model.autoplace) and mineable and mineable.minable then
        model.minable_products = goods(mineable.products)
        if entity.type == "resource" then
            model.resource_category = entity.resource_category
            model.required_fluid = mineable.required_fluid
        end
    end

    return model
end

local function runtime_tile_fluids()
    local fluids = {}
    for _, tile in pairs(prototypes.tile) do
        if tile.fluid and tile.autoplace_specification then
            fluids[tile.fluid.name] = true
        end
    end
    return sorted_keys(fluids)
end

--- Builds the model from the runtime prototypes (control stage).
function PrototypeModel.from_runtime()
    local entities = {}
    for name, entity in pairs(prototypes.entity) do
        entities[name] = runtime_entity(name, entity)
    end

    local character = prototypes.entity["character"]
    return {
        recipes = runtime_recipes(),
        technologies = runtime_technologies(),
        items = runtime_items(),
        entities = entities,
        tile_fluids = runtime_tile_fluids(),
        character = character and {
            crafting_categories = sorted_keys(character.crafting_categories),
            mining_categories = sorted_keys(character.resource_categories)
        }
    }
end

return PrototypeModel
