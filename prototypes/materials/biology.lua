local Biology = require("constants.biology")
local Unlocks = require("constants.unlocks")

---------------------------------------------------------------------------------------------------
-- << items >>

local biology_items = {
    {
        name = "feathers",
        sprite_variations = {name = "feather-pile", count = 4}
    },
    {
        name = "humus",
        sprite_variations = {name = "humus", count = 2, include_icon = true}
    },
    {
        name = "sewage-sludge",
        sprite_variations = {name = "sewage-sludge", count = 3, include_icon = true}
    },
    {
        name = "salt",
        sprite_variations = {name = "salt", count = 3, include_icon = true}
    },
    {
        name = "flour",
        sprite_variations = {name = "flour", count = 2, include_icon = true}
    },
    {
        name = "sugar",
        sprite_variations = {name = "sugar", count = 3, include_icon = true}
    },
    {
        name = "spice-mix",
        sprite_variations = {name = "spice-mix", count = 3, include_icon = true}
    },
    {
        name = "molasses",
        sprite_variations = {name = "molasses", count = 3, include_icon = true}
    },
    {
        name = "mold"
    },
    {
        name = "amylum"
    },
    {
        name = "agarose",
        sprite_variations = {name = "agarose", count = 3, include_icon = true}
    },
    {
        name = "solid-fat",
        fuel_value = "500kJ",
        fuel_categories = {"chemical"}
    },
    {
        name = "proteins",
        sprite_variations = {name = "proteins-pile", count = 3}
    },
    {
        name = "pemtenn-extract",
        subgroup = "sosciencity-microorganism-products"
    },
    {
        name = "honeycomb",
        sprite_variations = {name = "honeycomb", count = 3, include_icon = true}
    }
}

Tirislib.Item.batch_create(
    biology_items,
    {subgroup = "sosciencity-biology-materials", stack_size = 200}
)

---------------------------------------------------------------------------------------------------
-- << fluids >>

local biology_fluids = {
    {
        name = "fatty-oil",
        base_color = {r = 0.965, g = 0.784, b = 0.040},
        flow_color = {r = 0.965, g = 0.784, b = 0.040}
    },
    {
        name = "soy-milk",
        base_color = {r = 0.933, g = 0.894, b = 0.729},
        flow_color = {r = 0.933, g = 0.894, b = 0.729}
    },
    {
        name = "ethanol",
        subgroup = "sosciencity-microorganism-products"
    }
}

Tirislib.Fluid.batch_create(
    biology_fluids,
    {
        default_temperature = 10,
        max_temperature = 100,
        base_color = {r = 0.151, g = 0.483, b = 0.933},
        flow_color = {r = 0.151, g = 0.483, b = 0.933},
        subgroup = "sosciencity-fluid-materials"
    }
)

---------------------------------------------------------------------------------------------------
-- << recipes >>

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "salt", amount = 5}
    },
    name = "salty-water-evaporation",
    category = "sosciencity-salt-pond",
    energy_required = 4,
    unlock = "salt-pond",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "flour", amount = 5}
    },
    ingredients = {
        {type = "item", name = "hardcorn-punk", amount = 5}
    },
    category = "crafting",
    energy_required = 1,
    unlock = Unlocks.get_tech_name("hardcorn-punk"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sugar", amount = 1, product = true},
        {type = "item", name = "molasses", amount = 1},
        {type = "item", name = "wax", amount = 1, independent_probability = 0.25}
    },
    ingredients = {
        {type = "item", name = "tello-fruit", amount = 2}
    },
    category = "chemistry",
    energy_required = 1.6,
    allow_productivity = true,
    unlock = "basic-biotechnology",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sugar", amount = 3, product = true},
        {type = "item", name = "molasses", amount = 1}
    },
    ingredients = {
        {type = "item", name = "sugar-beet", amount = 2}
    },
    category = "chemistry",
    energy_required = 1.6,
    allow_productivity = true,
    unlock = Unlocks.get_tech_name("sugar-beet"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sugar", amount = 3, product = true},
        {type = "item", name = "molasses", amount = 2},
        {type = "item", name = "wax", amount = 1, independent_probability = 0.25}
    },
    ingredients = {
        {type = "item", name = "sugar-cane", amount = 2}
    },
    category = "chemistry",
    energy_required = 1.6,
    allow_productivity = true,
    unlock = Unlocks.get_tech_name("sugar-cane"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sugar", amount = 2}
    },
    ingredients = {
        {type = "item", name = "honey", amount = 1}
    },
    category = "chemistry",
    energy_required = 1.6,
    allow_productivity = true,
    unlock = "beekeeping",
    auto_recycle = false
}

-- one recipe per tapped syrup, so every sugar consumer can take sugar from any of them
for _, details in pairs(Biology.flora) do
    if details.tapping then
        Tirislib.RecipeGenerator.create {
            results = {
                {type = "item", name = "sugar", amount = 2}
            },
            ingredients = {
                {type = "item", name = details.tapping.product, amount = 1}
            },
            category = "chemistry",
            energy_required = 1.6,
            allow_productivity = true,
            unlock = "tree-tapping",
            auto_recycle = false
        }
    end
