local ItemConstants = require("constants.item-constants")

local Assert = Tirislib.Testing.Assert

Tirislib.Testing.add_test_case(
    "Every compostable item has a composting info recipe, so Factoriopedia shows what it turns into",
    "content.composting-info",
    function()
        local missing = {}
        for item_name in pairs(ItemConstants.compost_values) do
            local _, found = Tirislib.Recipe.get_by_name("composting-info-" .. item_name)
            if not found then
                missing[#missing + 1] = item_name
            end
        end

        table.sort(missing)
        Assert.is_table_empty(missing, "no composting info recipe: " .. table.concat(missing, ", "))
    end
)
