local Assert = Tirislib.Testing.Assert

local Food = require("constants.food")

---------------------------------------------------------------------------------------------------
-- << postprocessing >>

Tirislib.Testing.add_test_case(
    "Food density is in kcal per 100g and an item holds density * 10 * item_weight kcal",
    "food",
    function()
        for name, food in pairs(Food.values) do
            -- fat, carbohydrates and proteins are kcal per 100g after the postprocessing
            Assert.is_number_close(food.density, food.fat + food.carbohydrates + food.proteins, 1e-9, name)
            Assert.is_number_close(food.calories, food.density * 10 * food.item_weight, 1e-6, name)
        end
    end
)

Tirislib.Testing.add_test_case(
    "Food consumption weight makes the eaten mass proportional to the serving size",
    "food",
    function()
        for name, food in pairs(Food.values) do
            -- calorie share ~ consumption_weight, so mass share ~ consumption_weight / density
            Assert.is_number_close(food.consumption_weight / food.density, food.serving_size, 1e-9, name)
        end
    end
)
