local Assert = Tirislib.Testing.Assert

local created_prototypes = {}

local function setup()
    created_prototypes = {}
end

local function create_test_entity(name, fields)
    local proto = {
        type = "assembling-machine",
        name = name,
        icon = "__base__/graphics/icons/assembling-machine-1.png",
        icon_size = 64,
        max_health = 100,
        collision_box = {{-0.7, -0.7}, {0.7, 0.7}},
        selection_box = {{-1, -1}, {1, 1}},
        crafting_categories = {"crafting"},
        crafting_speed = 1,
        energy_source = {type = "void"},
        energy_usage = "1W"
    }
    if fields then
        for k, v in pairs(fields) do
            proto[k] = v
        end
    end
    created_prototypes[#created_prototypes + 1] = proto
    return Tirislib.Entity.create(proto)
end

local function create_test_item(name)
    local proto = {type = "item", name = name, stack_size = 50, subgroup = "raw-material", order = "a"}
    created_prototypes[#created_prototypes + 1] = proto
    Tirislib.Prototype.create(proto)
end

local function teardown()
    for _, proto in pairs(created_prototypes) do
        if data.raw[proto.type] then
            data.raw[proto.type][proto.name] = nil
        end
    end
    created_prototypes = {}
end

---------------------------------------------------------------------------------------------------
-- << Entity.create and Entity.get >>

Tirislib.Testing.add_test_case(
    "Entity.create adds an entity to data.raw",
    "lib.entity",
    function()
        create_test_entity("test-ent-create")

        local entity, found = Tirislib.Entity.get_by_name("test-ent-create")
        Assert.is_true(found)
        Assert.equals(entity.name, "test-ent-create")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity.get returns dummy for nonexistent entity",
    "lib.entity",
    function()
        local entity, found = Tirislib.Entity.get_by_name("nonexistent-entity-xyz")
        Assert.is_false(found)
        Assert.is_true(Tirislib.Prototype.is_dummy(entity))
    end
)

---------------------------------------------------------------------------------------------------
-- << size helpers >>

Tirislib.Testing.add_test_case(
    "Entity.get_selection_box creates correct box",
    "lib.entity",
    function()
        local box = Tirislib.Entity.get_selection_box(2, 3)
        Assert.equals(box, {{-1, -1.5}, {1, 1.5}})
    end
)

Tirislib.Testing.add_test_case(
    "Entity.get_collision_box creates box with margin",
    "lib.entity",
    function()
        local box = Tirislib.Entity.get_collision_box(2, 2)
        Assert.equals(box, {{-0.75, -0.75}, {0.75, 0.75}})
    end
)

Tirislib.Testing.add_test_case(
    "Entity:set_size sets both selection and collision box",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-size")
        entity:set_size(3, 3)

        Assert.equals(entity.selection_box, {{-1.5, -1.5}, {1.5, 1.5}})
        Assert.equals(entity.collision_box, {{-1.25, -1.25}, {1.25, 1.25}})
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << crafting categories >>

Tirislib.Testing.add_test_case(
    "Entity:add_crafting_category adds a new category",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-cat", {crafting_categories = {"crafting"}})
        entity:add_crafting_category("smelting")

        Assert.is_true(entity:has_crafting_category("crafting"))
        Assert.is_true(entity:has_crafting_category("smelting"))
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:add_crafting_category does not duplicate",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-cat-dup", {crafting_categories = {"crafting"}})
        entity:add_crafting_category("crafting")

        local count = 0
        for _ in pairs(entity.crafting_categories) do
            count = count + 1
        end
        Assert.equals(count, 1)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:has_crafting_category returns false for missing category",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-cat-miss", {crafting_categories = {"crafting"}})
        Assert.is_false(entity:has_crafting_category("smelting"))
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << loot >>

Tirislib.Testing.add_test_case(
    "Entity:add_loot adds a loot entry",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-loot")
        entity:add_loot({name = "iron-plate", independent_probability = 1, amount_min = 1, amount_max = 2})

        Assert.equals(#entity.loot, 1)
        Assert.equals(entity.loot[1].name, "iron-plate")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:add_loot merges matching loot entries",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-loot-merge")
        entity:add_loot({name = "iron-plate", independent_probability = 1, amount_min = 1, amount_max = 2})
        entity:add_loot({name = "iron-plate", independent_probability = 1, amount_min = 3, amount_max = 4})

        Assert.equals(#entity.loot, 1)
        Assert.equals(entity.loot[1].amount_min, 4)
        Assert.equals(entity.loot[1].amount_max, 6)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:add_loot does not merge entries with different probability",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-loot-diff")
        entity:add_loot({name = "iron-plate", independent_probability = 1, amount_min = 1, amount_max = 1})
        entity:add_loot({name = "iron-plate", independent_probability = 0.5, amount_min = 1, amount_max = 1})

        Assert.equals(#entity.loot, 2)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:add_loot does not merge entries differing in quality",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-loot-quality")
        entity:add_loot({name = "iron-plate", independent_probability = 1, amount_min = 1, amount_max = 1})
        entity:add_loot({name = "iron-plate", independent_probability = 1, amount_min = 1, amount_max = 1, quality_min = "uncommon"})

        Assert.equals(#entity.loot, 2)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << mining results >>

Tirislib.Testing.add_test_case(
    "Entity:add_mining_result converts single result to results table",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-mine", {minable = {result = "iron-ore", mining_time = 1}})
        entity:add_mining_result({type = "item", name = "stone", amount = 1})

        Assert.is_nil(entity.minable.result)
        Assert.equals(#entity.minable.results, 2)
        Assert.equals(entity.minable.results[1].name, "iron-ore")
        Assert.equals(entity.minable.results[2].name, "stone")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:add_mining_result silently does nothing without minable",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-mine-none")
        -- should not error
        entity:add_mining_result({type = "item", name = "stone", amount = 1})
        Assert.pass()
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << localisation >>

Tirislib.Testing.add_test_case(
    "Entity:get_localised_name returns explicit name when set",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-loc", {localised_name = {"custom-entity"}})

        Assert.equals(entity:get_localised_name(), {"custom-entity"})
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Entity:get_localised_name falls back to entity-name key",
    "lib.entity",
    function()
        local entity = create_test_entity("test-ent-loc-default")

        Assert.equals(entity:get_localised_name(), {"entity-name.test-ent-loc-default"})
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << copy_icon_from_item >>

Tirislib.Testing.add_test_case(
    "Entity:copy_icon_from_item copies icon from specified item",
    "lib.entity",
    function()
        create_test_item("test-ent-icon-item")
        local item = Tirislib.Item.get_by_name("test-ent-icon-item")
        item.icon = "custom-icon.png"
        item.icon_size = 128

        local entity = create_test_entity("test-ent-icon-copy")
        entity:copy_icon_from_item("test-ent-icon-item")

        Assert.equals(entity.icon, "custom-icon.png")
        Assert.equals(entity.icon_size, 128)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << create_animation_from_sprite_data >>

local function sprite_data_sheet(name)
    return {
        width = 30,
        height = 20,
        shift = {0.5, -0.25},
        line_length = 4,
        lines_per_file = 2,
        filenames = {"__test__/" .. name .. ".png"}
    }
end

Tirislib.Testing.add_test_case(
    "Entity.create_animation_from_sprite_data creates one layer per map in drawing order",
    "lib.entity",
    function()
        local animation = Tirislib.Entity.create_animation_from_sprite_data {
            frame_count = 8,
            maps = {
                glow = sprite_data_sheet("glow"),
                diffuse = sprite_data_sheet("diffuse"),
                shadowmap = sprite_data_sheet("shadowmap")
            }
        }

        local layers = animation.layers
        Assert.equals(#layers, 3)
        Assert.equals(layers[1].filenames, {"__test__/diffuse.png"})
        Assert.equals(layers[2].filenames, {"__test__/shadowmap.png"})
        Assert.is_true(layers[2].draw_as_shadow)
        Assert.equals(layers[3].filenames, {"__test__/glow.png"})
        Assert.is_true(layers[3].draw_as_glow)
        Assert.is_nil(layers[1].draw_as_shadow)
        Assert.is_nil(layers[1].draw_as_glow)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_animation_from_sprite_data copies frame data to every layer and sheet data per map",
    "lib.entity",
    function()
        local shadow = sprite_data_sheet("shadowmap")
        shadow.width = 50
        shadow.shift = {1, 2}
        local animation = Tirislib.Entity.create_animation_from_sprite_data {
            frame_count = 3,
            animation_speed = 20 / 60,
            frame_sequence = {1, 2, 2, 3},
            maps = {diffuse = sprite_data_sheet("diffuse"), shadowmap = shadow}
        }

        for _, layer in pairs(animation.layers) do
            Assert.equals(layer.frame_count, 3)
            Assert.equals(layer.animation_speed, 20 / 60)
            Assert.equals(layer.frame_sequence, {1, 2, 2, 3})
            Assert.equals(layer.line_length, 4)
            Assert.equals(layer.lines_per_file, 2)
            Assert.equals(layer.scale, 0.5)
        end
        Assert.equals(animation.layers[1].width, 30)
        Assert.equals(animation.layers[1].shift, {0.5, -0.25})
        Assert.equals(animation.layers[2].width, 50)
        Assert.equals(animation.layers[2].shift, {1, 2})
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_animation_from_sprite_data makes a single frame without frame data",
    "lib.entity",
    function()
        local static = sprite_data_sheet("static")
        static.line_length = nil
        static.lines_per_file = nil
        local animation = Tirislib.Entity.create_animation_from_sprite_data {maps = {diffuse = static}}

        local layer = animation.layers[1]
        Assert.equals(layer.frame_count, 1)
        Assert.equals(layer.lines_per_file, 1)
        Assert.is_nil(layer.frame_sequence)
        Assert.is_nil(layer.animation_speed)
    end
)

local function directional_sprite_data()
    local part = {}
    for _, direction in pairs({"north", "east", "south", "west"}) do
        part[direction] = {frame_count = 2, maps = {diffuse = sprite_data_sheet(direction)}}
    end
    return part
end

Tirislib.Testing.add_test_case(
    "Entity.create_animation_from_sprite_data makes an Animation4Way from a rotatable entity's part",
    "lib.entity",
    function()
        local animation = Tirislib.Entity.create_animation_from_sprite_data(directional_sprite_data())

        Assert.is_nil(animation.layers)
        for _, direction in pairs({"north", "east", "south", "west"}) do
            Assert.equals(animation[direction].layers[1].filenames, {"__test__/" .. direction .. ".png"})
            Assert.equals(animation[direction].layers[1].frame_count, 2)
        end
    end
)

-- << create_frame_from_sprite_data >>

local function two_file_part()
    local diffuse = sprite_data_sheet("diffuse")
    diffuse.filenames = {"__test__/diffuse-1.png", "__test__/diffuse-2.png"}
    return {frame_count = 12, animation_speed = 0.5, frame_sequence = {1, 2, 3}, maps = {diffuse = diffuse}}
end

-- sheet: 30 x 20 px frames, 4 per row, 2 rows per file
Tirislib.Testing.add_parameterized_test_case(
    "Entity.create_frame_from_sprite_data takes frame %s from %s at x %s, y %s",
    "lib.entity",
    {
        {1, "__test__/diffuse-1.png", 0, 0, name = "first frame"},
        {3, "__test__/diffuse-1.png", 60, 0, name = "inside the first row"},
        {4, "__test__/diffuse-1.png", 90, 0, name = "end of the first row"},
        {5, "__test__/diffuse-1.png", 0, 20, name = "start of the second row"},
        {8, "__test__/diffuse-1.png", 90, 20, name = "last frame of the first file"},
        {9, "__test__/diffuse-2.png", 0, 0, name = "first frame of the second file"},
        {12, "__test__/diffuse-2.png", 90, 0, name = "last frame"}
    },
    function(frame, filename, x, y)
        local layer = Tirislib.Entity.create_frame_from_sprite_data(two_file_part(), frame).layers[1]

        Assert.equals(layer.filename, filename)
        Assert.equals(layer.x, x)
        Assert.equals(layer.y, y)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_frame_from_sprite_data makes one still layer per chosen map with the map's flags",
    "lib.entity",
    function()
        local shadow = sprite_data_sheet("shadowmap")
        shadow.width = 50
        local part = {
            frame_count = 8,
            animation_speed = 0.5,
            frame_sequence = {1, 2},
            maps = {diffuse = sprite_data_sheet("diffuse"), shadowmap = shadow, glow = sprite_data_sheet("glow")}
        }
        local layers = Tirislib.Entity.create_frame_from_sprite_data(part, 2, {"diffuse", "shadowmap"}).layers

        Assert.equals(#layers, 2)
        Assert.is_nil(layers[1].draw_as_shadow)
        Assert.is_true(layers[2].draw_as_shadow)
        Assert.equals(layers[2].x, 50, "the position uses each map's own frame size")
        for _, layer in pairs(layers) do
            Assert.equals(layer.frame_count, 1)
            Assert.is_nil(layer.frame_sequence)
            Assert.is_nil(layer.animation_speed)
            Assert.is_nil(layer.filenames)
            Assert.equals(layer.scale, 0.5)
        end
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "Entity.create_frame_from_sprite_data rejects frame %s",
    "lib.entity",
    {{0, name = "frame 0"}, {13, name = "past the last frame"}},
    function(frame)
        Assert.throws(function()
            Tirislib.Entity.create_frame_from_sprite_data(two_file_part(), frame)
        end)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_frame_from_sprite_data rejects parts of rotatable entities",
    "lib.entity",
    function()
        Assert.throws(function()
            Tirislib.Entity.create_frame_from_sprite_data(directional_sprite_data(), 1)
        end)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_working_visualisation_from_sprite_data fills animation or the per-direction animations",
    "lib.entity",
    function()
        local properties = {always_draw = true}
        local single = Tirislib.Entity.create_working_visualisation_from_sprite_data(
            {maps = {diffuse = sprite_data_sheet("single")}},
            properties
        )
        Assert.is_true(single.always_draw)
        Assert.equals(single.animation.layers[1].filenames, {"__test__/single.png"})
        Assert.is_nil(single.north_animation)

        local rotatable =
            Tirislib.Entity.create_working_visualisation_from_sprite_data(directional_sprite_data(), properties)
        Assert.is_true(rotatable.always_draw)
        Assert.is_nil(rotatable.animation)
        for _, direction in pairs({"north", "east", "south", "west"}) do
            Assert.equals(
                rotatable[direction .. "_animation"].layers[1].filenames,
                {"__test__/" .. direction .. ".png"}
            )
        end
        Assert.is_nil(properties.animation, "the properties table stays untouched")
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_animation_from_sprite_data only uses the maps it's given",
    "lib.entity",
    function()
        local part = {
            maps = {
                diffuse = sprite_data_sheet("diffuse"),
                shadowmap = sprite_data_sheet("shadowmap"),
                glow = sprite_data_sheet("glow")
            }
        }

        local without_glow = Tirislib.Entity.create_animation_from_sprite_data(part, {"diffuse", "shadowmap"})
        Assert.equals(#without_glow.layers, 2)
        Assert.equals(without_glow.layers[1].filenames, {"__test__/diffuse.png"})
        Assert.equals(without_glow.layers[2].filenames, {"__test__/shadowmap.png"})

        local glow = Tirislib.Entity.create_working_visualisation_from_sprite_data(part, {fadeout = true}, {"glow"})
        Assert.equals(#glow.animation.layers, 1)
        Assert.is_true(glow.animation.layers[1].draw_as_glow)
        Assert.is_true(glow.fadeout)

        local rotatable = Tirislib.Entity.create_animation_from_sprite_data(directional_sprite_data(), {"glow"})
        Assert.equals(#rotatable.north.layers, 0, "a part without the map gets no layer")
    end
)

-- << still maps >>

local function part_with_still_lightmap(frame_sequence)
    local lightmap = sprite_data_sheet("lightmap")
    lightmap.frame_count = 1
    lightmap.line_length = nil
    lightmap.lines_per_file = nil
    lightmap.scale = 1
    local diffuse = sprite_data_sheet("diffuse")
    diffuse.filenames = {"__test__/diffuse-1.png", "__test__/diffuse-2.png"}
    return {
        frame_count = 12,
        animation_speed = 0.5,
        frame_sequence = frame_sequence,
        maps = {diffuse = diffuse, lightmap = lightmap}
    }
end

Tirislib.Testing.add_parameterized_test_case(
    "Entity.create_animation_from_sprite_data repeats a still map %s times for %s",
    "lib.entity",
    {
        {12, nil, name = "the frames"},
        {5, {1, 2, 2, 3, 12}, name = "the frame_sequence"}
    },
    function(repeat_count, frame_sequence)
        local layers =
            Tirislib.Entity.create_animation_from_sprite_data(part_with_still_lightmap(frame_sequence)).layers

        Assert.equals(layers[1].frame_count, 12, "the animated map keeps its frames")
        Assert.equals(layers[1].frame_sequence, frame_sequence)
        Assert.is_nil(layers[1].repeat_count)

        local still = layers[2]
        Assert.is_true(still.draw_as_light)
        Assert.equals(still.frame_count, 1)
        Assert.equals(still.repeat_count, repeat_count)
        Assert.is_nil(still.frame_sequence)
        Assert.equals(still.lines_per_file, 1)
        Assert.equals(still.scale, 1, "the map's own scale")
        Assert.equals(still.animation_speed, 0.5)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_animation_from_sprite_data treats a map's frame_count of 1 in a static part as a normal frame",
    "lib.entity",
    function()
        local diffuse = sprite_data_sheet("static")
        diffuse.frame_count = 1
        local layer = Tirislib.Entity.create_animation_from_sprite_data({maps = {diffuse = diffuse}}).layers[1]

        Assert.equals(layer.frame_count, 1)
        Assert.is_nil(layer.repeat_count)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_frame_from_sprite_data shows a still map's one frame for every frame",
    "lib.entity",
    function()
        local layers = Tirislib.Entity.create_frame_from_sprite_data(part_with_still_lightmap(), 10).layers

        Assert.equals(layers[1].filename, "__test__/diffuse-2.png", "the animated map moves on")
        Assert.equals(layers[1].x, 30)
        Assert.equals(layers[2].filename, "__test__/lightmap.png")
        Assert.equals(layers[2].x, 0)
        Assert.equals(layers[2].y, 0)
        Assert.is_nil(layers[2].repeat_count)
    end
)

-- << scale_sprite_data >>

Tirislib.Testing.add_test_case(
    "Entity.scale_sprite_data scales every map's scale and shift and keeps the rest",
    "lib.entity",
    function()
        local shadow = sprite_data_sheet("shadowmap")
        shadow.shift = {2, 1}
        local sprites = {
            static = {maps = {diffuse = sprite_data_sheet("diffuse"), shadowmap = shadow}},
            flow = {frame_count = 8, animation_speed = 0.5, maps = {diffuse = sprite_data_sheet("flow")}}
        }

        local scaled = Tirislib.Entity.scale_sprite_data(sprites, 3)

        Assert.equals(scaled.static.maps.diffuse.scale, 1.5)
        Assert.equals(scaled.static.maps.diffuse.shift, {1.5, -0.75})
        Assert.equals(scaled.static.maps.shadowmap.scale, 1.5)
        Assert.equals(scaled.static.maps.shadowmap.shift, {6, 3})
        Assert.equals(scaled.flow.maps.diffuse.scale, 1.5)
        Assert.equals(scaled.flow.maps.diffuse.shift, {1.5, -0.75})

        local diffuse = scaled.static.maps.diffuse
        Assert.equals(diffuse.width, 30, "the frame size in px stays")
        Assert.equals(diffuse.height, 20)
        Assert.equals(diffuse.line_length, 4)
        Assert.equals(diffuse.filenames, {"__test__/diffuse.png"})
        Assert.equals(scaled.flow.frame_count, 8)
        Assert.equals(scaled.flow.animation_speed, 0.5)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.scale_sprite_data leaves the given table untouched",
    "lib.entity",
    function()
        local sprites = {static = {maps = {diffuse = sprite_data_sheet("diffuse")}}}

        Tirislib.Entity.scale_sprite_data(sprites, 3)

        Assert.is_nil(sprites.static.maps.diffuse.scale)
        Assert.equals(sprites.static.maps.diffuse.shift, {0.5, -0.25})
    end
)

Tirislib.Testing.add_test_case(
    "Entity.scale_sprite_data multiplies a scale that is already there",
    "lib.entity",
    function()
        local diffuse = sprite_data_sheet("diffuse")
        diffuse.scale = 0.25
        local scaled = Tirislib.Entity.scale_sprite_data({static = {maps = {diffuse = diffuse}}}, 3)

        Assert.equals(scaled.static.maps.diffuse.scale, 0.75)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.scale_sprite_data scales every direction of a rotatable entity's part",
    "lib.entity",
    function()
        local scaled = Tirislib.Entity.scale_sprite_data({flow = directional_sprite_data()}, 3)

        for _, direction in pairs({"north", "east", "south", "west"}) do
            Assert.equals(scaled.flow[direction].maps.diffuse.scale, 1.5, direction)
            Assert.equals(scaled.flow[direction].maps.diffuse.shift, {1.5, -0.75}, direction)
        end
    end
)

Tirislib.Testing.add_test_case(
    "Entity sprite-data builders draw scaled sprite data at its scale",
    "lib.entity",
    function()
        local part = {frame_count = 12, maps = {diffuse = sprite_data_sheet("diffuse")}}
        local scaled = Tirislib.Entity.scale_sprite_data({flow = part, rotatable = directional_sprite_data()}, 3)

        local animation = Tirislib.Entity.create_animation_from_sprite_data(scaled.flow)
        Assert.equals(animation.layers[1].scale, 1.5)
        Assert.equals(animation.layers[1].shift, {1.5, -0.75})

        local rotatable = Tirislib.Entity.create_animation_from_sprite_data(scaled.rotatable)
        Assert.equals(rotatable.east.layers[1].scale, 1.5)

        local frame = Tirislib.Entity.create_frame_from_sprite_data(scaled.flow, 2)
        Assert.equals(frame.layers[1].scale, 1.5)
        Assert.equals(frame.layers[1].shift, {1.5, -0.75})

        local picture = Tirislib.Entity.create_picture_from_sprite_data(scaled.flow)
        Assert.equals(picture.layers[1].scale, 1.5)
        Assert.equals(picture.layers[1].shift, {1.5, -0.75})
    end
)

Tirislib.Testing.add_test_case(
    "Entity.create_smoke_visualisations makes an outer and an inner plume per source",
    "lib.entity",
    function()
        local tint = {r = 0.5, g = 0.5, b = 0.5}
        local visualisations = Tirislib.Entity.create_smoke_visualisations(
            {
                {position = {1, -2}},
                {position = {0, 0}, scale = 0.25, tint = {r = 1, g = 0, b = 0}}
            },
            {scale = 0.5, tint = tint}
        )

        Assert.equals(#visualisations, 4)
        for _, visualisation in pairs(visualisations) do
            Assert.is_true(visualisation.fadeout)
            Assert.is_nil(visualisation.always_draw, "smoke only while working")
        end

        -- default scale: the outer plume keeps vanilla's offset of 40 px at 32 px per tile
        local outer = visualisations[1].animation
        Assert.equals(outer.scale, 0.5)
        Assert.equals(outer.tint, tint)
        Assert.equals(outer.shift, {1, -2 - 40 / 32})

        -- a source's own scale and tint win; the offset shrinks with the plume
        local small = visualisations[3].animation
        Assert.equals(small.scale, 0.25)
        Assert.equals(small.tint, {r = 1, g = 0, b = 0})
        Assert.equals(small.shift, {0, -20 / 32})
    end
)
