-- TODO: actual graphics

Tirislib.Item.create {
    type = "item",
    name = "gleam-hq",
    icon = "__sosciencity-graphics__/graphics/gleam-caste.png",
    icon_size = 256,
    subgroup = "sosciencity-hqs",
    order = "faa",
    place_result = "gleam-hq",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "gleam-hq", amount = 1}},
    ingredients = {
        {theme = "building", amount = 30},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 4,
    unlock = "gleam-caste"
}
Sosciencity.Config.remove_quality_multipliers("gleam-hq")

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "gleam-hq",
    circuit_connector = Tirislib.Entity.create_circuit_connector(2.55, 2.9, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "gleam-hq"},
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
                    filename = "__sosciencity-graphics__/graphics/placeholder.png",
                    priority = "high",
                    width = 224,
                    height = 224,
                    scale = 1,
                    frame_count = 1
                },
                {
                    filename = "__sosciencity-graphics__/graphics/gleam-caste.png",
                    priority = "high",
                    width = 256,
                    height = 256,
                    scale = 0.8,
                    frame_count = 1
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-caste-gleam"},
    energy_usage = "190kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "10kW"
    }
}:set_size(7, 7):copy_icon_from_item()
Sosciencity.configure_building("gleam-hq")
