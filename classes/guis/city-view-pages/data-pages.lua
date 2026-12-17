local Diseases = require("constants.diseases")
local Food = require("constants.food")

local Gui = require("classes.gui")
local CityView = require("classes.guis.city-view")
local Elements = require("classes.guis.elements")
local Locale = require("classes.locale")

CityView.add_category("data", {"city-view.data"})

Elements.SortableList.linked["food"] = {
    data = Food.values,
    categories = {
        {
            name = "name",
            localised_name = {"city-view.food"},
            content = function(entry)
                return {"", string.format("[item=%s] ", entry.name), entry.localised_name}
            end,
            tooltip = function(entry)
                return entry.localised_description
            end,
            order = function(entry)
                return entry.name
            end,
            constant_font = "default-bold"
        },
        {
            name = "calories",
            localised_name = {"sosciencity.calories"},
            content = function(entry)
                return {"sosciencity.value-with-unit", math.floor(entry.calories), {"sosciencity.kcal"}}
            end,
            order = function(entry)
                return entry.calories
            end
        },
        {
            name = "nutrition",
            localised_name = {"sosciencity.nutrition"},
            content = function(entry)
                local query = Tirislib.LazyLuaq.from_keyset(entry.nutrition_tags)

                if query:count() == 0 then
                    return {"nutrition-tag.none"}
                end

                local localised_tags = query:select(Locale.nutrition_tag):to_array()

                return Tirislib.Locales.create_enumeration(localised_tags, " · ")
            end,
            order = function(entry)
                return Tirislib.Tables.count(entry.nutrition_tags)
            end
        },
        {
            name = "healthiness",
            localised_name = {"sosciencity.health"},
            content = function(entry)
                return entry.healthiness
            end,
            order = function(entry)
                return entry.healthiness
            end
        },
        {
            name = "appeal",
            localised_name = {"sosciencity.appeal"},
            content = function(entry)
                return entry.appeal
            end,
            order = function(entry)
                return entry.appeal
            end
        },
        {
            name = "taste-category",
            localised_name = {"sosciencity.taste"},
            content = function(entry)
                return Locale.taste_category(entry.taste_category)
            end,
            order = function(entry)
                return entry.taste_category
            end
        }
    }
}

CityView.add_page {
    name = "food",
    category = "data",
    localised_name = {"city-view.food"},
    creator = function(container)
        Elements.Label.heading_1(container, {"city-view.food-text-1"})
        Elements.SortableList.create(container, "food")
    end
}

local CATALOGUE = "disease-catalogue"

--- Fills the disease list of the given player's catalogue with the diseases that pass its filters.
--- The filters are kept in the tags of the list: the selected treatment and the selected category, both optional.
--- @param player_id integer
local function fill_disease_catalogue(player_id)
    local list = Gui.get_element(CATALOGUE, "list", player_id)
    local filters = list.tags
    local treatment = filters.treatment
    local category_diseases = filters.category and Diseases.categories[filters.category]

    list.clear()
    for id, disease in pairs(Diseases.values) do
        if (not treatment or disease.treatment == treatment)
            and (not category_diseases or category_diseases[id] ~= nil) then
            local disease_treatment = Diseases.treatments[disease.treatment]
            local row = list.add {type = "flow", direction = "horizontal"}
            row.add {
                type = "sprite",
                sprite = disease_treatment.sprite,
                tooltip = disease_treatment.localised_name
            }
            row.add {
                type = "label",
                caption = disease.localised_description,
                style = "sosciencity_paragraph"
            }
        end
    end
end

--- Toggles one filter button. Each filter (treatment or category) has at most one selected button.
Gui.set_click_handler(
    "filter_ichd",
    function(event)
        local player_id = event.player_index
        local tags = event.element.tags
        local filter = tags.filter
        local value = tags.value

        local list = Gui.get_element(CATALOGUE, "list", player_id)
        local filters = list.tags
        local previous = filters[filter]

        if previous then
            Gui.get_element(CATALOGUE, filter .. previous, player_id).toggled = false
        end
        if previous == value then
            filters[filter] = nil
        else
            filters[filter] = value
            event.element.toggled = true
        end
        list.tags = filters

        fill_disease_catalogue(player_id)
    end
)

local function add_filter_button(parent, filter, value, caption, tooltip)
    local button =
        parent.add {
        type = "button",
        caption = caption,
        tooltip = tooltip,
        tags = {
            sosciencity_gui_event = "filter_ichd",
            filter = filter,
            value = value
        },
        style = "sosciencity_sortable_list_head"
    }
    Gui.register_element(button, CATALOGUE, filter .. value, parent.player_index)
