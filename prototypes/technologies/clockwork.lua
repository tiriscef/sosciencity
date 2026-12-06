Tirislib.Technology.create {
    name = "clockwork-quarry",
    icon = "__sosciencity-graphics__/graphics/technology/clockwork-quarry.png",
    icon_size = 128,
    prerequisites = {"upbringing"},
    unit = {
        count = 36,
        ingredients = {
            {"automation-science-pack", 1}
        },
        time = 15
    }
}

Tirislib.Technology.create {
    name = "tinkering-workshop",
    icon = "__sosciencity-graphics__/graphics/technology/tinkering-workshop.png",
    icon_size = 128,
    prerequisites = {"clockwork-quarry"},
    unit = {
        count = 56,
        ingredients = {
            {"automation-science-pack", 1}
        },
        time = 15
    }
}

Tirislib.Technology.create {
    name = "clockwork-mine",
    icon = "__sosciencity-graphics__/graphics/technology/clockwork-mine.png",
    icon_size = 128,
    prerequisites = {"clockwork-caste", "chemical-science-pack"},
    unit = {
        count = 179,
         ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"chemical-science-pack", 1}
        },
        time = 15
    }
}

Tirislib.Technology.create {
    name = "precious-metalworking",
    icon = "__sosciencity-graphics__/graphics/technology/precious-metalworking.png",
    icon_size = 128,
    prerequisites = {"clockwork-mine", "foundry-caste"},
    unit = {
        count = 150,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"chemical-science-pack", 1},
            {"production-science-pack", 1}
        },
        time = 30
    }
}
