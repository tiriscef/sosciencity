local Diseases = require("constants.diseases")
local Housing = require("constants.housing")
local ItemConstants = require("constants.item-constants")
local ScriptedProducts = require("constants.scripted-products")
local Vaccines = require("constants.vaccines")

-- Compostable items

for item_name, humus in pairs(ItemConstants.compost_values) do
    local item, found = Tirislib.Item.get_by_name(item_name)

    if found then
        local localised_output = Tirislib.Locales.display_item_stack_datastage("humus", humus)
        local produces_mold = ItemConstants.mold_producers[item_name]
        if produces_mold then
            localised_output =
                Tirislib.Locales.create_enumeration(
                {localised_output, Tirislib.Locales.display_item_stack_datastage("mold", 1)},
                ", "
            )
        end

        item:add_custom_tooltip {
            name = {"sosciencity-util.compostable"},
            value = localised_output
        }
    end
end

-- Medicine items that are used to cure diseases

local medicine_items = {}

for _, disease in pairs(Diseases.values) do
    for item in pairs(disease.cure_items or {}) do
        local tbl = Tirislib.Tables.get_subtbl(medicine_items, item)
        tbl[#tbl + 1] = {"sosciencity-util.in-green", disease.localised_name}
    end
end

for medicine_item, diseases in pairs(medicine_items) do
    local item, found = Tirislib.Item.get_by_name(medicine_item)

    if found then
        item:add_custom_tooltip {
            name = {"sosciencity-util.used-to-cure"},
            value = Tirislib.Locales.create_enumeration(diseases, ", ")
        }
    end
end

-- Vaccines and the diseases they make immune against

for vaccine_name, vaccine in pairs(Vaccines.values) do
    local item, found = Tirislib.Item.get_by_name(vaccine_name)

    if found then
        local diseases = {}
        for _, disease_id in pairs(vaccine.diseases) do
            diseases[#diseases + 1] = {"sosciencity-util.in-green", Diseases.values[disease_id].localised_name}
        end

        item:add_custom_tooltip {
            name = {"sosciencity-util.protects-against"},
            value = Tirislib.Locales.create_enumeration(diseases, ", ")
        }
    end
end

-- Items that buildings produce by script, outside of any recipe
-- Factoriopedia lists no recipe for them, so this line is the only place that tells where they come from.

--- Returns the localised list of the buildings that produce the given scripted product.
--- All houses are summed up as one entry, test buildings (named "test-", see test-prototype-group.lua) are left out.
--- @param definition ScriptedProductDefinition
--- @return locale
local function get_localised_producers(definition)
    local producers = {}
    local houses = false

    for _, entity_name in pairs(ScriptedProducts.get_producer_entities(definition)) do
        if Housing.values[entity_name] then
            houses = true
        elseif entity_name:sub(1, 5) ~= "test-" then
            local entity, found = Tirislib.Entity.get_by_name(entity_name)
            if found then
                producers[#producers + 1] = {"", "[entity=" .. entity_name .. "] ", entity:get_localised_name()}
            end
        end
    end

    if houses then
        producers[#producers + 1] = {"sosciencity-util.inhabited-houses"}
    end

    return Tirislib.Locales.create_enumeration(producers, ", ")
end

for _, definition in pairs(ScriptedProducts.values) do
    local item, found = Tirislib.Item.get_by_name(definition.item)

    if found then
        item:add_custom_tooltip {
            name = {"sosciencity-util.produced-by"},
            value = {"sosciencity-util.scripted-product", get_localised_producers(definition), definition.localised_hint}
        }
    end
end
