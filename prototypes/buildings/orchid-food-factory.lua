Tirislib.Item.create {
    type = "item",
    name = "orchid-food-factory",
    icon = "__sosciencity-graphics__/graphics/icon/orchid-food-factory.png",
    icon_size = 64,
    subgroup = "sosciencity-food-buildings",
    order = "daa",
    place_result = "orchid-food-factory",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "orchid-food-factory", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 10},
        {theme = "machine", amount = 20},
        {theme = "piping", amount = 50},
        {type = "item", name = "groundwater-pump", amount = 1},
        {type = "item", name = "silo", amount = 2},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "food-processing"
}
Sosciencity.Config.remove_quality_multipliers("orchid-food-factory")

local pipe_covers = Tirislib.Entity.get_standard_pipe_cover()
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.Entity.create {
    type = "assembling-machine",
    tall = true,
    name = "orchid-food-factory",
    circuit_connector = Tirislib.Entity.create_circuit_connector(11.05, 2.4, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = "orchid-food-factory"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal-large",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "speed"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/orchid-food-factory/orchid-food-factory",
            center = {16.0, 11.0},
            width = 34,
            height = 18,
            shadowmap = true,
            lightmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-orchid-food-processing"},
    energy_usage = "190kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "10kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {2.5, 2.5}, flow_direction = "input", direction = defines.direction.south}},
            production_type = "input"
        }
    },
    fluid_boxes_off_when_no_fluid_recipe = true
}:set_size(24, 6):copy_icon_from_item()
Sosciencity.configure_building("orchid-food-factory")
