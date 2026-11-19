---------------------------------------------------------------------------------------------------
-- << enums >>

local ConnectionType = require("enums.connection-type")
local EK = require("enums.entry-key")
local Type = require("enums.type")

---------------------------------------------------------------------------------------------------
-- << constants >>

local Buildings = require("constants.buildings")
local Color = require("constants.color")
local Housing = require("constants.housing")
local TypeGroup = require("constants.type-groups")
local Castes = require("constants.castes")

---------------------------------------------------------------------------------------------------
-- << definitions >>

--- Entry type definitions
local Types = {}

local inhabitant_subscriptions = {
    [Type.market] = ConnectionType.bidirectional,
    [Type.water_distributer] = ConnectionType.from_neighbor,
    [Type.dumpster] = ConnectionType.bidirectional,
    [Type.nightclub] = ConnectionType.to_neighbor,
    [Type.kitchen_for_all] = ConnectionType.to_neighbor,
    [Type.egg_collector] = ConnectionType.to_neighbor,
    [Type.hospital] = ConnectionType.bidirectional,
    [Type.improvised_hospital] = ConnectionType.bidirectional,
    [Type.animal_farm] = ConnectionType.from_neighbor
}

-- the types that share their inventory with the hospital get added after the definitions
local hospital_subscriptions = {}
for _, caste in pairs(Castes.all) do
    hospital_subscriptions[caste.type] = ConnectionType.bidirectional
end

-- the ward's own range decides, matching the hospital's from_neighbor subscription to its wards
local ward_subscriptions = {
    [Type.hospital] = ConnectionType.to_neighbor
}

