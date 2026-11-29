Tirislib.Item.create {
    type = "item",
    name = "fermentation-tank",
    icon = "__sosciencity-graphics__/graphics/icon/fermentation-tank.png",
    icon_size = 64,
    subgroup = "sosciencity-microorganism-buildings",
    order = "aaa",
    place_result = "fermentation-tank",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "fermentation-tank", amount = 1}},
    ingredients = {{theme = "piping", amount = 10}, {theme = "tank", amount = 1}},
    default_theme_level = 1,
    unlock = "fermentation"
}

local sprite_height = 6
local sprite_width = 6
local pipe_covers = Tirislib.Entity.get_standard_pipe_cover()
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "fermentation-tank",
    circuit_connector = Tirislib.Entity.create_directional_circuit_connector({1.05, 1.4}, {1.05, 1.4}, {1.05, 1.4}, {1.05, 1.4}),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/fermentation-tank.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "fermentation-tank"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal-large",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = {
            north = {
                layers = {
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/fermentation-tank/fermentation-tank-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = sprite_width * 64,
                        height = sprite_height * 64,
                        scale = 0.5,
                        shift = {0.0, 0.0}
                    },
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/fermentation-tank/fermentation-tank-shadowmap-hr.png",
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
    crafting_categories = {"sosciencity-fermentation-tank"},
    energy_usage = "60kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.5},
        drain = "0kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-0.5, 1.5}, flow_direction = "input", direction = defines.direction.south}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {1.5, -0.5}, flow_direction = "input", direction = defines.direction.east}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {
                {position = {0.5, -1.5}, flow_direction = "output", direction = defines.direction.north}
            },
            production_type = "output"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-1.5, 0.5}, flow_direction = "output", direction = defines.direction.west}},
            production_type = "output"
        }
    },
    working_sound = {
        sound = {
            {
                filename = "__base__/sound/chemical-plant-1.ogg",
                volume = 0.5
            },
            {
                filename = "__base__/sound/chemical-plant-2.ogg",
                volume = 0.5
            },
            {
                filename = "__base__/sound/chemical-plant-3.ogg",
                volume = 0.5
            }
        },
        fade_in_ticks = 4,
        fade_out_ticks = 20
    }
}:set_size(4, 4)
