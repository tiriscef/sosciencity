Tirislib.Item.create {
    type = "item",
    name = "orchid-hq",
    icon = "__sosciencity-graphics__/graphics/icon/orchid-hq.png",
    icon_size = 64,
    subgroup = "sosciencity-hqs",
    order = "baa",
    place_result = "orchid-hq",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "orchid-hq", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 10},
        {theme = "soil", amount = 50},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 1,
    unlock = "orchid-caste"
}
Sosciencity.Config.remove_quality_multipliers("orchid-hq")

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "orchid-hq",
    circuit_connector = Tirislib.Entity.create_circuit_connector(1.8, 1.9, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = "orchid-hq"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = {
            layers = {
                {
                    filename = "__sosciencity-graphics__/graphics/entity/orchid-hq/orchid-hq.png",
                    frame_count = 1,
                    height = 1344,
                    priority = "high",
                    scale = 0.5,
                    shift = {6.75, -5.0},
                    width = 2304
                },
                {
                    draw_as_shadow = true,
                    filename = "__sosciencity-graphics__/graphics/entity/orchid-hq/orchid-hq-shadowmap.png",
                    frame_count = 1,
                    height = 1344,
                    priority = "high",
                    scale = 0.5,
                    shift = {6.25, -5.5},
                    width = 2304
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-caste-orchid"},
    energy_usage = "190kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "10kW"
    },
    tall = true
}:set_size(11, 8):copy_icon_from_item()
Sosciencity.configure_building("orchid-hq")
