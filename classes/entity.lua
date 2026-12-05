local EK = require("enums.entry-key")
local RenderingType = require("enums.rendering-type")
local Type = require("enums.type")

local Buildings = require("constants.buildings")
local Food = require("constants.food")
local RecipeExperience = require("constants.recipe-experience")
local Time = require("constants.time")

local Effects = require("classes.effects")
local Inhabitants = require("classes.inhabitants")
local Neighborhood = require("classes.neighborhood")
local Subentities = require("classes.subentities")
local Workforce = require("classes.inhabitants.workforce")

---Static class for the game logic of my entities.
local Entity = {}

--[[
    Data this class stores in storage
    --------------------------------
    storage.active_animal_farms: integer
        Count of the currently active animal farms that are relevant for the zoonosis mechanic

    storage.active_machine_count: integer
        Count of the machines that were recently active and are relevant for the maintenance mechanic
]]
-- local all the frequently used globals for supercalifragilisticexpialidocious performance gains

local Utils = Tirislib.Utils

local storage
local caste_bonuses

local floor = math.floor

local get_building_details = Buildings.get

local has_power = Subentities.has_power
local set_effects = Effects.set

local evaluate_workforce = Workforce.evaluate

---------------------------------------------------------------------------------------------------
-- << lua state lifecycle stuff >>

local function set_locals()
    storage = _ENV.storage
    caste_bonuses = storage.caste_bonuses
    Entity.caste_bonuses = caste_bonuses
end

function Entity.init()
    set_locals()
    storage.active_animal_farms = 0
    storage.active_machine_count = 0
end

function Entity.load()
    set_locals()
end

---------------------------------------------------------------------------------------------------
-- << general helper functions >>

--- Converts a performance value (0-1+) to a speed bonus percentage.
--- @param performance number
--- @return integer
local function get_speed_from_performance(performance)
    return floor(100 * (performance - 1))
end
Entity.get_speed_from_performance = get_speed_from_performance

--- Combines multiple percentage bonuses multiplicatively, returning the total bonus as an integer percentage.
--- @param ... number percentage bonuses
--- @return integer combined bonus
local function multiply_percentages(...)
    local ret = 1

    for _, v in pairs({...}) do
        ret = ret * (v / 100 + 1)
    end

    return floor((ret - 1) * 100)
end
Entity.multiply_percentages = multiply_percentages

--- Effective slot count of a per-target slot building (pruning station, tree tapper) at the given performance.
--- Performance is floored to the nearest 10% to damp tick-to-tick slot thrashing;
--- shared between the updaters and the details GUIs.
--- @param performance number
--- @param max_slots integer slots at 100% performance
--- @return integer
function Entity.effective_slots(performance, max_slots)
    return floor(max_slots * floor(performance * 10) / 10)
end

--- Performance below this is treated as a standstill instead of a very slow crawl.
--- The value is nudged down a bit so that a performance of exactly 0.05 still counts as active.
local MINIMUM_PERFORMANCE = 0.049999
Entity.MINIMUM_PERFORMANCE = MINIMUM_PERFORMANCE

--- Status of a script-driven building that stands still because it has (almost) no workers.
local no_workers_status = {
    diode = defines.entity_status_diode.red,
    label = {"sosciencity-custom-status.no-workers"}
}
Entity.no_workers_status = no_workers_status

--- Status of a script-driven building whose workers are too unhappy to work.
local unhappy_workers_status = {
    diode = defines.entity_status_diode.red,
    label = {"sosciencity-custom-status.unhappy-workers"}
}
Entity.unhappy_workers_status = unhappy_workers_status

--- Returns the status that belongs to the weakest of up to three performance factors, to name the reason a
--- building stands still. On a tie the earlier factor wins, so list the most telling one first.
--- Pairs instead of a table, so the updaters don't create garbage every update.
--- @param value1 number
--- @param status1 CustomEntityStatus
--- @param value2 number?
--- @param status2 CustomEntityStatus?
--- @param value3 number?
--- @param status3 CustomEntityStatus?
--- @return CustomEntityStatus
local function get_bottleneck_status(value1, status1, value2, status2, value3, status3)
    local value, status = value1, status1
    if value2 and value2 < value then
        value, status = value2, status2
    end
    if value3 and value3 < value then
        status = status3
    end
    return status
end
Entity.get_bottleneck_status = get_bottleneck_status

--- Returns the status of a building that stands still because a required module is missing.
--- @param module_name string item name of the module
--- @return CustomEntityStatus
function Entity.get_missing_module_status(module_name)
    return {
        diode = defines.entity_status_diode.red,
        label = {"sosciencity-custom-status.missing-module", prototypes.item[module_name].localised_name}
    }
end

local experience_definitions = RecipeExperience.values

