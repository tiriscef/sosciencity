Tirislib.Item.create {
    type = "item",
    name = "apiary",
    use_placeholder_icon = true,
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

-- TODO: sprite. The placeholder picture is stretched to the size of the building.
local placeholder_picture = Tirislib.Entity.get_placeholder_picture()
placeholder_picture.scale = 3 * 32 / placeholder_picture.width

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
        animation = placeholder_picture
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
