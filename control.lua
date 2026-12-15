---------------------------------------------------------------------------------------------------
-- << helper functions >>

require("tirislib.init")

---------------------------------------------------------------------------------------------------
-- << enums, constants >>

local EK = require("enums.entry-key")
local DeconstructionCause = require("enums.deconstruction-cause")
local Building = require("constants.buildings")
local Housing = require("constants.housing")
local Castes = require("constants.castes")
local Food = require("constants.food")
local DrinkingWater = require("constants.drinking-water")

---------------------------------------------------------------------------------------------------
-- << constants >>

local Types = require("constants.types")

---------------------------------------------------------------------------------------------------
-- << classes >>
-- Every module that does something at load time (registers handlers, or gets init/load calls below), in load
-- order. Pure libraries aren't listed: the files that use them require them.

local Events = require("classes.events")
local DevMode = require("classes.dev-mode")

local Scheduler = require("classes.scheduler")
local Register = require("classes.register")
local Technologies = require("classes.technologies")
local Neighborhood = require("classes.neighborhood")
local Statistics = require("classes.statistics")
local Communication = require("classes.communication")
local Visualisation = require("classes.visualisation")
local DaytimeVisualisation = require("classes.daytime-visualisation")
local Consumption = require("classes.consumption")
local Inhabitants = require("classes.inhabitants")
-- parts of the Inhabitants class; they add their functions to it
require("classes.inhabitants.castes")
require("classes.inhabitants.housing-environment")
require("classes.inhabitants.housing-needs")
require("classes.inhabitants.healthcare")
require("classes.inhabitants.housing-management")
require("classes.inhabitants.homelessness")
require("classes.inhabitants.housing-update")
require("classes.inhabitants.housing-lifecycle")
require("classes.inhabitants.housing-upgrades")
require("classes.inhabitants.empty-housing")
require("classes.inhabitants.housing-redistribution")
require("classes.inhabitants.workforce")
require("classes.auto-names")
local Entity = require("classes.entity")
-- per-type entity logic; the files hook themselves into Register on load
require("classes.entities.machines")
require("classes.entities.animal-farm")
local CasteEducation = require("classes.entities.caste-education")
require("classes.entities.city-combinator")
require("classes.entities.composter")
require("classes.entities.dumpster")
require("classes.entities.cold-storage")
require("classes.entities.fertilization")
require("classes.entities.pruning")
require("classes.entities.tree-tapping")
require("classes.entities.apiary")
require("classes.entities.farm")
require("classes.entities.immigration-port")
require("classes.entities.kitchen")
require("classes.entities.manufactory")
require("classes.entities.nightclub")
require("classes.entities.social-observatory")
require("classes.entities.fishery")
require("classes.entities.hunting-hut")
require("classes.entities.salt-pond")
require("classes.entities.market")
require("classes.entities.hospital")
require("classes.entities.upbringing")
require("classes.entities.waste-dump")
require("classes.entities.water-distributer")
require("classes.entities.waterwell")
require("classes.entities.fishwhirl")
local Handcrafting = require("classes.handcrafting")
local Gui = require("classes.gui")
require("classes.guis.elements")
local CityInfo = require("classes.guis.city-info")
require("classes.guis.debug-widgets")
require("classes.guis.building-overview")
local CityView = require("classes.guis.city-view")
-- city view pages; they register themselves with CityView
require("classes.guis.city-view-pages.report-pages")
require("classes.guis.city-view-pages.buildings-pages")
require("classes.guis.city-view-pages.data-pages")
require("classes.guis.city-view-pages.caste-pages")
require("classes.guis.city-view-pages.howto-pages")
require("classes.guis.city-view-pages.charts-page")