--- Returns the experience bonus of the recipe the entry's crafting machine is running, or nil when the recipe
--- doesn't profit from experience (constants/recipe-experience.lua).
--- @param entry Entry
--- @return RecipeExperienceDefinition? definition
--- @return number count total production of the definition's item (the statistics show new production a tick later)
--- @return integer bonus in percent, rounded down
function Entity.get_recipe_experience(entry)
    local recipe = entry[EK.entity].get_recipe()
    if not recipe then
        return nil, 0, 0
    end

    local definition = experience_definitions[recipe.name]
    if not definition then
        return nil, 0, 0
    end

    local count = game.forces.player.get_item_production_statistics("nauvis").get_input_count(definition.item)
    return definition, count, floor(definition.bonus(count))
end

--- Sets the performance of a crafting machine entry, updating its active status and effects.
--- Deactivates the entity if performance is below MINIMUM_PERFORMANCE.
--- Owns the entity's custom status: while deactivated it shows **inactive_status** (the reason it stands still,
--- instead of "Disabled by script"), while working none. Something that sets its own status afterwards (the
--- maintenance breakdown) still can.
--- @param entry Entry
--- @param performance number 0-1+ performance factor
--- @param productivity integer? optional productivity bonus percentage
--- @param inactive_status CustomEntityStatus? the reason the machine stands still at too little performance
local function set_crafting_machine_performance(entry, performance, productivity, inactive_status)
    entry[EK.performance] = performance

    local entity = entry[EK.entity]

    local is_active = performance > MINIMUM_PERFORMANCE

    entry[EK.active] = is_active
    entity.disabled_by_script = not is_active
    Subentities.set_active(entry, is_active)

    entity.custom_status = (not is_active) and inactive_status or nil

    if is_active then
        set_effects(entry, {speed = get_speed_from_performance(performance), productivity = productivity})
    end
end
Entity.set_crafting_machine_performance = set_crafting_machine_performance

--- Returns the maintenance performance multiplier based on the clockwork caste bonus.
--- @return number
local function get_maintenance_performance()
    return 1 + caste_bonuses[Type.clockwork] / 100
end
Entity.get_maintenance_performance = get_maintenance_performance

--- Sets the active-status for this building.
--- @param entry Entry
--- @param active boolean
--- @param inactive_custom_status CustomEntityStatus?
local function set_active(entry, active, inactive_custom_status)
    local stored = entry[EK.active]
    if stored ~= active then
        entry[EK.active] = active
        entry[EK.entity].disabled_by_script = not active
        Subentities.set_active(entry, active)

        if active == false then
            entry[EK.entity].custom_status = inactive_custom_status
        else
            entry[EK.entity].custom_status = nil
        end
    end
end
Entity.set_active = set_active

--- Visible status used when a machine is in the broken-down state due to insufficient maintenance.
local broken_status = {
    diode = defines.entity_status_diode.red,
    label = {"sosciencity-custom-status.maintenance-broken-down"}
}
Entity.broken_status = broken_status

--- Sets or clears the breakdown state: active flag, status label, and warning sprite.
--- @param entry Entry
--- @param is_broken boolean
local function set_breakdown_state(entry, is_broken)
    set_active(entry, not is_broken, is_broken and broken_status or nil)
    entry[EK.broken_down] = is_broken or nil
    if is_broken then
        Subentities.add_common_sprite(entry, RenderingType.breakdown_warning)
    else
        Subentities.remove_common_sprite(entry, RenderingType.breakdown_warning)
    end
end
Entity.set_breakdown_state = set_breakdown_state

-- Breakdowns rotate through 100 phases, one step per cycle. Each machine has a fixed offset into
-- that rotation: its area (in steps of BREAKDOWN_LOCATION_CHUNK_SIZE tiles) gives the regional part,
-- so the mechanics visibly work through the factory area by area, and a hash of the unit number
-- spreads the machines of one area over BREAKDOWN_LOCAL_JITTER phases.
-- The jitter caps how much of one area is down at once: at -N% about N / BREAKDOWN_LOCAL_JITTER
-- of an area's machines are broken while the breakdown passes through it (10 gave over 60% at -6%).
local BREAKDOWN_CYCLE_LENGTH = 10 * Time.second
local BREAKDOWN_PHASE_COUNT = 100
local BREAKDOWN_LOCAL_JITTER = 30
local BREAKDOWN_LOCATION_CHUNK_SIZE = 16
-- prime, so consecutive unit numbers spread over all jitter values instead of forming stripes
local BREAKDOWN_HASH_MULTIPLIER = 7919

