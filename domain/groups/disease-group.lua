local Diseases = require("constants.diseases")

local min = math.min
local dice_rolls = Tirislib.Utils.dice_rolls
local disease_causes = Diseases.disease_causes

--- Count table of the diseases of an InhabitantGroup: (disease_id, count of people)-pairs, with the healthy
--- people under DiseaseGroup.HEALTHY. The healthy count always exists, even at 0; other diseases are nil at 0.<br>
--- People can have several diseases and count under each of them, so the counts of the diseases can add up to
--- more than the sick people. Those are `inhabitants - healthy`.<br>
--- The InhabitantGroup keeps it up to date from its people, so only read it - change diseases through
--- InhabitantGroup.make_sick and InhabitantGroup.cure.
--- @class DiseaseGroup
local DiseaseGroup = {}

DiseaseGroup.HEALTHY = 0
local HEALTHY = DiseaseGroup.HEALTHY

--- Returns a new DiseaseGroup with the given count of healthy people.
--- @param count integer
function DiseaseGroup.new(count)
    return {[HEALTHY] = count}
end

--- Rolls random diseases of the given category and applies them with the given sicken function.
--- Returns the new cases.
--- @param sicken function (target, disease_id, count, cause) -> number of people actually sickened
--- @param target InhabitantGroup
--- @param disease_category DiseaseCategory
--- @param count integer
--- @param actual_count integer?
--- @param cause DiseasedCause? defaults to the cause of the disease category
--- @return table<DiseaseID, integer> new_cases people actually sickened per disease, only diseases with cases
function DiseaseGroup.sicken_randomly(sicken, target, disease_category, count, actual_count, cause)
    actual_count = min(count, actual_count or 20)
    cause = cause or disease_causes[disease_category]

    local new_cases = dice_rolls(Diseases.categories[disease_category], count, actual_count, true)

    for disease_id, rolled_count in pairs(new_cases) do
        local sickened = sicken(target, disease_id, rolled_count, cause)
        new_cases[disease_id] = (sickened > 0) and sickened or nil
    end

    return new_cases
end

--- Checks if the given id corresponds to a disease.
--- @param id DiseaseID
function DiseaseGroup.not_healthy(id)
    return id ~= HEALTHY
end

return DiseaseGroup
