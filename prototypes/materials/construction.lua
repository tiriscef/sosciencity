---------------------------------------------------------------------------------------------------
-- << items >>

local construction_items = {
    {name = "lumber"},
    {
        name = "sawdust",
        sprite_variations = {name = "sawdust", count = 2, include_icon = true},
        fuel_value = "200kJ",
        fuel_categories = {"chemical"}
    },
    {
        name = "marble",
        sprite_variations = {name = "marble", count = 7, include_icon = true}
    },
    {
        name = "sand",
        sprite_variations = {name = "sand", count = 3, include_icon = true}
    },
    {
        name = "limestone",
        sprite_variations = {name = "limestone", count = 3, include_icon = true}
    },
    {
        name = "soda",
        sprite_variations = {name = "soda", count = 3, include_icon = true}
    },
    {
        name = "lye",
        sprite_variations = {name = "lye", count = 3, include_icon = true}
    },
    {name = "glass"},
    {
        name = "glass-mixture",
        sprite_variations = {name = "glass-mixture", count = 3, include_icon = true}
    },
    {
        name = "clay-minerals",
        sprite_variations = {name = "clay-minerals", count = 3, include_icon = true}
    },
    {
        name = "ceramic-mixture",
        sprite_variations = {name = "ceramic-mixture", count = 3, include_icon = true}
    },
    {
        name = "ceramic",
        sprite_variations = {name = "ceramic", count = 3, include_icon = true}
    },
    {
        name = "tools",
        sprite_variations = {name = "tools", count = 5}
    },
    {
        name = "power-tools",
        sprite_variations = {name = "power-tools", count = 3, include_icon = true}
    },
    {
        name = "screw-set",
        sprite_variations = {name = "screw-set", count = 2, include_icon = true}
    },
    {name = "tiriscefing-willow-barrel"},
    {
        name = "cloth",
        sprite_variations = {name = "cloth", count = 3, include_icon = true}
    },
    {
        name = "yarn",
        sprite_variations = {name = "yarn-pile", count = 4}
    },
    {name = "rope"},
    {name = "pot"},
    {name = "mineral-mixture"},
    {name = "mineral-wool"},
    {
        name = "architectural-concept",
        icon = "__sosciencity-graphics__/graphics/icon/blueprint-1.png",
        icon_size = 64,
        pictures = Sosciencity.Config.blueprint_on_belt
    },
    {name = "filter"},
    {
        name = "water-filter",
        type = "module",
        effect = {},
        category = "sosciencity-water-filter",
        tier = 1,
        subgroup = "sosciencity-drinking-water",
        order = "z"
    },
    {name = "ferrous-sulfate"},
    {
        name = "granite",
        sprite_variations = {name = "granite", count = 3, include_icon = true}
    },
    {
        name = "precious-ore",
        sprite_variations = {name = "precious-ore-pile", count = 4}
    },
    {
        name = "rosegold-ingot",
        sprite_variations = {name = "rosegold-ingot-pile", count = 4}
    },
    {
        name = "gemstone",
        sprite_variations = {name = "gemstone", count = 3, include_icon = true}
    },
    {
        name = "polished-gemstone",
        sprite_variations = {name = "polished-gemstone-pile", count = 4}
    },
    {
        name = "tirinite",
        sprite_variations = {name = "tirinite", count = 3, include_icon = true}
    }
}

Tirislib.Item.batch_create(
    construction_items,
    {subgroup = "sosciencity-materials", stack_size = 200}
)

---------------------------------------------------------------------------------------------------
-- << module categories >>

Tirislib.Prototype.create {
    name = "sosciencity-water-filter",
    type = "module-category"
}