--- Fixed offset of a machine in the breakdown rotation.
--- @param unit_number integer
--- @param position MapPosition
--- @return integer offset in [0, BREAKDOWN_PHASE_COUNT)
local function get_breakdown_offset(unit_number, position)
    return ((unit_number * BREAKDOWN_HASH_MULTIPLIER) % BREAKDOWN_LOCAL_JITTER
        + floor(position.x / BREAKDOWN_LOCATION_CHUNK_SIZE)
        + floor(position.y / BREAKDOWN_LOCATION_CHUNK_SIZE)) % BREAKDOWN_PHASE_COUNT
end
Entity.get_breakdown_offset = get_breakdown_offset

--- Current phase of the entry in the breakdown rotation. Machines with a phase below the
--- breakdown threshold (the negated clockwork bonus) are broken.
--- @param entry Entry
--- @return integer phase in [0, BREAKDOWN_PHASE_COUNT)
local function get_breakdown_phase(entry)
    local entity = entry[EK.entity]
    local time_index = floor(game.tick / BREAKDOWN_CYCLE_LENGTH)
    return (get_breakdown_offset(entity.unit_number, entity.position) + time_index) % BREAKDOWN_PHASE_COUNT
end
Entity.get_breakdown_phase = get_breakdown_phase

--- Verdict for whether the entry is currently in the broken-down phase due to insufficient
--- clockwork maintenance. Pure: returns a boolean derived from clockwork_bonus, the entry's
--- phase, and game.tick.
--- @param entry Entry
--- @return boolean is_broken
local function get_breakdown_state(entry)
    local clockwork_bonus = caste_bonuses[Type.clockwork]
    if clockwork_bonus >= 0 then
        return false
    end

    return get_breakdown_phase(entry) < -clockwork_bonus
end
Entity.get_breakdown_state = get_breakdown_state

--- Generic check for whether a building is functional: has power and sufficient workforce.
--- Used as the default active check for entity types that don't implement their own.
--- @param entry Entry
--- @return boolean
local function is_active(entry)
    return has_power(entry) and evaluate_workforce(entry) > 0.999
end
Entity.check_is_active = is_active

---------------------------------------------------------------------------------------------------
-- << circuit stuff >>

local circuit_wires = {defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green}
Entity.circuit_wires = circuit_wires

local caste_signals = {
    [Type.clockwork] = {type = "virtual", name = "signal-clockwork"},
    [Type.orchid] = {type = "virtual", name = "signal-orchid"},
    [Type.gunfire] = {type = "virtual", name = "signal-gunfire"},
    [Type.ember] = {type = "virtual", name = "signal-ember"},
    [Type.foundry] = {type = "virtual", name = "signal-foundry"},
    [Type.gleam] = {type = "virtual", name = "signal-gleam"},
    [Type.aurora] = {type = "virtual", name = "signal-aurora"},
    [Type.plasma] = {type = "virtual", name = "signal-plasma"}
}
Entity.caste_signals = caste_signals

---------------------------------------------------------------------------------------------------
-- << interface for other classes >>

--- Returns whether the entry is active, checking the cached value first and falling back to the generic check.
--- For use by other classes (Inhabitants, Inventories, GUIs) to query an entry's functional status.
--- @param entry Entry
--- @return boolean
function Entity.is_active(entry)
    return entry[EK.active] or is_active(entry)
end

---------------------------------------------------------------------------------------------------
-- << active machines logic >>

local active_time_threshold = 2 * Time.minute

--- Initializes the active machine tracking fields for an entry.
--- @param entry Entry
local function create_active_machine_status(entry)
    entry[EK.last_time_active] = -active_time_threshold
end
Entity.create_active_machine_status = create_active_machine_status

--- Updates whether this machine counts as recently active for the maintenance mechanic.
--- Increments/decrements the global active_machine_count accordingly.
--- @param entry Entry
local function update_active_machine_status(entry)
    local entity = entry[EK.entity]
    if entity.status == defines.entity_status.working then
        entry[EK.last_time_active] = game.tick
    end

    local was_active_before = entry[EK.active_machine_status]
    local is_active_now = (game.tick - entry[EK.last_time_active]) < active_time_threshold

    if not was_active_before and is_active_now then
        storage.active_machine_count = storage.active_machine_count + 1
    elseif was_active_before and not is_active_now then
        storage.active_machine_count = storage.active_machine_count - 1
    end

    entry[EK.active_machine_status] = is_active_now
end
Entity.update_active_machine_status = update_active_machine_status

--- Decrements the global active_machine_count if this entry was active. Call on destruction.
--- @param entry Entry
local function remove_active_machine_status(entry)
    if entry[EK.active_machine_status] then
        storage.active_machine_count = storage.active_machine_count - 1
    end
end
Entity.remove_active_machine_status = remove_active_machine_status

---------------------------------------------------------------------------------------------------
-- << shared utilities >>

