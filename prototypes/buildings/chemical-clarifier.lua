Tirislib.Item.create {
    type = "item",
    name = "chemical-clarifier",
    icon = "__sosciencity-graphics__/graphics/icon/chemical-clarifier.png",
    icon_size = 64,
    subgroup = "sosciencity-water-buildings",
    order = "bac",
    place_result = "chemical-clarifier",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "chemical-clarifier", amount = 1}
    },
    ingredients = {
        {theme = "piping", amount = 10},
        {theme = "tank", amount = 2},
        {theme = "machine", amount = 1},
        {theme = "pump", amount = 5}
    },
    default_theme_level = 4,
    unlock = "drinking-water-treatment"
}

local sprite_height = 7
local sprite_width = 7
local pipe_covers = Tirislib.Entity.get_standard_pipe_cover()
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "chemical-clarifier",
    circuit_connector = Tirislib.Entity.create_directional_circuit_connector({1.55, 1.9}, {1.55, 1.9}, {1.55, 1.9}, {1.55, 1.9}),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/chemical-clarifier.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "chemical-clarifier"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = {
            north = {
                layers = {
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/chemical-clarifier/chemical-clarifier-idle-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = sprite_width * 64,
                        height = sprite_height * 64,
                        scale = 0.5
                    },
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/chemical-clarifier/chemical-clarifier-shadowmap-hr.png",
                        frame_count = 1,
                        priority = "extra-high",
                        width = sprite_width * 64,
                        height = sprite_height * 64,
                        scale = 0.5,
                        draw_as_shadow = true
                    }
                }
            }
        },
        working_visualisations = {
            {
                constant_speed = true,
                animation = {
                    filename = "__sosciencity-graphics__/graphics/entity/chemical-clarifier/chemical-clarifier-sheet-hr.png",
                    frame_count = 60,
                    priority = "extra-high",
                    width = sprite_width * 64,
                    height = sprite_height * 64,
                    scale = 0.5,
                    line_length = 4,
                    animation_speed = 12 / 60
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-chemical-clarifier"},
    energy_usage = "60kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.5},
        drain = "10kW"
    },
    fluid_boxes = {
        {
            volume = 2000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-1, 2}, direction = defines.direction.south}},
            production_type = "input"
        },
        {
            volume = 2000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-1, -2}, direction = defines.direction.north}},
            production_type = "input"
        },
        {
            volume = 2000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {1, 2}, direction = defines.direction.south}},
            production_type = "output"
        },
        {
            volume = 2000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {1, -2}, direction = defines.direction.north}},
            production_type = "output"
        }
    }
}:set_size(5, 5)