-- dev tools, the category is hidden unless DevMode.is_active()
require("classes.guis.city-view-pages.balancing-pages")
require("classes.guis.city-view-pages.debug-pages")
require("classes.guis.city-view-pages.item-browser-page")
require("classes.guis.city-view-pages.recipe-balancing-page")
require("classes.guis.city-view-pages.housing-balancing-page")
require("classes.guis.city-view-pages.utility-sprite-browser")
require("classes.guis.details-view")
-- details views per entity type; they register themselves with DetailsView
require("classes.guis.entity-views.housing")
require("classes.guis.entity-views.hospital")
require("classes.guis.entity-views.upbringing-station")
require("classes.guis.entity-views.composter")
require("classes.guis.entity-views.farm")
require("classes.guis.entity-views.salt-pond")
require("classes.guis.entity-views.waterwell")
require("classes.guis.entity-views.market")
require("classes.guis.entity-views.water-distributer")
require("classes.guis.entity-views.kitchen-for-all")
require("classes.guis.entity-views.waste-dump")
require("classes.guis.entity-views.dumpster")
require("classes.guis.entity-views.immigration-port")
require("classes.guis.entity-views.fertilization-station")
require("classes.guis.entity-views.pruning-station")
require("classes.guis.entity-views.tree-tapper")
require("classes.guis.entity-views.apiary")
require("classes.guis.entity-views.cold-storage")
require("classes.guis.entity-views.nightclub")
require("classes.guis.entity-views.generic")
local TreePlanting = require("classes.tree-planting")

---------------------------------------------------------------------------------------------------
-- << remote interface >>

remote.add_interface("sosciencity", {
    --- Register or overwrite a food definition.
    --- @param name string Item name
    --- @param definition FoodDefinition Food definition table (same structure as constants/food.lua entries)
    register_food = function(name, definition)
        Food.values[name] = definition
    end,

    --- Register or overwrite a house definition.
    --- @param name string Entity name
    --- @param definition HouseDefinition House definition table (same structure as constants/housing.lua entries)
    register_house = function(name, definition)
        Housing.values[name] = definition
    end,

    --- Register or overwrite a drinking water definition.
    --- @param name string Fluid name
    --- @param definition DrinkingWaterDefinition Drinking water definition table (same structure as constants/drinking-water.lua entries)
    register_drinking_water = function(name, definition)
        DrinkingWater.values[name] = definition
    end,

    --- Register or overwrite a building definition.
    --- @param name string Entity name
    --- @param definition BuildingDefinition Building definition table (same structure as constants/buildings.lua entries)
    register_building = function(name, definition)
        Building.postprocess(definition)
        Building.values[name] = definition
    end
})

if DevMode.debug_mod_active then
    require("tests.tirislib.load-tests")
    require("tests.controlstage.load-tests")
    require("tests.integration.load-tests")
    require("tests.progression.load-tests")
    local IntegrationHelpers = require("tests.integration.helpers")

    --- Registers an on_nth_tick(1) driver that advances the cursor each tick.
    --- Deregisters itself and calls on_done with the results string when the run completes.
    --- @param cursor table Cursor returned by Tirislib.Testing.start_multi_tick_run
    --- @param on_done function Called with the results string when all tests finish
    local function drive_multi_tick_run(cursor, on_done)
        script.on_nth_tick(1, function()
            if cursor.tick() then
                script.on_nth_tick(1, nil)
                on_done(cursor.get_results())
            end
        end)
    end

    --- Prints a warning and returns true if a multi-tick run is already in progress.
    --- Use as an early-return guard at the top of each test command handler.
    --- @param player_index integer
    --- @return boolean blocked
    local function guard_no_active_run(player_index)
        if Tirislib.Testing.is_multi_tick_run_active() then
            game.get_player(player_index).print("A test run is already in progress.")
            return true
        end
        return false
    end

    commands.add_command(
        "sosciencity-tests",
        "",
        function(input)
            if guard_no_active_run(input.player_index) then return end
            local group = input.parameter
            local filter = group
                and function(tc) return tc.groups[group] end
                or function(tc) return not tc.groups["integration"] end
            local cursor = Tirislib.Testing.start_multi_tick_run(filter)
            drive_multi_tick_run(cursor, function(results)
                game.print(results)
                log(results)
                helpers.write_file("test-results.txt", results)
            end)
        end
    )

    commands.add_command(
        "sosciencity-integration-tests",
        "",
        function(input)
            if guard_no_active_run(input.player_index) then return end
            local group = input.parameter
            local filter = group
                and function(tc) return tc.groups[group] end
                or function(tc) return tc.groups["integration"] end
            local cursor = Tirislib.Testing.start_multi_tick_run(filter)
            drive_multi_tick_run(cursor, function(results)
                game.print(results)
                log(results)
                helpers.write_file("test-results.txt", results)
                IntegrationHelpers.delete_test_surfaces()
            end)
        end
    )

    remote.add_interface("sosciencity_tests", {
        run = function()
            if Tirislib.Testing.is_multi_tick_run_active() then
                log("A test run is already in progress.")
                return
            end
            local cursor = Tirislib.Testing.start_multi_tick_run(nil)
            drive_multi_tick_run(cursor, function(results)
                log(results)
                helpers.write_file("test-results.txt", results)
                IntegrationHelpers.delete_test_surfaces()
            end)
        end
    })
