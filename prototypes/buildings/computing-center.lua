Tirislib.Item.create {
    type = "item",
    name = "computing-center",
    icon = "__sosciencity-graphics__/graphics/icon/computing-center.png",
    icon_size = 64,
    subgroup = "sosciencity-production-buildings",
    order = "daa",
    place_result = "computing-center",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "computing-center", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 2},
        {theme = "electronics", amount = 100},
        {theme = "casing", amount = 20},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "sosciencity-computing"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "computing-center",
    circuit_connector = Tirislib.Entity.create_circuit_connector(1.55, 1.9, 4),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/computing-center.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "computing-center"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/computing-center/computing-center",
            width = 10,
            height = 7,
            shift = {0.5, -0.2},
            shadowmap = true,
            lightmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-computing-center"},
    energy_usage = "1.9MW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.15},
        drain = "100kW"
    }
}:set_size(5, 5)
