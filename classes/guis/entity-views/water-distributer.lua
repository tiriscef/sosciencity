--- Details view for the water distributer.

-- enums
local EK = require("enums.entry-key")
local Type = require("enums.type")

-- constants
local Castes = require("constants.castes")
local DrinkingWater = require("constants.drinking-water")
local Time = require("constants.time")

local DevMode = require("classes.dev-mode")
local WaterDistributer = require("classes.entities.water-distributer")
local Gui = require("classes.gui")
local BuildingOverview = require("classes.guis.building-overview")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")
local Locale = require("classes.locale")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local floor = math.floor
local format = string.format
local round_to_step = Tirislib.Utils.round_to_step
local display_fluid_stack = Tirislib.Locales.display_fluid_stack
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

local function create_water_catalogue(container)
    local tabbed_pane = DetailsView.get_or_create_tabbed_pane(container)
    local tab = Elements.Tabs.create(tabbed_pane, "waters", {"sosciencity.drinking-water"}, "sosciencity_details_tab")

    local data_list = Datalist.create(tab, "waters", 2)
    data_list.style.column_alignments[2] = "right"

    -- header
    Datalist.add_kv_pair(
        data_list,
        "head",
        {"sosciencity.drinking-water"},
        {"sosciencity.health"},
        "default-bold",
        "default-bold"
    )
    data_list["key-head"].style.width = 220

    local fluid_prototypes = prototypes.fluid

    for water, data in pairs(DrinkingWater.values) do
        local water_representation = {"", format("[fluid=%s]  ", water), fluid_prototypes[water].localised_name}
        Datalist.add_operand_entry(data_list, water, water_representation, Locale.integer_summand(data.healthiness))
    end
end

local function update_water_distributer(container, entry, player_id)
    DetailsView.update_general(container, entry, player_id)

    local tabbed_pane = container.tabpane
    local building_data = Elements.Tabs.get_content(tabbed_pane, "general").building

    local water = entry[EK.water_name]
    local amount

    if water then
        amount = entry[EK.entity].get_fluid_count(water)
        Datalist.set_kv_pair_value(building_data, "content", display_fluid_stack(water, floor(amount)))
    else
        amount = 0
        Datalist.set_kv_pair_value(building_data, "content", "-")
    end

    local inhabitants, consumption = analyse_dependants(entry, "water_demand")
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
        {"sosciencity.show-water-demand", round_to_step(consumption * Time.minute, 0.1)}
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

-- the drop-down's items after "off", in the order of the constants
local debug_water_names = {}
for name in pairs(DrinkingWater.values) do
    debug_water_names[#debug_water_names + 1] = name
end

local function create_water_distributer_debug_tab(tabbed_pane, entry)
    local content = Elements.Tabs.create(tabbed_pane, "debug", {"city-view.debug-tab"}, "sosciencity_details_tab")

    local items = {{"city-view.debug-water-off"}}
    local selected_index = 1
    local current = WaterDistributer.get_debug_water(entry)
    for i, name in pairs(debug_water_names) do
        items[i + 1] = {"", "[fluid=" .. name .. "] ", prototypes.fluid[name].localised_name}
        if name == current then
            selected_index = i + 1
        end
    end

    local row = content.add {type = "flow", direction = "horizontal"}
    row.style.vertical_align = "center"
    row.style.horizontal_spacing = 6
    row.add {type = "label", caption = {"city-view.debug-water"}, tooltip = {"city-view.debug-water-tooltip"}}
    row.add {
        type = "drop-down",
        items = items,
        selected_index = selected_index,
        tooltip = {"city-view.debug-water-tooltip"},
        tags = {sosciencity_gui_event = "debug_water_selected", unit_number = entry[EK.unit_number]}
    }
end

Gui.set_selection_state_changed_handler(
    "debug_water_selected",
    function(event)
        local entry = Register.try_get(event.element.tags.unit_number)
        if entry then
            -- index 1 is "off", so this is nil for it
            WaterDistributer.set_debug_water(entry, debug_water_names[event.element.selected_index - 1])
        end
    end
)

local function create_water_distributer(container, entry, player_id)
    local tabbed_pane = DetailsView.create_general(container, entry, player_id)

    local general = Elements.Tabs.get_content(tabbed_pane, "general")
    local building_data = general.building

    Datalist.add_kv_pair(building_data, "content", {"sosciencity.content"})
    Datalist.add_kv_pair(building_data, "dependants", {"sosciencity.dependants"})
    Datalist.add_kv_pair(building_data, "dependants-demand")
    Datalist.add_kv_pair(building_data, "supply", {"sosciencity.supply"})

    if DevMode.is_active() then
        create_water_distributer_debug_tab(tabbed_pane, entry)
    end

    update_water_distributer(container, entry)

    create_water_catalogue(container)
end

DetailsView.register_type(
    Type.water_distributer,
    {creater = create_water_distributer, updater = update_water_distributer}
)

BuildingOverview.register_type("water-distributers", {
    types = {Type.water_distributer},
    layout = "grid",
    stats_creator = function(flow, entry)
        BuildingOverview.generic_stats_creator(flow, entry)
        local water = entry[EK.water_name]
        if water then
            local amount = floor(entry[EK.entity].get_fluid_count(water))
            flow.add {type = "label", caption = display_fluid_stack(water, amount)}
        end
    end
})
