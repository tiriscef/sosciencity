---------------------------------------------------------------------------------------------------
-- << class for entities >>
--- @class EntityPrototype
Tirislib.Entity = {}

-- this makes an object of this class call the class methods (if it has no own method)
-- lua is weird
Tirislib.Entity.__index = Tirislib.Entity

--- Class for arrays of entities. Setter-functions can be called on them.
--- @class EntityPrototypeArray
Tirislib.EntityArray = {}
Tirislib.EntityArray.__index = Tirislib.PrototypeArray.__index

--- @class SpritePrototype
--- @class AnimationPrototype
--- @class PicturePrototype
--- @class SoundPrototype

-- << getter functions >>
local entity_types = require("prototype-types.entity-types")

--- Gets the EntityPrototype of the given name. If no such Entity exists, a dummy object will be returned instead.
--- @param name string
--- @return EntityPrototype prototype
--- @return boolean found
function Tirislib.Entity.get_by_name(name)
    return Tirislib.Prototype.get(entity_types, name, Tirislib.Entity)
end

--- Creates the EntityPrototype metatable for the given prototype.
--- @param prototype table
--- @return EntityPrototype
function Tirislib.Entity.get_from_prototype(prototype)
    setmetatable(prototype, Tirislib.Entity)
    return prototype
end

--- Unified function for the get_by_name and for the get_from_prototype functions.
--- @param name string|table
--- @return EntityPrototype prototype
--- @return boolean|nil found
function Tirislib.Entity.get(name)
    if type(name) == "string" then
        return Tirislib.Entity.get_by_name(name)
    else
        return Tirislib.Entity.get_from_prototype(name)
    end
end

--- Creates an iterator over all EntityPrototypes of the given entity subtypes.
--- @param types table|string|nil
--- @return function
--- @return string
--- @return EntityPrototype
function Tirislib.Entity.iterate(types)
    -- no argument - iterate over all types
    if types == nil then
        types = entity_types
    end
    -- one type given - iterate over just that type
    if type(types) ~= "table" then
        types = {types}
    end

    local name, entity, type_index, prototype_type
    type_index, prototype_type = next(types, type_index)

    local function _next()
        name, entity = next(data.raw[prototype_type] or {}, name)

        if name then
            setmetatable(entity, Tirislib.Entity)
            return name, entity
        else
            type_index, prototype_type = next(types, type_index)
            if prototype_type ~= nil then
                return _next()
            end
        end
    end

    return _next, name, entity
end

