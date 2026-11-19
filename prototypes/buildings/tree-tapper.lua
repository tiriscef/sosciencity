Tirislib.Item.create {
    type = "item",
    name = "tree-tapper",
    use_placeholder_icon = true,
    icon_size = 64,
    subgroup = "sosciencity-flora-buildings",
    order = "hca",
    place_result = "tree-tapper",
    stack_size = Sosciencity.Config.building_stacksize,
    pictures = Sosciencity.Config.blueprint_on_belt
}

Tirislib.RecipeGenerator.create {
    results = {
        {type = "item", name = "tree-tapper", amount = 1}
    },
    ingredients = {
        {theme = "building", amount = 3},
        {theme = "piping", amount = 4},
        {type = "item", name = "architectural-concept", amount = 1}
    },
    default_theme_level = 2,
    unlock = "tree-tapping"
}

-- TODO: sprite. The placeholder picture is stretched to the size of the building.
local placeholder_picture = Tirislib.Entity.get_placeholder_picture()
placeholder_picture.scale = 3 * 32 / placeholder_picture.width

-- a container: the script taps the trees of all farms in range and puts the products in here (tree-tapping.lua)
Tirislib.Entity.create {
    type = "container",
    name = "tree-tapper",
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = "tree-tapper"},
    max_health = 200,
    inventory_size = 16,
    corpse = "small-remnants",
    impact_category = "wood",
    repair_sound = {filename = "__base__/sound/manual-repair-simple.ogg"},
    open_sound = {filename = "__base__/sound/wooden-chest-open.ogg", volume = 0.6},
    close_sound = {filename = "__base__/sound/wooden-chest-close.ogg", volume = 0.6},
    picture = placeholder_picture,
    circuit_wire_connection_point = circuit_connector_definitions["chest"].points,
    circuit_connector_sprites = circuit_connector_definitions["chest"].sprites,
    circuit_wire_max_distance = 13
}:set_size(3, 3):copy_icon_from_item()
Sosciencity.configure_building("tree-tapper")
