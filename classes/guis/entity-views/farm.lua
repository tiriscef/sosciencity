--- Details view for the farm.

-- enums
local EK = require("enums.entry-key")
local Type = require("enums.type")

-- constants
local Biology = require("constants.biology")
local Buildings = require("constants.buildings")
local Time = require("constants.time")

local Farm = require("classes.entities.farm")
local Fertilization = require("classes.entities.fertilization")
local Pruning = require("classes.entities.pruning")
local TreeTapping = require("classes.entities.tree-tapping")
local DevMode = require("classes.dev-mode")
local Gui = require("classes.gui")
local BuildingOverview = require("classes.guis.building-overview")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")
local Inventories = require("classes.inventories")
local Register = require("classes.register")

local get_building_details = Buildings.get
local floor = math.floor
local format = string.format
local display_item_stack = Tirislib.Locales.display_item_stack
local Datalist = Elements.Datalist

local function update_farm(container, entry, player_id)
    DetailsView.update_general(container, entry, player_id)

    local tabbed_pane = container.tabpane
    local building_data = Elements.Tabs.get_content(tabbed_pane, "general").building

    local building_details = get_building_details(entry)

    local flora_details = Biology.flora[entry[EK.species]]
    if flora_details then
        Datalist.set_kv_pair_visibility(building_data, "biomass", flora_details.persistent)
        local biomass = entry[EK.biomass]
        if biomass ~= nil then
            Datalist.set_kv_pair_value(
                building_data,
                "biomass",
                {"sosciencity.display-biomass", floor(biomass), Farm.biomass_to_productivity(biomass)}
            )
        end

        if
            flora_details.required_module and
                not Inventories.assembler_has_module(entry[EK.entity], flora_details.required_module)
         then
            Datalist.set_kv_pair_value(
                building_data,
                "module",
                {"sosciencity.module-missing", display_item_stack(flora_details.required_module, 1)}
            )
            Datalist.set_kv_pair_visibility(building_data, "module", true)
        else
            Datalist.set_kv_pair_visibility(building_data, "module", false)
        end

        Datalist.set_kv_pair_visibility(building_data, "taps", flora_details.tapping ~= nil)
        if flora_details.tapping then
            Datalist.set_kv_pair_value(
                building_data,
                "taps",
                {
                    "sosciencity.show-taps",
                    TreeTapping.count_taps(entry[EK.tapped_by]),
                    TreeTapping.get_offered_taps(entry),
                    #Biology.biomass_per_tap
                }
            )
        end
    else
        -- no recipe set
        Datalist.set_kv_pair_visibility(building_data, "biomass", false)
        Datalist.set_kv_pair_visibility(building_data, "module", false)
        Datalist.set_kv_pair_visibility(building_data, "taps", false)
    end

    if building_details.accepts_plant_care then
        local humus_checkbox = Datalist.get_checkbox(building_data, "humus-mode")
        humus_checkbox.state = entry[EK.humus_mode]

        local pruning_checkbox = Datalist.get_checkbox(building_data, "pruning-mode")
        pruning_checkbox.state = entry[EK.pruning_mode]
    end
end

local function create_farm_debug_tab(tabbed_pane, entry, player_id)
    local content = Elements.Tabs.create(tabbed_pane, "debug", {"city-view.debug-tab"}, "sosciencity_details_tab")
    local row = content.add {type = "flow", direction = "horizontal"}
    row.style.vertical_align = "center"
    row.style.horizontal_spacing = 6

    row.add {type = "label", caption = {"sosciencity.biomass"}}
    local textfield =
        row.add {
        type = "textfield",
        numeric = true,
        allow_decimal = false,
        allow_negative = false
    }
    textfield.style.width = 80
    textfield.text = tostring(floor(entry[EK.biomass] or 0))
    Gui.register_element(textfield, entry[EK.unit_number], "debug_biomass", player_id)
    row.add {
        type = "button",
        style = "red_button",
        caption = {"city-view.debug-farm-set-biomass-go"},
        tooltip = {"city-view.debug-farm-set-biomass-tooltip", table.concat(Biology.biomass_per_tap, ", ")},
        tags = {sosciencity_gui_event = "debug_farm_set_biomass"}
    }
