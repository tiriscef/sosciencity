local Diseases = require("constants.diseases")

local disease_values = Diseases.values
local min = math.min
local max = math.max

--- Record of one inhabitant. A plain array so it stays small in storage:
--- `{hatch_day, gender, diseases, immunities}`.<br>
--- `diseases` is a set of the DiseaseIDs the inhabitant has (disease_id -> true), or nil when they are healthy.
--- `immunities` is a table of (disease_id, kind id of ImmunityGroup.kind_ids)-pairs, or nil when the inhabitant
--- isn't immune to anything.<br>
--- Only InhabitantGroup changes the people it holds, because it keeps its count tables up to date. Code outside
--- reads them with the functions of this class.
--- @class Inhabitant
local Inhabitant = {}

Inhabitant.HATCH_DAY = 1
Inhabitant.GENDER = 2
Inhabitant.DISEASES = 3
Inhabitant.IMMUNITIES = 4

--- Returns a new Inhabitant.
--- @param hatch_day integer
--- @param gender Gender
--- @param diseases table<DiseaseID, boolean>? set of diseases, defaults to healthy; an empty set counts as nil
--- @param immunities table<DiseaseID, integer>?
--- @return Inhabitant
function Inhabitant.new(hatch_day, gender, diseases, immunities)
    if diseases and next(diseases) == nil then
        diseases = nil
    end
    return {hatch_day, gender, diseases, immunities}
end

--- Checks if the inhabitant has no disease.
--- @param inhabitant Inhabitant
--- @return boolean
function Inhabitant.is_healthy(inhabitant)
    return inhabitant[3] == nil
end

--- Checks if the inhabitant has the given disease.
--- @param inhabitant Inhabitant
--- @param disease_id DiseaseID
--- @return boolean
function Inhabitant.has_disease(inhabitant, disease_id)
    local diseases = inhabitant[3]
    return diseases ~= nil and diseases[disease_id] ~= nil
end

--- Checks if the inhabitant has at least one of the given diseases.
--- @param inhabitant Inhabitant
--- @param disease_ids table<DiseaseID, any> set of diseases
--- @return boolean
function Inhabitant.has_any_disease(inhabitant, disease_ids)
    local diseases = inhabitant[3]
    if diseases then
        for disease_id in pairs(diseases) do
            if disease_ids[disease_id] then
                return true
            end
        end
    end
    return false
end

--- Checks if the inhabitant has more than one disease.
--- @param inhabitant Inhabitant
--- @return boolean
function Inhabitant.has_several_diseases(inhabitant)
    local diseases = inhabitant[3]
    return diseases ~= nil and next(diseases, next(diseases)) ~= nil
end

--- Returns the set of diseases of the inhabitant (disease_id -> true), or nil when they are healthy.
--- Only read it, it is the inhabitant's own table.
--- @param inhabitant Inhabitant
--- @return table<DiseaseID, boolean>?
function Inhabitant.get_diseases(inhabitant)
    return inhabitant[3]
end

--- Returns the disease of the inhabitant that is the given one or another stage of the same disease (see
--- Diseases.stages), nil if they have neither.
--- @param inhabitant Inhabitant
--- @param disease_id DiseaseID
--- @return DiseaseID?
function Inhabitant.get_same_disease(inhabitant, disease_id)
    local diseases = inhabitant[3]
    if not diseases then
        return nil
    end
    if diseases[disease_id] then
        return disease_id
    end

    local staged_disease = disease_values[disease_id].staged_disease
    if staged_disease then
        for other_id in pairs(diseases) do
            if disease_values[other_id].staged_disease == staged_disease then
                return other_id
            end
        end
    end
    return nil
end
local get_same_disease = Inhabitant.get_same_disease

--- Checks if the inhabitant is immune to the given disease.
--- @param inhabitant Inhabitant
--- @param disease_id DiseaseID
--- @return boolean
function Inhabitant.is_immune(inhabitant, disease_id)
    local immunities = inhabitant[4]
    return immunities ~= nil and immunities[disease_id] ~= nil
end

--- Checks if the inhabitant can catch the given disease: they aren't immune to it and don't have it yet, nor a
--- stage of it that is as bad or worse. Other diseases don't protect them.
--- @param inhabitant Inhabitant
--- @param disease_id DiseaseID
--- @return boolean
function Inhabitant.is_susceptible(inhabitant, disease_id)
    local immunities = inhabitant[4]
    if immunities and immunities[disease_id] then
        return false
    end

    local same = get_same_disease(inhabitant, disease_id)
    return same == nil or (same ~= disease_id and disease_values[same].stage < disease_values[disease_id].stage)
end

--- Returns the share of the normal caste points the inhabitant provides with their diseases. The work
--- effectivities of the diseases multiply, but never go above the highest one: diseases that make huwans work
--- harder (effectivity above 1) don't stack.
--- @param inhabitant Inhabitant
--- @return number
function Inhabitant.get_work_effectivity(inhabitant)
    local diseases = inhabitant[3]
    if not diseases then
        return 1
    end

    local product = 1
    local highest = 0
    for disease_id in pairs(diseases) do
        local effectivity = disease_values[disease_id].work_effectivity
        product = product * effectivity
        highest = max(highest, effectivity)
    end

    return min(product, highest)
end

return Inhabitant
