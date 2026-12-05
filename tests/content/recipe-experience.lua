local Dim = require("enums.performance-dimension")

local RecipeExperience = require("constants.recipe-experience")

local Assert = Tirislib.Testing.Assert

Tirislib.Testing.add_test_case(
    "Every recipe experience names an existing recipe and item and shows a tooltip",
    "content.recipe-experience",
    function()
        local broken = {}
        for recipe_name, definition in pairs(RecipeExperience.values) do
            if not data.raw.recipe[recipe_name] then
                broken[#broken + 1] = recipe_name .. " (no such recipe)"
            end
            if not data.raw.item[definition.item] then
                broken[#broken + 1] = recipe_name .. " (no such item: " .. tostring(definition.item) .. ")"
            end
            if definition.dimension ~= Dim.speed and definition.dimension ~= Dim.productivity then
                broken[#broken + 1] = recipe_name .. " (unknown dimension)"
            end
            local recipe = data.raw.recipe[recipe_name]
            if recipe and not recipe.custom_tooltip_fields then
                broken[#broken + 1] = recipe_name .. " (no experience tooltip)"
            end
            if definition.dimension == Dim.productivity and data.raw.recipe[recipe_name]
                    and not data.raw.recipe[recipe_name].allow_productivity then
                broken[#broken + 1] = recipe_name .. " (productivity bonus, but the recipe doesn't allow productivity)"
            end
        end

        table.sort(broken)
        Assert.is_table_empty(broken, "broken recipe experience entries: " .. table.concat(broken, ", "))
    end
)