---------------------------------------------------------------------------------------------------
-- << recipes >>

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "lumber", amount = 3, product = true},
        {type = "item", name = "sawdust", amount = 1}
    },
    ingredients = {
        {type = "item", name = "wood", amount = 1}
    },
    category = "sosciencity-wood-processing",
    allow_productivity = true
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sawdust", amount = 4}
    },
    ingredients = {
        {type = "item", name = "lumber", amount = 1}
    },
    category = "sosciencity-wood-processing",
    allow_productivity = true
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "marble", amount = 2}
    },
    ingredients = {
        {type = "item", name = "tools", amount = 1}
    },
    category = "sosciencity-clockwork-quarry",
    energy_required = 4,
    allow_productivity = true,
    unlock = "clockwork-quarry"
}:add_number_layer(1)

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "marble", amount = 5}
    },
    ingredients = {
        {type = "item", name = "power-tools", amount = 1}
    },
    category = "sosciencity-clockwork-quarry",
    energy_required = 4,
    allow_productivity = true,
    -- the better marble recipe comes when power tools do
    unlock_with_item = "power-tools"
}:add_number_layer(2)

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "tirinite", amount = 2}
    },
    ingredients = {
        {type = "item", name = "explosives", amount = 1},
        {type = "item", name = "power-tools", amount = 1}
    },
    category = "sosciencity-clockwork-mine",
    energy_required = 6,
    unlock = "production-science-pack"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "tools", amount = 1}
    },
    ingredients = {
        {type = "item", name = "lumber", amount = 3},
        {type = "item", name = "iron-plate", amount = 3}
    },
    energy_required = 2,
    unlock = "clockwork-quarry"
}

Tirislib.RecipeGenerator.create {
    name = "tools-workshop",
    localised_name_wrapper = "recipe-name.tinkering-workshop",
    results = {
        {type = "item", name = "tools", amount = 1}
    },
    ingredients = {
        {type = "item", name = "lumber", amount = 2},
        {type = "item", name = "iron-plate", amount = 2}
    },
    category = "sosciencity-tinkering-workshop",
    unlock = "tinkering-workshop"
}:add_category_layer("workshop")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "power-tools", amount = 2}
    },
    ingredients = {
        {theme = "electronics", amount = 3},
        {theme = "battery", amount = 3},
        {type = "item", name = "steel-plate", amount = 6}
    },
    energy_required = 4,
    default_theme_level = 3,
    unlock_with_item = "battery"
}

Tirislib.RecipeGenerator.create {
    name = "power-tools-workshop",
    localised_name_wrapper = "recipe-name.tinkering-workshop",
    results = {
        {type = "item", name = "power-tools", amount = 1}
    },
    ingredients = {
        {theme = "electronics", amount = 1},
        {theme = "battery", amount = 1},
        {type = "item", name = "steel-plate", amount = 2}
    },
    category = "sosciencity-tinkering-workshop",
    default_theme_level = 3,
    unlock_with_item = "battery"
}:add_category_layer("workshop")

Tirislib.RecipeGenerator.create {
    localised_name = {"recipe-name.screw-set-copper"},
    results = {
        {type = "item", name = "screw-set", amount = 2}
    },
    ingredients = {
        {type = "item", name = "copper-plate", amount = 2}
    },
    allow_productivity = true,
    unlock = "architecture-1"
}:add_ingredient_layer("copper-plate")

Tirislib.RecipeGenerator.create {
    localised_name = {"recipe-name.screw-set-iron"},
    results = {
        {type = "item", name = "screw-set", amount = 2}
    },
    ingredients = {
        {type = "item", name = "iron-plate", amount = 2}
    },
    allow_productivity = true,
    unlock = "architecture-1"
}:add_ingredient_layer("iron-plate")

Tirislib.RecipeGenerator.create {
    name = "screw-set-copper-workshop",
    localised_name = {"recipe-name.screw-set-copper"},
    localised_name_wrapper = "recipe-name.tinkering-workshop",
    category = "sosciencity-tinkering-workshop",
    results = {{type = "item", name = "screw-set", amount = 6}},
    ingredients = {
        {type = "item", name = "copper-plate", amount = 2}
    },
    unlock = "architecture-1"
}:add_category_layer("workshop"):add_ingredient_layer("copper-plate")

Tirislib.RecipeGenerator.create {
    name = "screw-set-iron-workshop",
    localised_name = {"recipe-name.screw-set-iron"},
    localised_name_wrapper = "recipe-name.tinkering-workshop",
    category = "sosciencity-tinkering-workshop",
    results = {{type = "item", name = "screw-set", amount = 6}},
    ingredients = {
        {type = "item", name = "iron-plate", amount = 2}
    },
    unlock = "architecture-1"
}:add_category_layer("workshop"):add_ingredient_layer("iron-plate")