end

--[[
    Data this script stores in storage
    --------------------------------
    storage.last_entity_update: tick
    storage.last_tile_update: tick
]]
---------------------------------------------------------------------------------------------------
-- local all the frequently called functions for miniscule performance gains

local storage

local ease_fear = Inhabitants.ease_fear

local get_entity_type = Types.get_entity_type

local try_get_entry = Register.try_get
local remove_entity = Register.remove_entity
local remove_entry = Register.remove_entry
local add_to_register = Register.add
local update_entities = Register.entity_update_cycle
local on_settings_pasted = Register.on_settings_pasted

local on_technology_finished = Technologies.finished

local update_inhabitants = Inhabitants.update
local update_gui = Gui.update_guis
local update_scheduler = Scheduler.update
local update_statistics = Statistics.update
local update_communication = Communication.update
local update_technologies = Technologies.update

local create_mouseover_highlights = Visualisation.create_mouseover_highlights
local remove_mouseover_highlights = Visualisation.remove_mouseover_highlights

---------------------------------------------------------------------------------------------------
-- << event handler functions >>

local function update_cycle()
    local current_tick = game.tick

    ease_fear(current_tick)
    update_scheduler(current_tick)
    update_inhabitants(current_tick)
    update_entities(current_tick)
    update_technologies()

    update_gui()

    update_statistics(current_tick)
    update_communication(current_tick)

    storage.last_update = current_tick
end

local function update_settings(event)
    storage.updates_per_cycle = settings.global["sosciencity-entity-updates-per-cycle"].value

    storage.maintenance_enabled = settings.global["sosciencity-penalty-module"].value
    storage.starting_clockwork_points = settings.global["sosciencity-start-clockwork-points"].value

    storage.tiriscef = settings.global["sosciencity-allow-tiriscef"].value
    storage.tiriscef_banter = settings.global["sosciencity-allow-tiriscef-banter"].value

    storage.auto_naming_enabled = settings.global["sosciencity-auto-naming"].value

    Communication.settings_update()

    DevMode.update_record()
    if event and DevMode.is_setting_change(event) then
        Gui.rebuild_open_views()
    end
end

local function set_locals()
    storage = _ENV.storage
end

local function on_load()
    set_locals()

    Scheduler.load()
    Neighborhood.load()
    Technologies.load()
    Register.load()
    Consumption.load()
    Inhabitants.load()
    Gui.load()
    Statistics.load()
    Communication.load()
    Visualisation.load()
    DaytimeVisualisation.load()
    Entity.load()
end

local function init()
    storage = _ENV.storage
    storage.version = script.active_mods["sosciencity"]

    storage.last_entity_update = -1
    storage.last_tile_update = -1

    Scheduler.init()
    Neighborhood.init()
    Technologies.init()
    Register.init()
    Consumption.init()
    Inhabitants.init()
    Gui.init()
    Statistics.init()
    Communication.init()
    Visualisation.init()
    DaytimeVisualisation.init()
    Entity.init()
    Handcrafting.init()

    update_settings()

    storage.last_update = game.tick

    on_load()

    Events.run_on_init_handlers()
end

--- Shows the player how well the site suits the building they just placed, as a real building or a ghost.
--- Runs before the building is registered, so it doesn't count itself.
--- @param entity LuaEntity
--- @param player_index integer
local function show_site_report(entity, player_index)
    local name = entity.type == "entity-ghost" and entity.ghost_name or entity.name
    local lines = Entity.build_site_report(entity, name)
    if lines then
        Visualisation.show_site_report(game.get_player(player_index), entity, lines)
    end
end

