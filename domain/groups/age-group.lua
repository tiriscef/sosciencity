local InhabitantsConstants = require("constants.inhabitants")
local Time = require("constants.time")

local floor = math.floor
local round = Tirislib.Utils.round
local min = math.min
local random = math.random
--- Count table of the ages of an InhabitantGroup, and the rules about age.<br>
--- Keys are hatch days (nauvis days since the start of the game), values the count of inhabitants hatched on
--- that day. Keys are absolute, so they never need to be shifted.<br>
--- The InhabitantGroup keeps it up to date from its people, so only read it. AgeGroups that aren't part of an
--- InhabitantGroup describe the ages of new people for InhabitantGroup.new.
--- @class AgeGroup
local AgeGroup = {}

--- Returns the current day, in nauvis days since the start of the game.
--- @return integer
function AgeGroup.current_day()
    return floor(game.tick / Time.nauvis_day)
end

--- Returns the age in nauvis days of the inhabitants hatched on the given day.
--- @param hatch_day integer
--- @param today integer? the current day, to avoid recalculating it in loops
--- @return integer
function AgeGroup.get_age(hatch_day, today)
    return (today or AgeGroup.current_day()) - hatch_day
end

--- Returns the frailty of the inhabitants hatched on the given day. It is 1 at the onset age and doubles every
--- InhabitantsConstants.frailty_doubling days, so it is negligible for young inhabitants.
--- @param hatch_day integer
--- @param today integer
--- @param onset number age in nauvis days at which the frailty is 1, see InhabitantGroup.get_frailty_onset
--- @return number
function AgeGroup.get_frailty(hatch_day, today, onset)
    return 2 ^ ((today - hatch_day - onset) / InhabitantsConstants.frailty_doubling)
end

--- Returns a new AgeGroup table with fixed ages.
--- @param count integer
--- @param age integer? age in nauvis days, defaults to 0
function AgeGroup.new(count, age)
    local ret = {}

    if count > 0 then
        ret[AgeGroup.current_day() - (age or 0)] = count
    end

    return ret
end

-- immigration is disabled, so these ages aren't tuned to anything
local function get_immigrant_age()
    local r1 = random() ^ 2
    local r2 = (random() < 0.5) and 1 or -1

    return round(7 * (50 + r1 * r2 * 30))
end

--- Returns a new AgeGroup table with random ages.
--- @param count integer
--- @param age_function function returns an age in nauvis days
function AgeGroup.random_new(count, age_function)
    local ret = {}

    if count > 0 then
        local today = AgeGroup.current_day()
        local rolls = min(count, 10)
        local count_per_roll = floor(count / rolls)
        local modulo = count % rolls

        for i = 1, rolls do
            local hatch_day = today - age_function()
            ret[hatch_day] = (ret[hatch_day] or 0) + count_per_roll + (i <= modulo and 1 or 0)
        end
    end

    return ret
end

--- Returns a new AgeGroup with randomly distributed immigrant ages.
--- @param count integer
--- @return AgeGroup
function AgeGroup.new_immigrants(count)
    return AgeGroup.random_new(count, get_immigrant_age)
end

return AgeGroup
