Tirislib.Item.create {
    type = "item",
    name = "industrial-animal-farm",
    icon = "__sosciencity-graphics__/graphics/icon/industrial-animal-farm.png",
    icon_size = 64,
    subgroup = "sosciencity-fauna-buildings",
    order = "caa",
    place_result = "industrial-animal-farm",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "industrial-animal-farm", amount = 1}
    },
    ingredients = {
        {theme = "piping", amount = 20},
        {theme = "building", amount = 10},
        {theme = "lamp", amount = 40},
        {type = "item", name = "silo", amount = 2}
    },
    default_theme_level = 3,
    unlock = "animal-husbandry"
}
Sosciencity.Config.remove_quality_multipliers("industrial-animal-farm")

local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "industrial-animal-farm",
    circuit_connector = Tirislib.Entity.create_directional_circuit_connector({9.05, 1.9}, {1.55, 9.4}, {9.05, 1.9}, {1.55, 9.4}),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/industrial-animal-farm.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "industrial-animal-farm"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal-large",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = {
            north = {
                layers = {
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/industrial-animal-farm/industrial-animal-farm-north-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = 1472,
                        height = 576,
                        scale = 0.5,
                        shift = {0.5, -1.0}
                    },
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/industrial-animal-farm/industrial-animal-farm-north-shadowmap-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = 1472,
                        height = 576,
                        scale = 0.5,
                        shift = {0.5, -1.0},
                        draw_as_shadow = true
                    }
                }
            },
            east = {
                layers = {
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/industrial-animal-farm/industrial-animal-farm-east-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = 448,
                        height = 1472,
                        scale = 0.5,
                        shift = {0.0, -0.5}
                    },
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/industrial-animal-farm/industrial-animal-farm-east-shadowmap-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = 448,
                        height = 1472,
                        scale = 0.5,
                        shift = {0.0, -0.5},
                        draw_as_shadow = true
                    }
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-animal-farming"},
    energy_usage = "495kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 5},
        drain = "5kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {7.5, 2.0}, direction = defines.direction.south}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {7.5, -2.0}, direction = defines.direction.north}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-7.5, 2.0}, direction = defines.direction.south}},
            production_type = "output"
        },
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-7.5, -2.0}, direction = defines.direction.north}},
            production_type = "output"
        }
    },
    fluid_boxes_off_when_no_fluid_recipe = true
}:set_size(20, 5)
Sosciencity.configure_building("industrial-animal-farm")
