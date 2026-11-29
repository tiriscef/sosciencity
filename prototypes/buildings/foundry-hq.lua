Tirislib.Item.create {
    type = "item",
    name = "foundry-hq",
    icon = "__sosciencity-graphics__/graphics/icon/foundry-hq.png",
    icon_size = 64,
    subgroup = "sosciencity-hqs",
    order = "eaa",
    place_result = "foundry-hq",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "foundry-hq", amount = 1}},
    ingredients = {
        {theme = "building", amount = 20},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 3,
    unlock = "foundry-caste"
}
Sosciencity.Config.remove_quality_multipliers("foundry-hq")

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "foundry-hq",
    circuit_connector = Tirislib.Entity.create_circuit_connector(7.05, 5.4, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = "foundry-hq"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal-large",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/foundry-hq/foundry-hq",
            width = 25,
            height = 17,
            center = {9.0, 8.0},
            shadowmap = true,
            lightmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-caste-foundry"},
    energy_usage = "190kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "10kW"
    }
}:set_size(16, 12):copy_icon_from_item()
Sosciencity.configure_building("foundry-hq")
