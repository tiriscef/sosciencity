--- Shared debug GUI widgets: dropdown data, scope picker, gender/age pickers, pins, per-entry infect/cure primitives.
--- Consumed by both the city-view broadcast page (Surface 2) and the detail-view debug tabs (Surface 3).
--- Only shown when DevMode.is_active() (both consumers check it).

local EK = require("enums.entry-key")
local DiseaseCategory = require("enums.disease-category")
local DiseasedCause = require("enums.diseased-cause")
local RecoveryCause = require("enums.recovery-cause")
local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local InhabitantsConstants = require("constants.inhabitants")

local Gui = require("classes.gui")
local Elements = require("classes.guis.elements")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local GenderGroup = require("domain.groups.gender-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitants = require("classes.inhabitants")
local DebugPins = require("classes.inhabitants.debug-pins")
local Register = require("classes.register")

local random = math.random
local min = math.min
local floor = math.floor
local dice_rolls = Tirislib.Utils.dice_rolls
local Tables = Tirislib.Tables

local DebugWidgets = {}

---------------------------------------------------------------------------------------------------
-- << Shared dropdown data (built once at require-time, deterministic across players) >>
---------------------------------------------------------------------------------------------------

DebugWidgets.caste_ids = {}
DebugWidgets.caste_items = {}
for i, caste in pairs(Castes.all) do
    DebugWidgets.caste_ids[i] = caste.type
    DebugWidgets.caste_items[i] = caste.localised_name
end

DebugWidgets.disease_ids = {}
DebugWidgets.disease_items = {}
for id in pairs(Diseases.values) do
    DebugWidgets.disease_ids[#DebugWidgets.disease_ids + 1] = id
end
table.sort(DebugWidgets.disease_ids, function(a, b) return Diseases.values[a].name < Diseases.values[b].name end)
for i, id in pairs(DebugWidgets.disease_ids) do
    DebugWidgets.disease_items[i] = Diseases.values[id].localised_name
end

DebugWidgets.category_ids = {}
DebugWidgets.category_items = {}
for name, id in pairs(DiseaseCategory) do
    DebugWidgets.category_ids[#DebugWidgets.category_ids + 1] = id
    DebugWidgets.category_items[#DebugWidgets.category_items + 1] = {"city-view.debug-infect-cat-" .. name}
end

---------------------------------------------------------------------------------------------------
-- << Layout helper >>
---------------------------------------------------------------------------------------------------

--- Adds a labelled horizontal row to `parent` and returns it. Subsequent children of the row
--- appear to the right of the label.
--- @param parent LuaGuiElement
--- @param caption_key string locale key under [city-view]
--- @param stacked boolean?
--- @return LuaGuiElement row
function DebugWidgets.labelled(parent, caption_key, stacked)
    local row = parent.add {type = "flow", direction = stacked and "vertical" or "horizontal"}
    row.style.vertical_align = "center"
    if not stacked then
        row.style.horizontal_spacing = 6
    end
    row.add {type = "label", caption = {caption_key}}
    return row
end

---------------------------------------------------------------------------------------------------
-- << Scope picker widget >>
---------------------------------------------------------------------------------------------------

local SCOPE_ITEMS = {
    {"city-view.debug-infect-scope-specific"},
    {"city-view.debug-infect-scope-category"},
    {"city-view.debug-infect-scope-any"}
}

--- Builds a scope dropdown and a companion target dropdown. Returns both; the caller is responsible
--- for registering the target dropdown at `(target_context, target_key, player_id)` so the shared
--- selection-state handler can rewrite it when the scope changes.
--- @param parent LuaGuiElement container for the two rows (scope + target).
--- @param target_context any Gui.register_element context for the target dropdown.
--- @param target_key string Gui.register_element key for the target dropdown.
--- @return LuaGuiElement scope_dd
--- @return LuaGuiElement target_dd
function DebugWidgets.build_scope_picker(parent, target_context, target_key)
    local scope_row = DebugWidgets.labelled(parent, "city-view.debug-infect-scope")
    local scope_dd = scope_row.add {
        type = "drop-down",
        items = SCOPE_ITEMS,
        selected_index = 1,
        tags = {
            sosciencity_gui_event = "debug_scope_picker_changed",
            target_context = target_context,
            target_key = target_key
        }
    }

    local target_row = DebugWidgets.labelled(parent, "city-view.debug-infect-target")
    local target_dd = target_row.add {
        type = "drop-down",
        items = DebugWidgets.disease_items,
        selected_index = 1
    }

    return scope_dd, target_dd
end

Gui.set_selection_state_changed_handler(
    "debug_scope_picker_changed",
    function(event)
        local tags = event.element.tags
        local target_dd = Gui.get_element(tags.target_context, tags.target_key, event.player_index)
        if not target_dd then return end
        local scope_idx = event.element.selected_index
        if scope_idx == 1 then
            target_dd.items = DebugWidgets.disease_items
            target_dd.enabled = true
        elseif scope_idx == 2 then
            target_dd.items = DebugWidgets.category_items
            target_dd.enabled = true
        else
            target_dd.items = {{"city-view.debug-infect-any"}}
            target_dd.enabled = false
        end
        target_dd.selected_index = 1
    end
)

---------------------------------------------------------------------------------------------------
-- << Gender picker widget >>
---------------------------------------------------------------------------------------------------

local GENDER_ITEMS = {
    {"city-view.debug-spawn-gender-even"},
    {"city-view.debug-spawn-gender-agender"},
    {"city-view.debug-spawn-gender-fale"},
    {"city-view.debug-spawn-gender-pachin"},
    {"city-view.debug-spawn-gender-ga"},
    {"city-view.debug-spawn-gender-egg"}
}

local EGG_ENTRIES = {}
for name, data in pairs(InhabitantsConstants.egg_data) do
    EGG_ENTRIES[#EGG_ENTRIES + 1] = {name = name, genders = data.genders}
end

local EGG_DD_ITEMS = {}
for i, egg in pairs(EGG_ENTRIES) do
    EGG_DD_ITEMS[i] = egg.name -- the localised name is 'Huwan Egg' for each one. So we just use the prototype name instead
end

--- Builds a gender dropdown and a companion egg sub-dropdown on a single labelled row.
--- The egg sub-dropdown is disabled until "Egg-based" is selected in the gender dropdown.
--- Caller is responsible for registering both returned elements.
--- @param parent LuaGuiElement
--- @param egg_context any context for Gui.register_element for the egg dropdown
--- @param egg_key string key for Gui.register_element for the egg dropdown
--- @return LuaGuiElement gender_dd
--- @return LuaGuiElement egg_dd
function DebugWidgets.build_gender_picker(parent, egg_context, egg_key, stacked)
    if stacked then
        parent.add {type = "label", caption = {"city-view.debug-spawn-gender"}}
        local gender_dd = parent.add {
            type = "drop-down",
            items = GENDER_ITEMS,
            selected_index = 1,
            tags = {
                sosciencity_gui_event = "debug_gender_picker_changed",
                egg_context = egg_context,
                egg_key = egg_key
            }
        }
        local egg_dd = parent.add {type = "drop-down", items = EGG_DD_ITEMS, selected_index = 1, enabled = false}
        return gender_dd, egg_dd
    end
    local row = DebugWidgets.labelled(parent, "city-view.debug-spawn-gender")
    local gender_dd = row.add {
        type = "drop-down",
        items = GENDER_ITEMS,
        selected_index = 1,
        tags = {
            sosciencity_gui_event = "debug_gender_picker_changed",
            egg_context = egg_context,
            egg_key = egg_key
        }
    }
    local egg_dd = row.add {type = "drop-down", items = EGG_DD_ITEMS, selected_index = 1, enabled = false}
    return gender_dd, egg_dd
end

Gui.set_selection_state_changed_handler(
    "debug_gender_picker_changed",
    function(event)
        local tags = event.element.tags
        local egg_dd = Gui.get_element(tags.egg_context, tags.egg_key, event.player_index)
        if egg_dd then
            egg_dd.enabled = event.element.selected_index == 6
        end
    end
)

--- Builds the GenderGroup for the given picker selection.
--- @param gender_idx integer selected index of the gender dropdown
--- @param egg_idx integer selected index of the egg sub-dropdown
--- @param count integer number of inhabitants
--- @return GenderGroup
function DebugWidgets.make_gender_group(gender_idx, egg_idx, count)
    if gender_idx == 1 then
        local base = floor(count / 4)
        local rem = count % 4
        return GenderGroup.new(
            base + (rem > 0 and 1 or 0),
            base + (rem > 1 and 1 or 0),
            base + (rem > 2 and 1 or 0),
            base
        )
    elseif gender_idx == 2 then return GenderGroup.new(count, 0, 0, 0)
    elseif gender_idx == 3 then return GenderGroup.new(0, count, 0, 0)
    elseif gender_idx == 4 then return GenderGroup.new(0, 0, count, 0)
    elseif gender_idx == 5 then return GenderGroup.new(0, 0, 0, count)
    else
        return dice_rolls(EGG_ENTRIES[egg_idx].genders, count, 20)
    end
end

---------------------------------------------------------------------------------------------------
-- << Age picker widget >>
---------------------------------------------------------------------------------------------------

local AGE_ITEMS = {
    {"city-view.debug-spawn-age-zero"},
    {"city-view.debug-spawn-age-random"},
    {"city-view.debug-spawn-age-fixed"}
}

--- Builds an age dropdown and a companion numeric field on a single labelled row.
--- The numeric field is disabled until "Fixed age" is selected in the age dropdown.
--- Caller is responsible for registering both returned elements.
--- @param parent LuaGuiElement
--- @param age_value_context any context for Gui.register_element for the age value field
--- @param age_value_key string key for Gui.register_element for the age value field
--- @return LuaGuiElement age_dd
--- @return LuaGuiElement age_value
function DebugWidgets.build_age_picker(parent, age_value_context, age_value_key, stacked)
    if stacked then
        parent.add {type = "label", caption = {"city-view.debug-spawn-age"}}
        local age_dd = parent.add {
            type = "drop-down",
            items = AGE_ITEMS,
            selected_index = 1,
            tags = {
                sosciencity_gui_event = "debug_age_picker_changed",
                age_value_context = age_value_context,
                age_value_key = age_value_key
            }
        }
        local age_value = Elements.NumericTextField.create(parent)
        age_value.text = "30"
        age_value.enabled = false
        return age_dd, age_value
    end
    local row = DebugWidgets.labelled(parent, "city-view.debug-spawn-age")
    local age_dd = row.add {
        type = "drop-down",
        items = AGE_ITEMS,
        selected_index = 1,
        tags = {
            sosciencity_gui_event = "debug_age_picker_changed",
            age_value_context = age_value_context,
            age_value_key = age_value_key
        }
    }
    local age_value = Elements.NumericTextField.create(row)
    age_value.text = "30"
    age_value.enabled = false
    return age_dd, age_value
end

Gui.set_selection_state_changed_handler(
    "debug_age_picker_changed",
    function(event)
        local tags = event.element.tags
        local age_value = Gui.get_element(tags.age_value_context, tags.age_value_key, event.player_index)
        if age_value then
            age_value.enabled = event.element.selected_index == 3
        end
    end
)

--- Builds the AgeGroup for the given picker selection.
--- @param age_idx integer selected index of the age dropdown
--- @param count integer number of inhabitants
--- @param age_value integer? fixed age (only used when age_idx == 3)
--- @return AgeGroup
function DebugWidgets.make_age_group(age_idx, count, age_value)
    if age_idx == 1 then
        return AgeGroup.new(count, 0)
    elseif age_idx == 2 then
        return AgeGroup.new_immigrants(count)
    else
        return AgeGroup.new(count, age_value or 0)
    end
end

---------------------------------------------------------------------------------------------------
-- << Pins widget >>
---------------------------------------------------------------------------------------------------

local CITY_PINS_CONTEXT = "debug-city-pins"

local PIN_TOOLTIPS = {
    happiness = {"city-view.debug-pin-value-tooltip"},
    health = {"city-view.debug-pin-value-tooltip"},
    sanity = {"city-view.debug-pin-value-tooltip"},
    healthy = {"city-view.debug-pin-healthy-tooltip"},
    population = {"city-view.debug-pin-population-tooltip"}
}

local PIN_CAPTIONS = {
    happiness = {"sosciencity.happiness"},
    health = {"sosciencity.health"},
    sanity = {"sosciencity.sanity"},
    healthy = {"city-view.debug-pin-healthy"},
    population = {"city-view.debug-pin-population"}
}

--- Builds the pin controls for the given house, or for the city-wide pins if no house is given:
--- a checkbox per pin, a value field next to the value pins, and 'pin all' / 'unpin all' buttons.
--- @param parent LuaGuiElement
--- @param entry Entry?
--- @param player_index integer
function DebugWidgets.build_pins(parent, entry, player_index)
    local unit_number = entry and entry[EK.unit_number]
    local context = unit_number or CITY_PINS_CONTEXT
    local pins = DebugPins.get_pins(entry) or {}

    for _, kind in pairs(DebugPins.kinds) do
        local row = parent.add {type = "flow", direction = "horizontal"}
        row.style.vertical_align = "center"
        row.style.horizontal_spacing = 6

        local checkbox = row.add {
            type = "checkbox",
            state = pins[kind] ~= nil,
            caption = PIN_CAPTIONS[kind],
            tooltip = PIN_TOOLTIPS[kind],
            tags = {sosciencity_gui_event = "debug_pin_toggled", pin_kind = kind, pin_unit = unit_number}
        }
        Gui.register_element(checkbox, context, "pin_" .. kind, player_index)

        if DebugPins.value_kinds[kind] then
            local field = Elements.NumericTextField.create(row, nil, {
                min = 0,
                step = 0.1,
                numeric_confirmed_event = "debug_pin_value_confirmed",
                pin_kind = kind,
                pin_unit = unit_number
            })
            field.text = tostring(pins[kind] or DebugPins.default_value)
            Gui.register_element(field, context, "pin_value_" .. kind, player_index)
        end
    end

    local buttons = parent.add {type = "flow", direction = "horizontal"}
    buttons.add {
        type = "button",
        style = "red_button",
        caption = {"city-view.debug-pins-all"},
        tooltip = {"city-view.debug-pins-all-tooltip"},
        tags = {sosciencity_gui_event = "debug_pins_all", pin_unit = unit_number}
    }
    buttons.add {
        type = "button",
        caption = {"city-view.debug-pins-none"},
        tags = {sosciencity_gui_event = "debug_pins_none", pin_unit = unit_number}
    }
end

--- Returns the house the pin element belongs to (nil for the city-wide pins), its element context and
--- whether it can still be changed (false if the house is gone).
local function get_pin_owner(tags)
    local unit_number = tags.pin_unit
    if not unit_number then
        return nil, CITY_PINS_CONTEXT, true
    end
    local entry = Register.try_get(unit_number)
    return entry, unit_number, entry ~= nil
end

--- Returns the number in the value field of the given pin kind, or the default value if it isn't one.
local function read_pin_value(context, kind, player_index)
    local field = Gui.get_element(context, "pin_value_" .. kind, player_index)
    return field and tonumber(field.text) or DebugPins.default_value
end

--- Sets the checkboxes of the player's pin controls to the stored pins.
local function refresh_pin_checkboxes(entry, context, player_index)
    local pins = DebugPins.get_pins(entry) or {}
    for _, kind in pairs(DebugPins.kinds) do
        local checkbox = Gui.get_element(context, "pin_" .. kind, player_index)
        if checkbox then
            checkbox.state = pins[kind] ~= nil
        end
    end
end

Gui.set_checked_state_handler(
    "debug_pin_toggled",
    function(event)
        local tags = event.element.tags
        local entry, context, valid = get_pin_owner(tags)
        if not valid then return end

        local kind = tags.pin_kind
        local value = event.element.state
        if value and DebugPins.value_kinds[kind] then
            value = read_pin_value(context, kind, event.player_index)
        end
        DebugPins.set(entry, kind, value)
    end
)

Elements.NumericTextField.set_confirmed_handler(
    "debug_pin_value_confirmed",
    function(event, result)
        local tags = event.element.tags
        local entry, _, valid = get_pin_owner(tags)
        if not valid then return end

        -- a new number only changes a pin that is on, else it's what the pin starts with
        local pins = DebugPins.get_pins(entry)
        if pins and pins[tags.pin_kind] ~= nil then
            DebugPins.set(entry, tags.pin_kind, result)
        end
    end
)

Gui.set_click_handler(
    "debug_pins_all",
    function(event)
        local entry, context, valid = get_pin_owner(event.element.tags)
        if not valid then return end

        local values = {}
        for kind in pairs(DebugPins.value_kinds) do
            values[kind] = read_pin_value(context, kind, event.player_index)
        end
        DebugPins.pin_all(entry, values)
        refresh_pin_checkboxes(entry, context, event.player_index)
    end
)

Gui.set_click_handler(
    "debug_pins_none",
    function(event)
        local entry, context, valid = get_pin_owner(event.element.tags)
        if not valid then return end

        DebugPins.unpin_all(entry)
        refresh_pin_checkboxes(entry, context, event.player_index)
    end
)

---------------------------------------------------------------------------------------------------
-- << Per-entry infect/cure primitives >>
---------------------------------------------------------------------------------------------------

local HEALTHY = DiseaseGroup.HEALTHY

--- Applies infection to a single housing entry, up to `cap` inhabitants. Immune inhabitants don't get sick.
--- @param entry Entry housing entry
--- @param cap integer upper bound on infections (caller has already minned against healthy count if needed)
--- @param scope_idx integer 1=specific, 2=random from category, 3=any random
--- @param target_idx integer index into disease_ids or category_ids depending on scope
--- @return integer actually_sickened
function DebugWidgets.apply_infection_to_entry(entry, cap, scope_idx, target_idx)
    local take = min(cap, entry[EK.diseases][HEALTHY])
    if take <= 0 then return 0 end
    if scope_idx == 1 then
        return InhabitantGroup.make_sick(entry, DebugWidgets.disease_ids[target_idx], take, DiseasedCause.debug)
    elseif scope_idx == 2 then
        local new_cases =
            InhabitantGroup.make_sick_randomly(entry, DebugWidgets.category_ids[target_idx], take, take, DiseasedCause.debug)
        return Tables.sum(new_cases)
    else
        local disease_id = DebugWidgets.disease_ids[random(#DebugWidgets.disease_ids)]
        return InhabitantGroup.make_sick(entry, disease_id, take, DiseasedCause.debug)
    end
end

--- Picks a disease that `diseases` currently has with count > 0, matching the chosen scope.
--- Returns nil if no matching disease is present.
local function pick_disease_to_cure(diseases, scope_idx, target_idx)
    if scope_idx == 1 then
        local id = DebugWidgets.disease_ids[target_idx]
        return (diseases[id] or 0) > 0 and id or nil
    end

    local available = {}
    if scope_idx == 2 then
        local category_id = DebugWidgets.category_ids[target_idx]
        for id in pairs(Diseases.categories[category_id] or {}) do
            if (diseases[id] or 0) > 0 then
                available[#available + 1] = id
            end
        end
    else
        for id, count in pairs(diseases) do
            if id ~= HEALTHY and count > 0 then
                available[#available + 1] = id
            end
        end
    end

    if #available == 0 then return nil end
    return available[random(#available)]
end

--- Cures inhabitants in a single entry, applying cure side effects (escalation/complication rolls).
--- @param entry Entry housing entry; must have [EK.diseases]
--- @param cap integer upper bound on cures
--- @param scope_idx integer 1=specific, 2=random from category, 3=any random
--- @param target_idx integer index into disease_ids or category_ids depending on scope
--- @return integer actually_cured
function DebugWidgets.apply_cure_to_entry(entry, cap, scope_idx, target_idx)
    local diseases = entry[EK.diseases]
    local disease_id = pick_disease_to_cure(diseases, scope_idx, target_idx)
    if not disease_id then return 0 end

    local cured = InhabitantGroup.cure(entry, disease_id, cap, RecoveryCause.debug)
    if #cured > 0 then
        Inhabitants.apply_cure_side_effects(entry, disease_id, cured, true)
    end
    return #cured
end

return DebugWidgets
