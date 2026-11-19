local Biology = require("constants.biology")
local Time = require("constants.time")

-- Tree tappers aren't crafting machines: their script taps every tree in range (tree-tapping.lua).
-- These recipes only exist so the recipe tab and Factoriopedia show where the tapped products come from.
-- No machine crafts their category; constants/scripted-products.lua declares it as done by the tree tapper.
for species, details in pairs(Biology.flora) do
    local tapping = details.tapping
    if tapping then
        local tree = Tirislib.Item.get_by_name(species)
        local species_name = Biology.get_species_localised_name(species, tree:get_localised_name())

        local recipe = Tirislib.Recipe.create {
            name = "tree-tapping-info-" .. species,
            localised_name = {"recipe-name.tree-tapping-info", species_name},
            localised_description = {
                "recipe-description.tree-tapping-info",
                species_name,
                tostring(#Biology.biomass_per_tap)
            },
            categories = {"sosciencity-tree-tapping"},
            enabled = false,
            ingredients = {},
            results = {{type = "item", name = tapping.product, amount = 1}},
            main_product = tapping.product,
            -- one item per tap in this time
            energy_required = 1 / (tapping.rate * Time.second),
            subgroup = "sosciencity-tree-tapping-info",
            order = species,
            allow_decomposition = false,
            auto_recycle = false
        }

        recipe:add_icon_layer(tree.icon, "bottomright", nil, nil, tree.icon_size)
        recipe:add_unlock("tree-tapping")
    end
end
