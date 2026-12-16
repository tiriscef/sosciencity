--- Details view for housing.

-- enums
local EK = require("enums.entry-key")
local MoveCause = require("enums.move-cause")
local Type = require("enums.type")
local DiseaseCategory = require("enums.disease-category")
local HappinessSummand = require("enums.happiness-summand")
local HappinessFactor = require("enums.happiness-factor")
local HealthSummand = require("enums.health-summand")
local HealthFactor = require("enums.health-factor")
local NutritionTag = require("enums.nutrition-tag")
local SanitySummand = require("enums.sanity-summand")
local SanityFactor = require("enums.sanity-factor")

-- constants
local Castes = require("constants.castes")
local Color = require("constants.color")
local Diseases = require("constants.diseases")
local Food = require("constants.food")
local Housing = require("constants.housing")
local Time = require("constants.time")

-- classes
local DevMode = require("classes.dev-mode")
local Hospital = require("classes.entities.hospital")
local Gui = require("classes.gui")
local BuildingOverview = require("classes.guis.building-overview")
local DebugWidgets = require("classes.guis.debug-widgets")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local ImmunityGroup = require("domain.groups.immunity-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Workforce = require("classes.inhabitants.workforce")
local HousingCore = require("classes.inhabitants.housing-core")
local DebugPins = require("classes.inhabitants.debug-pins")
local Consumption = require("classes.consumption")
local Locale = require("classes.locale")
local Technologies = require("classes.technologies")
local Neighborhood = require("classes.neighborhood")
local Inhabitants = require("classes.inhabitants")
local Register = require("classes.register")

local castes = Castes.values
local diseases = Diseases.values
local food_values = Food.values
local floor = math.floor
local format = string.format
local round_to_step = Tirislib.Utils.round_to_step
local display_item_stack = Tirislib.Locales.display_item_stack
local display_rate = Tirislib.Locales.display_rate
local Datalist = Elements.Datalist

local upgradeable_tags = Tirislib.Tables.get_keyset(Housing.tag_costs)

---------------------------------------------------------------------------------------------------
-- << empty houses >>

local function fill_caste_chooser(flow, entry, house_details)
    flow.clear()

    local current_comfort = entry[EK.current_comfort] or 0
    local trait_upgrades = entry[EK.trait_upgrades]

    local at_least_one = false
    for _, caste in pairs(Castes.all) do
        if not Technologies.caste_is_researched(caste.type) then
            goto continue
        end

        local caste_name = caste.name

        local button =
            flow.add {
                type = "button",
                name = format(Gui.unique_prefix_builder, "assign-caste", caste_name),
                style = "sosciencity_caste_chooser_button",
                caption = {"caste-name." .. caste_name},
                mouse_button_filter = {"left"},
                tags = {sosciencity_gui_event = "assign_caste", caste_id = caste.type}
            }

        local has_room = house_details.room_count >= caste.required_room_count
        local has_comfort = current_comfort >= caste.minimum_comfort
        local can_reach_comfort = house_details.max_comfort >= caste.minimum_comfort

        local happiness_tooltip = {
            "sosciencity.move-in",
            Locale.integer_summand(
                Inhabitants.evaluate_housing_traits(house_details, caste, trait_upgrades) + current_comfort
            )
        }

        if not has_room then
            button.tooltip = {"sosciencity.not-enough-room"}
        elseif not has_comfort and not can_reach_comfort then
            button.style.font_color = Color.red
            button.tooltip = {"", {"sosciencity.comfort-max-warning", house_details.max_comfort, caste.minimum_comfort}, "\n", happiness_tooltip}
        elseif not has_comfort then
            button.style.font_color = Color.orange
            button.tooltip = {"", {"sosciencity.comfort-warning", current_comfort, caste.minimum_comfort}, "\n", happiness_tooltip}
        else
            button.tooltip = happiness_tooltip
        end
        button.enabled = has_room
        at_least_one = true

        ::continue::
    end
    if not at_least_one then
        flow.add {
            type = "label",
            name = "no-castes-researched-label",
            caption = {"sosciencity.no-castes-researched"}
        }
    end
end

--- Updates caste button states in-place. Falls back to a full rebuild only if a
--- newly-researched caste has no button yet (rare). Never calls flow.clear(), so
--- existing buttons are never destroyed mid-click.
local function update_caste_chooser(flow, entry, house_details)
    local current_comfort = entry[EK.current_comfort] or 0
    local trait_upgrades = entry[EK.trait_upgrades]

    for _, caste in pairs(Castes.all) do
        if not Technologies.caste_is_researched(caste.type) then
            goto continue
        end

        local button = flow[format(Gui.unique_prefix_builder, "assign-caste", caste.name)]
        if not button then
            -- A caste was just researched and has no button yet - full rebuild is safe here
            -- because this only happens on a tech-research event tick, not a routine update.
            fill_caste_chooser(flow, entry, house_details)
            return
        end

        local has_room = house_details.room_count >= caste.required_room_count
        local has_comfort = current_comfort >= caste.minimum_comfort
        local can_reach_comfort = house_details.max_comfort >= caste.minimum_comfort

        local happiness_tooltip = {
            "sosciencity.move-in",
            Locale.integer_summand(
                Inhabitants.evaluate_housing_traits(house_details, caste, trait_upgrades) + current_comfort
            )
        }

        -- Reset to base style before applying state-specific overrides,
        -- so font_color returns to the style default when leaving an orange/red state.
        button.style = "sosciencity_caste_chooser_button"

        if not has_room then
            button.tooltip = {"sosciencity.not-enough-room"}
        elseif not has_comfort and not can_reach_comfort then
            button.style.font_color = Color.red
            button.tooltip = {"", {"sosciencity.comfort-max-warning", house_details.max_comfort, caste.minimum_comfort}, "\n", happiness_tooltip}
        elseif not has_comfort then
            button.style.font_color = Color.orange
            button.tooltip = {"", {"sosciencity.comfort-warning", current_comfort, caste.minimum_comfort}, "\n", happiness_tooltip}
        else
            button.tooltip = happiness_tooltip
        end
        button.enabled = has_room

        ::continue::
    end
end

local function add_caste_chooser_tab(tabbed_pane, entry, house_details)
    local flow = Elements.Tabs.create(tabbed_pane, "caste-chooser", {"sosciencity.caste"}, "sosciencity_details_tab")
    flow.style.horizontal_align = "center"
    flow.style.vertical_align = "center"
    flow.style.vertical_spacing = 6
    fill_caste_chooser(flow, entry, house_details)
end

Gui.set_click_handler(
    "assign_caste",
    function(event)
        local entry = Register.try_get(storage.details_view[event.player_index])
        Inhabitants.try_allow_for_caste(entry, event.element.tags.caste_id, true)
    end
)

Gui.set_click_handler(
    "upgrade_house",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if not entry then
            return
        end

        local player = game.players[event.player_index]
        local missing = Inhabitants.try_manual_upgrade(entry, player)
        if missing then
            player.create_local_flying_text {text = missing, create_at_cursor = true}
            return
        end

        DetailsView.update_for_entry(entry)
    end
)

Gui.set_click_handler(
    "set_target_comfort",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if not entry then
            return
        end

        local house_details = HousingCore.get(entry)
        local current = entry[EK.current_comfort] or 0
        local target = entry[EK.target_comfort] or current
        local new_target = math.max(current, math.min(house_details.max_comfort, target + tags.delta))

        if new_target == target then
            return
        end

        entry[EK.target_comfort] = new_target

        DetailsView.update_for_entry(entry)
    end
)

Gui.set_click_handler(
    "add_trait_tag",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if not entry then return end

        local player = game.players[event.player_index]
        local missing = Inhabitants.try_manual_add_tag(entry, player, tags.tag)
        if missing then
            player.create_local_flying_text {text = missing, create_at_cursor = true}
            return
        end

        DetailsView.update_for_entry(entry)
    end
)

Gui.set_checked_state_handler(
    "toggle_request_trait_tag",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if not entry then return end

        local tag = tags.tag
        if (entry[EK.target_tags] or {})[tag] then
            Inhabitants.cancel_target_tag(entry, tag)
        else
            Inhabitants.try_request_tag(entry, tag)
        end
        DetailsView.update_for_entry(entry)
    end
)

local function update_tag_section(frame, entry, tag)
    local is_locked = not Inhabitants.HousingUpgrades.is_tag_unlocked(tag)

    if is_locked then
        frame.visible = false
        return
    end

    frame.visible = true

    local section_flow = frame["inner"]
    local active_tags = entry[EK.trait_upgrades] or {}
    local is_applied = active_tags[tag] ~= nil
    local is_targeted = not is_applied and (entry[EK.target_tags] or {})[tag] ~= nil
    local btn = section_flow["tag-button"]
    local request_flow = section_flow["request-flow"]
    local progress_flow = section_flow["item-progress-flow"]

    if is_applied then
        btn.caption = {"sosciencity.tag-applied", Locale.housing_trait(tag)}
        btn.enabled = false
        btn.tooltip = ""
        request_flow.visible = false
        progress_flow.visible = false
    else
        btn.caption = {"sosciencity.add-tag", Locale.housing_trait(tag)}
        btn.enabled = true
        btn.tooltip = ""
        request_flow.visible = true
        request_flow["request-checkbox"].state = is_targeted
        progress_flow.visible = true
        progress_flow.clear()
        local progress = Inhabitants.get_tag_progress(entry, tag)
        if progress then
            for _, p in pairs(progress) do
                progress_flow.add {
                    type = "label",
                    caption = {"sosciencity.upgrade-item-progress",
                        format("[item=%s]", p.name), p.in_chest, p.required},
                    elem_tooltip = {type = "item", name = p.name}
                }
            end
        end
    end
end

local function add_tag_section(parent_flow, entry, tag)
    local section_frame = parent_flow.add {
        type = "frame",
        name = "tag-section-" .. tag,
        style = "sosciencity_card_frame"
    }
    local section_flow = section_frame.add {type = "flow", name = "inner", direction = "vertical"}
    section_flow.style.vertical_spacing = 4
    section_flow.style.padding = 4

    local unit_number = entry[EK.unit_number]
    section_flow.add {
        type = "button",
        name = "tag-button",
        style = "sosciencity_heading_2_button_compact",
        mouse_button_filter = {"left"},
        tags = {sosciencity_gui_event = "add_trait_tag", unit_number = unit_number, tag = tag}
    }
    section_flow.add {type = "flow", name = "item-progress-flow", direction = "horizontal"}

    local request_flow = section_flow.add {type = "flow", name = "request-flow", direction = "horizontal"}
    request_flow.style.vertical_align = "center"
    request_flow.add {type = "label", caption = {"sosciencity.auto-deliver"}}
    request_flow.add {
        type = "checkbox",
        name = "request-checkbox",
        state = false,
        tags = {sosciencity_gui_event = "toggle_request_trait_tag", unit_number = unit_number, tag = tag}
    }

    update_tag_section(section_frame, entry, tag)
end

local function add_tag_sections(parent_flow, entry)
    for _, tag in pairs(upgradeable_tags) do
        add_tag_section(parent_flow, entry, tag)
    end
end

local function update_tag_sections(parent_flow, entry)
    for _, tag in pairs(upgradeable_tags) do
        local section = parent_flow["tag-section-" .. tag]
        if section then
            update_tag_section(section, entry, tag)
        end
    end
end

local function update_upgrade_section(frame, entry, house_details)
    local flow = frame["inner"]
    local current = entry[EK.current_comfort] or 0
    local target = entry[EK.target_comfort] or current
    local max_comfort = house_details.max_comfort
    local at_max = current >= max_comfort

    flow["upgrade-button"].visible = not at_max
    flow["upgrade-maxed-label"].visible = at_max
    flow["item-progress-flow"].visible = not at_max
    flow["automation-flow"].visible = not at_max

    if at_max then
        return
    end

    local next_level = current + 1
    local is_locked = not Inhabitants.HousingUpgrades.is_level_unlocked(next_level)
    local upgrade_btn = flow["upgrade-button"]
    upgrade_btn.caption = {"sosciencity.upgrade-comfort", current, next_level}
    upgrade_btn.enabled = not is_locked
    upgrade_btn.tooltip = is_locked and {"sosciencity.upgrade-comfort-locked", Locale.prototype_name(Housing.required_tech[next_level], "technology")} or ""

    local progress_flow = flow["item-progress-flow"]
    progress_flow.clear()
    local progress = Inhabitants.get_upgrade_progress(entry)
    if progress then
        for _, p in pairs(progress) do
            progress_flow.add {
                type = "label",
                caption = {"sosciencity.upgrade-item-progress",
                    format("[item=%s]", p.name), p.in_chest, p.required},
                elem_tooltip = {type = "item", name = p.name}
            }
        end
    end

    Elements.IntStepper.update(flow["automation-flow"]["stepper"], target, current, max_comfort)
end

local function add_upgrade_section(flow, entry, house_details)
    local upgrade_frame = flow.add {type = "frame", name = "upgrade-section", style = "sosciencity_card_frame"}
    local upgrade_flow = upgrade_frame.add {type = "flow", name = "inner", direction = "vertical"}
    upgrade_flow.style.vertical_spacing = 4
    upgrade_flow.style.padding = 4

    local unit_number = entry[EK.unit_number]

    upgrade_flow.add {
        type = "button",
        name = "upgrade-button",
        style = "sosciencity_heading_2_button_compact",
        mouse_button_filter = {"left"},
        tags = {sosciencity_gui_event = "upgrade_house", unit_number = unit_number}
    }
    upgrade_flow.add {
        type = "label",
        name = "upgrade-maxed-label",
        caption = {"sosciencity.upgrade-comfort-maxed", house_details.max_comfort}
    }

    upgrade_flow.add {type = "flow", name = "item-progress-flow", direction = "horizontal"}

    local auto_flow = upgrade_flow.add {type = "flow", name = "automation-flow", direction = "horizontal"}
    auto_flow.style.vertical_align = "center"
    auto_flow.add {type = "label", caption = {"sosciencity.auto-deliver-target"}}
    Elements.IntStepper.create(auto_flow, "stepper", {
        event_tag = "set_target_comfort",
        extra_tags = {unit_number = unit_number},
        value = 0,
        min = 0,
        max = 0
    })

    update_upgrade_section(upgrade_frame, entry, house_details)
end

local function fill_traits_flow(traits_flow, housing_details, caste, trait_upgrades)
    traits_flow.clear()
    local preferences = caste and caste.housing_preferences
    for _, trait in pairs(housing_details.traits) do
        local assessment = preferences and preferences[trait]
        local caption = assessment and {"", Locale.housing_trait(trait), format(" (%+.1f)", assessment)} or Locale.housing_trait(trait)
        local label = traits_flow.add {
            type = "label",
            name = tostring(trait),
            caption = caption,
            tooltip = Locale.housing_trait_description(trait)
        }
        if assessment then
            label.style.font_color = assessment > 0 and Color.green or Color.red
        end
    end
    if trait_upgrades then
        for tag in pairs(trait_upgrades) do
            local assessment = preferences and preferences[tag]
            local caption = assessment and {"", Locale.housing_trait(tag), format(" (%+.1f)", assessment)} or Locale.housing_trait(tag)
            local label = traits_flow.add {
                type = "label",
                name = tostring(tag),
                caption = caption,
                tooltip = Locale.housing_trait_description(tag)
            }
            if assessment then
                label.style.font_color = assessment > 0 and Color.green or Color.red
            end
        end
    end
end

local function add_empty_house_info_tab(tabbed_pane, entry, house_details)
    local flow = Elements.Tabs.create(tabbed_pane, "house-info", {"sosciencity.building-info"}, "sosciencity_details_tab")

    local data_list = Datalist.create(flow, "house-infos")
    Datalist.add_kv_pair(data_list, "room_count", {"sosciencity.room-count"}, house_details.room_count)
    Datalist.add_kv_pair(
        data_list,
        "comfort",
        {"sosciencity.comfort"},
        {"sosciencity.show-comfort", entry[EK.current_comfort] or 0, house_details.max_comfort}
    )

    local traits_flow = Datalist.add_kv_flow(data_list, "traits", {"sosciencity.traits"})
    fill_traits_flow(traits_flow, house_details, nil, entry[EK.trait_upgrades])

    Elements.Utils.separator_line(flow)
    add_upgrade_section(flow, entry, house_details)
    add_tag_sections(flow, entry)
end

local function update_empty_housing_details(container, entry)
    local tabbed_pane = container.tabpane
    local house_details = HousingCore.get(entry)

    local caste_chooser_flow = Elements.Tabs.get_content(tabbed_pane, "caste-chooser")
    update_caste_chooser(caste_chooser_flow, entry, house_details)

    local info_flow = Elements.Tabs.get_content(tabbed_pane, "house-info")
    local data_list = info_flow["house-infos"]
    Datalist.set_kv_pair_value(
        data_list,
        "comfort",
        {"sosciencity.show-comfort", entry[EK.current_comfort] or 0, house_details.max_comfort}
    )
    fill_traits_flow(Datalist.get_kv_value_element(data_list, "traits"), house_details, nil, entry[EK.trait_upgrades])
    update_upgrade_section(info_flow["upgrade-section"], entry, house_details)
    update_tag_sections(info_flow, entry)
end

local function create_empty_housing_details(container, entry)
    DetailsView.update_header(container, entry)

    local tabbed_pane = DetailsView.get_or_create_tabbed_pane(container)

    local house_details = HousingCore.get(entry)
    add_caste_chooser_tab(tabbed_pane, entry, house_details)
    add_empty_house_info_tab(tabbed_pane, entry, house_details)
end

---------------------------------------------------------------------------------------------------
-- << occupied housing >>

local OCCUPATION_DETAILS = "occupation_details"

local function get_disease_combination_name(disease_ids)
    local names = {}
    for i, disease_id in pairs(disease_ids) do
        names[i] = diseases[disease_id].localised_name
    end
    return Tirislib.Locales.create_enumeration(names, " + ")
end

--- Lists what the inhabitants do, everyone once. The short version has one line each for the working and the
--- sick ones, the detailed version one line per building and per disease (or combination of diseases).
local function update_occupations_list(flow, entry, player_id)
    local occupations_list = flow.occupations
    local show_details = Gui.get_preference(player_id, OCCUPATION_DETAILS) or false
    flow["header-occupations"]["details-checkbox"].state = show_details

    occupations_list.clear()

    Datalist.add_operand_entry(
        occupations_list,
        "unoccupied",
        {"sosciencity.unemployed"},
        Workforce.get_employable_count(entry)
    )
    Datalist.set_kv_pair_tooltip(occupations_list, "unoccupied", {"sosciencity.explain-unemployed"})

    local strike_level = entry[EK.strike_level]
    if strike_level > 0 then
        local healthy = entry[EK.diseases][DiseaseGroup.HEALTHY]
        local caste = castes[entry[EK.type]]
        local willing = floor(healthy * (1 - strike_level * (1 - caste.full_strike_worker_fraction)))
        local striking = healthy - willing
        if striking > 0 then
            Datalist.add_operand_entry(occupations_list, "striking", {"sosciencity.striking"}, striking)
            Datalist.set_kv_pair_tooltip(occupations_list, "striking", {"sosciencity.explain-striking"})
        end
    end

    local _, moving_healthy = Inhabitants.get_moving_count(entry)
    if moving_healthy > 0 then
        Datalist.add_operand_entry(occupations_list, "settling-in", {"sosciencity.settling-in"}, moving_healthy)
        Datalist.set_kv_pair_tooltip(occupations_list, "settling-in", {"sosciencity.explain-settling-in"})
    end

    local employment_lines = {}
    local working = 0
    for building_number, count in pairs(entry[EK.employments]) do
        local building = Register.try_get(building_number)
        if building then
            local building_name = Locale.entry_with_coords(building)
            if show_details then
                Datalist.add_operand_entry(
                    occupations_list,
                    building_number,
                    {"sosciencity.employed", building_name},
                    count
                )
            else
                employment_lines[#employment_lines + 1] = {"sosciencity.occupation-line", building_name, count}
                working = working + count
            end
        end
    end
    if working > 0 then
        Datalist.add_operand_entry(occupations_list, "working", {"sosciencity.working"}, working)
        Datalist.set_kv_pair_tooltip(
            occupations_list,
            "working",
            {"sosciencity.explain-working", Tirislib.Locales.create_enumeration(employment_lines, "\n")}
        )
    end

    local disease_lines = {}
    local sick = 0
    for _, combination in pairs(InhabitantGroup.get_disease_combinations(entry)) do
        local disease_ids = combination.disease_ids
        local name = get_disease_combination_name(disease_ids)
        if show_details then
            local key = "disease-" .. table.concat(disease_ids, "-")
            Datalist.add_operand_entry(occupations_list, key, {"sosciencity.ill", name}, combination.count)
            if #disease_ids == 1 then
                Datalist.set_kv_pair_tooltip(occupations_list, key, diseases[disease_ids[1]].localised_description)
            end
        else
            disease_lines[#disease_lines + 1] = {"sosciencity.occupation-line", name, combination.count}
            sick = sick + combination.count
        end
    end
    if sick > 0 then
        Datalist.add_operand_entry(occupations_list, "sick", {"sosciencity.sick"}, sick)
        Datalist.set_kv_pair_tooltip(
            occupations_list,
            "sick",
            {"sosciencity.explain-sick", Tirislib.Locales.create_enumeration(disease_lines, "\n")}
        )
    end

    local visible = (entry[EK.inhabitants] > 0)
    occupations_list.visible = visible
    flow["header-occupations"].visible = visible
end

Gui.set_checked_state_handler(
    "toggle_occupation_details",
    function(event)
        Gui.set_preference(event.player_index, OCCUPATION_DETAILS, event.element.state)

        local entry = Register.try_get(storage.details_view[event.player_index])
        if entry then
            DetailsView.update_for_entry(entry)
        end
    end
)

local function update_ages_list(flow, entry)
    local ages_list = flow.ages

    ages_list.clear()
    local ages = entry[EK.ages]
    -- descending hatch days = youngest first
    local hatch_days = Tirislib.Tables.get_keyset(ages)
    table.sort(hatch_days, function(a, b) return a > b end)
    local today = AgeGroup.current_day()
    for _, hatch_day in pairs(hatch_days) do
        local age = AgeGroup.get_age(hatch_day, today)
        Datalist.add_operand_entry(ages_list, hatch_day, {"sosciencity.show-age", age}, ages[hatch_day])
    end

    local visible = (entry[EK.inhabitants] > 0)
    ages_list.visible = visible
    flow["header-ages"].visible = visible
end

local function update_genders_list(flow, entry)
    local genders_list = flow.genders

    genders_list.clear()
    for gender, count in pairs(entry[EK.genders]) do
        Datalist.add_operand_entry(genders_list, gender, {"sosciencity.gender-" .. gender}, count)
    end

    local visible = (entry[EK.inhabitants] > 0)
    genders_list.visible = visible
    flow["header-genders"].visible = visible
end

local function update_immunities_list(flow, entry)
    local immunities_list = flow.immunities
    local immunities = entry[EK.immunities]

    immunities_list.clear()

    local disease_ids = {}
    for _, counts in pairs(immunities) do
        for disease_id in pairs(counts) do
            disease_ids[disease_id] = true
        end
    end

    for disease_id in pairs(disease_ids) do
        local immune = ImmunityGroup.get_immune(immunities, disease_id)
        if immune > 0 then
            local disease = diseases[disease_id]
            local key = format("immunity-%d", disease_id)
            Datalist.add_operand_entry(immunities_list, key, disease.localised_name, immune)
            Datalist.set_kv_pair_tooltip(
                immunities_list,
                key,
                {
                    "sosciencity.explain-immunity",
                    immunities.recovered[disease_id] or 0,
                    immunities.vaccinated[disease_id] or 0
                }
            )
        end
    end

    local visible = #immunities_list.children > 0
    immunities_list.visible = visible
    flow["header-immunities"].visible = visible
    flow["separator-immunities"].visible = visible
end

local function update_housing_general_info_tab(tabbed_pane, entry)
    local flow = Elements.Tabs.get_content(tabbed_pane, "general")

    local general_list = flow["general-infos"]

    local caste = castes[entry[EK.type]]
    local inhabitants = entry[EK.inhabitants]
    local nominal_happiness = Inhabitants.get_nominal_happiness(entry)

    local housing_details = HousingCore.get(entry)
    Datalist.set_kv_pair_value(
        general_list,
        "comfort",
        {"sosciencity.show-comfort", entry[EK.current_comfort] or 0, housing_details.max_comfort}
    )
    fill_traits_flow(Datalist.get_kv_value_element(general_list, "traits"), housing_details, caste, entry[EK.trait_upgrades])
    update_upgrade_section(flow["upgrade-section"], entry, housing_details)
    update_tag_sections(flow, entry)

    local capacity = HousingCore.get_capacity(entry)
    Datalist.set_kv_pair_value(
        general_list,
        "inhabitants",
        {"sosciencity.show-inhabitants", inhabitants, capacity}
    )
    Datalist.set_datalist_value_tooltip(
        general_list,
        "inhabitants",
        (entry[EK.strike_level] > 0) and {"sosciencity.on-strike"} or ""
    )

    -- the annoying edge case of no inhabitants inside the house
    if inhabitants == 0 then
        Datalist.set_kv_pair_value(general_list, "happiness", "-")
        Datalist.set_kv_pair_visibility(general_list, "strike", false)
        Datalist.set_kv_pair_visibility(general_list, "settling-in", false)
        Datalist.set_kv_pair_value(general_list, "health", "-")
        Datalist.set_kv_pair_value(general_list, "sanity", "-")
        Datalist.set_kv_pair_value(general_list, "calorific-demand", "-")
        Datalist.set_kv_pair_value(general_list, "water-demand", "-")
        Datalist.set_kv_pair_value(general_list, "power-demand", "-")
        Datalist.set_kv_pair_value(general_list, "garbage", "-")
        Datalist.set_kv_pair_value(general_list, "bonus", "-")
        Datalist.set_kv_pair_value(general_list, "employed-count", "-")
        Datalist.set_kv_pair_value(general_list, "diseased-count", "-")
        return
    end

    Datalist.set_kv_pair_value(
        general_list,
        "happiness",
        Locale.convergence(entry[EK.happiness], Inhabitants.get_nominal_happiness(entry))
    )
    local strike_level = entry[EK.strike_level]
    if strike_level >= 1 then
        Datalist.set_kv_pair_value(general_list, "strike", {"sosciencity.show-strike-full"})
        Datalist.set_kv_pair_visibility(general_list, "strike", true)
    elseif strike_level > 0 then
        Datalist.set_kv_pair_value(general_list, "strike", {"sosciencity.show-strike-partial", floor(strike_level * 100)})
        Datalist.set_kv_pair_visibility(general_list, "strike", true)
    else
        Datalist.set_kv_pair_visibility(general_list, "strike", false)
    end
    local moving_total, _ = Inhabitants.get_moving_count(entry)
    if moving_total > 0 then
        Datalist.set_kv_pair_value(general_list, "settling-in", {"sosciencity.show-settling-in", moving_total})
        Datalist.set_kv_pair_visibility(general_list, "settling-in", true)
    else
        Datalist.set_kv_pair_visibility(general_list, "settling-in", false)
    end
    Datalist.set_kv_pair_value(
        general_list,
        "health",
        Locale.convergence(entry[EK.health], Inhabitants.get_nominal_health(entry))
    )
    Datalist.set_kv_pair_value(
        general_list,
        "sanity",
        Locale.convergence(entry[EK.sanity], Inhabitants.get_nominal_sanity(entry))
    )
    Datalist.set_kv_pair_value(
        general_list,
        "calorific-demand",
        {
            "sosciencity.show-calorific-demand",
            floor(caste.calorific_demand * Time.minute * inhabitants)
        }
    )
    Datalist.set_kv_pair_value(
        general_list,
        "water-demand",
        {"sosciencity.show-water-demand", floor(caste.water_demand * Time.minute * inhabitants)}
    )
    Datalist.set_kv_pair_value(
        general_list,
        "power-demand",
        {"sosciencity.current-power-demand", floor(caste.power_demand / 1000 * Time.second * inhabitants)}
    )
    Datalist.set_kv_pair_value(
        general_list,
        "garbage",
        {
            "sosciencity.fraction",
            display_item_stack("garbage", Inhabitants.get_garbage_progress(entry, Time.minute)),
            {"sosciencity.minute"}
        }
    )

    -- occupations
    local unemployed = Workforce.get_employable_count(entry)
    Datalist.set_kv_pair_value(
        general_list,
        "bonus",
        {
            "sosciencity.show-bonus",
            round_to_step(entry[EK.caste_points], 0.1)
        }
    )
    local employed = entry[EK.employed]
    local diseased = inhabitants - unemployed - employed
    Datalist.set_kv_pair_value(general_list, "employed-count", {"sosciencity.show-employed-count", employed})
    Datalist.set_kv_pair_value(general_list, "diseased-count", {"sosciencity.show-diseased-count", diseased})
end

local priority_presets = {
    ["low"] = {value = -10, locale = {"sosciencity.priority-low"}},
    ["mid"] = {value = 0, locale = {"sosciencity.priority-mid"}},
    ["high"] = {value = 10, locale = {"sosciencity.priority-high"}},
    ["very-high"] = {value = 20, locale = {"sosciencity.priority-very-high"}}
}

Gui.set_click_handler(
    "set_housing_priority_with_preset",
    function(event)
        local tags = event.element.tags

        local entry = Register.try_get(tags.unit_number)
        if not entry then
            return
        end

        entry[EK.housing_priority] = tags.priority_value

        local value_text = tostring(tags.priority_value)
        for _, element in pairs(Gui.get_elements(tags.unit_number, "priority_textfield")) do
            if element.valid then
                element.text = value_text
            end
        end
    end
)

Gui.set_gui_confirmed_handler(
    "set_housing_priority",
    function(event)
        local tags = event.element.tags

        local entry = Register.try_get(tags.unit_number)
        if not entry then
            return
        end

        entry[EK.housing_priority] = tonumber(event.element.text)
    end
)

Gui.set_checked_state_handler(
    "toggle_sanatorium",
    function(event)
        local tags = event.element.tags

        local entry = Register.try_get(tags.unit_number)
        if not entry then
            return
        end

        if HousingCore.get(entry).is_improvised then return end
        entry[EK.is_sanatorium] = event.element.state or nil
    end
)

local function add_housing_general_info_tab(tabbed_pane, entry, caste_id, player_id)
    local flow = Elements.Tabs.create(tabbed_pane, "general", {"sosciencity.general"}, "sosciencity_details_tab")

    flow.style.vertical_spacing = 6
    flow.style.horizontal_align = "right"

    local general_list = Datalist.create(flow, "general-infos")
    Datalist.add_kv_pair(general_list, "caste", {"sosciencity.caste"}, Locale.caste(entry[EK.type]))

    Datalist.add_kv_pair(general_list, "inhabitants", {"sosciencity.inhabitants"})
    Datalist.add_kv_pair(general_list, "happiness", {"sosciencity.happiness"})
    Datalist.add_kv_pair(general_list, "strike", {"sosciencity.strike"})
    Datalist.add_kv_pair(general_list, "settling-in", {"sosciencity.settling-in"})
    Datalist.add_kv_pair(general_list, "health", {"sosciencity.health"})
    Datalist.add_kv_pair(general_list, "sanity", {"sosciencity.sanity"})
    Datalist.add_kv_pair(general_list, "calorific-demand", {"sosciencity.calorific-demand"})
    Datalist.add_kv_pair(general_list, "water-demand", {"sosciencity.water"})
    Datalist.add_kv_pair(general_list, "power-demand", {"sosciencity.power-demand"})
    Datalist.add_kv_pair(general_list, "garbage", {"sosciencity.garbage"})
    Datalist.add_kv_pair(general_list, "bonus", {"sosciencity.bonus"})
    Datalist.set_datalist_value_tooltip(general_list, "bonus", {"sosciencity.tooltip-bonus"})
    Datalist.add_kv_pair(general_list, "employed-count", {"sosciencity.employed-count"})
    Datalist.add_kv_pair(general_list, "diseased-count", {"sosciencity.diseased-count"})

    local caste = castes[caste_id]
    local housing_details = HousingCore.get(entry)

    Datalist.add_kv_pair(general_list, "comfort", {"sosciencity.comfort"})

    local traits_flow = Datalist.add_kv_flow(general_list, "traits", {"sosciencity.traits"})
    fill_traits_flow(traits_flow, housing_details, caste, entry[EK.trait_upgrades])

    local priority_flow = Elements.Flow.horizontal_right(flow, "priority_flow")
    priority_flow.style.vertical_align = "center"
    priority_flow.add {
        type = "label",
        caption = {"sosciencity.priority"},
        tooltip = {"sosciencity.explain-housing-priority"}
    }
    local textfield =
        priority_flow.add {
        type = "textfield",
        name = "priority",
        numeric = true,
        tooltip = {"sosciencity.explain-housing-priority"},
        tags = {
            sosciencity_gui_event = "set_housing_priority",
            unit_number = entry[EK.unit_number]
        }
    }
    textfield.text = tostring(entry[EK.housing_priority])
    Gui.register_element(textfield, entry[EK.unit_number], "priority_textfield", player_id)

    local priority_buttons_flow = Elements.Flow.horizontal_right(flow)
    for _, priority_preset in pairs(priority_presets) do
        priority_buttons_flow.add {
            type = "button",
            caption = priority_preset.locale,
            tags = {
                sosciencity_gui_event = "set_housing_priority_with_preset",
                unit_number = entry[EK.unit_number],
                priority_value = priority_preset.value
            },
            style = "sosciencity_sortable_list_head",
            tooltip = {"sosciencity.tooltip-priority-button", priority_preset.value}
        }
    end

    if not housing_details.is_improvised then
        local sanatorium_flow = Elements.Flow.horizontal_right(flow, "sanatorium_flow")
        sanatorium_flow.style.vertical_align = "center"
        local sanatorium_checkbox =
            sanatorium_flow.add {
            type = "checkbox",
            caption = {"sosciencity.sanatorium"},
            tooltip = {"sosciencity.explain-sanatorium"},
            state = entry[EK.is_sanatorium] or false,
            tags = {
                sosciencity_gui_event = "toggle_sanatorium",
                unit_number = entry[EK.unit_number]
            }
        }
        Gui.register_element(sanatorium_checkbox, entry[EK.unit_number], "sanatorium_checkbox", player_id)

        local relocation_flow = Elements.Flow.horizontal_right(flow, "relocation_flow")
        local pull_button = relocation_flow.add {
            type = "button",
            name = "pull_button",
            caption = {"sosciencity.pull"},
            tooltip = {"sosciencity.explain-pull"},
            mouse_button_filter = {"left"},
            tags = {sosciencity_gui_event = "pull_to_house", unit_number = entry[EK.unit_number], pull_all = false}
        }

        relocation_flow.add {
            type = "button",
            name = "push_button",
            caption = {"sosciencity.push"},
            tooltip = {"sosciencity.explain-push"},
            mouse_button_filter = {"left"},
            tags = {sosciencity_gui_event = "push_from_house", unit_number = entry[EK.unit_number]}
        }

        local pull_hint = flow.add {
            type = "label",
            name = "pull_hint",
            caption = {"sosciencity.pull-hint-all"},
            visible = false
        }
        pull_hint.style.single_line = false
        Gui.register_element(pull_hint, entry[EK.unit_number], "pull_hint", player_id)
    end

    Elements.Utils.separator_line(flow)
    add_upgrade_section(flow, entry, housing_details)
    add_tag_sections(flow, entry)
    Elements.Utils.separator_line(flow)

    -- the kickout_button only gets added if the house is built by the player
    -- this also avoids that the player can repurpose the hut
    if not housing_details.is_improvised then
        local kickout_button =
            flow.add {
            type = "button",
            name = format(Gui.unique_prefix_builder, "kickout", ""),
            caption = {"sosciencity.kickout"},
            tooltip = {"sosciencity.with-resettlement"},
            mouse_button_filter = {"left"},
            tags = {sosciencity_gui_event = "kickout"}
        }
        kickout_button.style.right_margin = 4
    end

    -- call the update function to set the values
    update_housing_general_info_tab(tabbed_pane, entry)
end

Gui.set_click_handler(
    "pull_to_house",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if not entry then return end

        local pull_all = tags.pull_all or false
        Inhabitants.pull_to_house(entry, pull_all)

        local new_pull_all = HousingCore.get_free_capacity(entry) > 0 and not pull_all
        local el = event.element
        el.tags = {sosciencity_gui_event = "pull_to_house", unit_number = tags.unit_number, pull_all = new_pull_all}

        local hint = Gui.get_element(tags.unit_number, "pull_hint", event.player_index)
        if hint and hint.valid then
            hint.visible = new_pull_all
        end
    end
)

Gui.set_click_handler(
    "push_from_house",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if not entry then return end

        Inhabitants.push_from_house(entry)

        for _, el in pairs(Gui.get_elements(tags.unit_number, "pull_button")) do
            if el.valid then
                el.caption = {"sosciencity.pull"}
                el.tooltip = {"sosciencity.explain-pull"}
            end
        end
    end
)

Gui.set_click_handler(
    "kickout",
    function(event)
        local button = event.element
        local entry = Register.try_get(storage.details_view[event.player_index])
        if Elements.Utils.is_confirmed(button) then
            local saved_comfort = entry[EK.current_comfort]
            local saved_target = entry[EK.target_comfort]
            local saved_tags = entry[EK.trait_upgrades]
            local new_entry = Register.change_type(entry, Type.empty_house)
            new_entry[EK.current_comfort] = saved_comfort
            new_entry[EK.target_comfort] = saved_target
            new_entry[EK.trait_upgrades] = saved_tags
        end
    end
)

local function update_housing_detailed_info_tab(tabbed_pane, entry, player_id)
    local flow = Elements.Tabs.get_content(tabbed_pane, "details")

    local happiness_list = flow["happiness"]
    Datalist.update_operand_entries(
        happiness_list,
        Inhabitants.get_nominal_happiness(entry),
        entry[EK.happiness_summands],
        HappinessSummand,
        entry[EK.happiness_factors],
        HappinessFactor
    )

    local health_list = flow["health"]
    Datalist.update_operand_entries(
        health_list,
        Inhabitants.get_nominal_health(entry),
        entry[EK.health_summands],
        HealthSummand,
        entry[EK.health_factors],
        HealthFactor
    )

    local sanity_list = flow["sanity"]
    Datalist.update_operand_entries(
        sanity_list,
        Inhabitants.get_nominal_sanity(entry),
        entry[EK.sanity_summands],
        SanitySummand,
        entry[EK.sanity_factors],
        SanityFactor
    )

    update_occupations_list(flow, entry, player_id)
    update_ages_list(flow, entry)
    update_genders_list(flow, entry)
    update_immunities_list(flow, entry)
end


local function add_housing_detailed_info_tab(tabbed_pane, entry, player_id)
    local flow = Elements.Tabs.create(tabbed_pane, "details", {"sosciencity.details"}, "sosciencity_details_tab")

    local happiness_list = Datalist.create(flow, "happiness")
    Datalist.create_operand_entries(
        happiness_list,
        {"sosciencity.happiness"},
        HappinessSummand,
        Locale.happiness_summands,
        Locale.happiness_summand_descriptions,
        HappinessFactor,
        Locale.happiness_factors,
        Locale.happiness_factor_descriptions
    )

    Elements.Utils.separator_line(flow)

    local health_list = Datalist.create(flow, "health")
    Datalist.create_operand_entries(
        health_list,
        {"sosciencity.health"},
        HealthSummand,
        Locale.health_summands,
        Locale.health_summand_descriptions,
        HealthFactor,
        Locale.health_factors,
        Locale.health_factor_descriptions
    )

    Elements.Utils.separator_line(flow)

    local sanity_list = Datalist.create(flow, "sanity")
    Datalist.create_operand_entries(
        sanity_list,
        {"sosciencity.sanity"},
        SanitySummand,
        Locale.sanity_summands,
        Locale.sanity_summand_descriptions,
        SanityFactor,
        Locale.sanity_factors,
        Locale.sanity_factor_descriptions
    )

    Elements.Utils.separator_line(flow)

    local occupations_header = flow.add {type = "flow", name = "header-occupations", direction = "horizontal"}
    Elements.Label.header_label(occupations_header, "header", {"sosciencity.occupations"})
    occupations_header.add {
        type = "checkbox",
        name = "details-checkbox",
        caption = {"sosciencity.show-details"},
        state = false,
        tags = {sosciencity_gui_event = "toggle_occupation_details"}
    }
    Datalist.create(flow, "occupations")

    Elements.Utils.separator_line(flow)

    Elements.Label.header_label(flow, "header-ages", {"sosciencity.ages"})
    Datalist.create(flow, "ages")

    Elements.Utils.separator_line(flow)

    Elements.Label.header_label(flow, "header-genders", {"sosciencity.gender-distribution"})
    Datalist.create(flow, "genders")

    Elements.Utils.separator_line(flow, "separator-immunities")

    Elements.Label.header_label(flow, "header-immunities", {"sosciencity.immunities"})
    Datalist.create(flow, "immunities")

    -- call the update function to set the values
    update_housing_detailed_info_tab(tabbed_pane, entry, player_id)
end

local function update_housing_diet_tab(tabbed_pane, entry)
    local flow = Elements.Tabs.get_content(tabbed_pane, "diet")
    local info = Inhabitants.get_diet_info(entry)

    -- status label
    local status = flow["diet-status"]
    if info.no_food then
        status.caption = {"sosciencity.diet-no-food"}
        status.style.font_color = Color.red
        status.visible = true
    elseif info.is_distress then
        status.caption = {"sosciencity.diet-distress"}
        status.style.font_color = Color.orange
        status.visible = true
    else
        status.visible = false
    end

    -- current diet list
    local diet_items = flow["diet-items"]
    diet_items.clear()
    for _, item_name in pairs(info.diet) do
        local label = diet_items.add {
            type = "label",
            caption = {"", format("[item=%s] ", item_name), food_values[item_name].localised_name},
            elem_tooltip = {type = "item", name = item_name}
        }
        if info.favored_set[item_name] then
            label.style.font_color = Color.green
        elseif info.disliked_set[item_name] then
            label.style.font_color = Color.red
        end
    end

    -- nutrition tag coverage: essential tags always, other tags only when covered
    local nutrition_flow = flow["diet-nutrition"]
    local essential_tags = Tirislib.Tables.to_lookup(castes[entry[EK.type]].essential_nutrition_tags)
    for _, tag in pairs(NutritionTag) do
        local label = nutrition_flow[tostring(tag)]
        local covered = info.covered_tags[tag]
        if essential_tags[tag] then
            label.visible = true
            label.caption = {"", covered and "✓ " or "✗ ", Locale.nutrition_tag(tag)}
            label.style.font_color = covered and Color.green or Color.red
        else
            label.visible = covered == true
            label.caption = {"", "+ ", Locale.nutrition_tag(tag)}
            label.style.font_color = Color.light_teal
        end
    end
end

local function add_housing_diet_tab(tabbed_pane, entry, caste_id)
    local flow = Elements.Tabs.create(tabbed_pane, "diet", {"sosciencity.diet"}, "sosciencity_details_tab")

    local caste = castes[caste_id]

    -- static: eating style info
    local info_list = Datalist.create(flow, "diet-caste-info")
    Datalist.add_kv_pair(info_list, "eating-behavior", {"sosciencity.eating-behavior"}, Locale.eating_behavior(caste.eating_behavior))
    Datalist.get_kv_value_element(info_list, "eating-behavior").tooltip =
        Locale.eating_behavior_description(caste.eating_behavior)
    Datalist.add_kv_pair(info_list, "favored-taste", {"sosciencity.diet-favored-taste"}, Locale.taste_category(caste.favored_taste))
    Datalist.get_kv_value_element(info_list, "favored-taste").style.font_color = Color.green
    Datalist.add_kv_pair(info_list, "disliked-taste", {"sosciencity.diet-disliked-taste"}, Locale.taste_category(caste.least_favored_taste))
    Datalist.get_kv_value_element(info_list, "disliked-taste").style.font_color = Color.red

    Elements.Utils.separator_line(flow)

    -- dynamic: status warning
    local status = flow.add {type = "label", name = "diet-status"}
    status.style.single_line = false
    status.visible = false

    -- dynamic: current diet
    Elements.Label.header_label(flow, "diet-current-header", {"sosciencity.diet-current"})
    flow.add {type = "flow", name = "diet-items", direction = "vertical"}

    Elements.Utils.separator_line(flow)

    -- dynamic: nutrition tag coverage
    Elements.Label.header_label(flow, "diet-nutrition-header", {"sosciencity.diet-nutrition"})
    local nutrition_flow = flow.add {type = "flow", name = "diet-nutrition", direction = "vertical"}
    for _, tag in pairs(NutritionTag) do
        nutrition_flow.add {type = "label", name = tostring(tag), tooltip = Locale.nutrition_tag_description(tag)}
    end

    update_housing_diet_tab(tabbed_pane, entry)
end

--- Updates the new disease cases per category in the debug tab. The tab only exists when dev mode was
--- active as the view was created.
local function update_housing_debug_tab(tabbed_pane, entry)
    if not tabbed_pane.debug then
        return
    end

    local rates_flow = Elements.Tabs.get_content(tabbed_pane, "debug")["debug-content"]["disease-rates"]
    for category_name, category_id in pairs(DiseaseCategory) do
        local updater = Inhabitants.disease_progress_updaters[category_id]
        if updater then
            local progress_per_tick = updater(entry, 1)
            local label = rates_flow[tostring(category_id)]
            label.caption = {
                "sosciencity.show-disease-rate",
                display_rate(progress_per_tick, "sosciencity.xcases"),
                {"disease-category-name." .. category_name}
            }
            label.visible = (progress_per_tick > 0)
        end
    end
end

local function update_housing_details(container, entry, player_id)
    local tabbed_pane = container.tabpane
    update_housing_general_info_tab(tabbed_pane, entry)
    update_housing_detailed_info_tab(tabbed_pane, entry, player_id)
    update_housing_diet_tab(tabbed_pane, entry)
    update_housing_debug_tab(tabbed_pane, entry)
end

local function add_housing_debug_tab(tabbed_pane, entry, player_id)
    local DebugWidgets = DebugWidgets
    local NumericTextField = Elements.NumericTextField
    local Label = Elements.Label
    local separator = Elements.Utils.separator_line
    local unit_number = entry[EK.unit_number]

    local tab = Elements.Tabs.create(tabbed_pane, "debug", {"city-view.debug-tab"}, "sosciencity_details_tab")
    local content = tab.add {type = "flow", name = "debug-content", direction = "vertical"}

    -- Pins
    Label.heading_3(content, {"city-view.debug-pins"})
    local pins_explanation = content.add {type = "label", caption = {"city-view.debug-pins-house-explanation"}}
    pins_explanation.style.single_line = false
    if DebugPins.get_pins(nil) then
        local city_pins_note = content.add {type = "label", caption = {"city-view.debug-pins-city-active"}}
        city_pins_note.style.single_line = false
        city_pins_note.style.font_color = Color.orange
    end
    DebugWidgets.build_pins(content, entry, player_id)

    separator(content)

    -- New disease cases per category, filled by update_housing_debug_tab
    Label.heading_3(content, {"city-view.debug-housing-disease-rates"})
    local rates_flow = content.add {type = "flow", name = "disease-rates", direction = "vertical"}
    for category in pairs(Inhabitants.disease_progress_updaters) do
        local label = rates_flow.add {type = "label", name = tostring(category)}
        label.style.single_line = false
    end
    update_housing_debug_tab(tabbed_pane, entry)

    separator(content)

    -- Add inhabitants
    Label.heading_3(content, {"city-view.debug-housing-add"})
    content.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-add-go"},
        tooltip = {"city-view.debug-housing-add-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_add"}
    }

    local count_row = DebugWidgets.labelled(content, "city-view.debug-spawn-count", true)
    -- defaults to filling the house, the common case when setting up a test
    local free_capacity = math.max(1, HousingCore.get_free_capacity(entry))
    local add_count_panel = NumericTextField.Panel.create(count_row, nil, {step = 1, min = 1, max = HousingCore.get_capacity(entry), default = free_capacity})
    Gui.register_element(add_count_panel["numeric_input"], unit_number, "debug_add_count", player_id)

    local gender_dd, egg_dd = DebugWidgets.build_gender_picker(content, unit_number, "debug_add_egg", true)
    Gui.register_element(gender_dd, unit_number, "debug_add_gender", player_id)
    Gui.register_element(egg_dd, unit_number, "debug_add_egg", player_id)

    local age_dd, age_val = DebugWidgets.build_age_picker(content, unit_number, "debug_add_age_value", true)
    Gui.register_element(age_dd, unit_number, "debug_add_age", player_id)
    Gui.register_element(age_val, unit_number, "debug_add_age_value", player_id)

    local happiness_row = DebugWidgets.labelled(content, "sosciencity.happiness", true)
    local add_happiness = NumericTextField.create(happiness_row, nil, {min = 0, step = 1})
    add_happiness.text = "10"
    Gui.register_element(add_happiness, unit_number, "debug_add_happiness", player_id)

    local health_row = DebugWidgets.labelled(content, "sosciencity.health", true)
    local add_health = NumericTextField.create(health_row, nil, {min = 0, step = 1})
    add_health.text = "10"
    Gui.register_element(add_health, unit_number, "debug_add_health", player_id)

    local sanity_row = DebugWidgets.labelled(content, "sosciencity.sanity", true)
    local add_sanity = NumericTextField.create(sanity_row, nil, {min = 0, step = 1})
    add_sanity.text = "10"
    Gui.register_element(add_sanity, unit_number, "debug_add_sanity", player_id)


    separator(content)

    -- Remove inhabitants
    local remove_row = DebugWidgets.labelled(content, "city-view.debug-housing-remove", true)
    local remove_panel = NumericTextField.Panel.create(remove_row, nil, {step = 1, min = 1, max = HousingCore.get_capacity(entry), default = 1})
    Gui.register_element(remove_panel["numeric_input"], unit_number, "debug_remove_count", player_id)
    remove_row.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-remove-go"},
        tooltip = {"city-view.debug-housing-remove-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_remove"}
    }

    separator(content)

    -- Set HHS
    Label.heading_3(content, {"city-view.debug-housing-set-hhs"})
    content.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-set-hhs-go"},
        tooltip = {"city-view.debug-housing-set-hhs-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_set_hhs"}
    }

    local hhs_happiness_row = DebugWidgets.labelled(content, "sosciencity.happiness", true)
    local happy = NumericTextField.create(hhs_happiness_row, nil, {min = 0, step = 0.1})
    happy.text = tostring(entry[EK.happiness])
    Gui.register_element(happy, unit_number, "debug_hhs_happiness", player_id)

    local hhs_health_row = DebugWidgets.labelled(content, "sosciencity.health", true)
    local hhs_health = NumericTextField.create(hhs_health_row, nil, {min = 0, step = 0.1})
    hhs_health.text = tostring(entry[EK.health])
    Gui.register_element(hhs_health, unit_number, "debug_hhs_health", player_id)

    local hhs_sanity_row = DebugWidgets.labelled(content, "sosciencity.sanity", true)
    local hhs_sanity = NumericTextField.create(hhs_sanity_row, nil, {min = 0, step = 0.1})
    hhs_sanity.text = tostring(entry[EK.sanity])
    Gui.register_element(hhs_sanity, unit_number, "debug_hhs_sanity", player_id)


    -- Infect
    separator(content)
    local infect_section = content.add {type = "flow", direction = "vertical"}
    Label.heading_3(infect_section, {"city-view.debug-housing-infect"})
    infect_section.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-infect-go"},
        tooltip = {"city-view.debug-housing-infect-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_infect"}
    }
    local infect_scope_dd, infect_target_dd = DebugWidgets.build_scope_picker(infect_section, unit_number, "debug_infect_target")
    Gui.register_element(infect_scope_dd, unit_number, "debug_infect_scope", player_id)
    Gui.register_element(infect_target_dd, unit_number, "debug_infect_target", player_id)
    local infect_count_row = DebugWidgets.labelled(infect_section, "city-view.debug-infect-count", true)
    local infect_count = NumericTextField.create(infect_count_row, nil, {step = 1, min = 1, max = entry[EK.inhabitants]})
    infect_count.text = "1"
    Gui.register_element(infect_count, unit_number, "debug_infect_count", player_id)

    -- Cure
    separator(content)
    local cure_section = content.add {type = "flow", direction = "vertical"}
    Label.heading_3(cure_section, {"city-view.debug-housing-cure"})
    cure_section.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-cure-go"},
        tooltip = {"city-view.debug-housing-cure-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_cure"}
    }
    local cure_scope_dd, cure_target_dd = DebugWidgets.build_scope_picker(cure_section, unit_number, "debug_cure_target")
    Gui.register_element(cure_scope_dd, unit_number, "debug_cure_scope", player_id)
    Gui.register_element(cure_target_dd, unit_number, "debug_cure_target", player_id)
    local cure_count_row = DebugWidgets.labelled(cure_section, "city-view.debug-infect-count", true)
    local cure_count = NumericTextField.create(cure_count_row, nil, {step = 1, min = 1, max = entry[EK.inhabitants] - entry[EK.diseases][DiseaseGroup.HEALTHY]})
    cure_count.text = "1"
    Gui.register_element(cure_count, unit_number, "debug_cure_count", player_id)

    -- Blood donation + garbage
    separator(content)
    content.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-blood-donation-go"},
        tooltip = {"city-view.debug-housing-blood-donation-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_blood_donation"}
    }
    content.add {
        type = "button", style = "red_button",
        caption = {"city-view.debug-housing-garbage-go"},
        tooltip = {"city-view.debug-housing-garbage-tooltip"},
        tags = {sosciencity_gui_event = "housing_debug_garbage"}
    }