--[[Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "tiriscefing-willow-barrel", amount = 1}
    },
    ingredients = {
        {type = "item", name = "tiriscefing-willow-wood", amount = 2},
        {type = "item", name = "rope", amount = 1},
        {type = "item", name = "screw-set", amount = 1}
    },
    energy_required = 1,
    unlock = "fermentation"
}]]

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "yarn", amount = 10}
    },
    ingredients = {
        {type = "item", name = "plemnemm-cotton", amount = 20},
        {type = "item", name = "lumber", amount = 1}
    },
    energy_required = 8,
    allow_productivity = true,
    unlock = "architecture-1"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "cloth", amount = 1}
    },
    ingredients = {
        {type = "item", name = "yarn", amount = 5}
    },
    energy_required = 8,
    allow_productivity = true,
    unlock = "architecture-1"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "rope", amount = 10}
    },
    ingredients = {
        {type = "item", name = "gingil-hemp", amount = 20}
    },
    energy_required = 8,
    allow_productivity = true,
    unlock = {"hunting-fishing", "clockwork-caste"}
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "pot", amount = 1}
    },
    ingredients = {
        {type = "item", name = "ceramic", amount = 2}
    },
    unlock = "indoor-growing"
}

Tirislib.RecipeGenerator.create {
    name = "pot-workshop",
    localised_name_wrapper = "recipe-name.tinkering-workshop",
    category = "sosciencity-tinkering-workshop",
    results = {{type = "item", name = "pot", amount = 3}},
    ingredients = {
        {type = "item", name = "ceramic", amount = 2}
    },
    unlock = "indoor-growing"
}:add_category_layer("workshop")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sand", amount = 1}
    },
    ingredients = {
        {type = "item", name = "stone", amount = 5}
    },
    energy_required = 4,
    unlock = "infrastructure-1"
}:add_ingredient_layer("stone")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sand", amount = 10}
    },
    ingredients = {
    },
    category = "sosciencity-clockwork-quarry",
    energy_required = 4,
    unlock = "clockwork-quarry"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "glass-mixture", amount = 5}
    },
    ingredients = {
        {type = "item", name = "sand", amount = 5},
        {type = "item", name = "limestone", amount = 1},
        {type = "item", name = "soda", amount = 1}
    },
    energy_required = 1.6,
    -- limestone comes on another branch of the tree, which doesn't depend on soda
    unlock_with_item = "soda"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "glass", amount = 2}
    },
    ingredients = {
        {type = "item", name = "glass-mixture", amount = 1}
    },
    category = "smelting",
    energy_required = 3.2,
    unlock_with_item = "glass-mixture"
}:add_ingredient_layer("glass-mixture")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "glass", amount = 1}
    },
    ingredients = {
        {type = "item", name = "sand", amount = 1}
    },
    category = "smelting",
    energy_required = 3.2,
    unlock = "infrastructure-1"
}:add_ingredient_layer("sand")

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "clay-minerals", amount = 5}
    },
    ingredients = {
        {type = "fluid", name = "steam", amount = 600}
    },
    category = "sosciencity-clockwork-quarry",
    energy_required = 5,
    unlock = "clockwork-quarry"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "ceramic-mixture", amount = 2}
    },
    ingredients = {
        {type = "item", name = "clay-minerals", amount = 2},
        {type = "item", name = "limestone", amount = 1},
        {type = "fluid", name = "water", amount = 100}
    },
    unlock = "clockwork-quarry"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "ceramic", amount = 1}
    },
    ingredients = {
        {type = "item", name = "ceramic-mixture", amount = 1}
    },
    category = "smelting",
    unlock = "clockwork-quarry"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "mineral-mixture", amount = 2}
    },
    ingredients = {
        {theme = "glass", amount = 1},
        {theme = "gravel", amount = 1},
        {theme = "iron_ore", amount = 1}
    },
    energy_required = 1.6,
    unlock = "architecture-3"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "mineral-wool", amount = 1}
    },
    ingredients = {
        {type = "item", name = "mineral-mixture", amount = 1}
    },
    category = "smelting",
    energy_required = 3.2,
    unlock = "architecture-3"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "architectural-concept", amount = 1}
    },
    ingredients = {
        {type = "item", name = "paper", amount = 2}
    },
    category = "sosciencity-architecture",
    energy_required = 2,
    unlock = "infrastructure-1",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "limestone", amount = 2}
    },
    category = "sosciencity-salt-pond",
    energy_required = 4,
    unlock = {"fermentation", "medbay"}
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "soda", amount = 2}
    },
    ingredients = {
        {type = "item", name = "pyrifera", amount = 5}
    },
    energy_required = 5,
    category = "sosciencity-drying-unit",
    unlock = "algae-farming"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "lye", amount = 2}
    },
    ingredients = {
        {type = "item", name = "soda", amount = 2},
        {type = "item", name = "limestone", amount = 2},
        {type = "item", name = "sawdust", amount = 5},
        {type = "fluid", name = "water", amount = 20}
    },
    category = "chemistry",
    energy_required = 5,
    unlock = "food-processing"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "ferrous-sulfate", amount = 3}
    },
    ingredients = {
        {type = "item", name = "iron-plate", amount = 1},
        {type = "fluid", name = "sulfuric-acid", amount = 10}
    },
    category = "chemistry",
    energy_required = 1,
    allow_productivity = true,
    unlock = "clockwork-caste"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "filter", amount = 1}
    },
    ingredients = {
        {theme = "plating", amount = 5},
        {type = "item", name = "cloth", amount = 10},
        {type = "item", name = "glass", amount = 5}
    },
    unlock = "activated-carbon-filtering"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "water-filter", amount = 1}
    },
    ingredients = {
        {type = "item", name = "activated-carbon", amount = 15},
        {type = "item", name = "filter", amount = 1}
    },
    unlock = "activated-carbon-filtering"
}

