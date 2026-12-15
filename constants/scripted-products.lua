local Type = require("enums.type")

local Building = require("constants.buildings")
local Housing = require("constants.housing")
local InhabitantsConstants = require("constants.inhabitants")
local Types = require("constants.types")

--- Items and inhabitants that the scripted logic of buildings produces, outside of any recipe.
--- Prototype data doesn't show them, so the progression checks (tests/content) read them from here.
--- A new scripted output needs an entry, otherwise the checks consider the item unobtainable.
local ScriptedProducts = {}

--- @class ScriptedProductDefinition
--- @field item string name of the produced item
--- @field producers Type[] building types whose scripted logic produces the item
--- @field needs_inhabitants boolean? whether the logic only runs with inhabitants, in the house or as patients
--- @field localised_hint locale how the producers make it, shown with them in the item's "Produced by" line

--- @type ScriptedProductDefinition[]
ScriptedProducts.values = {
    -- housing-update.lua and consumption.lua
    {
        item = "garbage",
        producers = {Type.empty_house},
        needs_inhabitants = true,
        localised_hint = {"scripted-product-hint.garbage"}
    },
    {
        item = "food-leftovers",
        producers = {Type.empty_house},
        needs_inhabitants = true,
        localised_hint = {"scripted-product-hint.food-leftovers"}
    },
    -- housing-environment.lua, into the house or an egg collector nearby
    {
        item = InhabitantsConstants.egg_fertile,
        producers = {Type.empty_house},
        needs_inhabitants = true,
        localised_hint = {"scripted-product-hint.huwan-egg"}
    },
    -- composter.lua: humus and mold directly, necrofall by spawning necrofall circles to mine
    {item = "humus", producers = {Type.composter}, localised_hint = {"scripted-product-hint.humus"}},
    {item = "mold", producers = {Type.composter}, localised_hint = {"scripted-product-hint.mold"}},
    {item = "necrofall", producers = {Type.composter}, localised_hint = {"scripted-product-hint.necrofall"}},
    -- hospital.lua: reports from treatments, blood bags from donations
    {
        item = "medical-report",
        producers = Types.select("admits_patients"),
        needs_inhabitants = true,
        localised_hint = {"scripted-product-hint.medical-report"}
    },
    {
        item = InhabitantsConstants.blood_donation_item,
        producers = Types.select("admits_patients"),
        needs_inhabitants = true,
        localised_hint = {"scripted-product-hint.blood-bag"}
    }
}

--- Buildings whose script supplies the houses in range with food, from any food item, and drinking water.
--- A house only takes inhabitants with both (empty-housing.lua).
ScriptedProducts.food_suppliers = {producers = {Type.market}}
ScriptedProducts.water_suppliers = {producers = {Type.water_distributer}}

--- Buildings that hatch eggs into inhabitants of the researched breedable castes and send them to a house (upbringing.lua).
ScriptedProducts.hatcheries = {producers = {Type.upbringing_station}}

--- Recipe categories whose recipes buildings carry out by script instead of crafting them.
--- The recipes only exist to show the costs, like the house upgrades in housing-upgrade-info.lua.
--- ingredients_may_come_later: the recipes unlock together with the mechanic, for every item it takes, and some of
--- those items only become obtainable later. That's fine, the unlock order checks (tests/progression/unlock-order.lua)
--- don't count missing ingredients for them, only the rest (like the building).
--- @type {category: string, producers: Type[], ingredients_may_come_later: boolean?}[]
ScriptedProducts.crafting_categories = {
    {category = "sosciencity-comfort-upgrade", producers = {Type.empty_house}},
    -- tree-tapping.lua: the tappers tap the trees of farms in range, tree-tapping-info.lua shows the products
    {category = "sosciencity-tree-tapping", producers = {Type.tree_tapper}},
    -- composter.lua: the silos compost the items in their inventory, composting-info.lua shows the products
    {category = "sosciencity-composting", producers = {Type.composter}, ingredients_may_come_later = true},
    -- hospital.lua: healthy inhabitants donate blood in the beds, blood-donation-info.lua shows the cost
    {category = "sosciencity-blood-donation", producers = Types.select("admits_patients")}
}

--- Recipes that a building's script only lets run with a module inserted, by recipe name.
--- Without the module the building works at zero performance, so the module is a hidden ingredient.
--- @type table<string, string> module item name by recipe name
ScriptedProducts.required_modules = {
    -- waterwell.lua: the groundwater pump only pumps clean water through a water filter
    ["clean-water-from-ground"] = "water-filter"
}

--- Returns what an education recipe turns its students into (caste-education.lua: the building's workers
--- graduate into its result caste when the recipe finishes), or nil if the recipe doesn't educate.
--- @param recipe table recipe prototype
--- @return {result: Type}?
function ScriptedProducts.get_education(recipe)
    for _, category in pairs(recipe.categories or {recipe.category}) do
        local building = Building.values[category:match("^sosciencity%-(.+)$") or ""]
        if building and building.type == Type.caste_education_building then
            return {result = building.result_caste}
        end
    end
end

--- Returns the names of all entities of the producer types of the given definition.
--- @param definition ScriptedProductDefinition|{producers: Type[]}
--- @return string[]
function ScriptedProducts.get_producer_entities(definition)
    local types = {}
    for _, producer_type in pairs(definition.producers) do
        types[producer_type] = true
    end

    local entities = {}
    if types[Type.empty_house] then
        for house_name in pairs(Housing.values) do
            entities[#entities + 1] = house_name
        end
    end
    for entity_name, building in pairs(Building.values) do
        if types[building.type] then
            entities[#entities + 1] = entity_name
        end
    end

    return entities
end

return ScriptedProducts