end

local function create_housing_details(container, entry, player_id)
    DetailsView.update_header(container, entry)

    local tabbed_pane = DetailsView.get_or_create_tabbed_pane(container)

    local caste_id = entry[EK.type]
    add_housing_general_info_tab(tabbed_pane, entry, caste_id, player_id)
    add_housing_detailed_info_tab(tabbed_pane, entry, player_id)
    add_housing_diet_tab(tabbed_pane, entry, caste_id)

    if DevMode.is_active() then
        add_housing_debug_tab(tabbed_pane, entry, player_id)
    end
end

local function read(entry, key, event)
    return tonumber(Gui.get_element(entry[EK.unit_number], key, event.player_index).text)
end

Gui.set_click_handler("housing_debug_add", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    local unit_number = entry[EK.unit_number]
    local count = read(entry, "debug_add_count", event)
    local happiness = read(entry, "debug_add_happiness", event)
    local health = read(entry, "debug_add_health", event)
    local sanity = read(entry, "debug_add_sanity", event)
    local player = game.players[event.player_index]
    if not count or count < 1 or not happiness or not health or not sanity then
        player.print({"city-view.debug-invalid-count"})
        return
    end
    local gender_idx = Gui.get_element(unit_number, "debug_add_gender", event.player_index).selected_index
    local egg_idx = Gui.get_element(unit_number, "debug_add_egg", event.player_index).selected_index
    local age_idx = Gui.get_element(unit_number, "debug_add_age", event.player_index).selected_index
    local age_value = (age_idx == 3) and read(entry, "debug_add_age_value", event) or nil
    if age_idx == 3 and (not age_value or age_value < 0) then
        player.print({"city-view.debug-invalid-count"})
        return
    end
    local genders = DebugWidgets.make_gender_group(gender_idx, egg_idx, count)
    local ages = DebugWidgets.make_age_group(age_idx, count, age_value)
    local group = InhabitantGroup.new(entry[EK.type], count, happiness, health, sanity, nil, genders, ages)
    local added = Inhabitants.add_to_house(entry, group, MoveCause.copy, true)
    player.print({"city-view.debug-housing-add-done", added, count})
end)

