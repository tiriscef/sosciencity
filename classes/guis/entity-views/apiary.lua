--- Details view for the apiary.

-- enums
local Type = require("enums.type")

-- constants
local Buildings = require("constants.buildings")

local Apiary = require("classes.entities.apiary")
local BuildingOverview = require("classes.guis.building-overview")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")

local get_building_details = Buildings.get
local round_to_step = Tirislib.Utils.round_to_step
local Datalist = Elements.Datalist

local function get_forage_caption(entry)
    local forage, farm_count = Apiary.get_forage(entry)
    return {"sosciencity.show-forage", round_to_step(forage, 0.1), get_building_details(entry).forage_needed, farm_count}
end

local function update_apiary(container, entry, player_id)
    DetailsView.update_general(container, entry, player_id)

    local general = Elements.Tabs.get_content(container.tabpane, "general")
    Datalist.set_kv_pair_value(general.building, "forage", get_forage_caption(entry))
end

local function create_apiary(container, entry, player_id)
    local tabbed_pane = DetailsView.create_general(container, entry, player_id)

    local building_data = Elements.Tabs.get_content(tabbed_pane, "general").building

    Datalist.add_kv_pair(building_data, "forage", {"sosciencity.forage"})
    Datalist.set_kv_pair_tooltip(building_data, "forage", {"sosciencity.forage-tooltip"})

    Datalist.add_kv_pair(
        building_data,
        "explain-pollination",
        {"sosciencity.pollination"},
        {"sosciencity.explain-pollination", Apiary.pollination}
    )

    update_apiary(container, entry, player_id)
end

DetailsView.register_type(
    Type.apiary,
    {creater = create_apiary, updater = update_apiary}
)

BuildingOverview.register_type("apiaries", {
    types = {Type.apiary},
    layout = "grid",
    stats_creator = function(flow, entry)
        BuildingOverview.generic_stats_creator(flow, entry)
        flow.add {
            type = "label",
            caption = get_forage_caption(entry)
        }
    end
})
