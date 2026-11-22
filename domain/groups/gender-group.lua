local Castes = require("constants.castes")

local castes = Castes.values
local Tables = Tirislib.Tables
local take_proportionally = Tables.take_proportionally
local dice_rolls = Tirislib.Utils.dice_rolls
--- Object class for holding the Genders of an InhabitantGroup
--- @class GenderGroup
local GenderGroup = {}

--- Creates a new GenderGroup.
--- @param agender integer?
--- @param fale integer?
--- @param pachin integer?
--- @param ga integer?
--- @return GenderGroup
function GenderGroup.new(agender, fale, pachin, ga)
    return {agender or 0, fale or 0, pachin or 0, ga or 0}
end

--- Returns a new GenderGroup with randomly distributed immigrant genders for the given caste.
--- @param count integer
--- @param caste_id Type
--- @return GenderGroup
function GenderGroup.new_immigrants(count, caste_id)
    return dice_rolls(castes[caste_id].immigration_genders, count, 20)
end

--- Merges the right hand group into the left hand group. If keep_rh is falsy, the right hand group gets zeroed out.
--- @param lh GenderGroup
--- @param rh GenderGroup
--- @param keep_rh boolean?
function GenderGroup.merge(lh, rh, keep_rh)
    for gender, count in pairs(rh) do
        lh[gender] = lh[gender] + count

        if not keep_rh then
            rh[gender] = 0
        end
    end
end

--- Takes the given count of people from the given gender group and returns the gender group of the taken people.
--- @param group GenderGroup
--- @param to_take integer
--- @param total_count integer?
--- @return GenderGroup
function GenderGroup.take(group, to_take, total_count)
    return take_proportionally(group, to_take, total_count, GenderGroup.new())
end

--- Subtracts the gender counts in rh from lh. Errors if lh has fewer of any gender than rh.
--- @param lh GenderGroup
--- @param rh GenderGroup
function GenderGroup.subtract(lh, rh)
    for gender, count in pairs(rh) do
        lh[gender] = lh[gender] - count
        if lh[gender] < 0 then
            error("Sosciencity tried to subtract two incompatible GenderGroup objects.")
        end
    end
end

return GenderGroup
