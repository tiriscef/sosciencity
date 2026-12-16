--- Enum table for entry table keys.
--- @enum EntryKey
local EK = {}

-- general

--- type of this entry
EK.type = 1
--- LuaEntity of this entry
EK.entity = 2
--- unit_number of this entry's entity
EK.unit_number = 3
--- name of this entry's entity
EK.name = 4
--- tick of the last entry update
EK.last_update = 5
--- tick of the creation of this entry
EK.tick_of_creation = 6
--- table with (subentity_type, subentity)-pairs
EK.subentities = 7
--- pending subentity state captured during a mod-update remove, consumed by Register.clone
EK.subentity_state_pending = 8
--- table with (rendering_type, id)-pairs
EK.attached_renderings = 9
--- optional player-set name for this entry
EK.custom_name = 10
--- If another mod controls this entry's entity. Sosciencity should not mutate its active state in that case.
EK.externally_owned = 11

-- inventory stuff

--- contents of this entry's entity's inventory for lazily evaluated inventories
EK.inventory_contents = 30

-- neighborhood stuff

--- neighbors as a table with (type, lookup-table of neighbor numbers)-pairs
EK.neighbors = 40

-- workforce

--- the number of workers employed by this entry
EK.worker_count = 50
--- workers as a table of (housing_number, count)-pairs
EK.workers = 51
--- the number of workers this entry wants to have
EK.target_worker_count = 52

-- subentity stuff

--- the current power usage of this entry's eei
EK.power_usage = 100

-- effect stuff (see classes/effects.lua)

--- (101 and 102 were speed_bonus and productivity_bonus, which written_effect covers)
--- (103 was has_penalty_module, which the hidden beacon needed to express slowdowns)
--- the local effect values sosciencity contributed last, to tell our own share from other mods'
EK.written_effect = 104

-- item requests

--- item request proxy groups and slot tracking for logistics delivery
EK.item_requests = 120

-- general Custom Building related stuff

--- performance of the custom building
EK.performance = 150
--- is this entity active?
EK.active = 151
--- available work
EK.workhours = 152
--- tick of the last time this building was active
EK.last_time_active = 153
--- is this maintenance relevant machine counted as currently active
EK.active_machine_status = 154
--- is this machine currently broken down due to insufficient maintenance (nil if not)
EK.broken_down = 155

-- type specific stuff
-- empty housing

--- is this house liveable, meaning does it have food and water?
EK.is_liveable = 190

-- housing

--- inhabitants this house has during the last update
EK.official_inhabitants = 204
--- points this house provides to the caste bonus
EK.caste_points = 205
--- inhabitant count of this entry
EK.inhabitants = 206
--- current happiness of this entry's inhabitants
EK.happiness = 207
--- array with happiness influences
EK.happiness_summands = 208
--- array with multiplying happiness influences
EK.happiness_factors = 209
--- current health of this entry's inhabitants
EK.health = 210
--- array with health influences
EK.health_summands = 211
--- array with multiplying health influences
EK.health_factors = 212
--- current sanity of this entry's inhabitants
EK.sanity = 213
--- array with sanity influences
EK.sanity_summands = 214
--- array with multiplying sanity influences
EK.sanity_factors = 215
--- the strike level from 0 to 1
EK.strike_level = 216
--- the progress toward the next produced garbage item
EK.garbage_progress = 218
--- the count of inhabitants that are employed
EK.employed = 219
--- the employments of this entry as table of (building number, count)-pairs
EK.employments = 220
--- the illnesses of the inhabitants as a DiseaseGroup count table
EK.diseases = 222
--- the progresses toward the next disease case as a table of (disease category, float)-pairs
EK.disease_progress = 223
--- the progress toward the next natural recovery
EK.recovery_progress = 224
--- the genders of the inhabitants
EK.genders = 225
--- the ages of the inhabitants
EK.ages = 226
--- the tick of the last age shift - ages are keyed by hatch day now, only read by Inhabitants.migrate_ages
EK.last_age_shift = 227
--- the entries that make up the social environment as an array of unit_numbers
EK.social_environment = 228
--- the progress toward the next social event
EK.social_progress = 229
--- the number of gas that conceived this ga cycle
EK.ga_conceptions = 230
--- the progress toward the next attempted blood donation
EK.blood_donation_progress = 231
--- the priority with which inhabitants will move into this house
EK.housing_priority = 232
--- does this house have enough food?
EK.has_food = 233
--- does this house have enough water?
EK.has_water = 234
--- the current comfort level of this house
EK.current_comfort = 235
--- the target comfort level for automatic logistics delivery
EK.target_comfort = 236
--- lookup table of HousingTraits for upgraded quality tags
EK.trait_upgrades = 237
--- lookup table of HousingTraits queued for logistics delivery
EK.target_tags = 238
--- whether this house is flagged as a sanatorium (boolean)
EK.is_sanatorium = 239
--- table of (disease_id → ticks unclaimed) for tracking transport eligibility
EK.unclaimed_disease_ticks = 240
--- array of moving cohorts: {count, healthy, expires} for inhabitants currently settling in
EK.moving_cohorts = 241
--- conception rate multiplier from the nutrition tags of the current diet
EK.conception_rate_factor = 242
--- average poisoning risk of the current diet
EK.food_poisoning_risk = 243
--- average contamination of the water drunk in the last update
EK.water_contamination = 244
--- the immunities of the inhabitants as an ImmunityGroup object
EK.immunities = 245
--- the individual inhabitants as an array of Inhabitant records
EK.people = 246
--- table of (DiseaseID or DiseaseGroup.HEALTHY -> ticks) of a sanatorium: how long it has had healthy inhabitants
--- and how long each disease it can't treat has been there, for the delay before they move out
EK.eviction_ticks = 247

