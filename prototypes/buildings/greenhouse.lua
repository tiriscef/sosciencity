Tirislib.Item.create {
    type = "item",
    name = "greenhouse",
    icon = "__sosciencity-graphics__/graphics/icon/greenhouse.png",
    icon_size = 64,
    subgroup = "sosciencity-flora-buildings",
    order = "baa",
    place_result = "greenhouse",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "greenhouse", amount = 1}},
    ingredients = {
        {theme = "plating", amount = 50}, {theme = "piping", amount = 40}, {theme = "lamp", amount = 40}, {theme = "soil", amount = 100},
        {type = "item", name = "window", amount = 50}
    },
    default_theme_level = 3,
    unlock = "controlled-environment-farming"
}
Sosciencity.Config.remove_quality_multipliers("greenhouse")

local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "greenhouse",
    circuit_connector = Tirislib.Entity.create_circuit_connector(6.55, 6.9, 4),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/greenhouse.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "greenhouse"},
    max_health = 400,
    corpse = "greenhouse-remnants",
    impact_category = "glass",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = {
            layers = {
                {
                    filename = "__sosciencity-graphics__/graphics/entity/greenhouse/greenhouse-hr.png",
                    frame_count = 1,
                    priority = "high",
                    width = 1088,
                    height = 1088,
                    scale = 0.5,
                    shift = {0.0, -1.0}
                },
                {
                    filename = "__sosciencity-graphics__/graphics/entity/greenhouse/greenhouse-shadowmap-hr.png",
                    frame_count = 1,
                    width = 1088,
                    height = 1088,
                    scale = 0.5,
                    shift = {0.0, -1.0},
                    draw_as_shadow = true
                }
            }
        }
    },
    crafting_speed = 1.5,
    crafting_categories = {"sosciencity-farming-annual", "sosciencity-farming-perennial-crop"},
    energy_usage = "195kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = Sosciencity.Config.agriculture_pollutes and 1 or -5},
        drain = "5kW"
    },
    working_sound = {
        -- memo: make sound files louder in the future
        sound = {filename = "__sosciencity-graphics__/sound/greenhouse-watering.ogg", volume = 3},
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {7.0, 2.0}, flow_direction = "input-output", direction = defines.direction.east}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-7.0, 2.0}, flow_direction = "input-output", direction = defines.direction.west}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {7.0, -2.0}, flow_direction = "input-output", direction = defines.direction.east}},
            production_type = "output"
        },
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-7.0, -2.0}, flow_direction = "input-output", direction = defines.direction.west}},
            production_type = "output"
        }
    },
    --fluid_boxes_off_when_no_fluid_recipe = true
}:set_size(15, 15)

Tirislib.Entity.create {
    type = "corpse",
    name = "greenhouse-remnants",
    icon = "__sosciencity-graphics__/graphics/icon/greenhouse.png",
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15, -- 15 minutes
    final_render_layer = "remnants",
    subgroup = "remnants",
    order = "dead-greenhouse:(",
    remove_on_tile_placement = false,
    tile_width = 15,
    tile_height = 7,
    animation = {
        filename = "__sosciencity-graphics__/graphics/entity/greenhouse/greenhouse-remnants-hr.png",
        direction_count = 1,
        width = 1088,
        height = 1088,
        shift = {0.0, -1.0},
        scale = 0.5
    },
    localised_name = {"entity-name.greenhouse"}
}:set_size(15, 15)
Sosciencity.configure_building("greenhouse")
