Tirislib.Item.create {
    type = "item",
    name = "bloomhouse",
    icon = "__sosciencity-graphics__/graphics/icon/bloomhouse.png",
    icon_size = 64,
    subgroup = "sosciencity-flora-buildings",
    order = "bab",
    place_result = "bloomhouse",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "bloomhouse", amount = 1}
    },
    ingredients = {
        {theme = "piping", amount = 20},
        {theme = "soil", amount = 50},
        {theme = "machine", amount = 2},
        {type = "item", name = "window", amount = 20},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "indoor-growing"
}
Sosciencity.Config.remove_quality_multipliers("bloomhouse")

local height = 7
local width = 7
local sprite_height = height + 2
local sprite_width = width + 2
local pipe_covers = Tirislib.Entity.get_standard_pipe_cover()
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "bloomhouse",
    circuit_connector = Tirislib.Entity.create_directional_circuit_connector({2.55, 2.9}, {2.55, 2.9}, {2.55, 2.9}, {2.55, 2.9}),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/bloomhouse.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "bloomhouse"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "glass",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = {
            north = {
                layers = {
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/bloomhouse/bloomhouse-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = sprite_width * 64,
                        height = sprite_height * 64,
                        scale = 0.5,
                        shift = {0.0, 0.0}
                    },
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/bloomhouse/bloomhouse-shadowmap-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = sprite_width * 64,
                        height = sprite_height * 64,
                        scale = 0.5,
                        shift = {0.0, 0.0},
                        draw_as_shadow = true
                    }
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-bloomhouse-annual", "sosciencity-bloomhouse-perennial"},
    energy_usage = "95kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = Sosciencity.Config.agriculture_pollutes and 1 or -5},
        drain = "5kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {0.0, 3.0}, direction = defines.direction.south}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {0.0, -3.0}, direction = defines.direction.north}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {3.0, 0.0}, direction = defines.direction.east}},
            production_type = "output"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-3.0, 0.0}, direction = defines.direction.west}},
            production_type = "output"
        }
    },
    working_sound = {
        sound = {filename = "__sosciencity-graphics__/sound/greenhouse-watering.ogg", volume = 3},
    }
}:set_size(width, height)
Sosciencity.configure_building("bloomhouse")
