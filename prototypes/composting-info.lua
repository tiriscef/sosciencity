local ItemConstants = require("constants.item-constants")

-- Add informational recipes that indicate what the scripted composting silo does in Factoriopedia. 

--- Returns the humus result for composting one item with the given compost value.
--- Fractions become a chance: below 1 for the one humus, above 1 for one more.
--- @param humus number compost value of one item
--- @return table ItemProductPrototype
local function get_humus_result(humus)
    if humus < 1 then
        return {type = "item", name = "humus", amount = 1, independent_probability = humus}
    end

    local whole = math.floor(humus)
    local fraction = humus - whole
    return {type = "item", name = "humus", amount = whole, extra_count_fraction = fraction > 0 and fraction or nil}
end

local humus_item = Tirislib.Item.get_by_name("humus")

for item_name, humus in pairs(ItemConstants.compost_values) do
    local item, found = Tirislib.Item.get_by_name(item_name)

    if found then
        local results = {get_humus_result(humus)}
        if ItemConstants.mold_producers[item_name] then
            results[#results + 1] = {type = "item", name = "mold", amount = 1}
        end

        local recipe = Tirislib.Recipe.create {
            name = "composting-info-" .. item_name,
            localised_name = {"recipe-name.composting-info", item:get_localised_name()},
            localised_description = {"recipe-description.composting-info"},
            categories = {"sosciencity-composting"},
            enabled = false,
            ingredients = {{type = "item", name = item_name, amount = 1}},
            results = results,
            icons = item.icons and Tirislib.Tables.recursive_copy(item.icons) or
                {{icon = item.icon, icon_size = item.icon_size}},
            energy_required = 1,
            subgroup = "sosciencity-composting-info",
            order = item_name,
            hide_from_player_crafting = true,
            hide_from_signal_gui = true,
            allow_decomposition = false,
            auto_recycle = false,
            hide_from_signal_gui = true
        }

        recipe:add_icon_layer(humus_item.icon, "bottomright", nil, nil, humus_item.icon_size)
        recipe:add_unlock("composting-silo")
    end
end