end

CityView.add_page {
    name = "diseases",
    category = "data",
    localised_name = {"city-view.diseases"},
    creator = function(container)
        Elements.Label.heading_1(container, {"city-view.ICHD"})
        Elements.Label.paragraph(container, {"city-view.ICHD-intro"})

        Elements.Label.heading_3(container, {"city-view.filter-by-treatment"})
        local treatment_filters =
            container.add {
            type = "table",
            column_count = #Diseases.treatments
        }
        for id, treatment in pairs(Diseases.treatments) do
            add_filter_button(
                treatment_filters,
                "treatment",
                id,
                {"", treatment.icon, " ", treatment.localised_name},
                {"treatment-description." .. treatment.name}
            )
        end

        Elements.Label.heading_3(container, {"city-view.filter-by-cause"})
        local largest_group = 0
        for _, group in pairs(Diseases.category_groups) do
            largest_group = math.max(largest_group, #group.categories)
        end
        local category_filters =
            container.add {
            type = "table",
            column_count = 1 + largest_group
        }
        for _, group in pairs(Diseases.category_groups) do
            local group_label =
                category_filters.add {
                type = "label",
                caption = {"disease-category-group." .. group.name}
            }
            group_label.style.font = "default-bold"

            for _, category in pairs(group.categories) do
                add_filter_button(
                    category_filters,
                    "category",
                    category,
                    Locale.disease_category(category),
                    Locale.disease_category_description(category)
                )
            end
            for _ = #group.categories + 1, largest_group do
                category_filters.add {type = "empty-widget"}
            end
        end

        local list =
            container.add {
            type = "table",
            column_count = 1,
            style = "sosciencity_sortable_list",
            tags = {}
        }
        Gui.register_element(list, CATALOGUE, "list", container.player_index)

        fill_disease_catalogue(container.player_index)
    end
}

local ItemConstants = require("constants.item-constants")

Elements.SortableList.linked["compostables"] = {
    data = Tirislib.Luaq.from(ItemConstants.compost_values):select(
        function(name, humus)
            local prototype = prototypes.item[name]

            return {
                name = name,
                humus = humus,
                mold = ItemConstants.mold_producers[name],
                localised_name = prototype.localised_name,
                localised_description = prototype.localised_description
            }
        end
    ):to_table(),
    categories = {
        {
            name = "name",
            localised_name = {"city-view.item"},
            content = function(entry)
                return {"", string.format("[item=%s] ", entry.name), entry.localised_name}
            end,
            tooltip = function(entry)
                return entry.localised_description
            end,
            order = function(entry)
                return entry.name
            end,
            constant_font = "default-bold"
        },
        {
            name = "compost",
            localised_name = {"item-name.humus"},
            content = function(entry)
                return entry.humus
            end,
            order = function(entry)
                return entry.humus
            end,
            alignment = "center"
        },
        {
            name = "mold",
            localised_name = {"city-view.produces-mold"},
            content = function(entry)
                return entry.mold and "✔" or ""
            end,
            order = function(entry)
                return entry.mold and 1 or 0
            end,
            alignment = "center"
        }
    }
}

CityView.add_page {
    name = "compost",
    category = "data",
    localised_name = {"city-view.composting-text1"},
    creator = function(container)
        Elements.Label.heading_1(container, {"city-view.compostables-head"})
        Elements.SortableList.create(container, "compostables")
    end
}

local DrinkingWater = require("constants.drinking-water")

Elements.SortableList.linked["drinking-water"] = {
    data = DrinkingWater.values,
    categories = {
        {
            name = "name",
            localised_name = {"sosciencity.drinking-water"},
            content = function(entry)
                return {"", string.format("[fluid=%s] ", entry.name), entry.localised_name}
            end,
            tooltip = function(entry)
                return entry.localised_description
            end,
            order = function(entry)
                return entry.name
            end,
            constant_font = "default-bold"
        },
        {
            name = "healthiness",
            localised_name = {"sosciencity.health"},
            content = function(entry)
                return entry.healthiness
            end,
            order = function (entry)
                return entry.healthiness
            end
        }
    }
}

CityView.add_page {
    name = "drinking-water",
    category = "data",
    localised_name = {"sosciencity.drinking-water"},
    creator = function(container)
        Elements.Label.heading_1(container, {"sosciencity.drinking-water"})
        Elements.SortableList.create(container, "drinking-water")
    end
}