--- Type definitions\
--- **alt_mode_sprite:** name of the sprite that should be shown in altmode\
--- **subscriptions:** types that this type subscribes to by default\
--- **is_civil:** is this type is part of the soscietal infrastructure\
--- **is_inhabited:** do people live in this entity\
--- **needs_huwan_habitat:** can only be placed where huwans live, although not civil (see Types.needs_huwan_habitat)\
--- **has_subscriptions:** does this type have notifications and thus the "notify me"-checkbox in its gui\
--- **affected_by_clockwork:** is this machine affected by the clockwork-maintenance-mechanic\
--- **is_catch_all:** does this type map to a broad Factorio prototype type (so entries can come from any mod) - drives external-ownership detection\
--- **signature_color:** color for this entity, for displaying purposes\
--- **localised_name:** localised name for this type\
--- **localised_description:** localised description for this type\
--- **shares_hospital_inventory:** a connected hospital uses this building's inventory as its own\
--- **is_hospital_ward:** has beds that a connected hospital admits patients into\
--- **treats_general_medicine:** its beds take diseases without a curing facility and blood donors\
--- **admits_patients:** looks for patients in its range and admits them into its own and its wards' beds\
--- **localised_speed_name:** label of the speed row in the details view, for buildings with a speed\
--- **localised_speed_unit:** locale key for a number of the things the speed counts (see Tirislib.Locales.display_rate)
Types.definitions = {
    [Type.empty_house] = {
        alt_mode_sprite = "empty-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true
    },
    [Type.clockwork] = {
        alt_mode_sprite = "clockwork-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.clockwork"}
    },
    [Type.orchid] = {
        alt_mode_sprite = "orchid-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.orchid"}
    },
    [Type.gunfire] = {
        alt_mode_sprite = "gunfire-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.gunfire"}
    },
    [Type.ember] = {
        alt_mode_sprite = "ember-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.ember"}
    },
    [Type.foundry] = {
        alt_mode_sprite = "foundry-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.foundry"}
    },
    [Type.gleam] = {
        alt_mode_sprite = "gleam-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.gleam"}
    },
    [Type.aurora] = {
        alt_mode_sprite = "aurora-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.aurora"}
    },
    [Type.plasma] = {
        alt_mode_sprite = "plasma-caste",
        subscriptions = inhabitant_subscriptions,
        is_civil = true,
        is_inhabited = true,
        localised_name = {"caste-name.plasma"}
    },
    [Type.market] = {
        localised_name = {"sosciencity.market"},
        localised_description = {"sosciencity.explain-market"},
        signature_color = Color.orange,
        subscriptions = {
            [Type.clockwork] = ConnectionType.bidirectional,
            [Type.orchid] = ConnectionType.bidirectional,
            [Type.gunfire] = ConnectionType.bidirectional,
            [Type.ember] = ConnectionType.bidirectional,
            [Type.foundry] = ConnectionType.bidirectional,
            [Type.gleam] = ConnectionType.bidirectional,
            [Type.aurora] = ConnectionType.bidirectional,
            [Type.plasma] = ConnectionType.bidirectional
        },
        is_civil = true
    },
    [Type.composter] = {
        localised_name = {"sosciencity.composter"},
        localised_description = {"sosciencity.explain-composter"},
        signature_color = Color.brown
    },
    [Type.composter_output] = {
        localised_name = {"sosciencity.composter-output"},
        localised_description = {"sosciencity.explain-composter-output"},
        signature_color = Color.brown,
        subscriptions = {
            [Type.composter] = ConnectionType.bidirectional
        }
    },
    [Type.water_distributer] = {
        localised_name = {"sosciencity.water-distributer"},
        localised_description = {"sosciencity.explain-water-distributer"},
        signature_color = Color.light_teal,
        subscriptions = {
            [Type.clockwork] = ConnectionType.to_neighbor,
            [Type.orchid] = ConnectionType.to_neighbor,
            [Type.gunfire] = ConnectionType.to_neighbor,
            [Type.ember] = ConnectionType.to_neighbor,
            [Type.foundry] = ConnectionType.to_neighbor,
            [Type.gleam] = ConnectionType.to_neighbor,
            [Type.aurora] = ConnectionType.to_neighbor,
            [Type.plasma] = ConnectionType.to_neighbor
        },
        is_civil = true
    },
    [Type.dumpster] = {
        localised_name = {"sosciencity.dumpster"},
        localised_description = {"sosciencity.explain-dumpster"},
        signature_color = Color.grey,
        subscriptions = {
            [Type.clockwork] = ConnectionType.bidirectional,
            [Type.orchid] = ConnectionType.bidirectional,
            [Type.gunfire] = ConnectionType.bidirectional,
            [Type.ember] = ConnectionType.bidirectional,
            [Type.foundry] = ConnectionType.bidirectional,
            [Type.gleam] = ConnectionType.bidirectional,
            [Type.aurora] = ConnectionType.bidirectional,
            [Type.plasma] = ConnectionType.bidirectional
        },
        is_civil = true
    },
    [Type.immigration_port] = {
        localised_name = {"sosciencity.immigration-port"},
        localised_description = {"sosciencity.explain-immigration-port"},
        is_civil = true
    },
    [Type.nightclub] = {
        localised_name = {"sosciencity.nightclub"},
        localised_description = {"sosciencity.explain-nightclub"},
        signature_color = Color.purple,
        subscriptions = {
            [Type.clockwork] = ConnectionType.from_neighbor,
            [Type.orchid] = ConnectionType.from_neighbor,
            [Type.gunfire] = ConnectionType.from_neighbor,
            [Type.ember] = ConnectionType.from_neighbor,
            [Type.foundry] = ConnectionType.from_neighbor,
            [Type.gleam] = ConnectionType.from_neighbor,
            [Type.aurora] = ConnectionType.from_neighbor,
            [Type.plasma] = ConnectionType.from_neighbor
        },
        is_civil = true
    },
    [Type.kitchen_for_all] = {
        localised_name = {"entity-name.kitchen-for-all"},
        localised_description = {"entity-description.kitchen-for-all"},
        signature_color = Color.purple,
        subscriptions = {
            [Type.clockwork] = ConnectionType.from_neighbor,
            [Type.orchid] = ConnectionType.from_neighbor,
            [Type.gunfire] = ConnectionType.from_neighbor,
            [Type.ember] = ConnectionType.from_neighbor,
            [Type.foundry] = ConnectionType.from_neighbor,
            [Type.gleam] = ConnectionType.from_neighbor,
            [Type.aurora] = ConnectionType.from_neighbor,
            [Type.plasma] = ConnectionType.from_neighbor,
            [Type.kitchen_for_all] = ConnectionType.bidirectional
        },
        is_civil = true
    },
    [Type.egg_collector] = {
        localised_name = {"sosciencity.egg-collector"},
        localised_description = {"sosciencity.explain-egg-collector"},
        is_civil = true
    },
    [Type.upbringing_station] = {
        localised_name = {"sosciencity.upbringing-station"},
        localised_description = {"sosciencity.explain-upbringing-station"},
        is_civil = true,
        has_subscriptions = true
    },
    [Type.pharmacy] = {
        localised_name = {"sosciencity.pharmacy"},
        localised_description = {"sosciencity.explain-pharmacy"},
        is_civil = true,
        shares_hospital_inventory = true
    },
    [Type.hospital] = {
        localised_name = {"sosciencity.hospital"},
        localised_description = {"sosciencity.explain-hospital"},
        localised_speed_name = {"sosciencity.rate"},
        localised_speed_unit = "sosciencity.xoperations",
        signature_color = Color.darkish_red,
        subscriptions = hospital_subscriptions,
        is_civil = true,
        workforce_noun = "doctors",
        treats_general_medicine = true,
        admits_patients = true
    },
    [Type.improvised_hospital] = {
        localised_name = {"sosciencity.hospital"},
        localised_description = {"", {"sosciencity.explain-hospital"}, "\n", {"sosciencity.no-facilities"}},
        localised_speed_name = {"sosciencity.rate"},
        localised_speed_unit = "sosciencity.xoperations",
        signature_color = Color.darkish_red,
        subscriptions = {
            [Type.clockwork] = ConnectionType.bidirectional,
            [Type.orchid] = ConnectionType.bidirectional,
            [Type.gunfire] = ConnectionType.bidirectional,
            [Type.ember] = ConnectionType.bidirectional,
            [Type.foundry] = ConnectionType.bidirectional,
            [Type.gleam] = ConnectionType.bidirectional,
            [Type.aurora] = ConnectionType.bidirectional,
            [Type.plasma] = ConnectionType.bidirectional
        },
        is_civil = true,
        workforce_noun = "medics",
        treats_general_medicine = true,
        admits_patients = true
    },
    [Type.general_ward] = {
        localised_name = {"entity-name.general-ward"},
        localised_description = {"entity-description.general-ward"},
        treats_general_medicine = true,
        localised_speed_name = {"sosciencity.rate"},
        localised_speed_unit = "sosciencity.xoperations",
        signature_color = Color.darkish_red,
        subscriptions = ward_subscriptions,
        is_civil = true,
        workforce_noun = "doctors",
        shares_hospital_inventory = true,
        is_hospital_ward = true
    },
    [Type.psych_ward] = {
        localised_name = {"entity-name.psych-ward"},
        localised_description = {"entity-description.psych-ward"},
        localised_speed_name = {"sosciencity.rate"},
        localised_speed_unit = "sosciencity.xoperations",
        signature_color = Color.darkish_red,
        subscriptions = ward_subscriptions,
        is_civil = true,
        workforce_noun = "doctors",
        shares_hospital_inventory = true,
        is_hospital_ward = true
    },
    [Type.intensive_care_unit] = {
        localised_name = {"entity-name.intensive-care-unit"},
        localised_description = {"entity-description.intensive-care-unit"},
        localised_speed_name = {"sosciencity.rate"},
        localised_speed_unit = "sosciencity.xoperations",
        signature_color = Color.darkish_red,
        subscriptions = ward_subscriptions,
        is_civil = true,
        workforce_noun = "doctors",
        shares_hospital_inventory = true,
        is_hospital_ward = true
    },
    [Type.gene_clinic] = {
        localised_name = {"entity-name.gene-clinic"},
        localised_description = {"entity-description.gene-clinic"},
        localised_speed_name = {"sosciencity.rate"},
        localised_speed_unit = "sosciencity.xoperations",
        signature_color = Color.darkish_red,
        subscriptions = ward_subscriptions,
        is_civil = true,
        workforce_noun = "doctors",
        shares_hospital_inventory = true,
        is_hospital_ward = true
    },
    [Type.waterwell] = {
        localised_name = {"sosciencity.waterwell"},
        localised_description = {"sosciencity.explain-waterwell"},
        subscriptions = {
            [Type.waterwell] = ConnectionType.bidirectional
        },
        signature_color = Color.blue,
        is_civil = true
    },
    [Type.salt_pond] = {
        localised_name = {"entity-name.salt-pond"},
        localised_description = {"entity-description.salt-pond"},
        signature_color = Color.light_blue
    },
    [Type.fishery] = {
        localised_name = {"sosciencity.fishery"},
        localised_description = {"sosciencity.explain-fishery"},
        subscriptions = {
            [Type.fishery] = ConnectionType.bidirectional
        },
        is_civil = true
    },
    [Type.hunting_hut] = {
        localised_name = {"sosciencity.hunting-hut"},
        localised_description = {"sosciencity.explain-hunting-hut"},
        subscriptions = {
            [Type.hunting_hut] = ConnectionType.bidirectional
        },
        is_civil = true
    },
    [Type.manufactory] = {
        localised_name = {"sosciencity.manufactory"},
        localised_description = {"sosciencity.explain-manufactory"},
        is_civil = true
    },
    [Type.social_observatory] = {
        localised_name = {"entity-name.social-observatory"},
        localised_description = {"sosciencity.explain-social-observatory"},
        subscriptions = {
            [Type.clockwork] = ConnectionType.from_neighbor,
            [Type.orchid] = ConnectionType.from_neighbor,
            [Type.gunfire] = ConnectionType.from_neighbor,
            [Type.ember] = ConnectionType.from_neighbor,
            [Type.foundry] = ConnectionType.from_neighbor,
            [Type.gleam] = ConnectionType.from_neighbor,
            [Type.aurora] = ConnectionType.from_neighbor,
            [Type.plasma] = ConnectionType.from_neighbor,
            [Type.social_observatory] = ConnectionType.bidirectional
        },
        is_civil = true
    },
    [Type.assembling_machine] = {
        localised_name = {"sosciencity.machine"},
        localised_description = {"sosciencity.explain-machine"},
        is_catch_all = true
    },
    [Type.furnace] = {
        localised_name = {"sosciencity.machine"},
        localised_description = {"sosciencity.explain-machine"},
        is_catch_all = true
    },
    [Type.rocket_silo] = {
        localised_name = {"sosciencity.machine"},
        localised_description = {"sosciencity.explain-machine"},
        is_catch_all = true
    },
    [Type.mining_drill] = {
        localised_name = {"sosciencity.machine"},
        localised_description = {"sosciencity.explain-machine"},
        is_catch_all = true
    },
    [Type.farm] = {
        localised_name = {"sosciencity.farm"},
        localised_description = {"sosciencity.explain-farm"},
        subscriptions = {
            [Type.fertilization_station] = ConnectionType.from_neighbor,
            [Type.pruning_station] = ConnectionType.from_neighbor,
            [Type.tree_tapper] = ConnectionType.from_neighbor,
            [Type.apiary] = ConnectionType.from_neighbor
        },
        needs_huwan_habitat = true
    },
    [Type.animal_farm] = {
        signature_color = Color.brown,
        needs_huwan_habitat = true
    },
    [Type.turret] = {},
    [Type.lab] = {
        localised_name = {"sosciencity.lab"},
        localised_description = {"sosciencity.explain-lab"}
    },
    [Type.fertilization_station] = {
        localised_name = {"sosciencity.fertilization-station"},
        localised_description = {"sosciencity.explain-fertilization-station"},
        is_civil = true,
        subscriptions = {
            [Type.farm] = ConnectionType.to_neighbor
        },
        signature_color = Color.yellowish_green
    },
    [Type.pruning_station] = {
        localised_name = {"sosciencity.pruning-station"},
        localised_description = {"sosciencity.explain-pruning-station"},
        is_civil = true,
        subscriptions = {
            [Type.farm] = ConnectionType.to_neighbor
        },
        signature_color = Color.yellowish_green
    },
    [Type.apiary] = {
        localised_name = {"sosciencity.apiary"},
        localised_description = {"sosciencity.explain-apiary"},
        is_civil = true,
        subscriptions = {
            [Type.farm] = ConnectionType.to_neighbor
        },
        signature_color = Color.yellowish_green
    },
    [Type.tree_tapper] = {
        localised_name = {"sosciencity.tree-tapper"},
        localised_description = {"sosciencity.explain-tree-tapper"},
        is_civil = true,
        subscriptions = {
            [Type.farm] = ConnectionType.to_neighbor
        },
        signature_color = Color.yellowish_green
    },
    [Type.cold_storage] = {
        localised_name = {"entity-name.cold-storage-warehouse"},
        localised_description = {"entity-description.cold-storage-warehouse"}
    },
    [Type.waste_dump] = {
        localised_name = {"sosciencity.waste-dump"},
        localised_description = {"sosciencity.explain-waste-dump"}
    },
    [Type.city_combinator] = {},
    [Type.caste_education_building] = {
        localised_name = {"sosciencity.caste-education-building"},
        localised_description = {"sosciencity.explain-caste-education-building"},
        is_civil = true,
        signature_color = Color.white,
        has_subscriptions = true,
        workforce_noun = "students"
    }
}
local definitions = Types.definitions

