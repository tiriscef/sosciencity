local Comb = require("enums.performance-combination")
local Dim = require("enums.performance-dimension")
local EK = require("enums.entry-key")
local PE = require("enums.performance-effect")
local PK = require("enums.performance-key")
local Type = require("enums.type")

local Buildings = require("constants.buildings")

local Entity = require("classes.entity")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local get_building_details = Buildings.get
local set_crafting_machine_performance = Entity.set_crafting_machine_performance
local min = math.min

--- Static class for beekeeping: apiaries make honeycomb from the forage of the farms in range, and the bees
--- pollinate those farms in return. How much forage a farm offers is a property of its building (open fields more
--- than greenhouses, mushroom farms none). There are no claims: a farm's forage is shared by all apiaries in its
--- range, so more apiaries only split the honey.
local Apiary = {}

--- Productivity bonus % a farm gets from at least one active apiary in range. Doesn't stack.
Apiary.pollination = 10 --%

--- Returns the forage the farm's building offers while it grows something, 0 if bees find nothing there.
--- @param farm Entry
--- @return number
local function get_building_forage(farm)
    return get_building_details(farm).forage or 0
end

--- Returns the forage the farm offers right now: its building's forage while it grows something and works.
--- @param farm Entry
--- @return number
local function get_offered_forage(farm)
    if farm[EK.entity].valid and farm[EK.species] ~= nil and farm[EK.active] == true then
        return get_building_forage(farm)
    end
    return 0
end

--- Counts the apiaries in range of the farm, active or not: they all send their bees there.
local function count_apiaries(farm)
    local count = 0
    for _ in Neighborhood.iterate_type(farm, Type.apiary) do
        count = count + 1
    end
    return count
end

--- Returns the forage the apiary gets: what the farms in range offer, each split among all apiaries in its range.
--- @param entry Entry apiary
--- @return number forage
--- @return integer number of farms that offer forage
function Apiary.get_forage(entry)
    local forage = 0
    local farm_count = 0

    for _, farm in Neighborhood.iterate_type(entry, Type.farm) do
        local offered = get_offered_forage(farm)
        if offered > 0 then
            forage = forage + offered / count_apiaries(farm)
            farm_count = farm_count + 1
        end
    end

    return forage, farm_count
end

--- Share of the needed forage the apiary gets. More forage than needed doesn't make it faster.
--- @param forage number
--- @param building_details table
--- @return number
local function get_forage_performance(forage, building_details)
    return min(1, forage / building_details.forage_needed)
end

--- Returns the productivity bonus % the farm gets from pollination: 0 without an active apiary in range,
--- or if bees find nothing there.
--- @param farm Entry
--- @return integer
function Apiary.get_pollination_bonus(farm)
    if get_building_forage(farm) == 0 then
        return 0
    end

    for _, apiary in Neighborhood.iterate_type(farm, Type.apiary) do
        if apiary[EK.active] then
            return Apiary.pollination
        end
    end

    return 0
end

--- Shown instead of "Disabled by script" while the bees find no forage.
local no_forage_status = {
    diode = defines.entity_status_diode.red,
    label = {"sosciencity-custom-status.no-forage"}
}

local function update_apiary(entry)
    local forage = Apiary.get_forage(entry)
    set_crafting_machine_performance(
        entry,
        get_forage_performance(forage, get_building_details(entry)),
        nil,
        no_forage_status
    )
end
Register.set_entity_updater(Type.apiary, update_apiary)

local function build_apiary_report(entry)
    local building_details = get_building_details(entry)
    local forage, farm_count = Apiary.get_forage(entry)
    local performance = get_forage_performance(forage, building_details)

    return {
        [PK.effects] = {
            {
                [PK.effect] = PE.forage,
                [PK.value] = performance,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.bottleneck,
                [PK.detail] = {"sosciencity.show-forage", Tirislib.Utils.round_to_step(forage, 0.1), building_details.forage_needed, farm_count}
            }
        },
        [PK.results] = {[Dim.speed] = performance}
    }
end
Entity.set_performance_report_builder(Type.apiary, build_apiary_report)

Register.set_entity_creation_handler(
    Type.apiary,
    function(entry)
        entry[EK.performance] = 1
    end
)

return Apiary
