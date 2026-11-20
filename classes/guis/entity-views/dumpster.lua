--- Details view for the dumpster.

-- enums
local EK = require("enums.entry-key")
local Type = require("enums.type")

-- constants
local Castes = require("constants.castes")
local Food = require("constants.food")
local InhabitantsConstants = require("constants.inhabitants")
local Time = require("constants.time")

local DevMode = require("classes.dev-mode")
local Dumpster = require("classes.entities.dumpster")
local Gui = require("classes.gui")
local BuildingOverview = require("classes.guis.building-overview")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local round_to_step = Tirislib.Utils.round_to_step
local display_item_stack = Tirislib.Locales.display_item_stack
local Table = Tirislib.Tables
local Luaq_from = Tirislib.Luaq.from
local Datalist = Elements.Datalist

local average_calories = Luaq_from(Food.values):select_key("calories"):call(Table.average)

local function analyse_garbage_output(entry)
    local inhabitant_count = 0
    local garbage = 0
    local calorific_demand = 0

    for _, caste in pairs(Castes.all) do
        local caste_inhabitants = 0
        for _, house in Neighborhood.iterate_type(entry, caste.type) do
            caste_inhabitants = caste_inhabitants + house[EK.inhabitants]
        end
        inhabitant_count = inhabitant_count + caste_inhabitants

        garbage = garbage + caste_inhabitants * caste.garbage_coefficient
        calorific_demand = calorific_demand + caste_inhabitants * caste.calorific_demand
    end

    return inhabitant_count, garbage, InhabitantsConstants.food_leftovers_chance * calorific_demand / average_calories
end

local function update_dumpster(container, entry, player_id)
    DetailsView.update_general(container, entry, player_id)

    local tabbed_pane = container.tabpane
    local building_data = Elements.Tabs.get_content(tabbed_pane, "general").building

    local inhabitants, garbage, food_leftovers = analyse_garbage_output(entry)
    Datalist.set_kv_pair_value(
        building_data,
        "dependants",
        {
            "sosciencity.value-with-unit",
            inhabitants,
            {"sosciencity.inhabitants"}
        }
    )
    Datalist.set_kv_pair_value(
        building_data,
        "garbage",
        {
            "sosciencity.fraction",
            display_item_stack("garbage", round_to_step(garbage * Time.minute, 0.1)),
            {"sosciencity.minute"}
        }
    )
    Datalist.set_kv_pair_value(
        building_data,
        "food_leftovers",
        {
            "sosciencity.fraction",
            display_item_stack("food-leftovers", round_to_step(food_leftovers * Time.minute, 0.1)),
            {"sosciencity.minute"}
        }
    )
end

local function create_dumpster_debug_tab(tabbed_pane, entry)
    local content = Elements.Tabs.create(tabbed_pane, "debug", {"city-view.debug-tab"}, "sosciencity_details_tab")
    content.add {
        type = "checkbox",
        state = Dumpster.is_debug_emptying(entry),
        caption = {"city-view.debug-dumpster-emptying"},
        tooltip = {"city-view.debug-dumpster-emptying-tooltip"},
        tags = {sosciencity_gui_event = "debug_dumpster_emptying", unit_number = entry[EK.unit_number]}
    }
end

Gui.set_checked_state_handler(
    "debug_dumpster_emptying",
    function(event)
        local entry = Register.try_get(event.element.tags.unit_number)
        if entry then
            Dumpster.set_debug_emptying(entry, event.element.state)
        end
    end
)

local function create_dumpster(container, entry, player_id)
    local tabbed_pane = DetailsView.create_general(container, entry, player_id)

    local general = Elements.Tabs.get_content(tabbed_pane, "general")
    local building_data = general.building

    Datalist.add_kv_pair(building_data, "dependants", {"sosciencity.dependants"})
    Datalist.add_kv_pair(building_data, "garbage", {"item-name.garbage"})
    Datalist.add_kv_pair(building_data, "food_leftovers")

    if DevMode.is_active() then
        create_dumpster_debug_tab(tabbed_pane, entry)
    end

    update_dumpster(container, entry)
end

DetailsView.register_type(Type.dumpster, {creater = create_dumpster, updater = update_dumpster})

BuildingOverview.register_type("dumpsters", {
    types = {Type.dumpster},
    layout = "grid",
    stats_creator = function(flow, entry)
        BuildingOverview.generic_stats_creator(flow, entry)
        local inhabitant_count = 0
        for _, caste in pairs(Castes.all) do
            for _, house in Neighborhood.iterate_type(entry, caste.type) do
                inhabitant_count = inhabitant_count + house[EK.inhabitants]
            end
        end
        flow.add {type = "label", caption = {"sosciencity.display-dependants", inhabitant_count}}
    end
})
