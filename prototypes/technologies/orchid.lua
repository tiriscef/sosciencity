-- TODO: Not sure if these buildings should be unlocked before or after automation

Tirislib.Technology.create {
    name = "orchid-paradise",
    icon = Tirislib.Prototype.placeholder_icon,
    icon_size = 64,
    prerequisites = {"open-environment-farming"},
    unit = {
        count = 36,
        ingredients = {
            {"automation-science-pack", 1}
        },
        time = 15
    }
}

Tirislib.Technology.create {
    name = "indoor-growing", -- rename to bloomhouse?
    icon = "__sosciencity-graphics__/graphics/technology/indoor-growing.png",
    icon_size = 128,
    prerequisites = {"open-environment-farming", "logistic-science-pack"},
    unit = {
        count = 129,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1}
        },
        time = 20
    }
}

-- gated behind the orchid population (Unlocks.gated_technologies): the more efficient environmental study recipes
Tirislib.Technology.create {
    name = "field-ecology",
    icon = Tirislib.Prototype.placeholder_icon,
    icon_size = 64,
    prerequisites = {"orchid-caste", "chemical-science-pack"},
    unit = {
        count = 150,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"chemical-science-pack", 1}
        },
        time = 30
    },
    enabled = false,
    visible_when_disabled = true
}

Tirislib.Technology.create {
    name = "microbial-ecology",
    icon = Tirislib.Prototype.placeholder_icon,
    icon_size = 64,
    prerequisites = {"field-ecology", "production-science-pack", "genetic-neogenesis"},
    unit = {
        count = 250,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"chemical-science-pack", 1},
            {"production-science-pack", 1}
        },
        time = 30
    },
    enabled = false,
    visible_when_disabled = true
}
