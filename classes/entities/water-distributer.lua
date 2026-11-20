local EK = require("enums.entry-key")
local Type = require("enums.type")

local DrinkingWater = require("constants.drinking-water")

local DevMode = require("classes.dev-mode")
local Entity = require("classes.entity")
local Register = require("classes.register")

local water_values = DrinkingWater.values
local is_active = Entity.check_is_active

local WaterDistributer = {}

--- Returns the drinking water the water distributer keeps itself filled with (debug option), or nil.
--- @param entry Entry
--- @return string?
function WaterDistributer.get_debug_water(entry)
    return entry[EK.debug_water]
end

--- Sets the drinking water the water distributer keeps itself filled with on every update (debug option),
--- nil to turn it off. Only takes effect while dev mode is on.
--- @param entry Entry
--- @param water string? fluid name, one of DrinkingWater.values
function WaterDistributer.set_debug_water(entry, water)
    entry[EK.debug_water] = water
end

--- Fills the water distributer to the brim with its debug water, replacing whatever it held.
--- @param entry Entry
local function fill_debug_water(entry)
    local water = entry[EK.debug_water]
    if not water or not DevMode.is_active() then
        return
    end

    local entity = entry[EK.entity]
    entity.set_fluid(1, {name = water, amount = entity.get_fluid_capacity(1)})
end

local function update_water_distributer(entry)
    fill_debug_water(entry)

    local entity = entry[EK.entity]

    -- determine and save the type of water that this distributer provides
    -- this is because it's unlikely to ever change (due to the system that prevents fluids from mixing)
    -- but needs to be checked often
    if is_active(entry) then
        for fluid_name in pairs(entity.get_fluid_contents()) do
            local water_data = water_values[fluid_name]
            if water_data then
                entry[EK.water_quality] = water_data.healthiness
                entry[EK.water_name] = fluid_name
                return
            end
        end
    end

    -- no water was found
    entry[EK.water_quality] = -1000
    entry[EK.water_name] = nil
end
Register.set_entity_updater(Type.water_distributer, update_water_distributer)

Register.set_entity_creation_handler(Type.water_distributer, update_water_distributer)

return WaterDistributer
