local Unlocks = require("constants.unlocks")

---------------------------------------------------------------------------------------------------
-- << items >>

local orchid_items = {
    {
        name = "environmental-study",
        sprite_variations = {name = "environmental-study", count = 3, include_icon = true}
    },
    {name = "botanical-study", sprite_variations = {name = "botanical-study", count = 4}},
    {
        name = "zoological-study",
        sprite_variations = {name = "zoological-study", count = 3, include_icon = true}
    },
    {
        name = "soil-study",
        sprite_variations = {name = "soil-study", count = 3, include_icon = true}
    },
    {
        name = "microorganism-study",
        sprite_variations = {name = "microorganism-study", count = 3, include_icon = true}
    },
    {
        name = "anatomical-study",
        sprite_variations = {name = "anatomical-study", count = 3, include_icon = true}
    }
}

Tirislib.Item.batch_create(
    orchid_items,
    {subgroup = "sosciencity-orchid-studies", stack_size = 100}
)

---------------------------------------------------------------------------------------------------
-- << recipes >>

-- Handcraft

-- a fallback for players who don't automate the studies yet: one thing to look at per kind of study
Tirislib.RecipeGenerator.create {
    name = "environmental-study-handcraft",
    results = {
        {type = "item", name = "environmental-study", amount = 1}
    },
    ingredients = {
        {type = "item", name = "paper", amount = 3},
        {type = "item", name = "leafage", amount = 2},
        {type = "item", name = "insect-meat", amount = 1},
        {type = "item", name = "wild-fungi", amount = 1}
    },
    energy_required = 12,
    category = "sosciencity-handcrafting",
    enabled = false,
    icon = "__sosciencity-graphics__/graphics/icon/environmental-study.png",
    icon_size = 64,
    subgroup = "sosciencity-ideas-by-hand",
    order = "00001",
    main_product = "",
    unlock = "orchid-caste",
    auto_recycle = false
}

-- Orchid Paradise

Tirislib.RecipeGenerator.create {
    name = "botanical-study-from-wild-flowers",
    results = {
        {type = "item", name = "botanical-study", amount = 1}
    },
    ingredients = {
        {type = "item", name = "paper", amount = 1},
        {type = "item", name = "wild-flowers", amount = 4}
    },
    energy_required = 5,
    category = "sosciencity-orchid-paradise",
    unlock = "orchid-caste",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "botanical-study", amount = 4}
    },
    category = "sosciencity-orchid-paradise",
    energy_required = 2,
    ingredients = {
        {type = "item", name = "paper", amount = 4},
        {type = "item", name = "phytofall-blossom", amount = 1},
        {type = "item", name = "necrofall", amount = 1}
    },
    unlock = Unlocks.get_tech_name("phytofall-blossom"),
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "soil-study", amount = 1}
    },
    category = "sosciencity-orchid-paradise",
    energy_required = 4,
    ingredients = {
        {type = "item", name = "paper", amount = 2},
        {type = "item", name = "humus", amount = 2}
    },
    unlock = "field-ecology",
    auto_recycle = false
}

-- Hunting/Gathering Hut

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "zoological-study", amount = 1}
    },
    category = "sosciencity-hunting",
    energy_required = 6,
    ingredients = {
        {type = "item", name = "paper", amount = 2},
        -- bait for the animals they watch
        {type = "item", name = "food-leftovers", amount = 1}
    },
    unlock = "orchid-caste",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "anatomical-study", amount = 1}
    },
    category = "sosciencity-orchid-paradise",
    energy_required = 8,
    ingredients = {
        {type = "item", name = "paper", amount = 2},
        {type = "item", name = "medical-instruments", amount = 1}
    },
    unlock = "orchid-caste",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    name = "microorganism-study",
    results = {
        {type = "item", name = "microorganism-study", amount = 1}
    },
    category = "sosciencity-orchid-paradise",
    energy_required = 8,
    ingredients = {
        {type = "item", name = "paper", amount = 2},
        {type = "item", name = "mixed-culture", amount = 1},
        {type = "item", name = "mold", amount = 1},
        {type = "item", name = "glass-instruments", amount = 1}
    },
    unlock = "microbial-ecology",
    auto_recycle = false
}

-- Orchid HQ

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "environmental-study", amount = 1}
    },
    category = "sosciencity-caste-orchid",
    energy_required = 8,
    ingredients = {
        {type = "item", name = "botanical-study", amount = 2},
        {type = "item", name = "zoological-study", amount = 1}
    },
    unlock = "orchid-caste",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "environmental-study", amount = 2}
    },
    category = "sosciencity-caste-orchid",
    energy_required = 10,
    ingredients = {
        {type = "item", name = "botanical-study", amount = 2},
        {type = "item", name = "zoological-study", amount = 1},
        {type = "item", name = "soil-study", amount = 1}
    },
    unlock = "field-ecology",
    auto_recycle = false
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "environmental-study", amount = 6}
    },
    category = "sosciencity-caste-orchid",
    energy_required = 16,
    ingredients = {
        {type = "item", name = "botanical-study", amount = 1},
        {type = "item", name = "soil-study", amount = 1},
        {type = "item", name = "zoological-study", amount = 1},
        {type = "item", name = "microorganism-study", amount = 1},
        {type = "item", name = "anatomical-study", amount = 1}
    },
    unlock = "microbial-ecology",
    auto_recycle = false
}
