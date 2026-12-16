local Castes = require("constants.castes")
local EK = require("enums.entry-key")
local Housing = require("constants.housing")

--- Static class for looking up the definition, capacity and settling-in inhabitants of houses.
local HousingCore = {}

local castes = Castes.values
local houses = Housing.values

--- @param entry Entry
--- @return HouseDefinition
function HousingCore.get(entry)
    return houses[entry[EK.name]]
end

--- @param entry Entry
--- @return integer
function HousingCore.get_capacity(entry)
    return Housing.get_capacity(HousingCore.get(entry), castes[entry[EK.type]])
end

--- @param entry Entry
--- @return integer
function HousingCore.get_free_capacity(entry)
    return HousingCore.get_capacity(entry) - entry[EK.inhabitants]
end

--- @param house HouseDefinition
--- @param caste_id integer
--- @return boolean
function HousingCore.allows_caste(house, caste_id)
    return Housing.allows_caste(house, castes[caste_id])
end

--- Returns the count of inhabitants currently in moving downtime (settling in), without expiring cohorts.
--- @param entry Entry
--- @return integer total all inhabitants in active cohorts
--- @return integer healthy healthy inhabitants in active cohorts
function HousingCore.get_moving_count(entry)
    local cohorts = entry[EK.moving_cohorts]
    if not cohorts then return 0, 0 end

    local tick = game.tick
    local total = 0
    local healthy = 0
    for _, cohort in pairs(cohorts) do
        if cohort.expires > tick then
            total = total + cohort.count
            healthy = healthy + cohort.healthy
        end
    end
    return total, healthy
end

return HousingCore
