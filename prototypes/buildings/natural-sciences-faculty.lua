-- TODO: most everything besides the graphics
local Buildings = require("constants.buildings")
local sprites = require("__sosciencity-graphics__.graphics.entity.natural-sciences-faculty.sprite-data")

local railway_loop_frames = sprites.railway.frame_count

Tirislib.Item.create {
    type = "item",
    name = "natural-sciences-faculty",
    icon = "__sosciencity-graphics__/graphics/icon/natural-sciences-faculty.png",
    icon_size = 64,
    subgroup = "sosciencity-education-buildings",
    order = "aaa",
    place_result = "natural-sciences-faculty",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "natural-sciences-faculty", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 1},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    unlock = "foundry-caste"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "natural-sciences-faculty",
    circuit_connector = Tirislib.Entity.create_circuit_connector(3.96, 5.22, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "natural-sciences-faculty"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "stone",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"speed"},
    graphics_set = {
        animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.static),
        -- The trains only run while the faculty works. A state's duration counts animation frames, so "working"
        -- lasts one loop: a stopping faculty finishes it and parks at frame 1.
        -- The pendulum is drawn by script (daytime_visualisation in constants/buildings.lua).
        states = {
            {name = "idle", duration = 1, next_active = "working", next_inactive = "idle"},
            {name = "working", duration = railway_loop_frames, next_active = "working", next_inactive = "idle"}
        },
        working_visualisations = {
            {
                always_draw = true,
                constant_speed = true,
                animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.thermal)
            },
            {
                always_draw = true,
                constant_speed = true,
                animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.channel)
            },
            {
                always_draw = true,
                draw_in_states = {"idle"},
                animation = Tirislib.Entity.create_frame_from_sprite_data(sprites.railway, 1)
            },
            {
                always_draw = true,
                draw_in_states = {"working"},
                constant_speed = true,
                animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.railway)
            }
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-natural-sciences-faculty"},
    energy_usage = "60kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.15},
        drain = "0W"
    }
}:set_size(12, 12):copy_icon_from_item()
Sosciencity.configure_building("natural-sciences-faculty")

-- the pendulum: one part per swing plane
local pendulum_planes = {}
for plane = 0, Buildings.values["natural-sciences-faculty"].daytime_visualisation.variants - 1 do
    pendulum_planes[plane + 1] = sprites[string.format("pendulum-%02d", plane)]
end
Sosciencity.create_daytime_visualisation("natural-sciences-faculty", pendulum_planes)