-- water distributer

--- quality of the water this distributer provides
EK.water_quality = 300
--- name of the water this distributer provides
EK.water_name = 301

-- immigration port

--- tick of the next immigration wave
EK.next_wave = 400

-- fishery

--- water tile count in environment
EK.water_tiles = 500

-- hunting hut

--- tree count in environment
EK.tree_count = 600

-- farms

--- living biomass in this farm
EK.biomass = 700
--- currently cultivated species
EK.species = 701
--- humus related operation mode for this plant care station
EK.humus_mode = 702
--- speed bonus due to humus
EK.humus_bonus = 703
--- pruning related operation mode for this plant care station
EK.pruning_mode = 704
--- productivity bonus due to pruning
EK.prune_bonus = 705

-- composter

--- produced humus inside this composter
EK.humus = 800
--- progress toward the next composted item
EK.composting_progress = 801
--- progress toward the next spawned necrofall circle
EK.necrofall_progress = 802

-- hospital

--- statistics over treated disease cases as (disease_id, count)-pairs
EK.treated = 900
--- table with treatment permissions for this hospital as (disease_id, boolean)-pairs
EK.treatment_permissions = 901
--- The free slot number threshold when this hospital will start to let people donate blood
EK.blood_donation_threshold = 902
--- The count of blood donations at this hospital
EK.blood_donations = 903
--- The count of vaccine doses given at this bed building
EK.vaccinations = 904

-- upbringing station

--- the caste the children are educated in
EK.education_mode = 1000
--- the current classes of this upbringing station
EK.classes = 1001
--- the number of upbrought children
EK.graduates = 1002

-- plant care station

--- stored humus in this plant care station
EK.humus_stored = 1100
--- stored fertiliser in this plant care station
--EK.fertiliser_stored = 1102

-- waste dump

--- stored garbage in this waste dump
EK.stored_garbage = 1200
--- operation mode of this waste dump
EK.waste_dump_mode = 1201
--- if the scrap press of this waste dump is activated
EK.press_mode = 1202
--- progress toward the next item that will be stored or put out
EK.store_progress = 1203
--- progress toward the next item that will be turned into garbage
EK.garbagify_progress = 1204

-- animal farm

--- is this animal farm housing animals?
EK.houses_animals = 1300

-- kitchen for all

EK.participating_inhabitants = 1400

-- slot-based buildings

--- array of claimed target unit_numbers for slot-based buildings
EK.slots = 1500

--- array of blood donation slots for hospitals: {uid, work_done}
EK.donation_slots = 1503

--- array of vaccination slots for bed buildings: {uid, vaccine, work_done}
EK.vaccination_slots = 1504

--- table of (farm unit_number → number of taps) a tree tapper has claimed
EK.taps = 1505

--- table of (product item name → false) for the products a tree tapper doesn't tap trees for; absent means allowed
EK.tapping_permissions = 1506

--- table of (item name → fractional amount) a tree tapper has tapped but not output yet
EK.tapping_progress = 1507

-- farms (slot-based claim fields)

--- unit_number of the pruning station that has claimed this farm, or nil
EK.pruned_by = 1501

--- table of (tree tapper unit_number → number of taps) on this farm
EK.tapped_by = 1508

-- housing (slot-based claim fields)

--- table of (disease_id → array of hospital_uids) currently treating that disease in this housing entry
EK.treatment_claims = 1502

-- debug options, they only take effect while DevMode.is_active()

--- table of debug pins of a house (see classes/inhabitants/debug-pins.lua): {happiness = number?, health = number?, sanity = number?, healthy = true?, population = true?}
EK.debug_pins = 1601

--- table of (food item name -> true) a market keeps stocked
EK.debug_stocked_foods = 1602

--- name of the drinking water a water distributer keeps itself filled with
EK.debug_water = 1603

--- true if a trash site empties its inventory on every update
EK.debug_emptying = 1604

return EK
