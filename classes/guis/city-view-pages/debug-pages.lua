--- Broadcast debug actions for the CityView - population/disease manipulation for testing.
--- Lives in the debug category, which is hidden unless DevMode.is_active().

---------------------------------------------------------------------------------------------------
-- << Constants >>
---------------------------------------------------------------------------------------------------

local EK = require("enums.entry-key")
local MoveCause = require("enums.move-cause")
local Castes = require("constants.castes")
local DevMode = require("classes.dev-mode")
local Gui = require("classes.gui")
local CityView = require("classes.guis.city-view")
local DebugWidgets = require("classes.guis.debug-widgets")
local Elements = require("classes.guis.elements")
local DiseaseGroup = require("classes.groups.disease-group")
local InhabitantGroup = require("classes.groups.inhabitant-group")
local Inhabitants = require("classes.inhabitants")
local Register = require("classes.register")

local CONTEXT = "debug-broadcast"
local HEALTHY = DiseaseGroup.HEALTHY

local shuffle = Tirislib.Arrays.shuffle

local CollapsibleSection = Elements.CollapsibleSection
local NumericTextField = Elements.NumericTextField

---------------------------------------------------------------------------------------------------
-- << UI builders >>
---------------------------------------------------------------------------------------------------

local function build_spawn_section(content, player_index)
    local section = CollapsibleSection.heading_1_compact(content, {"city-view.debug-spawn"}, {collapsed = false})

    local caste_row = DebugWidgets.labelled(section, "city-view.debug-spawn-caste")
    local caste_dd = caste_row.add {type = "drop-down", items = DebugWidgets.caste_items, selected_index = 1}
    Gui.register_element(caste_dd, CONTEXT, "spawn_caste", player_index)

    local count_row = DebugWidgets.labelled(section, "city-view.debug-spawn-count")
    local count_panel = NumericTextField.Panel.create(count_row, nil, {step = 1, min = 1, default = 1})
    Gui.register_element(count_panel["numeric_input"], CONTEXT, "spawn_count", player_index)

    local hhs_row = DebugWidgets.labelled(section, "city-view.debug-spawn-hhs")
    local happiness = NumericTextField.create(hhs_row)
    happiness.text = "10"
    Gui.register_element(happiness, CONTEXT, "spawn_happiness", player_index)
    local health = NumericTextField.create(hhs_row)
    health.text = "10"
    Gui.register_element(health, CONTEXT, "spawn_health", player_index)
    local sanity = NumericTextField.create(hhs_row)
    sanity.text = "10"
    Gui.register_element(sanity, CONTEXT, "spawn_sanity", player_index)

    local gender_dd, egg_dd = DebugWidgets.build_gender_picker(section, CONTEXT, "spawn_egg")
    Gui.register_element(gender_dd, CONTEXT, "spawn_gender", player_index)
    Gui.register_element(egg_dd, CONTEXT, "spawn_egg", player_index)

    local age_dd, age_value = DebugWidgets.build_age_picker(section, CONTEXT, "spawn_age_value")
    Gui.register_element(age_dd, CONTEXT, "spawn_age", player_index)
    Gui.register_element(age_value, CONTEXT, "spawn_age_value", player_index)

    section.add {
        type = "button",
        style = "red_button",
        caption = {"city-view.debug-spawn-go"},
        tooltip = {"city-view.debug-spawn-tooltip"},
        tags = {sosciencity_gui_event = "debug_spawn_go"}
    }
end

local function build_pins_section(content, player_index)
    local section = CollapsibleSection.heading_1_compact(content, {"city-view.debug-pins-city"}, {collapsed = false})
    local explanation = section.add {type = "label", caption = {"city-view.debug-pins-city-explanation"}}
    explanation.style.single_line = false
    DebugWidgets.build_pins(section, nil, player_index)
end

local function build_infect_section(content, player_index)
    local section = CollapsibleSection.heading_1_compact(content, {"city-view.debug-infect"}, {collapsed = false})

    local scope_dd, target_dd = DebugWidgets.build_scope_picker(section, CONTEXT, "infect_target")
    Gui.register_element(scope_dd, CONTEXT, "infect_scope", player_index)
    Gui.register_element(target_dd, CONTEXT, "infect_target", player_index)

    local count_row = DebugWidgets.labelled(section, "city-view.debug-infect-count")
    local count_field = NumericTextField.create(count_row, nil, {step = 1, min = 1, max = Inhabitants.get_population_count()})
    count_field.text = "1"
    Gui.register_element(count_field, CONTEXT, "infect_count", player_index)

    section.add {
        type = "button",
        style = "red_button",
        caption = {"city-view.debug-infect-go"},
        tooltip = {"city-view.debug-infect-tooltip"},
        tags = {sosciencity_gui_event = "debug_infect_go"}
    }
end

local function build_homelessness_section(content)
    local section = CollapsibleSection.heading_1_compact(content, {"city-view.debug-homelessness"}, {collapsed = false})
    section.add {
        type = "button",
        style = "red_button",
        caption = {"city-view.debug-homelessness-go"},
        tooltip = {"city-view.debug-homelessness-tooltip"},
        tags = {sosciencity_gui_event = "debug_homelessness_go"}
    }
