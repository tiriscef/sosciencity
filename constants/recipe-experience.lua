local Dim = require("enums.performance-dimension")

--- Recipes that get better the more of an item the city has produced in total: experience from practice.
--- The count is the item's production statistic, so items from scripts count as long as they're logged there.
local RecipeExperience = {}

--- @class RecipeExperienceDefinition
--- @field item string the item whose total production counts as experience
--- @field dimension PerformanceDimension what the bonus improves
--- @field bonus fun(count: number): number bonus in percent (50 means +50%) for the produced amount, rounded down
--- by the runtime so the effect only changes in whole steps

--- Bonus that grows with a power of the count: coefficient * count ^ exponent percent.
--- An exponent below 1 makes every further step take more items than the last one.
--- @param coefficient number
--- @param exponent number
--- @return fun(count: number): number
function RecipeExperience.power_curve(coefficient, exponent)
    return function(count)
        if count <= 0 then
            return 0
        end
        return coefficient * count ^ exponent
    end
end

local power_curve = RecipeExperience.power_curve

--- Produced amounts the recipe tooltip shows the bonus for (datastage-scripts/recipe-experience-tooltips.lua).
RecipeExperience.tooltip_counts = {100, 1000, 10000}

--- @type table<string, RecipeExperienceDefinition> by recipe name
RecipeExperience.values = {
    -- doctors who treated many patients know huwan anatomy well
    -- 10 reports: +9%, 100: +19%, 1000: +39%, 10000: +79%, 100000: +158%
    ["anatomical-study"] = {
        item = "medical-report",
        dimension = Dim.productivity,
        bonus = power_curve(5, 0.3)
    }
}

return RecipeExperience
