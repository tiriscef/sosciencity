local InhabitantsConstants = require("constants.inhabitants")
local Time = require("constants.time")

-- Add an informational recipe that indicate how blood donations work in Factoriopedia. 

local blood_bag = Tirislib.Item.get_by_name(InhabitantsConstants.blood_donation_item)
local hospital = Tirislib.Item.get_by_name("hospital")

local recipe = Tirislib.Recipe.create {
    name = "blood-donation-info",
    localised_name = {"recipe-name.blood-donation-info"},
    localised_description = {"recipe-description.blood-donation-info"},
    categories = {"sosciencity-blood-donation"},
    enabled = false,
    ingredients = {
        {type = "item", name = "medical-instruments", amount = InhabitantsConstants.blood_donation_medical_instruments_cost}
    },
    results = {{type = "item", name = InhabitantsConstants.blood_donation_item, amount = 1}},
    icons = {{icon = blood_bag.icon, icon_size = blood_bag.icon_size}},
    energy_required = InhabitantsConstants.blood_donation_workload * Time.minute / Time.second,
    subgroup = "sosciencity-medicine",
    order = "donate-blood-info",
    hide_from_player_crafting = true,
    hide_from_signal_gui = true,
    allow_decomposition = false,
    auto_recycle = false
}

recipe:add_icon_layer(hospital.icon, "bottomright", nil, nil, hospital.icon_size)
recipe:add_unlock("transfusion-medicine")