local function on_entity_built(event)
    storage.last_entity_update = game.tick

    local entity = event.entity

    if not entity or not entity.valid then
        return
    end

    -- If more handlers for ghosts or specific entity names arise, 
    -- then we should add a handler-register pattern to the Register class for those.
    -- For now these 2 are fine I guess.

    if event.player_index then
        show_site_report(entity, event.player_index)
    end

    if entity.type == "entity-ghost" then
        Inhabitants.on_house_ghost_placed(entity, event)
        return
    end

    -- Tree sapling marker: immediately swap for a random natural tree
    if entity.name == "sosciencity-tree-sapling" then
        TreePlanting.on_sapling_placed(entity, event)
        return
    end

    local entity_type = get_entity_type(entity)

    add_to_register(entity, entity_type, event)
end

local function on_clone_built(event)
    storage.last_entity_update = game.tick

    local destination = event.destination

    if not destination or not destination.valid then
        return
    end

    Register.add_or_clone(event.source, destination, event)
end

local function on_entity_removed(event)
    storage.last_entity_update = game.tick

    local entity = event.entity -- all removement events use 'entity' as key
    if not entity.valid then
        return
    end

    remove_entity(entity)
end

local function on_entity_died(event)
    storage.last_entity_update = game.tick

    local entity = event.entity

    if not entity.valid then
        return
    end

    local entry = try_get_entry(entity.unit_number)
    if entry then
        remove_entry(entry, DeconstructionCause.destroyed, event)
    end
end

local function on_surface_removed(event)
    storage.last_entity_update = game.tick
    Register.remove_entries_on_surface(event.surface_index, DeconstructionCause.surface_removed)
end

local function on_chunks_removed(event)
    storage.last_entity_update = game.tick
    Register.remove_entries_on_surface(event.surface_index, DeconstructionCause.surface_removed, event.positions)
end

local function on_entity_mined(event)
    storage.last_entity_update = game.tick

    local entity = event.entity
    if not entity.valid then
        return
    end

    local unit_number = entity.unit_number
    local entry = try_get_entry(unit_number)
    if entry then
        remove_entry(entry, DeconstructionCause.mined, event)
    end

end

local function on_entity_settings_pasted(event)
    local source = event.source
    local destination = event.destination

    if not source.valid or not destination.valid then
        return
    end

    local source_entry = try_get_entry(source.unit_number)
    local destination_entry = try_get_entry(destination.unit_number)

    if not source_entry or not destination_entry then
        return
    end

    local source_type = source_entry[EK.type]
    local destination_type = destination_entry[EK.type]

    on_settings_pasted(source_type, source_entry, destination_type, destination_entry, event)
end

local function on_configuration_change()
    -- Compare the stored version number with the loaded version to detect a mod update
    if script.active_mods["sosciencity"] ~= storage.version then
        local old_version = storage.version
        storage.version = script.active_mods["sosciencity"]

        Communication.say("tiriscef.", "migration1")
        Communication.say("tiriscef.", "migration2")

        local version_notes = {}

        for version, note in pairs(version_notes) do
            if Tirislib.Utils.version_is_smaller_than(old_version, version) then
                game.print(string.format("Version %s Info: %s", version, note))
            end
        end

        -- Reset recipes and techs in case I changed something.
        -- I do that a lot and don't want to forget a migration file.
        for _, force in pairs(game.forces) do
            force.reset_recipes()
            force.reset_technologies()
            force.reset_technology_effects()
        end

        Gui.reset_guis()

        -- Initialise group-based update cycle storage (replaces storage.last_index).
        storage.register_by_group = storage.register_by_group or {}
        storage.last_index_per_group = storage.last_index_per_group or {}
        storage.ever_had_type = storage.ever_had_type or {}
        storage.last_index = nil
        if not storage.transport_eligible_houses then
            storage.transport_eligible_houses = Tirislib.LazyLuaq.from(Castes.all)
                :select(function(caste) return {}, caste.type end)
                :to_table()
        end
        Register.load()
        -- refilled by the rebuild below
        DaytimeVisualisation.init()
        Inhabitants.migrate_immunities()

        Register.rebuild_all()

        Technologies.init()

        -- don't know why, but the migration script doesn't activate for some saves
        -- TODO: remove this after some updates maybe
        storage.active_machine_count = storage.active_machine_count or 0
        storage.placement_settings = storage.placement_settings or {}

        -- Phase 1 of housing comfort rework: set current_comfort from old fixed comfort values
        if old_version and Tirislib.Utils.version_is_smaller_than(old_version, "0.2.2") then
            local housing_values = Housing.values
            for _, entry in pairs(storage.register) do
                local house = housing_values[entry[EK.name]]
                if house then
                    entry[EK.current_comfort] = house.comfort
                end
            end
        end

        -- Phase 2: initialise target_comfort for existing saves
        if old_version and Tirislib.Utils.version_is_smaller_than(old_version, "0.2.3") then
            for _, entry in pairs(storage.register) do
                if Housing.values[entry[EK.name]] then
                    entry[EK.target_comfort] = entry[EK.current_comfort] or 0
                end
            end
        end
    end

    Statistics.migrate()
    Communication.migrate()

    -- settings added in an update don't fire on_runtime_mod_setting_changed, so read them all again
    update_settings()
