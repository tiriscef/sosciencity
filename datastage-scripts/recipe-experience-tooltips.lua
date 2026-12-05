local Dim = require("enums.performance-dimension")

local RecipeExperience = require("constants.recipe-experience")

--- Adds tooltip fields to every recipe that profits from experience: which item it profits from, and the bonus
--- at a few produced amounts.

local bonus_names = {
    [Dim.speed] = {"sosciencity-util.experience-speed"},
    [Dim.productivity] = {"sosciencity-util.experience-productivity"}
}

for recipe_name, definition in pairs(RecipeExperience.values) do
    local recipe = Tirislib.Recipe.get_by_name(recipe_name)
    local item = Tirislib.Item.get_by_name(definition.item)

    local samples = {""}
    for _, count in pairs(RecipeExperience.tooltip_counts) do
        if #samples > 1 then
            samples[#samples + 1] = ", "
        end
        samples[#samples + 1] = {
            "sosciencity-util.experience-sample",
            tostring(count),
            definition.item,
            tostring(math.floor(definition.bonus(count)))
        }
    end

    recipe:add_custom_tooltip {
        name = bonus_names[definition.dimension],
        value = {"sosciencity-util.experience-source", definition.item, item:get_localised_name()}
    }
    recipe:add_custom_tooltip {
        name = {"sosciencity-util.experience-samples"},
        value = samples
    }
end