Gui.set_click_handler("housing_debug_remove", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    local count = read(entry, "debug_remove_count", event)
    local player = game.players[event.player_index]
    if not count or count < 1 then
        player.print({"city-view.debug-invalid-count"})
        return
    end
    local before = entry[EK.inhabitants]
    InhabitantGroup.take(entry, count)  -- discards taken group (vanish semantics)
    local removed = before - entry[EK.inhabitants]
    Inhabitants.update_free_space_status(entry)
    player.print({"city-view.debug-housing-remove-done", removed})
end)

Gui.set_click_handler("housing_debug_set_hhs", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    local happiness = read(entry, "debug_hhs_happiness", event)
    local health = read(entry, "debug_hhs_health", event)
    local sanity = read(entry, "debug_hhs_sanity", event)
    local player = game.players[event.player_index]
    if not happiness or not health or not sanity then
        player.print({"city-view.debug-invalid-count"})
        return
    end
    entry[EK.happiness] = happiness
    entry[EK.health] = health
    entry[EK.sanity] = sanity
    player.print({"city-view.debug-housing-set-hhs-done"})
end)

Gui.set_click_handler("housing_debug_infect", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    local player = game.players[event.player_index]
    local scope_idx = Gui.get_element(entry[EK.unit_number], "debug_infect_scope", event.player_index).selected_index
    local target_idx = Gui.get_element(entry[EK.unit_number], "debug_infect_target", event.player_index).selected_index
    local count = read(entry, "debug_infect_count", event)
    if not count or count < 1 then
        player.print({"city-view.debug-invalid-count"})
        return
    end
    local sickened = DebugWidgets.apply_infection_to_entry(entry, count, scope_idx, target_idx)
    player.print({"city-view.debug-housing-infect-done", sickened, count})
end)

