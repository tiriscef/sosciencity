--- Details view for the market.

-- enums
local EK = require("enums.entry-key")
local Type = require("enums.type")

-- constants
local Castes = require("constants.castes")
local Food = require("constants.food")
local Time = require("constants.time")

local DevMode = require("classes.dev-mode")
local Market = require("classes.entities.market")
local Gui = require("classes.gui")
local BuildingOverview = require("classes.guis.building-overview")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")
local Consumption = require("classes.consumption")
local Inventories = require("classes.inventories")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local floor = math.floor
local round = Tirislib.Utils.round
local display_time = Tirislib.Locales.display_time
local Datalist = Elements.Datalist

local function analyse_dependants(entry, consumption_key)
    local inhabitant_count = 0
    local consumption = 0

    for _, caste in pairs(Castes.all) do
        local caste_inhabitants = 0
        for _, house in Neighborhood.iterate_type(entry, caste.type) do
            caste_inhabitants = caste_inhabitants + house[EK.inhabitants]
        end

        inhabitant_count = inhabitant_count + caste_inhabitants
        consumption = consumption + caste_inhabitants * caste[consumption_key]
    end

    return inhabitant_count, consumption
end

local function update_market(container, entry, player_id)
    DetailsView.update_general(container, entry, player_id)

    local tabbed_pane = container.tabpane
    local building_data = Elements.Tabs.get_content(tabbed_pane, "general").building

    local amount = Consumption.count_calories(Inventories.get_chest_inventory(entry))

    Datalist.set_kv_pair_value(
        building_data,
        "content",
        {"sosciencity.value-with-unit", round(amount), {"sosciencity.kcal"}}
    )

    local inhabitants, consumption = analyse_dependants(entry, "calorific_demand")
    Datalist.set_kv_pair_value(
        building_data,
        "dependants",
        {
            "sosciencity.display-dependants",
            inhabitants
        }
    )
    Datalist.set_kv_pair_value(
        building_data,
        "dependants-demand",
        {"sosciencity.show-calorific-demand", round(consumption * Time.minute)}
    )

    if consumption > 0 then
        Datalist.set_kv_pair_value(
            building_data,
            "supply",
            {"sosciencity.display-supply", display_time(floor(amount / consumption))}
        )
    else
        Datalist.set_kv_pair_value(building_data, "supply", "-")
    end
end

local food_names

--- Returns the names of all foods that exist as items, sorted. Built on first use, prototypes aren't
--- available while control.lua is parsed.
local function get_food_names()
    if not food_names then
        food_names = {}
        for name in pairs(Food.values) do
            if prototypes.item[name] then
                food_names[#food_names + 1] = name
            end
        end
        table.sort(food_names)
    end
    return food_names
end

local function create_market_debug_tab(tabbed_pane, entry, player_id)
    local unit_number = entry[EK.unit_number]
    local content = Elements.Tabs.create(tabbed_pane, "debug", {"city-view.debug-tab"}, "sosciencity_details_tab")

    Elements.Label.heading_3(content, {"city-view.debug-market-stock"})
    local explanation = content.add {type = "label", caption = {"city-view.debug-market-stock-explanation"}}
    explanation.style.single_line = false

    local buttons = content.add {type = "flow", direction = "horizontal"}
    buttons.add {
        type = "button",
        caption = {"city-view.debug-select-all"},
        tags = {sosciencity_gui_event = "debug_market_foods_all", unit_number = unit_number, state = true}
    }
    buttons.add {
        type = "button",
        caption = {"city-view.debug-select-none"},
        tags = {sosciencity_gui_event = "debug_market_foods_all", unit_number = unit_number, state = false}
    }

    local food_table = content.add {type = "table", column_count = 2}
    for _, name in pairs(get_food_names()) do
        food_table.add {
            type = "checkbox",
            state = Market.is_debug_stocked(entry, name),
            caption = {"", "[item=" .. name .. "] ", prototypes.item[name].localised_name},
            tags = {sosciencity_gui_event = "debug_market_food_toggled", unit_number = unit_number, food = name}
        }
    end
    Gui.register_element(food_table, unit_number, "debug_foods", player_id)
end

local function create_market(container, entry, player_id)
    local tabbed_pane = DetailsView.create_general(container, entry, player_id)

    local general = Elements.Tabs.get_content(tabbed_pane, "general")
    local building_data = general.building

    Datalist.add_kv_pair(building_data, "content", {"sosciencity.content"})
    Datalist.add_kv_pair(building_data, "dependants", {"sosciencity.dependants"})
    Datalist.add_kv_pair(building_data, "dependants-demand")
    Datalist.add_kv_pair(building_data, "supply", {"sosciencity.supply"})

    if DevMode.is_active() then
        create_market_debug_tab(tabbed_pane, entry, player_id)
    end

    update_market(container, entry)
end

local function refresh_food_checkboxes(entry, player_index)
    local food_table = Gui.get_element(entry[EK.unit_number], "debug_foods", player_index)
    if not food_table then
        return
    end
    for _, checkbox in pairs(food_table.children) do
        checkbox.state = Market.is_debug_stocked(entry, checkbox.tags.food)
    end
end

Gui.set_checked_state_handler(
    "debug_market_food_toggled",
    function(event)
        local tags = event.element.tags
        local entry = Register.try_get(tags.unit_number)
        if entry then
            Market.set_debug_stocked(entry, tags.food, event.element.state)
        end
    end
)

Gui.set_click_handler(
    "debug_market_foods_all",
    function(event)
        local entry = Register.try_get(event.element.tags.unit_number)
        if not entry then return end
        for _, name in pairs(get_food_names()) do
            Market.set_debug_stocked(entry, name, event.element.tags.state)
        end
        refresh_food_checkboxes(entry, event.player_index)
    end
)

DetailsView.register_type(Type.market, {creater = create_market, updater = update_market})

BuildingOverview.register_type("markets", {
    types = {Type.market},
    layout = "grid",
    stats_creator = function(flow, entry)
        local kcal = round(Consumption.count_calories(Inventories.get_chest_inventory(entry)))
        flow.add {
            type = "label",
            caption = {"sosciencity.value-with-unit", kcal, {"sosciencity.kcal"}}
        }
    end
})
