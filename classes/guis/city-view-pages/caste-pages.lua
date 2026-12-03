local Castes = require("constants.castes")
local Time = require("constants.time")

local CityView = require("classes.guis.city-view")
local Elements = require("classes.guis.elements")
local Locale = require("classes.locale")

CityView.add_category("caste", {"sosciencity.caste"})

local function add_caste_infos(container, caste_id)
    local caste = Castes.values[caste_id]

    local centered_flow = Elements.Flow.horizontal_center(container)
    Elements.Sprite.create_caste_sprite(centered_flow, caste_id, 256)

    Elements.Label.heading_1(container, caste.localised_name)
    Elements.Label.paragraph(container, {"technology-description." .. caste.name .. "-caste"})

    local caste_data = Elements.Datalist.create(container, "caste-infos")
    Elements.Datalist.add_kv_pair(
        caste_data,
        "room-count",
        {"sosciencity.room-needs"},
        {"sosciencity.show-room-needs", caste.required_room_count}
    )
    Elements.Datalist.add_kv_pair(
        caste_data,
        "power-demand",
        {"sosciencity.power-demand"},
        {"sosciencity.show-power-demand", caste.power_demand / 1000 * Time.second} -- convert from J / tick to kW
    )
    Elements.Datalist.add_kv_pair(
        caste_data,
        "water-demand",
        {"sosciencity.water"},
        {"sosciencity.show-water-demand", caste.water_demand * Time.minute}
    )
    Elements.Datalist.add_kv_pair(
        caste_data,
        "fear-susceptibility",
        {"sosciencity.fear-susceptibility"},
        {"sosciencity.show-fear-susceptibility", caste.fear_susceptibility * 100}
    )

    local housing_flow = Elements.Datalist.add_kv_flow(caste_data, "housing-traits", {"sosciencity.housing"})
    housing_flow.add {
            type = "label",
            name = "comfort",
            caption = {"sosciencity.show-comfort-needs", caste.minimum_comfort}
        }.style.single_line = false

    local prefered_flow =
        housing_flow.add {
        type = "flow",
        name = "prefered-traits",
        direction = "vertical"
    }
    Elements.Datalist.add_key_label(prefered_flow, "header-prefered", {"sosciencity.prefered-traits"})
    local disliked_flow =
        housing_flow.add {
        type = "flow",
        name = "disliked-traits",
        direction = "vertical"
    }
    Elements.Datalist.add_key_label(disliked_flow, "header-disliked", {"sosciencity.disliked-traits"})

    for trait, assessment in pairs(caste.housing_preferences) do
        local trait_flow = assessment > 0 and prefered_flow or disliked_flow

        trait_flow.add {
            type = "label",
            name = tostring(trait),
            caption = {"", Locale.housing_trait(trait), string.format(" (%+.1f)", assessment)},
            tooltip = Locale.housing_trait_description(trait)
        }
    end

    Elements.Utils.separator_line(container)
    Elements.Label.heading_2(container, {"sosciencity.diet"})

    local diet_data = Elements.Datalist.create(container, "diet-infos")
    Elements.Datalist.add_kv_pair(
        diet_data,
        "eating-behavior",
        {"sosciencity.eating-behavior"},
        {
            "sosciencity.show-eating-behavior",
            Locale.eating_behavior(caste.eating_behavior),
            Locale.eating_behavior_description(caste.eating_behavior)
        }
    )
    Elements.Datalist.add_kv_pair(
        diet_data,
        "taste",
        {"sosciencity.taste"},
        {
            "sosciencity.show-taste",
            Locale.taste_category(caste.favored_taste),
            Locale.taste_category(caste.least_favored_taste)
        }
    )
    Elements.Datalist.add_kv_pair(
        diet_data,
        "taste-effects",
        {"sosciencity.taste-effects"},
        {"sosciencity.show-taste-effects", caste.happiness_per_favored_food, caste.happiness_per_disliked_food}
    )
    Elements.Datalist.add_kv_pair(
        diet_data,
        "food-count",
        {"sosciencity.food-count"},
        {"sosciencity.show-food-count", caste.minimum_food_count}
    )
    Elements.Datalist.add_kv_pair(
        diet_data,
        "essential-nutrients",
        {"sosciencity.essential-nutrients"},
        Locale.nutrition_tags_string(Tirislib.Tables.to_lookup(caste.essential_nutrition_tags))
    )

    Elements.Utils.separator_line(container)
    Elements.Label.heading_2(container, {"sosciencity.strike"})

    local strike_data = Elements.Datalist.create(container, "strike-infos")
    Elements.Datalist.add_kv_pair(
        strike_data,
        "thresholds",
        {"sosciencity.strike"},
        {"sosciencity.show-strike-thresholds", caste.strike_begin_threshold, caste.full_strike_threshold}
    )
    if caste.full_strike_worker_fraction > 0 then
        Elements.Datalist.add_kv_pair(
            strike_data,
            "min-workers",
            {"sosciencity.min-strike-workers"},
            {"sosciencity.show-min-strike-workers", caste.full_strike_worker_fraction * 100}
        )
    end
    Elements.Datalist.add_kv_pair(
        strike_data,
        "caste-penalty",
        {"sosciencity.strike-caste-penalty"},
        caste.full_strike_point_multiplier > 0
            and {"sosciencity.show-strike-caste-penalty", caste.full_strike_point_multiplier * 100}
            or {"sosciencity.no-caste-bonus-at-full-strike"}
    )
end

for _, caste in pairs(Castes.all) do
    CityView.add_page {
        name = caste.name,
        category = "caste",
        localised_name = caste.localised_name_short,
        creator = function(container)
            add_caste_infos(container, caste.type)
        end,
        enabler = function()
            -- always show the first castes and the later ones once they are researched
            return (caste.tech_name == "upbringing") or (storage.technologies[caste.tech_name])
        end
    }
end