--- Returns an EntityPrototypeArray with all EntityPrototypes of the given subtypes.
--- @return EntityPrototypeArray prototypes
function Tirislib.Entity.all(...)
    local types = {...}
    if #types == 0 then
        -- return all entities if no types are given
        types = entity_types
    end

    local array = {}
    setmetatable(array, Tirislib.EntityArray)

    for _, entity in Tirislib.Entity.iterate(types) do
        array[#array + 1] = entity
    end

    return array
end

-- << creation >>

--- Creates an EntityPrototype from the given prototype table.
--- @param prototype table
--- @return EntityPrototype prototype
function Tirislib.Entity.create(prototype)
    Tirislib.Prototype.create(prototype)

    return Tirislib.Entity.get(prototype)
end

--- Creates a selection box with the given width and height in tiles.
--- @param width number
--- @param height number
--- @return table selection_box
function Tirislib.Entity.get_selection_box(width, height)
    return {
        {-width / 2., -height / 2.},
        {width / 2., height / 2.}
    }
end

--- Creates a collision box with the given width and height in tiles. This includes a margin to allow
--- the player to walk between them.
--- @param width number
--- @param height number
--- @return table collision_box
function Tirislib.Entity.get_collision_box(width, height)
    local margin = 0.25
    return {
        {-width / 2. + margin, -height / 2. + margin},
        {width / 2. - margin, height / 2. - margin}
    }
end

--- Sets the collision box of the EntityPrototype.
--- @param width number
--- @param height number
--- @return EntityPrototype itself
function Tirislib.Entity:set_collision_box(width, height)
    self.collision_box = Tirislib.Entity.get_collision_box(width, height)
    return self
end

--- Sets the selection box of the EntityPrototype.
--- @param width number
--- @param height number
--- @return EntityPrototype itself
function Tirislib.Entity:set_selection_box(width, height)
    self.selection_box = Tirislib.Entity.get_selection_box(width, height)
    return self
end

--- Sets the size of the EntityPrototype, which includes the selection and collision box.
--- @param width number
--- @param height number
--- @return EntityPrototype itself
function Tirislib.Entity:set_size(width, height)
    self.selection_box = Tirislib.Entity.get_selection_box(width, height)
    self.collision_box = Tirislib.Entity.get_collision_box(width, height)

    return self
end

--- Creates an empty sprite.
--- @return SpritePrototype empty
function Tirislib.Entity.get_empty_sprite()
    return {
        filename = "__sosciencity-graphics__/graphics/empty.png",
        size = 1
    }
end

--- Creates an empty animation.
--- @return AnimationPrototype empty
function Tirislib.Entity.get_empty_animation()
    return {
        filename = "__sosciencity-graphics__/graphics/empty.png",
        size = 1,
        frame_count = 1
    }
end

--- Creates a placeholder picture.
--- @return PicturePrototype placeholder
function Tirislib.Entity.get_placeholder_picture()
    return {
        filename = "__sosciencity-graphics__/graphics/placeholder.png",
        width = 64,
        height = 54
    }
end

local all_directions = {"north", "east", "south", "west"}

local function copy_directions(definition, directions)
    if not directions then
        directions = all_directions
    end

    local ret = {}

    for _, direction in pairs(directions) do
        ret[direction] = definition[direction]
    end

    for _, direction in pairs(all_directions) do
        ret[direction] = ret[direction] or Tirislib.Entity.get_empty_sprite()
    end

    return ret
end

local pipepictures = {
    north = {
        filename = "__sosciencity-graphics__/graphics/entity/hr-assembling-machine-1-pipe-N.png",
        width = 71,
        height = 38,
        shift = util.by_pixel(2.25, 13.5),
        scale = 0.5
    },
    east = {
        filename = "__sosciencity-graphics__/graphics/entity/hr-assembling-machine-1-pipe-E.png",
        width = 42,
        height = 76,
        shift = util.by_pixel(-24.5, 1),
        scale = 0.5
    },
    south = {
        filename = "__sosciencity-graphics__/graphics/entity/hr-assembling-machine-1-pipe-S.png",
        width = 88,
        height = 61,
        shift = util.by_pixel(0, -31.25),
        scale = 0.5
    },
    west = {
        filename = "__sosciencity-graphics__/graphics/entity/hr-assembling-machine-1-pipe-W.png",
        width = 39,
        height = 73,
        shift = util.by_pixel(25.75, 1.25),
        scale = 0.5
    }
}

--- Creates the standard pipe pictures for the given directions.
--- @param directions table|nil
--- @return PicturePrototype pipe_picture
function Tirislib.Entity.get_standard_pipe_pictures(directions)
    return copy_directions(pipepictures, directions)
end

local pipecovers = pipecoverspictures()

-- remove the shadows because they never seem to look appropriate
for _, direction in pairs(pipecovers) do
    for i = #direction.layers, 1, -1 do
        if direction.layers[i].draw_as_shadow then
            table.remove(direction.layers, i)
        end
    end
end

--- Creates the standard pipe cover pictures for the given directions.
--- @param directions table|nil
--- @return PicturePrototype cover_picture
function Tirislib.Entity.get_standard_pipe_cover(directions)
    return copy_directions(pipecovers, directions)
end

local PIXEL_PER_TILE = 64

local function center_coordinates_to_shift(center, height, width)
    return {width / 2 - center[1], height / 2 - center[2]}
end

--- Creates the standard picture prototype framework from a details table.\
--- **path**: string\
--- **width**: number\
--- **height**: number\
--- **shift**: table\
--- **shadowmap**: boolean\
--- **lightmap**: boolean\
--- **glow**: boolean\
--- **mask_tint**: Color? - adds the grey "-mask" layer on top, tinted with this colour
--- @param details table
--- @return PicturePrototype
function Tirislib.Entity.create_standard_picture(details)
    local path = details.path
    local width = details.width
    local height = details.height
    local shift = details.shift or center_coordinates_to_shift(details.center, height, width)
    local scale = details.scale or 1

    local layers = {
        {
            filename = path .. ".png",
            priority = "high",
            width = width * PIXEL_PER_TILE,
            height = height * PIXEL_PER_TILE,
            shift = shift,
            scale = 0.5 * scale
        }
    }

    if details.mask_tint then
        layers[#layers + 1] = {
            filename = path .. "-mask.png",
            priority = "high",
            width = width * PIXEL_PER_TILE,
            height = height * PIXEL_PER_TILE,
            shift = shift,
            scale = 0.5 * scale,
            tint = details.mask_tint
        }
    end

    if details.shadowmap then
        layers[#layers + 1] = {
            filename = path .. "-shadowmap.png",
            width = width * PIXEL_PER_TILE,
            height = height * PIXEL_PER_TILE,
            shift = shift,
            scale = 0.5 * scale,
            draw_as_shadow = true
        }
    end

    if details.lightmap then
        layers[#layers + 1] = {
            filename = path .. "-lightmap.png",
            width = width * PIXEL_PER_TILE,
            height = height * PIXEL_PER_TILE,
            shift = shift,
            scale = 0.5 * scale,
            draw_as_light = true
        }
    end

    if details.glow then
        layers[#layers + 1] = {
            filename = path .. "-glow.png",
            width = width * PIXEL_PER_TILE,
            height = height * PIXEL_PER_TILE,
            shift = shift,
            scale = 0.5 * scale,
            draw_as_glow = true
        }
    end

    return {layers = layers}
end

-- sprite-data map keys in drawing order, with the layer flags they need
local SPRITE_DATA_MAPS = {
    {"diffuse", {}},
    {"shadowmap", {draw_as_shadow = true}},
    {"lightmap", {draw_as_light = true}},
    {"glow", {draw_as_glow = true}}
}

--- Set of the given map names, or nil (= every map) for nil.
--- @param maps string[]|nil
--- @return table|nil
local function map_filter(maps)
    if not maps then
        return nil
    end
    local filter = {}
    for _, name in pairs(maps) do
        filter[name] = true
    end
    return filter
end

--- Whether a map of a sprite-data part is one still frame in an animated part (e.g. a lightmap averaged over the
--- part's frames).
local function is_still_map(part, sheet)
    return sheet.frame_count == 1 and (part.frame_count or 1) > 1
end

--- Animation of one direction of a sprite-data part.
--- @param part table
--- @param filter table|nil set of map names to use, nil for all
--- @return AnimationPrototype
local function animation_from_sprite_data(part, filter)
    local layers = {}

    for _, map in pairs(SPRITE_DATA_MAPS) do
        local sheet = part.maps[map[1]]
        if sheet and (not filter or filter[map[1]]) then
            local layer = {
                filenames = sheet.filenames,
                lines_per_file = sheet.lines_per_file or 1,
                line_length = sheet.line_length,
                frame_count = part.frame_count or 1,
                animation_speed = part.animation_speed,
                frame_sequence = part.frame_sequence,
                priority = "high",
                width = sheet.width,
                height = sheet.height,
                shift = sheet.shift,
                scale = sheet.scale or 0.5
            }
            if is_still_map(part, sheet) then
                -- one frame shown for the whole cycle of the other layers
                layer.frame_count = 1
                layer.frame_sequence = nil
                layer.repeat_count = part.frame_sequence and #part.frame_sequence or part.frame_count
            end
            for key, value in pairs(map[2]) do
                layer[key] = value
            end
            layers[#layers + 1] = layer
        end
    end

    return {layers = layers}
end

local SPRITE_DATA_DIRECTIONS = {"north", "east", "south", "west"}

--- Returns a copy of a sprite-data.lua table (all its parts) drawn **factor** times bigger: every map gets a
--- **scale** and its shift grows by the same factor, so the picture grows around the entity's centre.
--- @param sprites table the sprite-data table
--- @param factor number
--- @return table
function Tirislib.Entity.scale_sprite_data(sprites, factor)
    local scaled = Tirislib.Tables.recursive_copy(sprites)

    local function scale_maps(part)
        for _, sheet in pairs(part.maps) do
            sheet.scale = (sheet.scale or 0.5) * factor
            sheet.shift = {sheet.shift[1] * factor, sheet.shift[2] * factor}
        end
    end

    for _, part in pairs(scaled) do
        if part.north then
            for _, direction in pairs(SPRITE_DATA_DIRECTIONS) do
                scale_maps(part[direction])
            end
        else
            scale_maps(part)
        end
    end

    return scaled
end

--- Creates an animation from one part of a sprite-data.lua, which the sosciencity-blender-tools
--- export writes next to the sprites.\
--- A part has **frame_count**, **animation_speed** and **frame_sequence** (all optional) and
--- **maps**: one entry per map (diffuse, shadowmap, lightmap, glow) with its own **width**,
--- **height**, **shift**, **filenames**, **line_length** and **lines_per_file** in px at 64 px/tile.
--- A map may give its own **scale** (lightmaps are exported at half resolution) and **frame_count = 1** for one
--- still frame shown during the whole animation.\
--- Parts of rotatable entities hold one such entry per direction (**north**, **east**, **south**,
--- **west**) and become an Animation4Way.\
--- **maps** limits the animation to some maps, e.g. everything but the glow, when the glow is drawn
--- separately as a working visualisation.
--- @param part table
--- @param maps string[]|nil names of the maps to use (diffuse, shadowmap, lightmap, glow), nil for all
--- @return AnimationPrototype|Animation4Way
function Tirislib.Entity.create_animation_from_sprite_data(part, maps)
    local filter = map_filter(maps)
    if not part.north then
        return animation_from_sprite_data(part, filter)
    end

    local animation = {}
    for _, direction in pairs(SPRITE_DATA_DIRECTIONS) do
        animation[direction] = animation_from_sprite_data(part[direction], filter)
    end
    return animation
end

--- Creates a working visualisation from one part of a sprite-data.lua. Working visualisations don't
--- take an Animation4Way, so parts of rotatable entities fill **north_animation**, **east_animation**,
--- ... instead of **animation**.
--- @param part table
--- @param properties table|nil further fields of the working visualisation (always_draw, ...)
--- @param maps string[]|nil names of the maps to use (diffuse, shadowmap, lightmap, glow), nil for all
--- @return WorkingVisualisation
function Tirislib.Entity.create_working_visualisation_from_sprite_data(part, properties, maps)
    local visualisation = Tirislib.Tables.copy(properties or {})
    local filter = map_filter(maps)

    if part.north then
        for _, direction in pairs(SPRITE_DATA_DIRECTIONS) do
            visualisation[direction .. "_animation"] = animation_from_sprite_data(part[direction], filter)
        end
    else
        visualisation.animation = animation_from_sprite_data(part, filter)
    end

    return visualisation
end

--- Creates a single-frame animation showing one frame of a sprite-data part, e.g. a parked state of an
--- animated part for a working visualisation drawn only while the machine is idle.\
--- **frame** counts the frames of the sheets (1-based, before any frame_sequence), row by row and file by file.
--- Still maps show their one frame.
--- Not for parts of rotatable entities.
--- @param part table
--- @param frame integer frame of the sheets, 1 to the part's frame_count
--- @param maps string[]|nil names of the maps to use (diffuse, shadowmap, lightmap, glow), nil for all
--- @return AnimationPrototype
function Tirislib.Entity.create_frame_from_sprite_data(part, frame, maps)
    assert(not part.north, "create_frame_from_sprite_data doesn't take parts of rotatable entities")
    assert(frame >= 1 and frame <= (part.frame_count or 1), "frame " .. frame .. " is out of the part's frames")
    local filter = map_filter(maps)
    local layers = {}

    for _, map in pairs(SPRITE_DATA_MAPS) do
        local sheet = part.maps[map[1]]
        if sheet and (not filter or filter[map[1]]) then
            local sheet_frame = is_still_map(part, sheet) and 1 or frame
            local line_length = sheet.line_length or 1
            local per_file = line_length * (sheet.lines_per_file or 1)
            local index_in_file = (sheet_frame - 1) % per_file
            local layer = {
                filename = sheet.filenames[math.floor((sheet_frame - 1) / per_file) + 1],
                x = (index_in_file % line_length) * sheet.width,
                y = math.floor(index_in_file / line_length) * sheet.height,
                frame_count = 1,
                priority = "high",
                width = sheet.width,
                height = sheet.height,
                shift = sheet.shift,
                scale = sheet.scale or 0.5
            }
            for key, value in pairs(map[2]) do
                layer[key] = value
            end
            layers[#layers + 1] = layer
        end
    end

    return {layers = layers}
end

-- vanilla's chemical plant smoke: an outer and an inner plume. offset_y is the plume's own offset at scale 0.5
-- (vanilla writes it with util.by_pixel, i.e. 32 px per tile), so the plume rises from the given position.
local SMOKE_PLUMES = {
    {filename = "__base__/graphics/entity/chemical-plant/chemical-plant-smoke-outer.png", width = 90, height = 188,
        offset_y = -40 / 32},
    {filename = "__base__/graphics/entity/chemical-plant/chemical-plant-smoke-inner.png", width = 40, height = 84,
        offset_y = -14 / 32}
}

--- Creates working visualisations of vanilla's chemical plant smoke, two per source (outer and inner plume),
--- shown only while the machine works and fading out when it stops.\
--- Every source has a **position** (tiles from the entity centre, where the smoke comes out) and optionally
--- **scale** (0.5 = vanilla size) and **tint**, which override the defaults.
--- @param sources table[]
--- @param defaults table|nil scale and tint for sources that don't set them
--- @return WorkingVisualisation[]
function Tirislib.Entity.create_smoke_visualisations(sources, defaults)
    defaults = defaults or {}
    local visualisations = {}

    for _, source in pairs(sources) do
        local scale = source.scale or defaults.scale or 0.5
        local tint = source.tint or defaults.tint
        local x, y = source.position[1], source.position[2]

        for _, plume in pairs(SMOKE_PLUMES) do
            visualisations[#visualisations + 1] = {
                fadeout = true,
                constant_speed = true,
                render_layer = "wires",
                animation = {
                    filename = plume.filename,
                    frame_count = 47,
                    line_length = 16,
                    width = plume.width,
                    height = plume.height,
                    animation_speed = 0.5,
                    shift = {x, y + plume.offset_y * scale / 0.5},
                    tint = tint,
                    scale = scale
                }
            }
        end
    end

    return visualisations
end

local function create_circuit_connector_definition(x, y)
    return circuit_connector_definitions.create_single(
        universal_connector_template,
        {
            variation = 26,
            main_offset = {x, y},
            shadow_offset = {x + 4.5 / 32, y + 2 / 32},
            show_shadow = true
        }
    )
end

--- Creates the circuit_connector field for a building: the universal connector that vanilla chests use, mounted
--- on a south facing wall, at the given offset from the entity's center (in tiles).
--- @param x number
--- @param y number
--- @param direction_count integer? number of identical definitions; containers need 1 (default), storage tanks
--- and crafting machines 4
--- @return CircuitConnectorDefinition[]
function Tirislib.Entity.create_circuit_connector(x, y, direction_count)
    local result = {}
    for i = 1, direction_count or 1 do
        result[i] = create_circuit_connector_definition(x, y)
    end
    return result
end

--- Creates the circuit_connector field for a building with a sprite per direction: one offset {x, y} per
--- direction, in the order north, east, south, west.
--- @return CircuitConnectorDefinition[]
function Tirislib.Entity.create_directional_circuit_connector(north, east, south, west)
    local result = {}
    for i, offset in pairs {north, east, south, west} do
        result[i] = create_circuit_connector_definition(offset[1], offset[2])
    end
    return result
end

--- Creates a picture from the static part of a sprite-data.lua, for entities that take a Sprite
--- instead of an Animation (e.g. containers). Uses the first frame of every map.
--- @param part table
--- @return SpritePrototype
function Tirislib.Entity.create_picture_from_sprite_data(part)
    local layers = {}

    for _, map in pairs(SPRITE_DATA_MAPS) do
        local sheet = part.maps[map[1]]
        if sheet then
            local layer = {
                filename = sheet.filenames[1],
                priority = "high",
                width = sheet.width,
                height = sheet.height,
                shift = sheet.shift,
                scale = sheet.scale or 0.5
            }
            for key, value in pairs(map[2]) do
                layer[key] = value
            end
            layers[#layers + 1] = layer
        end
    end

    return {layers = layers}
end

--- Adds the given crafting category to the entity.
--- @param category_name string
--- @return EntityPrototype itself
function Tirislib.Entity:add_crafting_category(category_name)
    if not self.crafting_categories then
        self.crafting_categories = {}
    end

    if not Tirislib.Tables.contains(self.crafting_categories, category_name) then
        table.insert(self.crafting_categories, category_name)
    end

    return self
end

--- Checks if the EntityPrototype has the given crafting category.
--- @param category_name string
--- @return boolean
function Tirislib.Entity:has_crafting_category(category_name)
    local categories = self.crafting_categories

    return categories ~= nil and Tirislib.Tables.contains(categories, category_name)
end

--- Adds the given RecipeEntryPrototype to the EntityPrototype's loot.
--- @param loot RecipeEntryPrototype
--- @return EntityPrototype itself
function Tirislib.Entity:add_loot(loot)
    if not self.loot then
        self.loot = {}
    end

    for _, current_loot in pairs(self.loot) do
        if Tirislib.RecipeEntry.can_be_merged(current_loot, loot) then
            current_loot.amount_min = (current_loot.amount_min or 1) + (loot.amount_min or 1)
            current_loot.amount_max = (current_loot.amount_max or 1) + (loot.amount_max or 1)

            return self
        end
    end

    table.insert(self.loot, loot)
    return self
end

--- Adds the given RecipeEntryPrototype to the EntityPrototype's mining results.
---@param mining_result RecipeEntryPrototype
---@return EntityPrototype itself
function Tirislib.Entity:add_mining_result(mining_result)
    local minable = self.minable

    if not minable then
        return self -- silently do nothing
    end

    if not minable.results then
        if minable.result then
            -- convert to results table
            minable.results = {{type = "item", name = minable.result, amount = minable.count or 1}}
            minable.result = nil
            minable.count = nil
        else
            minable.results = {}
        end
    end

    for _, result in pairs(minable.results) do
        if Tirislib.RecipeEntry.can_be_merged(result, mining_result) then
            Tirislib.RecipeEntry.merge(result, mining_result)
            return self
        end
    end

    table.insert(minable.results, mining_result)

    return self
end

function Tirislib.Entity:get_localised_name()
    return self.localised_name or {"entity-name." .. self.name}
end

function Tirislib.Entity:get_localised_description()
    return self.localised_description or {"entity-description." .. self.name}
end

--- Copies the icon of the item with the given name to this EntityPrototype.
--- @param item_name string?
--- @return EntityPrototype itself
function Tirislib.Entity:copy_icon_from_item(item_name)
    if not item_name then
        if self.minable then
            -- TODO: annoying case of results-table instead of single result
            item_name = self.minable.result
        else
            item_name = self.name
        end
    end

    local item, found = Tirislib.Item.get_by_name(item_name)

    if found then
        self.icon = item.icon
        self.icons = item.icons
        self.icon_size = item.icon_size
    end

    return self
end

local meta = {
    __index = Tirislib.BasePrototype
}

function meta:__call(name)
    return Tirislib.Entity.get(name)
end

setmetatable(Tirislib.Entity, meta)
