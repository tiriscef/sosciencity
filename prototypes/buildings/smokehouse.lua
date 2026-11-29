local sprites = require("__sosciencity-graphics__.graphics.entity.smokehouse.sprite-data")

Tirislib.Item.create {
    type = "item",
    name = "smokehouse",
    icon = "__sosciencity-graphics__/graphics/icon/smokehouse.png",
    icon_size = 64,
    subgroup = "sosciencity-food-buildings",
    order = "dab",
    place_result = "smokehouse",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "smokehouse", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 4},
        {theme = "piping", amount = 5},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "smokehouse"
}

local SMOKE_TINT = {r = 0.52, g = 0.48, b = 0.44, a = 0.9}
local STACK_SMOKE_SCALE = 0.38
local LEAK_SMOKE_SCALE = 0.18

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "smokehouse",
    circuit_connector = Tirislib.Entity.create_circuit_connector(1.05, 1.4, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "smokehouse"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "wood",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = Tirislib.Entity.create_animation_from_sprite_data(
            sprites.static, {"diffuse", "shadowmap", "lightmap"}
        ),
        working_visualisations = Tirislib.Arrays.merge(
            -- ember window and the smouldering chamber only glow while working
            {Tirislib.Entity.create_working_visualisation_from_sprite_data(sprites.static, {fadeout = true}, {"glow"})},
            -- positions in tiles from the entity centre, measured in smokehouse.blend
            Tirislib.Entity.create_smoke_visualisations(
                {
                    {position = {1.148, -3.872}, scale = STACK_SMOKE_SCALE}, -- stack
                    {position = {0.948, -2.669}}, -- taped flange on the exhaust header
                    {position = {-0.299, -0.234}} -- top seal of the closed chamber door
                },
                {scale = LEAK_SMOKE_SCALE, tint = SMOKE_TINT}
            )
        )
    },
    crafting_speed = 2,
    crafting_categories = {"sosciencity-smoking"},
    energy_usage = "50kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 1},
        drain = "0W"
    }
}:set_size(4, 4):copy_icon_from_item()
