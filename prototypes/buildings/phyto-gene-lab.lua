Tirislib.Item.create {
    type = "item",
    name = "phyto-gene-lab",
    icon = "__sosciencity-graphics__/graphics/icon/phyto-gene-lab.png",
    icon_size = 64,
    subgroup = "sosciencity-production-buildings",
    order = "daa",
    place_result = "phyto-gene-lab",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "phyto-gene-lab", amount = 1}
    },
    ingredients = {
        {theme = "machine", amount = 2},
        {theme = "lamp", amount = 5},
        {theme = "piping", amount = 20}
    },
    default_theme_level = 3,
    unlock = "genetic-neogenesis"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "phyto-gene-lab",
    circuit_connector = Tirislib.Entity.create_circuit_connector(2.55, 2.9, 4),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/phyto-gene-lab.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "phyto-gene-lab"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/phyto-gene-lab/phyto-gene-lab",
            center = {3.5, 4.5},
            width = 10,
            height = 8,
            shadowmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-phyto-gene-lab"},
    energy_usage = "190kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "10kW"
    }
}:set_size(7, 7)