Gui.set_click_handler("housing_debug_cure", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    local player = game.players[event.player_index]
    local scope_idx = Gui.get_element(entry[EK.unit_number], "debug_cure_scope", event.player_index).selected_index
    local target_idx = Gui.get_element(entry[EK.unit_number], "debug_cure_target", event.player_index).selected_index
    local count = read(entry, "debug_cure_count", event)
    if not count or count < 1 then
        player.print({"city-view.debug-invalid-count"})
        return
    end
    local cured = DebugWidgets.apply_cure_to_entry(entry, count, scope_idx, target_idx)
    player.print({"city-view.debug-housing-cure-done", cured, count})
end)

Gui.set_click_handler("housing_debug_blood_donation", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    local player = game.players[event.player_index]
    local hospitals = Neighborhood.get_by_type(entry, Type.improvised_hospital)
    Tirislib.Arrays.merge(hospitals, Neighborhood.get_by_type(entry, Type.hospital))
    for _, hospital in pairs(hospitals) do
        if Hospital.try_blood_donation(hospital, entry) then
            player.print({"city-view.debug-housing-blood-donation-done"})
            return
        end
    end
    player.print({"city-view.debug-housing-blood-donation-noop"})
end)

Gui.set_click_handler("housing_debug_garbage", function(event)
    local entry = Register.try_get(storage.details_view[event.player_index])
    if not entry then return end
    Consumption.produce_garbage(entry, "garbage", 1)
    game.players[event.player_index].print({"city-view.debug-housing-garbage-done"})
end)

