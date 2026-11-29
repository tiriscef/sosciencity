Tirislib.Item.create {
    type = "item",
    name = "algae-farm",
    icon = "__sosciencity-graphics__/graphics/icon/algae-farm.png",
    icon_size = 64,
    subgroup = "sosciencity-microorganism-buildings",
    order = "daa",
    place_result = "algae-farm",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "algae-farm", amount = 1}
    },
    ingredients = {
        {theme = "piping", amount = 30},
        {theme = "machine", amount = 2},
        {theme = "glass", amount = 30}
    },
    default_theme_level = 1,
    unlock = "algae-farming"
}
Sosciencity.Config.remove_quality_multipliers("algae-farm")

local pipe_covers = Tirislib.Entity.get_standard_pipe_cover()
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures()
local sprites = require("__sosciencity-graphics__.graphics.entity.algae-farm.sprite-data")

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "algae-farm",
    circuit_connector = Tirislib.Entity.create_directional_circuit_connector({2.55, 1.9}, {1.55, 2.9}, {2.55, 1.9}, {1.55, 2.9}),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "algae-farm"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "glass",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.static),
        working_visualisations = {
            -- basin water and glass tube contents: always drawn, so they stay visible (frozen) while idle;
            -- without constant_speed the flow follows the machine speed and stops when it doesn't craft
            Tirislib.Entity.create_working_visualisation_from_sprite_data(sprites.flow, {always_draw = true})
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-algae-farm"},
    energy_usage = "20kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = -10},
        drain = "5kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {
                {position = {-2.0, -2.0}, flow_direction = "input", direction = defines.direction.north}
            },
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {-1.0, -2.0}, flow_direction = "input", direction = defines.direction.north}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {
                {position = {2.0, -2.0}, flow_direction = "output", direction = defines.direction.north}
            },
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
}:set_size(7, 5):copy_icon_from_item()
Sosciencity.configure_building("algae-farm")