end

local function on_player_created(event)
    local index = event.player_index
    local player = game.get_player(index)

    Gui.create_guis(player)

    Communication.say_welcome(player)
end

local function on_research_finished(event)
    on_technology_finished(event.research.name)
end

local function on_selection_changed(event)
    local index = event.player_index
    local player = game.get_player(index)
    local selected_entity = player.selected

    remove_mouseover_highlights(index)

    if selected_entity then
        create_mouseover_highlights(index, selected_entity)
    end
end

local function on_tile_update()
    -- just notes the tick of the last tile-change
    -- this allows me to expensively update tile information only when it's necessary
    storage.last_tile_update = game.tick
end

local train_types =
    Tirislib.Arrays.to_lookup {
    "locomotive",
    "artillery-wagon",
    "cargo-wagon",
    "fluid-wagon"
}

local function on_player_died(event)
    local causing_entity = event.cause

    if not causing_entity then
        return
    end

    if train_types[causing_entity.type] then
        Communication.player_got_run_over()
    end
end

local on_handcrafting = Handcrafting.on_craft

local function on_player_crafted(event)
    local player_id = event.player_index
    local name = event.recipe.name
    on_handcrafting(player_id, name)
end

local on_handcrafting_queue = Handcrafting.on_queued

local function on_player_queued_craft(event)
    local player_id = event.player_index
    local name = event.recipe.name
    local count = event.queued_count
    on_handcrafting_queue(player_id, name, count)
end

local function on_player_setup_blueprint(event)
    local blueprint = event.stack or event.record
    if not blueprint then
        return
    end

    local entities = blueprint.get_blueprint_entities()
    if not entities then
        return
    end

    for index, blueprint_entity in pairs(entities) do
        local entity = event.surface.find_entity(blueprint_entity.name, blueprint_entity.position)
        if not entity then
            goto continue
        end

        local entry = try_get_entry(entity.unit_number)
        if not entry then
            goto continue
        end

        Register.on_blueprinted(entry, blueprint, index)

        ::continue::
    end
end

---------------------------------------------------------------------------------------------------
-- << event handler registration >>

-- initialisation
script.on_init(init)
script.on_load(on_load)
script.on_event(defines.events.on_runtime_mod_setting_changed, update_settings)

-- update function
script.on_nth_tick(10, update_cycle)
script.on_nth_tick(DaytimeVisualisation.intervals, DaytimeVisualisation.update)

-- placement
-- on_built_entity handles both real entities and house ghosts (tag injection)
script.on_event(defines.events.on_built_entity, on_entity_built)
-- robots and scripts only ever place real entities, so filter out ghosts for them
local filter = {{filter = "ghost", invert = true}}
script.on_event(defines.events.on_robot_built_entity, on_entity_built, filter)
script.on_event(defines.events.script_raised_built, on_entity_built, filter)
script.on_event(defines.events.script_raised_revive, on_entity_built, filter)
script.on_event(defines.events.on_entity_cloned, on_clone_built, filter)

-- removement
script.on_event(defines.events.on_player_mined_entity, on_entity_mined, filter)
script.on_event(defines.events.on_robot_mined_entity, on_entity_mined, filter)
script.on_event(defines.events.on_entity_died, on_entity_died, filter)
script.on_event(defines.events.script_raised_destroy, on_entity_removed, filter)
filter = nil

-- surfaces and chunks removing their entities without entity events
script.on_event(defines.events.on_pre_surface_deleted, on_surface_removed)
script.on_event(defines.events.on_pre_surface_cleared, on_surface_removed)
script.on_event(defines.events.on_pre_chunk_deleted, on_chunks_removed)

