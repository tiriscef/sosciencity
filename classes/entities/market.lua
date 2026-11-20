local EK = require("enums.entry-key")
local Type = require("enums.type")

local Food = require("constants.food")

local DevMode = require("classes.dev-mode")
local Inventories = require("classes.inventories")
local Register = require("classes.register")

local get_chest_inventory = Inventories.get_chest_inventory
local cache_contents = Inventories.cache_contents

local Market = {}

--- Returns true if the market's inventory contains at least one food item.
--- @param entry Entry
--- @return boolean
function Market.has_food(entry)
    for name in pairs(entry[EK.inventory_contents]) do
        if Food.values[name] then
            return true
        end
    end
    return false
end

--- Returns whether the market keeps the given food stocked (debug option).
--- @param entry Entry
--- @param food string item name
--- @return boolean
function Market.is_debug_stocked(entry, food)
    local foods = entry[EK.debug_stocked_foods]
    return foods ~= nil and foods[food] == true
end

--- Sets whether the market keeps the given food stocked (debug option): topped up to one stack on every
--- update, and what it spoiled into is removed. Only takes effect while dev mode is on.
--- @param entry Entry
--- @param food string item name
--- @param stocked boolean
function Market.set_debug_stocked(entry, food, stocked)
    local foods = entry[EK.debug_stocked_foods]
    if stocked then
        if not foods then
            foods = {}
            entry[EK.debug_stocked_foods] = foods
        end
        foods[food] = true
    elseif foods then
        foods[food] = nil
        if next(foods) == nil then
            entry[EK.debug_stocked_foods] = nil
        end
    end
end

--- Tops the foods the market keeps stocked up to one stack each.
--- Their spoil results are removed first, else the spoiled stacks would fill up the market over time.
--- The items come from and go to nowhere, so they don't count as production or consumption.
--- @param entry Entry
local function stock_debug_foods(entry)
    local foods = entry[EK.debug_stocked_foods]
    if not foods or not DevMode.is_active() then
        return
    end

    local inventory = get_chest_inventory(entry)
    for name in pairs(foods) do
        local prototype = prototypes.item[name]
        if prototype then
            local spoil_result = prototype.spoil_result
            if spoil_result then
                local spoiled = inventory.get_item_count(spoil_result.name)
                if spoiled > 0 then
                    inventory.remove {name = spoil_result.name, count = spoiled}
                end
            end

            local missing = prototype.stack_size - inventory.get_item_count(name)
            if missing > 0 then
                inventory.insert {name = name, count = missing}
            end
        end
    end
end

local function update_market(entry)
    stock_debug_foods(entry)
    cache_contents(entry)
end

Register.set_entity_creation_handler(Type.market, cache_contents)
Register.set_entity_updater(Type.market, update_market)

return Market