DetailsView.register_type(Type.empty_house, {
    creater = create_empty_housing_details,
    updater = update_empty_housing_details
})
for _, caste in pairs(Castes.all) do
    DetailsView.register_type(caste.type, {
        creater = create_housing_details,
        updater = update_housing_details
    })
end

local HEALTHY = DiseaseGroup.HEALTHY
for _, caste in pairs(Castes.all) do
    BuildingOverview.register_type(caste.name .. "-housing", {
        types = {caste.type},
        layout = "grid",
        stats_creator = function(flow, entry)
            local inhabitants = entry[EK.inhabitants]
            local capacity = HousingCore.get_capacity(entry)
            flow.add {
                type = "label",
                caption = {"sosciencity.show-inhabitants", inhabitants, capacity}
            }

            local hhs = flow.add {type = "flow", direction = "horizontal"}
            hhs.style.horizontal_spacing = 8

            local happiness = round_to_step(entry[EK.happiness] or 0, 0.1)
            local happiness_label = hhs.add {
                type = "label",
                caption = {"", {"sosciencity.happiness"}, ": ", happiness}
            }
            if happiness < caste.full_strike_threshold then
                happiness_label.style.font_color = Color.red
            elseif happiness < caste.strike_begin_threshold then
                happiness_label.style.font_color = Color.orange
            else
                happiness_label.style.font_color = Color.green
            end

            hhs.add {type = "label", caption = {"", {"sosciencity.health"}, ": ", round_to_step(entry[EK.health] or 0, 0.1)}}
            hhs.add {type = "label", caption = {"", {"sosciencity.sanity"}, ": ", round_to_step(entry[EK.sanity] or 0, 0.1)}}

            local sick = inhabitants - (entry[EK.diseases][HEALTHY] or inhabitants)
            if sick > 0 then
                flow.add {type = "label", caption = {"sosciencity.sick-count", sick}}
            end

            if (entry[EK.employed] or 0) < inhabitants then
                flow.add {type = "label", caption = {"sosciencity.unemployed"}}
            end
        end
    })
end
