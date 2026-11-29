Tirislib.Item.create {
    type = "item",
    name = "sorting-machine",
    icon = "__sosciencity-graphics__/graphics/icon/sorting-machine.png",
    icon_size = 64,
    subgroup = "sosciencity-production-buildings",
    order = "aaa",
    place_result = "sorting-machine",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "sorting-machine", amount = 1}
    },
    ingredients = {
        {theme = "machine", amount = 2}
    },
    default_theme_level = 1,
    unlock = "open-environment-farming"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "sorting-machine",
    circuit_connector = Tirislib.Entity.create_circuit_connector(0.55, 0.9, 4),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/sorting-machine.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "sorting-machine"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/sorting-machine/sorting-machine",
            center = {2.5, 2.5},
            width = 6,
            height = 5,
            shadowmap = true,
            lightmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-sorting-machine"},
    energy_usage = "30kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.1},
        drain = "5kW"
    },
    working_sound = {
        sound = {
            filename = "__base__/sound/assembling-machine-t1-1.ogg",
            volume = 0.4,
            audible_distance_modifier = 0.5
        },
        fade_in_ticks = 4,
        fade_out_ticks = 20
    }
}:set_size(3, 3)
