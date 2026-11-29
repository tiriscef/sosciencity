Tirislib.Item.create {
    type = "item",
    name = "aquafarm",
    icon = "__sosciencity-graphics__/graphics/icon/aquafarm.png",
    icon_size = 64,
    subgroup = "sosciencity-fauna-buildings",
    order = "cac",
    place_result = "aquafarm",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "aquafarm", amount = 1}
    },
    ingredients = {
        {theme = "tank", amount = 2},
        {theme = "piping", amount = 50},
        {theme = "building", amount = 3},
        {theme = "lamp", amount = 20}
    },
    default_theme_level = 3,
    unlock = "animal-husbandry"
}
Sosciencity.Config.remove_quality_multipliers("aquafarm")

local sprite_height = 14
local sprite_width = 12
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}
local pipe_covers = Tirislib.Entity.get_standard_pipe_cover {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "aquafarm",
    circuit_connector = Tirislib.Entity.create_circuit_connector(4.05, 4.4, 4),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/aquafarm.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "aquafarm"},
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
                    filename = "__sosciencity-graphics__/graphics/entity/aquafarm/aquafarm-sheet-hr.png",
                    frame_count = 1,
                    width = sprite_width * 64,
                    height = sprite_height * 64,
                    scale = 0.5,
                    shift = {0.0, -1.0}
                },
                {
                    filename = "__sosciencity-graphics__/graphics/entity/aquafarm/aquafarm-shadowmap-hr.png",
                    frame_count = 1,
                    width = sprite_width * 64,
                    height = sprite_height * 64,
                    scale = 0.5,
                    shift = {0.0, -1.0},
                    draw_as_shadow = true
                }
            }
        },
        working_visualisations = {
            {
                always_draw = true,
                constant_speed = true,
                animation = {
                    filename = "__sosciencity-graphics__/graphics/entity/aquafarm/aquafarm-sheet-hr.png",
                    frame_count = 60,
                    priority = "extra-high",
                    width = sprite_width * 64,
                    height = sprite_height * 64,
                    scale = 0.5,
                    shift = {0.0, -1.0},
                    line_length = 10,
                    animation_speed = 10 / 60
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-water-agriculture", "sosciencity-water-animal-farming"},
    energy_usage = "395kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 4},
        drain = "5kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {1.5, 4.5}, direction = defines.direction.south}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {3.5, 4.5}, direction = defines.direction.south}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {1.5, -4.5}, direction = defines.direction.north}},
            production_type = "output"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {3.5, -4.5}, direction = defines.direction.north}},
            production_type = "output"
        }
    },
    fluid_boxes_off_when_no_fluid_recipe = true
}:set_size(10, 10)
Sosciencity.configure_building("aquafarm")
