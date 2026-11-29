Tirislib.Item.create {
    type = "item",
    name = "groundwater-pump",
    icon = "__sosciencity-graphics__/graphics/icon/groundwater-pump.png",
    icon_size = 64,
    subgroup = "sosciencity-water-buildings",
    order = "aaa",
    place_result = "groundwater-pump",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "groundwater-pump", amount = 1}},
    ingredients = {{theme = "boring", amount = 1}, {theme = "piping", amount = 5}, {theme = "machine", amount = 1}},
    default_theme_level = 1,
    unlock = "infrastructure-1"
}
Sosciencity.Config.remove_quality_multipliers("groundwater-pump")

local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "groundwater-pump",
    circuit_connector = Tirislib.Entity.create_directional_circuit_connector({0.55, 0.9}, {0.55, 0.9}, {0.55, 0.9}, {0.55, 0.9}),
    circuit_wire_max_distance = 13,
    icon = "__sosciencity-graphics__/graphics/icon/groundwater-pump.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "groundwater-pump"},
    max_health = 400,
    corpse = "groundwater-pump-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    module_slots = 1,
    allowed_effects = {"productivity", "speed"}, -- try to disallow player craftable modules
    graphics_set = {
        animation = {
            north = {
                layers = {
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/groundwater-pump/groundwater-pump-hr.png",
                        width = 256,
                        height = 320,
                        frame_count = 1,
                        shift = {0.5, -1},
                        scale = 0.5
                    },
                    {
                        filename = "__sosciencity-graphics__/graphics/entity/groundwater-pump/groundwater-pump-shadowmap-hr.png",
                        width = 256,
                        height = 320,
                        frame_count = 1,
                        shift = {0.5, -1},
                        draw_as_shadow = true,
                        scale = 0.5
                    }
                }
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-groundwater-pump"},
    energy_usage = "250kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 1},
        drain = "0W"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipecoverspictures(),
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {0, -1}, flow_direction = "output", direction = defines.direction.north}},
            production_type = "output"
        }
    }
}:set_size(3, 3)

Tirislib.Entity.create {
    type = "corpse",
    name = "groundwater-pump-remnants",
    icon = "__sosciencity-graphics__/graphics/icon/groundwater-pump.png",
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    selectable_in_game = false,
    time_before_removed = 60 * 60 * 15, -- 15 minutes
    final_render_layer = "remnants",
    subgroup = "remnants",
    order = "dead-groundwater-pump:(",
    remove_on_tile_placement = false,
    animation = {
        filename = "__sosciencity-graphics__/graphics/entity/groundwater-pump/groundwater-pump-remnants-hr.png",
        direction_count = 1,
        width = 256,
        height = 320,
        shift = {0.5, -1},
        scale = 0.5
    },
    localised_name = {"entity-name.groundwater-pump"}
}:set_size(3, 3)
Sosciencity.configure_building("groundwater-pump")
