local EK = require("enums.entry-key")

local Buildings = require("constants.buildings")

local Register = require("classes.register")
local Subentities = require("classes.subentities")

--- Sprites and animations on top of buildings that change with the daytime of their surface
--- (DaytimeVisualisationDefinition in constants/buildings.lua).
--- All buildings of one kind on a surface show the same variant. Script-drawn animations take their frame from the
--- game tick, so animated ones stay in sync as well.
local DaytimeVisualisation = {}

local update_visualisation = Subentities.update_daytime_visualisation
local get_subtbl = Tirislib.Tables.get_subtbl
local floor = math.floor

--- building name -> DaytimeVisualisationDefinition
local visualisations = {}
--- interval -> names of the buildings checked on it
local names_by_interval = {}
--- The ticks DaytimeVisualisation.update needs to run on (script.on_nth_tick).
DaytimeVisualisation.intervals = {}

for name, details in pairs(Buildings.values) do
    local visualisation = details.daytime_visualisation
    if visualisation then
        visualisations[name] = visualisation

        local interval = visualisation.interval
        local names = names_by_interval[interval]
        if not names then
            names = {}
            names_by_interval[interval] = names
            DaytimeVisualisation.intervals[#DaytimeVisualisation.intervals + 1] = interval
        end
        names[#names + 1] = name
    end
end

--- surface index -> building name -> {variant = integer, reversed = boolean, buildings = unit_number-set}\
--- A state exists as long as there are buildings of its kind on its surface.
local states

local function set_locals()
    states = storage.daytime_visualisations
end

function DaytimeVisualisation.init()
    storage.daytime_visualisations = {}
    set_locals()
end

function DaytimeVisualisation.load()
    set_locals()
end

--- @param surface LuaSurface
--- @param visualisation DaytimeVisualisationDefinition
--- @return integer
local function variant_for_daytime(surface, visualisation)
    local count = visualisation.variants
    local variant = floor(surface.daytime * count) % count
    if visualisation.count_down then
        variant = (count - variant) % count
    end
    return variant
end

--- Moves the state to the variant of the surface's daytime. Wrapping around reverses a visualisation that covers
--- half a cycle.
--- @return boolean changed
local function advance(surface, state, visualisation)
    local variant = variant_for_daytime(surface, visualisation)
    if variant == state.variant then
        return false
    end

    local wrapped
    if visualisation.count_down then
        wrapped = variant > state.variant
    else
        wrapped = variant < state.variant
    end
    if wrapped and visualisation.half_cycle_offset then
        state.reversed = not state.reversed
    end

    state.variant = variant
    return true
end

local function draw(entry, visualisation, state)
    local offset = state.reversed and visualisation.half_cycle_offset or 0
    update_visualisation(entry, visualisation, state.variant, offset)
end

local function on_creation(entry)
    local name = entry[EK.name]
    local visualisation = visualisations[name]
    if not visualisation then
        return
    end

    local surface = entry[EK.entity].surface
    local by_name = get_subtbl(states, surface.index)
    local state = by_name[name]
    if not state then
        state = {variant = variant_for_daytime(surface, visualisation), reversed = false, buildings = {}}
        by_name[name] = state
    end

    state.buildings[entry[EK.unit_number]] = true
    draw(entry, visualisation, state)
end
Register.add_any_creation_handler(on_creation)

local function on_destruction(entry)
    local name = entry[EK.name]
    if not visualisations[name] then
        return
    end

    -- the entity can already be invalid, so the surface is unknown
    local unit_number = entry[EK.unit_number]
    for surface_index, by_name in pairs(states) do
        local state = by_name[name]
        if state and state.buildings[unit_number] then
            state.buildings[unit_number] = nil
            if next(state.buildings) == nil then
                by_name[name] = nil
                if next(by_name) == nil then
                    states[surface_index] = nil
                end
            end
            return
        end
    end
end
Register.add_any_destruction_handler(on_destruction)

--- Moves the visualisations checked on this interval to the daytime of their surfaces.
--- @param event NthTickEventData
function DaytimeVisualisation.update(event)
    for _, name in pairs(names_by_interval[event.nth_tick]) do
        local visualisation = visualisations[name]

        for surface_index, by_name in pairs(states) do
            local state = by_name[name]
            if state and advance(game.get_surface(surface_index), state, visualisation) then
                for unit_number in pairs(state.buildings) do
                    local entry = Register.try_get(unit_number)
                    if entry then
                        draw(entry, visualisation, state)
                    end
                end
            end
        end
    end
end

return DaytimeVisualisation