end

---------------------------------------------------------------------------------------------------
-- << Action logic >>
---------------------------------------------------------------------------------------------------

local function read_numeric(element)
    return tonumber(element.text)
end

local function gather_diseaseable_entries()
    local entries = {}
    for _, caste in pairs(Castes.all) do
        for _, entry in Register.iterate_type(caste.type) do
            if entry[EK.diseases][HEALTHY] > 0 then
                entries[#entries + 1] = entry
            end
        end
    end
    return entries
end

local function apply_infection(entries, total, scope_idx, target_idx)
    local remaining = total
    local sickened_total = 0
    for _, entry in pairs(entries) do
        if remaining == 0 then break end
        local actually = DebugWidgets.apply_infection_to_entry(entry[EK.diseases], remaining, scope_idx, target_idx)
        remaining = remaining - actually
        sickened_total = sickened_total + actually
    end
    return sickened_total
end

---------------------------------------------------------------------------------------------------
-- << Event handlers >>
---------------------------------------------------------------------------------------------------

Gui.set_click_handler(
    "debug_spawn_go",
    function(event)
        local player = game.players[event.player_index]
        local caste_dd = Gui.get_element(CONTEXT, "spawn_caste", event.player_index)
        local count = read_numeric(Gui.get_element(CONTEXT, "spawn_count", event.player_index))
        local happiness = read_numeric(Gui.get_element(CONTEXT, "spawn_happiness", event.player_index))
        local health = read_numeric(Gui.get_element(CONTEXT, "spawn_health", event.player_index))
        local sanity = read_numeric(Gui.get_element(CONTEXT, "spawn_sanity", event.player_index))

        if not count or count < 1 or not happiness or not health or not sanity then
            player.print({"city-view.debug-invalid-count"})
            return
        end

        local gender_idx = Gui.get_element(CONTEXT, "spawn_gender", event.player_index).selected_index
        local egg_idx = Gui.get_element(CONTEXT, "spawn_egg", event.player_index).selected_index
        local age_dd = Gui.get_element(CONTEXT, "spawn_age", event.player_index)
        local age_idx = age_dd.selected_index
        local age_value = (age_idx == 3) and read_numeric(Gui.get_element(CONTEXT, "spawn_age_value", event.player_index)) or nil
        if age_idx == 3 and (not age_value or age_value < 0) then
            player.print({"city-view.debug-invalid-count"})
            return
        end

        local caste_id = DebugWidgets.caste_ids[caste_dd.selected_index]
        local genders = DebugWidgets.make_gender_group(gender_idx, egg_idx, count)
        local ages = DebugWidgets.make_age_group(age_idx, count, age_value)
        local group = InhabitantGroup.new(caste_id, count, happiness, health, sanity, nil, genders, ages)
        Inhabitants.add_to_city(group, MoveCause.immigration)
        player.print({"city-view.debug-spawn-done", count, Castes.values[caste_id].localised_name})
    end
)

Gui.set_click_handler(
    "debug_infect_go",
    function(event)
        local player = game.players[event.player_index]
        local scope_idx = Gui.get_element(CONTEXT, "infect_scope", event.player_index).selected_index
        local target_idx = Gui.get_element(CONTEXT, "infect_target", event.player_index).selected_index
        local count = read_numeric(Gui.get_element(CONTEXT, "infect_count", event.player_index))

        if not count or count < 1 then
            player.print({"city-view.debug-invalid-count"})
            return
        end

        local entries = gather_diseaseable_entries()
        if #entries == 0 then
            player.print({"city-view.debug-infect-noop"})
            return
        end

        shuffle(entries)
        local sickened = apply_infection(entries, count, scope_idx, target_idx)
        if sickened == 0 then
            player.print({"city-view.debug-infect-noop"})
        else
            player.print({"city-view.debug-infect-done", sickened, count})
        end
    end
)

Gui.set_click_handler(
    "debug_homelessness_go",
    function(event)
        Inhabitants.update_homelessness()
        game.players[event.player_index].print({"city-view.debug-homelessness-done"})
    end
)

---------------------------------------------------------------------------------------------------
-- << Page registration >>
---------------------------------------------------------------------------------------------------

CityView.add_page {
    name = "debug-broadcast",
    category = "debug",
    localised_name = {"city-view.debug-broadcast"},
    creator = function(container)
        local main_flow = container.add {type = "flow", direction = "vertical"}
        local first_activation = DevMode.get_first_activation()
        main_flow.add {
            type = "label",
            caption = first_activation and
                {"city-view.debug-dev-mode-record", Tirislib.Locales.display_time(first_activation)} or
                {"city-view.debug-dev-mode-record-never"}
        }
        build_pins_section(main_flow, container.player_index)
        build_spawn_section(main_flow, container.player_index)
        build_infect_section(main_flow, container.player_index)
        build_homelessness_section(main_flow)
    end
}
