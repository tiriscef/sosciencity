--- Details view for the tree tapper.

-- enums
local EK = require("enums.entry-key")
local Type = require("enums.type")

-- constants
local Biology = require("constants.biology")
local Buildings = require("constants.buildings")
local Time = require("constants.time")

local TreeTapping = require("classes.entities.tree-tapping")
local Gui = require("classes.gui")
local BuildingOverview = require("classes.guis.building-overview")
local DetailsView = require("classes.guis.details-view")
local Elements = require("classes.guis.elements")
local Register = require("classes.register")

local get_building_details = Buildings.get
local floor = math.floor
local min = math.min
local format = string.format
local Datalist = Elements.Datalist

local function get_permission_checkbox_name(product)
    return format(Gui.unique_prefix_builder, "tapping-permission", product)
end

local function get_product_cell_name(product)
    return "product-" .. product
end

--- Returns the tooltip of a product's permission: which species give it.
local function get_permission_tooltip(product)
    local species_names = {}
    for _, species in pairs(TreeTapping.species_by_product[product]) do
        species_names[#species_names + 1] = {
            "",
            "[item=" .. species .. "] ",
            Biology.get_species_localised_name(species, prototypes.item[species].localised_name)
        }
    end
    return {"sosciencity.tapping-permission", Tirislib.Locales.create_enumeration(species_names, ", ")}
end

local function get_capacity_caption(entry)
    return {
        "sosciencity.show-taps-capped",
        TreeTapping.count_taps(entry[EK.taps]),
        TreeTapping.get_effective_taps(entry),
        get_building_details(entry).taps
    }
end

local function update_tapped_trees(general, entry)
    local tapped_list = general.tapped_trees
    tapped_list.clear()

    for farm_uid, taps in pairs(entry[EK.taps]) do
        local farm = Register.try_get(farm_uid)
        if farm then
            local farm_entity = farm[EK.entity]
            local pos = farm_entity.position
            local product = Biology.flora[farm[EK.species]].tapping.product
            tapped_list.add {
                type = "label",
                name = "farm-" .. farm_uid,
                caption = {"sosciencity.slot-farm", farm_entity.localised_name, floor(pos.x), floor(pos.y)}
            }
            tapped_list.add {
                type = "label",
                name = "taps-" .. farm_uid,
                caption = {"sosciencity.show-tapped-tree", taps, "[item=" .. product .. "]"}
            }
        end
    end
end

local function update_tree_tapper(container, entry, player_id)
    DetailsView.update_general(container, entry, player_id)

    local tabbed_pane = container.tabpane
    local general = Elements.Tabs.get_content(tabbed_pane, "general")

    Datalist.set_kv_pair_value(general.building, "capacity", get_capacity_caption(entry))

    local product_list = general.tapped_products
    local progress = entry[EK.tapping_progress]
    local tapped_products = TreeTapping.get_tapped_products(entry)
    for _, product in pairs(TreeTapping.products) do
        product_list[get_permission_checkbox_name(product)].state = TreeTapping.is_allowed(entry, product)

        -- only products that some tap yields right now make progress
        local progressbar = product_list[get_product_cell_name(product)].progress
        progressbar.visible = tapped_products[product] == true
        if progressbar.visible then
            local value = min(progress[product] or 0, 1)
            progressbar.value = value
            progressbar.tooltip = {"sosciencity.tapping-progress", floor(value * 100)}
        end
    end

    update_tapped_trees(general, entry)
end

local function create_tree_tapper(container, entry, player_id)
    local tabbed_pane = DetailsView.create_general(container, entry, player_id)

    local general = Elements.Tabs.get_content(tabbed_pane, "general")
    local building_data = general.building

    Datalist.add_kv_pair(building_data, "capacity", {"sosciencity.capacity"})
    Datalist.set_kv_pair_tooltip(building_data, "capacity", {"sosciencity.show-taps-capped-tooltip"})

    local thresholds = Biology.biomass_per_tap
    Datalist.add_kv_pair(
        building_data,
        "explain-tapping",
        {"sosciencity.tapping"},
        {"sosciencity.explain-tapping", #thresholds, thresholds[1], floor(thresholds[1] / Time.minute * Time.second)}
    )

    Elements.Label.header_label(general, "header-tapped-products", {"sosciencity.tapped-products"})
    local product_list = Datalist.create(general, "tapped_products", 2)
    for _, product in pairs(TreeTapping.products) do
        local tooltip = get_permission_tooltip(product)
        local cell = product_list.add {type = "flow", name = get_product_cell_name(product), direction = "vertical"}
        cell.style.horizontally_stretchable = true
        cell.add {
            type = "label",
            name = "label",
            caption = {"sosciencity.show-tapped-product", "[item=" .. product .. "]", prototypes.item[product].localised_name},
            tooltip = tooltip
        }
        local progressbar = cell.add {type = "progressbar", name = "progress", visible = false}
        progressbar.style.horizontally_stretchable = true

        product_list.add {
            type = "checkbox",
            name = get_permission_checkbox_name(product),
            state = true,
            tooltip = tooltip,
            tags = {sosciencity_gui_event = "tapping_permission_checkbox", product = product}
        }
    end

    Elements.Label.header_label(general, "header-tapped-trees", {"sosciencity.tapped-trees"})
    Datalist.create(general, "tapped_trees", 2)

    update_tree_tapper(container, entry, player_id)
end

Gui.set_checked_state_handler(
    "tapping_permission_checkbox",
    function(event)
        local entry = Register.try_get(storage.details_view[event.player_index])
        if entry then
            entry[EK.tapping_permissions][event.element.tags.product] = event.element.state
        end
    end
)

DetailsView.register_type(
    Type.tree_tapper,
    {creater = create_tree_tapper, updater = update_tree_tapper}
)

BuildingOverview.register_type("tree-tappers", {
    types = {Type.tree_tapper},
    layout = "grid",
    stats_creator = function(flow, entry)
        BuildingOverview.generic_stats_creator(flow, entry)
        flow.add {
            type = "label",
            caption = get_capacity_caption(entry)
        }
    end
})