for type_id, definition in pairs(definitions) do
    if definition.shares_hospital_inventory then
        hospital_subscriptions[type_id] = ConnectionType.from_neighbor
    end
end

--- Resolves the workforce noun-stem: building override -> type override -> "staff".
--- @param type_id Type
--- @param workforce WorkforceDefinition
--- @return string
function Types.get_workforce_noun(type_id, workforce)
    return workforce.noun or definitions[type_id].workforce_noun or "staff"
end

--- Builds a workforce locale key for a given prefix ("", "show-", "target-", "not-enough-").
--- @param type_id Type
--- @param workforce WorkforceDefinition
--- @param prefix string
--- @return string
function Types.workforce_key(type_id, workforce, prefix)
    return "sosciencity." .. prefix .. Types.get_workforce_noun(type_id, workforce)
end

for _, type in pairs(TypeGroup.affected_by_clockwork) do
    definitions[type].affected_by_clockwork = true
end

---------------------------------------------------------------------------------------------------
-- << lookup tables >>

local lookup_by_entity_type = {
    ["assembling-machine"] = Type.assembling_machine,
    ["mining-drill"] = Type.mining_drill,
    ["lab"] = Type.lab,
    ["rocket-silo"] = Type.rocket_silo,
    ["furnace"] = Type.furnace,
    ["ammo-turret"] = Type.turret,
    ["electric-turret"] = Type.turret,
    ["fluid-turret"] = Type.turret,
    ["turret"] = Type.turret
}