--- Counts the water tiles in range of the given entity, without any caching.
--- @param entity LuaEntity
--- @param range number
--- @return integer
function Entity.count_water_tiles(entity, range)
    local area = Utils.get_range_bounding_box(entity.position, range)
    return entity.surface.count_tiles_filtered {area = area, collision_mask = "water_tile"}
end

--- Returns the number of water tiles in the building's area, using a cached value when the tile layout hasn't changed.
--- @param entry Entry
--- @param building_details table
--- @return integer
function Entity.get_water_tiles(entry, building_details)
    local cached_value = entry[EK.water_tiles]
    if not cached_value or storage.last_tile_update > entry[EK.last_update] then
        local entity = entry[EK.entity]
        local water_tiles = Entity.count_water_tiles(entity, building_details.range)

        entry[EK.water_tiles] = water_tiles
        return water_tiles
    else
        return cached_value
    end
end

--- Manipulates the spoil_ticks of all Food item stacks in the given inventory to simulate a slower spoil rate.
--- @param inventory LuaInventory
--- @param delta_ticks integer
--- @param percentage number
function Entity.delay_food_spoilage(inventory, delta_ticks, percentage)
    for i = 1, #inventory do
        local item_stack = inventory[i]

        if not item_stack.valid_for_read then
            goto continue
        end

        local food_definition = Food.values[item_stack.name]
        if not food_definition then
            goto continue
        end

        local spoil_tick = item_stack.spoil_tick
        if spoil_tick == 0 then
            goto continue
        end

        local max_allowed_tick = game.tick + food_definition.max_spoil[item_stack.quality.name]

        item_stack.spoil_tick = math.min(spoil_tick + Utils.round(delta_ticks * percentage), max_allowed_tick)

        ::continue::
    end
end

---------------------------------------------------------------------------------------------------
-- << performance report builder registry >>

local report_builder_lookup = {}

--- Registers a function that builds a performance report for the given type on demand.
--- @param _type Type
--- @param fn function receives entry, returns a report table {effects, results}
function Entity.set_performance_report_builder(_type, fn)
    Tirislib.Utils.desync_protection()
    if report_builder_lookup[_type] then
        error("Duplicate performance_report_builder registration for type " .. tostring(_type))
    end
    report_builder_lookup[_type] = fn
end

--- Builds and returns a performance report for the given entry, or nil if no builder is registered.
--- @param entry Entry
--- @return table?
function Entity.build_performance_report(entry)
    local fn = report_builder_lookup[entry[EK.type]]
    return fn and fn(entry)
end

--- Returns whether the given type has a registered performance report builder.
--- @param _type Type
--- @return boolean
function Entity.has_performance_report_builder(_type)
    return report_builder_lookup[_type] ~= nil
end

---------------------------------------------------------------------------------------------------
-- << site report builder registry >>
-- A site report tells the player how well a building's location suits it, right when they place the
-- building or a ghost of it. Only for buildings whose performance depends on their surroundings.

local site_report_builder_lookup = {}

--- Registers a function that describes the site of a building of the given type.
--- @param _type Type
--- @param fn function receives the LuaEntity (real or ghost, not registered yet) and its building details,
--- returns an array of lines {caption = LocalisedString, ok = boolean}
function Entity.set_site_report_builder(_type, fn)
    Tirislib.Utils.desync_protection()
    if site_report_builder_lookup[_type] then
        error("Duplicate site_report_builder registration for type " .. tostring(_type))
    end
    site_report_builder_lookup[_type] = fn
end

--- Returns whether buildings of the given type get a site report.
--- @param _type Type
--- @return boolean
function Entity.has_site_report_builder(_type)
    return site_report_builder_lookup[_type] ~= nil
end

--- Builds the site report for the given entity, or returns nil if its building doesn't get one.
--- @param entity LuaEntity real entity or ghost
--- @param name string name of the building, the ghost_name for ghosts
--- @return table?
function Entity.build_site_report(entity, name)
    local building_details = Buildings.get_by_name(name)
    local fn = building_details.type and site_report_builder_lookup[building_details.type]
    return fn and fn(entity, building_details)
end

--- Site report line about the free workers of fitting castes whose houses reach the entity.
--- @param entity LuaEntity
--- @param building_details table
--- @return table
function Entity.build_workforce_site_line(entity, building_details)
    local workforce = building_details.workforce
    local available = Workforce.count_employable_in_reach(entity, workforce.castes)
    return {
        caption = {"sosciencity.site-workers", available, workforce.count},
        ok = available >= workforce.count
    }
end

--- Site report line about the buildings of the same type in range.
--- @param entity LuaEntity
--- @param building_details table
--- @return table
function Entity.build_competition_site_line(entity, building_details)
    local count = Neighborhood.count_potential_neighbors(entity, building_details.type, building_details.range)
    return {
        caption = {"sosciencity.site-competition", count},
        ok = count == 0
    }
end

return Entity
