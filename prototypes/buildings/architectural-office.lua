Tirislib.Item.create {
    type = "item",
    name = "architectural-office",
    icon = "__sosciencity-graphics__/graphics/icon/architectural-office.png",
    icon_size = 64,
    subgroup = "sosciencity-buildings",
    order = "aaa",
    place_result = "architectural-office",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "architectural-office", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 5},
        {theme = "lamp", amount = 10},
        {type = "item", name = "furniture", amount = 40},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 1,
    unlock = "architecture-2"
}
Sosciencity.Config.remove_quality_multipliers("architectural-office")

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "architectural-office",
    circuit_connector = Tirislib.Entity.create_circuit_connector(1.55, 1.9, 4),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/architectural-office.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "architectural-office"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "stone",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = {
            layers = {
                {
                    filename = "__sosciencity-graphics__/graphics/entity/architectural-office/architectural-office-hr.png",
                    priority = "high",
                    width = 448,
                    height = 448,
                    scale = 0.5
                },
                {
                    filename = "__sosciencity-graphics__/graphics/entity/architectural-office/architectural-office-shadowmap-hr.png",
                    priority = "high",
                    width = 448,
                    height = 448,
                    scale = 0.5,
                    draw_as_shadow = true
                }
            }
        }
    },
    crafting_speed = 0.25,
    crafting_categories = {"sosciencity-architecture"},
    energy_usage = "95kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "5kW"
    }
}:set_size(5, 5)
Sosciencity.configure_building("architectural-office")
