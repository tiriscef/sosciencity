Tirislib.Item.create {
    type = "item",
    name = "drying-unit",
    icon = "__sosciencity-graphics__/graphics/icon/drying-unit.png",
    icon_size = 64,
    subgroup = "sosciencity-production-buildings",
    order = "daa",
    place_result = "drying-unit",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

local pipe_covers = Tirislib.Entity.get_standard_pipe_cover()
local pipe_pictures = Tirislib.Entity.get_standard_pipe_pictures {"south"}

Tirislib.RecipeGenerator.create {
    results = {{type = "item", name = "drying-unit", amount = 1}},
    ingredients = {{theme = "machine", amount = 2}, {theme = "piping", amount = 8}},
    default_theme_level = 1,
    unlock = "fermentation"
}

Tirislib.Entity.create {
    type = "assembling-machine",
    name = "drying-unit",
    circuit_connector = Tirislib.Entity.create_circuit_connector(0.55, 0.9, 4),
    circuit_wire_max_distance = 13,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "drying-unit"},
    max_health = 200,
    corpse = "small-remnants",
    impact_category = "metal",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.85},
    close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.75},
    allowed_effects = {"productivity", "consumption", "speed", "pollution"},
    graphics_set = {
        animation = Tirislib.Entity.create_standard_picture {
            path = "__sosciencity-graphics__/graphics/entity/drying-unit/drying-unit",
            width = 6,
            height = 6,
            center = {2.5, 3.5},
            shadowmap = true,
            lightmap = true,
            glow = true
        }
    },
    crafting_speed = 1,
    crafting_categories = {"sosciencity-drying-unit"},
    energy_usage = "70kW",
    energy_source = {
        type = "electric",
        usage_priority = "secondary-input",
        emissions_per_minute = {pollution = 0.25},
        drain = "5kW"
    },
    fluid_boxes = {
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {0, -1}, direction = defines.direction.north}},
            production_type = "input"
        },
        {
            volume = 1000,
            pipe_covers = pipe_covers,
            pipe_picture = pipe_pictures,
            pipe_connections = {{position = {0, 1}, direction = defines.direction.south}},
            production_type = "input"
        }
    }
}:set_size(3, 3):copy_icon_from_item()
