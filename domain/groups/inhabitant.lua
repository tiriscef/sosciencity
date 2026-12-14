local DiseaseGroup = require("domain.groups.disease-group")

local HEALTHY = DiseaseGroup.HEALTHY

--- Record of one inhabitant. A plain array so it stays small in storage:
--- `{hatch_day, gender, disease, immunities}`.<br>
--- `disease` is DiseaseGroup.HEALTHY for healthy people. `immunities` is a table of
--- (disease_id, kind id of ImmunityGroup.kind_ids)-pairs, or nil when the inhabitant isn't immune to anything.<br>
--- Only InhabitantGroup changes the people it holds, because it keeps its count tables up to date.
--- @class Inhabitant
local Inhabitant = {}

Inhabitant.HATCH_DAY = 1
Inhabitant.GENDER = 2
Inhabitant.DISEASE = 3
Inhabitant.IMMUNITIES = 4

--- Returns a new Inhabitant.
--- @param hatch_day integer
--- @param gender Gender
--- @param disease DiseaseID? defaults to healthy
--- @param immunities table<DiseaseID, integer>?
--- @return Inhabitant
function Inhabitant.new(hatch_day, gender, disease, immunities)
    return {hatch_day, gender, disease or HEALTHY, immunities}
end

--- Checks if the inhabitant is immune to the given disease.
--- @param inhabitant Inhabitant
--- @param disease_id DiseaseID
--- @return boolean
function Inhabitant.is_immune(inhabitant, disease_id)
    local immunities = inhabitant[4]
    return immunities ~= nil and immunities[disease_id] ~= nil
end

--- Checks if the inhabitant is healthy and not immune to the given disease.
--- @param inhabitant Inhabitant
--- @param disease_id DiseaseID
--- @return boolean
function Inhabitant.is_susceptible(inhabitant, disease_id)
    if inhabitant[3] ~= HEALTHY then
        return false
    end
    local immunities = inhabitant[4]
    return immunities == nil or immunities[disease_id] == nil
end

return Inhabitant
