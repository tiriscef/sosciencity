Tirislib.Item.create {
    type = "item",
    name = "gunfire-hq",
    icon = "__sosciencity-graphics__/graphics/icon/gunfire-hq.png",
    icon_size = 64,
    subgroup = "sosciencity-hqs",
    order = "caa",
    place_result = "gunfire-hq",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "gunfire-hq", amount = 1}},
    ingredients = {
        {theme = "building", amount = 20}, {theme = "housing_sheltered", amount = 20}, {theme = "gun_turret", amount = 4},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "gunfire-caste"
}
Sosciencity.Config.remove_quality_multipliers("gunfire-hq")

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "gunfire-hq",
    circuit_connector = Tirislib.Entity.create_circuit_connector(5, 5.2, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = "gunfire-hq"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "stone",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/gunfire-hq/gunfire-hq",
            shift = {1.5, 0.0},
            width = 20,
            height = 14,
            shadowmap = true,
            glow = true,
            lightmap = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-caste-gunfire"},
    energy_usage = "190kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "10kW"
    }
}:set_size(15, 12):copy_icon_from_item()
Sosciencity.configure_building("gunfire-hq")
