local ScriptedProducts = require("constants.scripted-products")

local Assert = Tirislib.Testing.Assert

Tirislib.Testing.add_test_case(
    "Every scripted product names its producers in its tooltip and Factoriopedia page",
    "content.scripted-products",
    function()
        local missing = {}
        for _, definition in pairs(ScriptedProducts.values) do
            local item, found = Tirislib.Item.get_by_name(definition.item)
            local has_field = false
            if found then
                for _, field in pairs(item.custom_tooltip_fields or {}) do
                    if field.name[1] == "sosciencity-util.produced-by" and field.value[2] ~= "" then
                        has_field = true
                    end
                end
            end

            if not has_field then
                missing[#missing + 1] = definition.item
            end
        end

        Assert.is_table_empty(missing, "no producers shown: " .. table.concat(missing, ", "))
    end
)