local lookup_by_name = {}

-- add the houses to the lookup table
for name in pairs(Housing.values) do
    lookup_by_name[name] = Type.empty_house
end

-- add the functional buildings to the lookup table
for name, details in pairs(Buildings.values) do
    lookup_by_name[name] = details.type
end

---------------------------------------------------------------------------------------------------
-- << type functions >>

--- Returns an array of all the types whose definition has the given field set.
--- Meant to be cached at file scope, not to be called in hot code.
--- @param field string
--- @return Type[]
function Types.select(field)
    local ret = {}
    for type_id, definition in pairs(definitions) do
        if definition[field] then
            ret[#ret + 1] = type_id
        end
    end
    return ret
end

--- Returns the internal type for the given entity.
function Types.get_entity_type(entity)
    local name = entity.name
    local entity_type = entity.type

    -- check the ghost entity type before the other, because otherwise the name lookup would give them the type of the ghosted entity
    if entity_type == "entity-ghost" then
        return Type.null
    end

    return lookup_by_name[name] or lookup_by_entity_type[entity_type] or Type.null
end

--- Checks if the entity with the given name can only be placed where huwans live: houses, buildings of a civil type,
--- buildings that need a workforce and the types marked with needs_huwan_habitat (farms would look odd in space).
--- @param name string
--- @return boolean
function Types.needs_huwan_habitat(name)
    if Housing.values[name] then
        return true
    end

    local building = Buildings.values[name]
    if not building then
        return false
    end

    local definition = definitions[building.type]
    return definition.is_civil == true or definition.needs_huwan_habitat == true or building.workforce ~= nil
end

--- Returns the type definition of the given entity
function Types.get(entry)
    return definitions[entry[EK.type]]
end

return Types
