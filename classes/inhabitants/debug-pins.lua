--- Debug pins: hold the happiness, health or sanity of houses at a fixed value, keep their inhabitants healthy or
--- keep them from dying. For testing without having to provide for the huwans first.
---
--- A house has its own pins (EK.debug_pins), and there are city-wide pins that apply to every house. Where both
--- pin the same kind, the house's own pin wins.
---
--- Pins only take effect while DevMode.is_active(). They stay in the save when dev mode is turned off, so turning
--- it on again brings them back, but a save doesn't keep cheating unnoticed.

--[[
    Data this class stores in storage
    --------------------------------
    storage.debug_pins: table or nil
        the city-wide pins, same shape as EK.debug_pins, nil if there are none
]]

local EK = require("enums.entry-key")
local RecoveryCause = require("enums.recovery-cause")
local DevMode = require("classes.dev-mode")
local DiseaseGroup = require("domain.groups.disease-group")

local HEALTHY = DiseaseGroup.HEALTHY
local cure = DiseaseGroup.cure

local DebugPins = {}

--- The kinds of pins, in display order.
--- Value pins hold a number, the other ones are true or nil.
--- - healthy: every inhabitant of the house is healthy, cases are cured without side effects
--- - population: nobody in the house dies, neither of old age nor of a disease
DebugPins.kinds = {"happiness", "health", "sanity", "healthy", "population"}

--- (value pin kind -> entry key of the pinned value)
DebugPins.value_kinds = {
    happiness = EK.happiness,
    health = EK.health,
    sanity = EK.sanity
}
local value_kinds = DebugPins.value_kinds

--- The value the value pins start with in the GUI.
DebugPins.default_value = 10

--- Returns the pins of the given house, or the city-wide pins if no house is given. Nil if there are none.
--- The table is the stored one, change it only through DebugPins.set.
--- @param entry Entry?
--- @return table?
function DebugPins.get_pins(entry)
    if entry then
        return entry[EK.debug_pins]
    end
    return storage.debug_pins
end

--- Sets one pin of the given house, or a city-wide pin if no house is given.
--- @param entry Entry?
--- @param kind string one of DebugPins.kinds
--- @param value number|boolean|nil the number for value pins, true for the other ones, nil or false to remove it
function DebugPins.set(entry, kind, value)
    if value == false then
        value = nil
    end

    local pins = DebugPins.get_pins(entry)
    if not pins then
        if value == nil then
            return
        end
        pins = {}
        if entry then
            entry[EK.debug_pins] = pins
        else
            storage.debug_pins = pins
        end
    end

    pins[kind] = value

    if next(pins) == nil then
        if entry then
            entry[EK.debug_pins] = nil
        else
            storage.debug_pins = nil
        end
    end
end

--- Sets every pin of the given house, or every city-wide pin if no house is given.
--- @param entry Entry?
--- @param values table (value pin kind -> number), kinds without a number get the default value
function DebugPins.pin_all(entry, values)
    for _, kind in pairs(DebugPins.kinds) do
        if value_kinds[kind] then
            DebugPins.set(entry, kind, values[kind] or DebugPins.default_value)
        else
            DebugPins.set(entry, kind, true)
        end
    end
end

--- Removes every pin of the given house, or every city-wide pin if no house is given.
--- @param entry Entry?
function DebugPins.unpin_all(entry)
    if entry then
        entry[EK.debug_pins] = nil
    else
        storage.debug_pins = nil
    end
end

--- Returns the pin of the given kind that takes effect for the house: its own one, else the city-wide one.
--- Nil if there is none or dev mode is off.
--- @param entry Entry
--- @param kind string one of DebugPins.kinds
--- @return number|boolean|nil
function DebugPins.get(entry, kind)
    local house = entry[EK.debug_pins]
    local value = house and house[kind]
    if value == nil then
        local city = storage.debug_pins
        value = city and city[kind]
    end

    -- checked last, so houses without pins don't pay for reading the map setting
    if value == nil or not DevMode.is_active() then
        return nil
    end
    return value
end
local get = DebugPins.get

--- Applies the pins that hold a state of the house: the value pins and the healthy pin.
--- The house update calls it after happiness, health and sanity converged, and before anything depends on them.
--- So the summands, factors and nominal values still show what would happen without pins.
--- @param entry Entry
function DebugPins.apply(entry)
    if not entry[EK.debug_pins] and not storage.debug_pins then
        return
    end

    for kind, key in pairs(value_kinds) do
        local value = get(entry, kind)
        if value then
            entry[key] = value
        end
    end

    if get(entry, "healthy") then
        local diseases = entry[EK.diseases]
        for disease_id, count in pairs(diseases) do
            if disease_id ~= HEALTHY then
                cure(diseases, disease_id, count, RecoveryCause.debug)
            end
        end
    end
end

return DebugPins