end

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "amylum", amount_min = 2, amount_max = 6}
    },
    ingredients = {
        {type = "item", name = "flour", amount = 5},
        {type = "fluid", name = "clean-water", amount = 80}
    },
    category = "sosciencity-pharma",
    energy_required = 4,
    allow_productivity = true,
    do_index_fluid_ingredients = true,
    unlock = Unlocks.get_tech_name("hardcorn-punk"),
    auto_recycle = false
}

-- improvised bean starch, so the medbay's herbal medicines don't wait for hardcorn-punk
Tirislib.RecipeGenerator.create {
    name = "amylum-from-razha-bean",
    results = {
        {type = "item", name = "amylum", amount = 2}
    },
    ingredients = {
        {type = "item", name = "razha-bean", amount = 10},
        {type = "fluid", name = "clean-water", amount = 80}
    },
    energy_required = 4,
    category = "sosciencity-pharma",
    allow_productivity = true,
    do_index_fluid_ingredients = true,
    unlock = "medbay",
    auto_recycle = false
}:add_ingredient_layer("razha-bean")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "agarose", amount = 1}
    },
    ingredients = {
        {type = "item", name = "dried-solfaen", amount = 1},
        {type = "fluid", name = "steam", amount = 10}
    },
    category = "chemistry",
    unlock = "basic-biotechnology",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "fatty-oil", amount = 20}
    },
    ingredients = {
        {type = "item", name = "weird-berry", amount = 5}
    },
    category = "crafting-with-fluid",
    energy_required = 1.6,
    unlock = Unlocks.get_tech_name("weird-berry"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "fatty-oil", amount = 25}
    },
    ingredients = {
        {type = "item", name = "heliofall", amount = 5}
    },
    category = "crafting-with-fluid",
    energy_required = 1.6,
    unlock = Unlocks.get_tech_name("heliofall"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "fatty-oil", amount = 30}
    },
    ingredients = {
        {type = "item", name = "avocado", amount = 5}
    },
    category = "crafting-with-fluid",
    energy_required = 1.6,
    unlock = Unlocks.get_tech_name("avocado"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "fatty-oil", amount = 30}
    },
    ingredients = {
        {type = "item", name = "olive", amount = 5}
    },
    category = "crafting-with-fluid",
    energy_required = 1.6,
    unlock = Unlocks.get_tech_name("olive"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "fatty-oil", amount = 30}
    },
    ingredients = {
        {type = "item", name = "sesame", amount = 5}
    },
    category = "crafting-with-fluid",
    energy_required = 1.6,
    unlock = "hummus",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "solid-fat", amount = 1}
    },
    ingredients = {
        {theme = "hydrogen", amount = 10},
        {type = "fluid", name = "fatty-oil", amount = 10}
    },
    category = "chemistry",
    energy_required = 1.6,
    unlock = "food-processing",
    auto_recycle = false
}:add_catalyst(Tirislib.RecipeGenerator.item_alias.nickel_catalyst, "item", 1, 0.5)

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "proteins", amount = 1}
    },
    ingredients = {
        {type = "item", name = "razha-bean", amount = 1},
        {type = "fluid", name = "ethanol", amount = 10}
    },
    unlock = "basic-biotechnology",
    auto_recycle = false
}

-- improvised insect protein, so ovosynthesis doesn't wait for basic biotechnology
Tirislib.RecipeGenerator.create {
    name = "proteins-from-insect-meat",
    results = {
        {type = "item", name = "proteins", amount = 1}
    },
    ingredients = {
        {type = "item", name = "insect-meat", amount = 10},
        {type = "fluid", name = "ethanol", amount = 10}
    },
    unlock = "ovosynthesis",
    auto_recycle = false
}:add_ingredient_layer("insect-meat")

Tirislib.RecipeGenerator.create {
    name = "proteins-from-scp-gruel",
    results = {
        {type = "item", name = "proteins", amount = 1}
    },
    ingredients = {
        {type = "item", name = "scp-gruel", amount = 5},
        {type = "fluid", name = "ethanol", amount = 10}
    },
    unlock = "basic-biotechnology",
    auto_recycle = false
}:add_ingredient_layer("scp-gruel")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "soy-milk", amount = 50}
    },
    ingredients = {
        {type = "item", name = "razha-bean", amount = 5},
        {type = "fluid", name = "clean-water", amount = 50}
    },
    category = "chemistry",
    energy_required = 2,
    unlock = "soy-products",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "ethanol", amount = 50}
    },
    ingredients = {
        {type = "item", name = "blue-grapes", amount = 10},
        {type = "fluid", name = "pemtenn", amount = 10}
    },
    category = "sosciencity-fermentation-tank",
    energy_required = 5,
    unlock = "fermentation",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "fluid", name = "ethanol", amount = 50}
    },
    ingredients = {
        {type = "item", name = "sugar", amount = 2},
        {type = "fluid", name = "pemtenn", amount = 10}
    },
    category = "sosciencity-fermentation-tank",
    energy_required = 5,
    unlock = "basic-biotechnology",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "pemtenn-extract", amount = 10}
    },
    ingredients = {
        {type = "fluid", name = "pemtenn", amount = 100}
    },
    category = "sosciencity-drying-unit",
    energy_required = 5,
    unlock = "fermentation",
    auto_recycle = false
}