-- Clockwork Mine

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "precious-ore", amount = 2}
    },
    ingredients = {},
    category = "sosciencity-clockwork-mine",
    energy_required = 5,
    allow_productivity = true,
    unlock = "clockwork-mine"
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "gemstone", amount = 1}
    },
    ingredients = {},
    category = "sosciencity-clockwork-mine",
    energy_required = 8,
    allow_productivity = true,
    unlock = "clockwork-mine"
}

-- Tinkering Workshop - precious materials

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "rosegold-ingot", amount = 1}
    },
    ingredients = {
        {type = "item", name = "precious-ore", amount = 10},
        {type = "item", name = "copper-ore", amount = 10}
    },
    category = "sosciencity-tinkering-workshop",
    energy_required = 8,
    unlock = "clockwork-mine"
}:add_number_layer(1)

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "rosegold-ingot", amount = 3}
    },
    ingredients = {
        {type = "item", name = "precious-ore", amount = 5},
        {type = "item", name = "copper-ore", amount = 5},
        {type = "item", name = "limestone", amount = 2},
        {type = "item", name = "glass", amount = 1},
        {type = "item", name = "metallurgical-report", amount = 1}
    },
    category = "sosciencity-tinkering-workshop",
    energy_required = 12,
    unlock = "precious-metalworking"
}:add_number_layer(2)

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "polished-gemstone", amount = 1}
    },
    ingredients = {
        {type = "item", name = "gemstone", amount = 1},
        {type = "item", name = "sand", amount = 3},
        {type = "item", name = "tools", amount = 1},
        {type = "item", name = "sketch", amount = 1}
    },
    category = "sosciencity-tinkering-workshop",
    energy_required = 6,
    unlock = "clockwork-mine"
}:add_number_layer(1)

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "polished-gemstone", amount = 2}
    },
    ingredients = {
        {type = "item", name = "gemstone", amount = 1},
        {type = "item", name = "sand", amount = 2},
        {type = "item", name = "tools", amount = 1},
        {type = "item", name = "sketch", amount = 1},
        {type = "fluid", name = "sulfuric-acid", amount = 5}
    },
    category = "sosciencity-tinkering-workshop",
    energy_required = 8,
    unlock = "precious-metalworking"
}:add_number_layer(2)
