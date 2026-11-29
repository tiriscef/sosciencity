Tirislib.Item.create {
    type = "item",
    name = "reproductive-gene-lab",
    icon = "__sosciencity-graphics__/graphics/icon/reproductive-gene-lab.png",
    icon_size = 64,
    subgroup = "sosciencity-production-buildings",
    order = "daa",
    place_result = "reproductive-gene-lab",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "reproductive-gene-lab", amount = 1}
    },
    ingredients = {
        {theme = "machine", amount = 10},
        {theme = "piping", amount = 200},
        {theme = "glass", amount = 100},
        {type = "item", name = "hehe", amount = 90}
    },
    default_theme_level = 3,
    unlock = "huwan-genetic-neogenesis"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "reproductive-gene-lab",
    circuit_connector = Tirislib.Entity.create_circuit_connector(1.55, 1.9, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "reproductive-gene-lab"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/reproductive-gene-lab/reproductive-gene-lab",
            width = 12,
            height = 8,
            shift = {2.5, 0.5},
            shadowmap = true,
            lightmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-reproductive-gene-lab"},
    energy_usage = "230kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "20kW"
    }
}:set_size(5, 5):copy_icon_from_item()
