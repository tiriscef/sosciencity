local Castes = require("constants.castes")

local castes = Castes.values
local dice_rolls = Tirislib.Utils.dice_rolls
--- Count table of the genders of an InhabitantGroup: an array of the counts per Gender.<br>
--- The InhabitantGroup keeps it up to date from its people, so only read it. GenderGroups that aren't part of an
--- InhabitantGroup describe the genders of new people for InhabitantGroup.new.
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

return GenderGroup
