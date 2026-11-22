local EK = require("enums.entry-key")
local HappinessFactor = require("enums.happiness-factor")
local HealthFactor = require("enums.health-factor")
local HealthSummand = require("enums.health-summand")
local RenderingType = require("enums.rendering-type")
local Type = require("enums.type")
local WarningType = require("enums.warning-type")

local Castes = require("constants.castes")
local DrinkingWater = require("constants.drinking-water")
local Food = require("constants.food")
local InhabitantsConstants = require("constants.inhabitants")

local Inhabitants = require("classes.inhabitants")
local Diet = require("classes.inhabitants.diet")
local Statistics = require("classes.statistics")
local Subentities = require("classes.subentities")
local Consumption = require("classes.consumption")
local Communication = require("classes.communication")
local Inventories = require("classes.inventories")
local Neighborhood = require("classes.neighborhood")
local Entity = require("classes.entity")

local castes = Castes.values
local food_values = Food.values
local water_values = DrinkingWater.values
local log_fluid = Statistics.log_fluid
local assembling_machine_output = defines.inventory.crafter_output

---------------------------------------------------------------------------------------------------
-- << diet >>

--- Returns a list of inventories relevant to the diet: house chest + active neighboring markets
--- + output inventories of active neighboring kitchens.
local function get_food_providers(entry)
    local inventories = {Inventories.get_chest_inventory(entry)}

    for _, market_entry in Neighborhood.iterate_type(entry, Type.market) do
        if Entity.is_active(market_entry) then
            inventories[#inventories + 1] = Inventories.get_chest_inventory(market_entry)
        end
    end

    for _, kitchen_entry in Neighborhood.iterate_type(entry, Type.kitchen_for_all) do
        inventories[#inventories + 1] = kitchen_entry[EK.entity].get_inventory(assembling_machine_output)
    end

    return inventories
end

--- Returns a list of food item names available in the given inventories.
local function get_available_foods(inventories)
    local combined = Inventories.get_combined_contents(inventories)
    local foods = {}

    for item_name in pairs(combined) do
        if food_values[item_name] then
            foods[#foods + 1] = item_name
        end
    end

    return foods
end

--- Returns diet info for the given entry for GUI display. No side effects on the entry.
--- @param entry Entry
--- @return table {diet, is_distress, no_food, covered_tags, favored_set, disliked_set}
function Inhabitants.get_diet_info(entry)
    local caste = castes[entry[EK.type]]
    local available_foods = get_available_foods(get_food_providers(entry))
    local choice = Diet.choose(caste, available_foods, food_values)

    return {
        diet = choice.diet,
        is_distress = choice.is_distress,
        no_food = (#choice.diet == 0),
        covered_tags = choice.covered_tags,
        favored_set = Tirislib.Tables.to_lookup(choice.favored),
        disliked_set = Tirislib.Tables.to_lookup(choice.disliked),
    }
end

--- Evaluates the available diet for the given housing entry, constructs the diet based on
--- the caste's eating behavior, consumes the needed calories, and applies all food effects.
--- @param entry Entry
--- @param delta_ticks integer
function Inhabitants.evaluate_diet(entry, delta_ticks)
    local caste = castes[entry[EK.type]]
    local inventories = get_food_providers(entry)
    local available_foods = get_available_foods(inventories)
    local choice = Diet.choose(caste, available_foods, food_values)
    local diet = choice.diet

    if #diet > 0 then
        local to_consume = caste.calorific_demand * delta_ticks * entry[EK.inhabitants]
        local satisfaction = Consumption.consume_food(entry, inventories, to_consume, diet)

        Subentities.remove_common_sprite(entry, RenderingType.food_warning)
        entry[EK.has_food] = satisfaction >= 0.9
    else
        Subentities.add_common_sprite(entry, RenderingType.food_warning)
        entry[EK.has_food] = false
    end

    local warning = Diet.apply_effects(entry, choice, caste, food_values)
    -- an empty house has no one to go hungry
    if warning and (warning ~= WarningType.no_food or entry[EK.inhabitants] > 0) then
        Communication.warning(warning, entry)
    end
end

---------------------------------------------------------------------------------------------------
-- << water >>

--- Consumes the given amount of drinking water from the given distributer entities. Assumes the distributers do have water.
--- @param distributers Entry[]
--- @param amount number
--- @return number satisfaction a factor from 0 to 1 how much of the given amound was actually consumed
--- @return number quality the average quality of the consumes drinking water
--- @return number contamination the average contamination of the consumed drinking water
local function consume_water(distributers, amount)
    local to_consume = amount
    local quality = 0
    local contamination = 0

    for _, distributer in pairs(distributers) do
        local water_name = distributer[EK.water_name]

        -- the distributer is a storage-tank, so its single fluidbox has index 1
        local removed = distributer[EK.entity].remove_fluid(1, to_consume)
        local consumed = removed and removed.amount or 0
        log_fluid(water_name, -consumed)
        quality = quality + consumed * distributer[EK.water_quality]
        contamination = contamination + consumed * water_values[water_name].contamination
        to_consume = to_consume - consumed

        if to_consume < 0.0001 then
            break
        end
    end

    return (amount - to_consume) / amount, quality / amount, contamination / amount
end

--- Evaluates if the house has access to drinking water, consumes it, and evaluates the effects.
--- @param entry Entry
--- @param delta_ticks number
--- @param happiness_factors table
--- @param health_factors table
--- @param health_summands table
function Inhabitants.evaluate_water(entry, delta_ticks, happiness_factors, health_factors, health_summands)
    local distributers = {}

    -- find the available water distributers, filter out the empty ones
    for _, distributer in Neighborhood.iterate_type(entry, Type.water_distributer) do
        if distributer[EK.water_name] ~= nil then
            distributers[#distributers + 1] = distributer
        end
    end

    table.sort(distributers, function(a, b) return a[EK.water_quality] > b[EK.water_quality] end)

    local water_to_consume = castes[entry[EK.type]].water_demand * entry[EK.inhabitants] * delta_ticks
    local satisfaction, quality
    local contamination = 0

    if water_to_consume > 0 then
        satisfaction, quality, contamination = consume_water(distributers, water_to_consume)

        if satisfaction < 0.1 then
            Subentities.add_common_sprite(entry, RenderingType.water_warning)
            Communication.warning(WarningType.no_water, entry)
        else
            Subentities.remove_common_sprite(entry, RenderingType.water_warning)
        end
    else
        -- annoying edge case of no inhabitants
        -- test if there is at least one distributer with water
        local probe = distributers[1]
        if probe and probe[EK.water_name] then
            satisfaction = 1
            quality = probe[EK.water_quality]

            Subentities.remove_common_sprite(entry, RenderingType.water_warning)
        else
            satisfaction = 0
            quality = 0

            Subentities.add_common_sprite(entry, RenderingType.water_warning)
        end
    end

    local has_water = satisfaction > 0
    if not has_water then
        happiness_factors[HappinessFactor.thirst] = InhabitantsConstants.dehydration.happiness_factor
        health_factors[HealthFactor.thirst] = InhabitantsConstants.dehydration.health_factor
    end
    if quality ~= 0 then
        health_summands[HealthSummand.water] = quality
    end

    entry[EK.has_water] = satisfaction >= 0.9
    entry[EK.water_contamination] = contamination
end
