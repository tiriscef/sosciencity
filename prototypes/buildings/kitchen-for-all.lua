Tirislib.Item.create {
    type = "item",
    name = "kitchen-for-all",
    icon = "__sosciencity-graphics__/graphics/icon/kitchen-for-all.png",
    icon_size = 64,
    subgroup = "sosciencity-infrastructure",
    order = "aab",
    place_result = "kitchen-for-all",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "kitchen-for-all", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 1},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    unlock = "kitchen-for-all"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "kitchen-for-all",
    circuit_connector = Tirislib.Entity.create_circuit_connector(1.55, 1.9, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "kitchen-for-all"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "stone",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/kitchen-for-all/kitchen-for-all",
            center = {3.5, 4.5},
            width = 10,
            height = 8,
            shadowmap = true,
            glow = true,
            lightmap = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-kitchen-for-all", "sosciencity-smoking"},
    energy_usage = "60kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.15},
        drain = "0W"
    }
}:set_size(5, 5):copy_icon_from_item()
Sosciencity.configure_building("kitchen-for-all")