-- tile updates
script.on_event(defines.events.on_player_built_tile, on_tile_update)
script.on_event(defines.events.on_player_mined_tile, on_tile_update)
script.on_event(defines.events.on_robot_built_tile, on_tile_update)
script.on_event(defines.events.on_robot_mined_tile, on_tile_update)
script.on_event(defines.events.script_raised_set_tiles, on_tile_update)

-- copy-paste settings
script.on_event(defines.events.on_entity_settings_pasted, on_entity_settings_pasted)

-- mod update
script.on_configuration_changed(on_configuration_change)

-- player creation
script.on_event(defines.events.on_player_created, on_player_created)

--- Returns the name of the building the player holds in the cursor, as an item or as a ghost cursor.
--- @param player LuaPlayer
--- @return string?
local function get_held_building(player)
    local cursor = player.cursor_stack
    if cursor and cursor.valid_for_read then
        local place_result = cursor.prototype.place_result
        return place_result and place_result.name
    end

    local cursor_ghost = player.cursor_ghost
    if cursor_ghost then
        local place_result = cursor_ghost.name.place_result
        return place_result and place_result.name
    end
end

-- advanced placement mode: show/hide CityInfo placement controls when holding a house item
-- and the placement highlights when holding a building that cares about its site
local function on_cursor_stack_changed(event)
    local player = game.players[event.player_index]
    local cursor = player.cursor_stack
    local holding_house = cursor and cursor.valid_for_read and Housing.values[cursor.name]

    if holding_house then
        if not storage.placement_settings[event.player_index] then
            storage.placement_settings[event.player_index] = {target_comfort = 0, auto_assign_caste = nil}
        end
        CityInfo.set_placement_mode(player, true)
    else
        CityInfo.set_placement_mode(player, false)
    end

    Visualisation.update_placement_highlights(player, get_held_building(player))
end
script.on_event(defines.events.on_player_cursor_stack_changed, on_cursor_stack_changed)

-- gui events
script.on_event(defines.events.on_gui_opened, Gui.on_gui_opened)
script.on_event(defines.events.on_gui_closed, Gui.on_gui_closed)
script.on_event(defines.events.on_gui_click, Gui.on_gui_click)
script.on_event(defines.events.on_gui_checked_state_changed, Gui.on_gui_checked_state_changed)
script.on_event(defines.events.on_gui_value_changed, Gui.on_gui_value_changed)
script.on_event(defines.events.on_gui_confirmed, Gui.on_gui_confirmed)
script.on_event(defines.events.on_gui_text_changed, Gui.on_gui_text_changed)
script.on_event(defines.events.on_gui_elem_changed, Gui.on_gui_elem_changed)
script.on_event(defines.events.on_gui_selection_state_changed, Gui.on_gui_selection_state_changed)

-- research
script.on_event(defines.events.on_research_finished, on_research_finished)
script.on_event(defines.events.on_player_cheat_mode_enabled, Technologies.on_cheat_mode_enabled)

-- selection
script.on_event(defines.events.on_selected_entity_changed, on_selection_changed)

-- tragic player deaths
script.on_event(defines.events.on_player_died, on_player_died)

-- player crafts
script.on_event(defines.events.on_player_crafted_item, on_player_crafted)
script.on_event(defines.events.on_pre_player_crafted_item, on_player_queued_craft)

-- caste education: graduate students when an education recipe finishes crafting
for _, recipe in pairs(prototypes.recipe) do
    if recipe.on_crafted_event and CasteEducation.is_education_recipe(recipe) then
        script.on_event(recipe.on_crafted_event, CasteEducation.on_recipe_crafted)
    end
end

-- trigger events
script.on_event(defines.events.on_script_trigger_effect, Events.run_script_trigger_handler)

-- player creates a blueprint
script.on_event(defines.events.on_player_setup_blueprint, on_player_setup_blueprint)

-- forestry selection tool
script.on_event(defines.events.on_player_selected_area, TreePlanting.on_area_selected)
script.on_event(defines.events.on_player_alt_selected_area, TreePlanting.on_area_selected)

-- City View hotkey and shortcut bar button (prototypes/controls.lua)
script.on_event(
    "sosciencity-toggle-city-view",
    function(event)
        CityView.toggle(game.get_player(event.player_index))
    end
)
script.on_event(
    defines.events.on_lua_shortcut,
    function(event)
        if event.prototype_name == "sosciencity-city-view" then
            CityView.toggle(game.get_player(event.player_index))
        end
    end
)
