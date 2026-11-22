local sprites = require("__sosciencity-graphics__.graphics.entity.apiary.sprite-data")

-- one loop of the rig in displayed frames: visual state durations count animation frames, like vanilla's
-- electromagnetic plant (duration = frame_count); the engine stores them in 8 bits
local carousel_loop_frames = #sprites.carousel.frame_sequence
assert(carousel_loop_frames <= 255, "the apiary rig's loop is too long for a visual state duration")

Tirislib.Item.create {
    type = "item",
    name = "apiary",
    icon = "__sosciencity-graphics__/graphics/icon/apiary.png",
    icon_size = 64,
    subgroup = "sosciencity-flora-buildings",
    order = "hda",
    place_result = "apiary",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "apiary", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 2},
        {type = "item", name = "lumber", amount = 10},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "beekeeping"
}

-- the bees' work: the apiary's script sets the speed from the forage of the farms in range (apiary.lua)
Tirislib.RecipeGenerator.create {
    name = "apiary-honeycomb",
    results = {
        {type = "item", name = "honeycomb", amount = 1}
    },
    category = "sosciencity-apiary",
    energy_required = 30,
    unlock = "beekeeping",
    auto_recycle = false
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "apiary",
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "apiary"},
    max_health = 150,
    corpse = "small-remnants",
    impact_category = "wood",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/wooden-chest-open.ogg", volume = 0.6},
    close_sound = {filename = "__base__/sound/wooden-chest-close.ogg", volume = 0.6},
    graphics_set = {
        animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.static),
        -- The rig runs at its own pace while working (slowed down by little forage, its 114 unique frames looked
        -- jumpy) and stands parked while idle. An always drawn animation keeps running when the machine is idle,
        -- so the two are separate visualisations, switched by the visual state.
        -- An animation in a state plays over the state's duration (1 played the whole loop at once), so
        -- "working" lasts one loop. It only switches at its end: a stopping apiary finishes the loop and parks
        -- at frame 1, where the loop starts.
        states = {
            {name = "idle", duration = 1, next_active = "working", next_inactive = "idle"},
            {name = "working", duration = carousel_loop_frames, next_active = "working", next_inactive = "idle"}
        },
        working_visualisations = {
            {
                always_draw = true,
                draw_in_states = {"idle"},
                animation = Tirislib.Entity.create_frame_from_sprite_data(sprites.carousel, 1)
            },
            {
                always_draw = true,
                draw_in_states = {"working"},
                constant_speed = true,
                animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.carousel)
            },
            -- the bees only fly while the apiary works, at their own pace (not slowed down by little forage)
            {
                fadeout = true,
                constant_speed = true,
                animation = Tirislib.Entity.create_animation_from_sprite_data(sprites.bees)
            }
        }
    },
    crafting_speed = 1,
    -- the script sets the speed from the forage; without any allowed effect the engine ignores it
    -- (no module slots, and configure_building turns beacons off, so players can't speed it up)
    allowed_effects = {"speed"},
    crafting_categories = {"sosciencity-apiary"},
    fixed_recipe = "apiary-honeycomb",
    energy_usage = "1W",
    energy_source = {type = "void"}
}:set_size(3, 3):copy_icon_from_item()
Sosciencity.configure_building("apiary")