end

local function create_farm(container, entry, player_id)
    local tabbed_pane = DetailsView.create_general(container, entry, player_id)

    local general = Elements.Tabs.get_content(tabbed_pane, "general")
    local building_data = general.building

    Datalist.add_kv_pair(building_data, "biomass", {"sosciencity.biomass"})
    Datalist.add_kv_pair(building_data, "taps", {"sosciencity.taps"})
    Datalist.set_kv_pair_tooltip(building_data, "taps", {"sosciencity.taps-tooltip"})

    if get_building_details(entry).accepts_plant_care then
        local humus_checkbox, _ =
            Datalist.add_kv_checkbox(
            building_data,
            "humus-mode",
            format(Gui.unique_prefix_builder, "humus-mode", "farm"),
            {"sosciencity.humus-fertilization"},
            {"sosciencity.active"}
        )
        humus_checkbox.tags = {sosciencity_gui_event = "humus_mode_checkbox"}

        Datalist.add_kv_pair(
            building_data,
            "explain-humus",
            "",
            {
                "sosciencity.explain-humus-fertilization",
                Fertilization.workhours * Time.minute,
                Fertilization.consumption * Time.minute,
                Fertilization.speed_bonus
            }
        )

        local pruning_checkbox, _ =
            Datalist.add_kv_checkbox(
            building_data,
            "pruning-mode",
            format(Gui.unique_prefix_builder, "pruning-mode", "farm"),
            {"sosciencity.pruning"},
            {"sosciencity.active"}
        )
        pruning_checkbox.tags = {sosciencity_gui_event = "pruning_mode_checkbox"}

        Datalist.add_kv_pair(
            building_data,
            "explain-pruning",
            "",
            {"sosciencity.explain-pruning", Pruning.productivity}
        )
    end

    Datalist.add_kv_pair(building_data, "module")

    if DevMode.is_active() then
        create_farm_debug_tab(tabbed_pane, entry, player_id)
    end

    update_farm(container, entry)
end

Gui.set_checked_state_handler(
    "humus_mode_checkbox",
    function(event)
        local entry = Register.try_get(storage.details_view[event.player_index])
        entry[EK.humus_mode] = event.element.state
    end
)

Gui.set_checked_state_handler(
    "pruning_mode_checkbox",
    function(event)
        local entry = Register.try_get(storage.details_view[event.player_index])
        entry[EK.pruning_mode] = event.element.state
    end
)

Gui.set_click_handler(
    "debug_farm_set_biomass",
    function(event)
        local entry = Register.try_get(storage.details_view[event.player_index])
        if not entry then
            return
        end

        local player = game.players[event.player_index]
        local biomass = tonumber(Gui.get_element(entry[EK.unit_number], "debug_biomass", event.player_index).text)
        if not biomass then
            player.print({"city-view.debug-invalid-count"})
            return
        end
        local flora_details = Biology.flora[entry[EK.species]]
        if not (flora_details and flora_details.persistent) then
            player.print({"city-view.debug-farm-set-biomass-noop"})
            return
        end

        entry[EK.biomass] = biomass
        player.print({"city-view.debug-farm-set-biomass-done", biomass})
    end
)

DetailsView.register_type(Type.farm, {creater = create_farm, updater = update_farm})

BuildingOverview.register_type("farms", {
    types = {Type.farm},
    layout = "grid",
    stats_creator = function(flow, entry)
        BuildingOverview.generic_stats_creator(flow, entry)
        local recipe = entry[EK.entity].get_recipe()
        if recipe then
            flow.add {type = "label", caption = recipe.localised_name}
        end
    end
})
