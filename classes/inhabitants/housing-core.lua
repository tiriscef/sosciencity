local Castes = require("constants.castes")
local EK = require("enums.entry-key")
local Housing = require("constants.housing")

--- Static class for looking up the definition and capacity of houses.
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

return HousingCore
