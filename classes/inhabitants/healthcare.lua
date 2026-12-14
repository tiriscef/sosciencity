local DiseaseCategory = require("enums.disease-category")
local DiseasedCause = require("enums.diseased-cause")
local EK = require("enums.entry-key")
local RecoveryCause = require("enums.recovery-cause")
local Type = require("enums.type")

local Buildings = require("constants.buildings")
local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local InhabitantsConstants = require("constants.inhabitants")

local Inhabitants = require("classes.inhabitants")
local late_require = require("classes.late-require")
local DiseaseGroup = require("domain.groups.disease-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitant = require("domain.groups.inhabitant")
local DebugPins = require("classes.inhabitants.debug-pins")
local Technologies = require("classes.technologies")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local castes = Castes.values
local disease_values = Diseases.values
local get_building_details = Buildings.get
local try_get = Register.try_get
local Arrays = Tirislib.Arrays
local Utils = Tirislib.Utils
local coin_flips = Utils.coin_flips
local occurence_probability = Utils.occurrence_probability
local update_progress = Utils.update_progress
local HEALTHY = DiseaseGroup.HEALTHY
local make_people_sick = InhabitantGroup.make_people_sick
local make_sick_randomly = InhabitantGroup.make_sick_randomly
local grant_immunity = InhabitantGroup.grant_immunity
local wane_immunities = InhabitantGroup.wane_immunities
local cure = InhabitantGroup.cure
local random = math.random
local take_deceased = InhabitantGroup.take_deceased
local take_natural_deaths = InhabitantGroup.take_natural_deaths
local floor = math.floor
local get_debug_pin = DebugPins.get

-- set during load
local update_unclaimed_disease_ticks
local Hospital

function Inhabitants.load_healthcare()
    update_unclaimed_disease_ticks = Inhabitants.update_unclaimed_disease_ticks
    Hospital = late_require("classes.entities.hospital")
end

---------------------------------------------------------------------------------------------------
-- << disease side effects >>

local special_sideeffect_fns = {
    -- 4001 = gender dysphoria
    [4001] = function(entry, people, _)
        for _, inhabitant in pairs(people) do
            local gender_before = inhabitant[Inhabitant.GENDER]
            InhabitantGroup.change_gender(entry, inhabitant, Utils.random_different(1, 4, gender_before))
        end
    end
}

local function add_new_case(new_diseases, cause, disease_id, inhabitant)
    local cases = new_diseases[cause]
    if not cases then
        cases = {}
        new_diseases[cause] = cases
    end
    local people = cases[disease_id]
    if not people then
        people = {}
        cases[disease_id] = people
    end
    people[#people + 1] = inhabitant
end

--- Makes the people sick with the cases collected by cure_side_effects.
local function apply_new_cases(entry, new_diseases)
    for cause, cases in pairs(new_diseases) do
        for disease_id, people in pairs(cases) do
            make_people_sick(entry, people, disease_id, cause)
        end
    end
end

--- Determines the side effects of a cured disease for the people who had it.
--- @param entry Entry
--- @param disease_id DiseaseID
--- @param people Inhabitant[] the people that were cured, as InhabitantGroup.cure returns them
--- @param cured boolean
--- @param new_diseases table<DiseasedCause, table<DiseaseID, Inhabitant[]>> Collects the escalation and complication diseases that are to be added.
local function cure_side_effects(entry, disease_id, people, cured, new_diseases)
    local disease = disease_values[disease_id]

    -- no and/or idiom here: a nil complication_lethality must not fall back to the lethality
    local lethal_probability
    if cured then
        lethal_probability = disease.complication_lethality
    else
        lethal_probability = disease.lethality
    end
    -- the following effects cannot occur when the inhabitants died
    local survivors = people
    if lethal_probability and not get_debug_pin(entry, "population") then
        survivors = select(2, take_deceased(entry, people, disease_id, lethal_probability))
    end

    if #survivors == 0 then
        return
    end

    -- living through the disease grants immunity, even when it escalates
    if disease.immunity_duration then
        grant_immunity(entry, survivors, disease_id)
    end

    local escalation_disease = (not cured) and disease.escalation
    local escalation_probability = disease.escalation_probability
    local complication_disease = disease.complication
    local complication_probability = disease.complication_probability
    if escalation_disease or complication_disease then
        for _, inhabitant in pairs(survivors) do
            if escalation_disease and random() < escalation_probability then
                add_new_case(new_diseases, DiseasedCause.escalation, escalation_disease, inhabitant)
            elseif complication_disease and random() < complication_probability then
                add_new_case(new_diseases, DiseasedCause.complication, complication_disease, inhabitant)
            end
        end
    end

    local fn = special_sideeffect_fns[disease_id]
    if fn then
        fn(entry, survivors, cured)
    end
end

---------------------------------------------------------------------------------------------------
-- << disease progress >>

--- Returns the probability of getting birth defects based on the current tech level.
--- @return number
function Inhabitants.get_birth_defect_probability()
    return 0.25 * Technologies.get_reproductive_healthcare_factor()
end

--- Returns the disease progress for accident-type diseases.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_accident_disease_progress(entry, delta_ticks)
    return entry[EK.inhabitants] * delta_ticks * InhabitantsConstants.accident_disease_rate /
        (entry[EK.health] + entry[EK.sanity] + 1) * castes[entry[EK.type]].accident_disease_susceptibility
end

--- Returns the disease progress for health-based diseases.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_health_disease_progress(entry, delta_ticks)
    return entry[EK.inhabitants] * delta_ticks * InhabitantsConstants.health_disease_rate / (entry[EK.health] + 1) *
        castes[entry[EK.type]].health_disease_susceptibility
end

--- Returns the disease progress for sanity-based diseases.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_sanity_disease_progress(entry, delta_ticks)
    return entry[EK.inhabitants] * delta_ticks * InhabitantsConstants.sanity_disease_rate / (entry[EK.sanity] + 1) *
        castes[entry[EK.type]].sanity_disease_susceptibility
end

--- Returns the disease progress for zoonosis (from animal farms).
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_zoonosis_disease_progress(entry, delta_ticks)
    return entry[EK.inhabitants] * delta_ticks * (storage.active_animal_farms ^ 0.5) *
        InhabitantsConstants.zoonosis_disease_rate
end

--- Returns the disease progress for malnutrition.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_malnutrition_disease_progress(entry, delta_ticks)
    if entry[EK.has_food] then return 0 end
    return entry[EK.inhabitants] * delta_ticks * InhabitantsConstants.malnutrition_disease_rate
end

--- Returns the disease progress for dehydration.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_dehydration_disease_progress(entry, delta_ticks)
    if entry[EK.has_water] then return 0 end
    return entry[EK.inhabitants] * delta_ticks * InhabitantsConstants.dehydration_disease_rate
end

--- Returns the disease progress for food poisoning from the risky foods in the diet.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_food_poisoning_disease_progress(entry, delta_ticks)
    return entry[EK.inhabitants] * delta_ticks * entry[EK.food_poisoning_risk] *
        InhabitantsConstants.food_poisoning_disease_rate
end

--- Returns the disease progress for waterborne diseases from contaminated drinking water.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_waterborne_disease_progress(entry, delta_ticks)
    return entry[EK.inhabitants] * delta_ticks * entry[EK.water_contamination] *
        InhabitantsConstants.waterborne_disease_rate
end

--- Returns the disease progress for old age diseases.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
function Inhabitants.get_old_age_disease_progress(entry, delta_ticks)
    return InhabitantGroup.get_frailty_sum(entry) * delta_ticks * InhabitantsConstants.old_age_disease_rate
end

--- Returns the disease progress from workplace accidents of the given category.
--- @param entry Entry
--- @param delta_ticks integer
--- @param disease_category DiseaseCategory
--- @return number
local function get_workplace_accident_progress(entry, delta_ticks, disease_category)
    local progress = 0
    for unit_number, count in pairs(entry[EK.employments]) do
        local workplace_entry = try_get(unit_number)

        if workplace_entry then
            local building_details = get_building_details(workplace_entry)
            local workforce = building_details.workforce
            if workforce and workforce.disease_category == disease_category then
                progress = progress + count * workforce.disease_frequency * delta_ticks
            end
        end
    end

    return progress
end

function Inhabitants.get_hard_work_accident_progress(entry, delta_ticks)
    return get_workplace_accident_progress(entry, delta_ticks, DiseaseCategory.hard_work)
end

function Inhabitants.get_office_accident_progress(entry, delta_ticks)
    return get_workplace_accident_progress(entry, delta_ticks, DiseaseCategory.office_work)
end

function Inhabitants.get_moderate_work_accident_progress(entry, delta_ticks)
    return get_workplace_accident_progress(entry, delta_ticks, DiseaseCategory.moderate_work)
end

function Inhabitants.get_fishing_hut_accident_progress(entry, delta_ticks)
    return get_workplace_accident_progress(entry, delta_ticks, DiseaseCategory.fishing_hut)
end

function Inhabitants.get_hunting_hut_accident_progress(entry, delta_ticks)
    return get_workplace_accident_progress(entry, delta_ticks, DiseaseCategory.hunting_hut)
end

--- Table mapping disease categories to their progress functions.
Inhabitants.disease_progress_updaters = {
    [DiseaseCategory.accident] = Inhabitants.get_accident_disease_progress,
    [DiseaseCategory.health] = Inhabitants.get_health_disease_progress,
    [DiseaseCategory.sanity] = Inhabitants.get_sanity_disease_progress,
    [DiseaseCategory.zoonosis] = Inhabitants.get_zoonosis_disease_progress,
    [DiseaseCategory.hard_work] = Inhabitants.get_hard_work_accident_progress,
    [DiseaseCategory.office_work] = Inhabitants.get_office_accident_progress,
    [DiseaseCategory.moderate_work] = Inhabitants.get_moderate_work_accident_progress,
    [DiseaseCategory.fishing_hut] = Inhabitants.get_fishing_hut_accident_progress,
    [DiseaseCategory.hunting_hut] = Inhabitants.get_hunting_hut_accident_progress,
    [DiseaseCategory.malnutrition] = Inhabitants.get_malnutrition_disease_progress,
    [DiseaseCategory.dehydration] = Inhabitants.get_dehydration_disease_progress,
    [DiseaseCategory.food_poisoning] = Inhabitants.get_food_poisoning_disease_progress,
    [DiseaseCategory.waterborne] = Inhabitants.get_waterborne_disease_progress,
    [DiseaseCategory.old_age] = Inhabitants.get_old_age_disease_progress
}
local disease_progress_updaters = Inhabitants.disease_progress_updaters

---------------------------------------------------------------------------------------------------
-- << disease case creation and treatment >>

local function create_disease_cases(entry, delta_ticks)
    local progresses = entry[EK.disease_progress]

    for disease_category, updater in pairs(disease_progress_updaters) do
        local progress = (progresses[disease_category] or 0) + updater(entry, delta_ticks) -- DELETEME fix for old maps

        if progress >= 1 then
            local new_diseases = floor(progress)

            make_sick_randomly(entry, disease_category, new_diseases)

            progress = progress - new_diseases
        end

        progresses[disease_category] = progress
    end
end

local function is_recoverable(id)
    return disease_values[id].natural_recovery ~= nil
end

--- Applies the side effects of cured cases (lethality, immunity, escalation, complication, special handlers)
--- for a single disease to the people who had it.
--- @param entry Entry
--- @param disease_id DiseaseID
--- @param people Inhabitant[] the people that were cured, as InhabitantGroup.cure returns them
--- @param cured boolean true if cured by treatment, false if naturally recovered
function Inhabitants.apply_cure_side_effects(entry, disease_id, people, cured)
    local new_diseases = {}
    cure_side_effects(entry, disease_id, people, cured, new_diseases)
    apply_new_cases(entry, new_diseases)
end

local function update_disease_cases(entry, disease_group, delta_ticks)
    -- check if there are diseased people in the first place, because this function is moderately expensive
    if disease_group[HEALTHY] == entry[EK.inhabitants] then
        return
    end

    -- remove any claims from hospitals that no longer exist
    local claims = entry[EK.treatment_claims]
    if claims then
        for disease_id, claimers in pairs(claims) do
            for i = #claimers, 1, -1 do
                if not try_get(claimers[i]) then
                    table.remove(claimers, i)
                end
            end
            if #claimers == 0 then
                claims[disease_id] = nil
            end
        end
    end

    -- hospital-side treatment is driven by the hospital updater; only natural recovery happens here
    local new_diseases = {}

    for disease_id, count in pairs(disease_group) do
        if disease_id ~= HEALTHY then
            local natural_recovery = disease_values[disease_id].natural_recovery
            if natural_recovery then
                local recovered = coin_flips(occurence_probability(natural_recovery, delta_ticks), count, 5)
                if recovered > 0 then
                    local people = cure(entry, disease_id, recovered, RecoveryCause.natural)
                    cure_side_effects(entry, disease_id, people, false, new_diseases)
                end
            end
        end
    end

    apply_new_cases(entry, new_diseases)
end

---------------------------------------------------------------------------------------------------
-- << natural deaths >>

--- Lets old inhabitants pass away in their sleep. No hospital can prevent it, only good health and sanity delay it.
--- @param entry Entry
--- @param delta_ticks integer
local function update_natural_deaths(entry, delta_ticks)
    take_natural_deaths(entry, delta_ticks)
end

---------------------------------------------------------------------------------------------------
-- << main disease update >>

--- Updates diseases for a housing entry: natural deaths, new cases and natural recovery.
--- The population and healthy debug pins turn off the parts they would undo anyway.
--- Employment correction is handled by validate_employment_capacity in update_house.
--- @param entry Entry
--- @param delta_ticks integer
local function update_diseases(entry, delta_ticks)
    local disease_group = entry[EK.diseases]

    wane_immunities(entry, delta_ticks)
    if not get_debug_pin(entry, "population") then
        update_natural_deaths(entry, delta_ticks)
    end
    -- the healthy pin already cured everyone
    if not get_debug_pin(entry, "healthy") then
        create_disease_cases(entry, delta_ticks)
        update_disease_cases(entry, disease_group, delta_ticks)
    end
    update_unclaimed_disease_ticks(entry, delta_ticks)
end
Inhabitants.update_diseases = update_diseases

---------------------------------------------------------------------------------------------------
-- << blood donations >>

--- Returns the blood donation progress for a housing entry.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number
local function get_blood_donation_progress(entry, delta_ticks)
    return entry[EK.diseases][HEALTHY] * (entry[EK.health] ^ 0.5) * delta_ticks / 1000000
end
Inhabitants.get_blood_donation_progress = get_blood_donation_progress

--- Updates blood donations for a housing entry: accumulates progress and submits donation jobs to nearby hospitals.
--- Each accepted donation occupies a hospital slot; the hospital handles item consumption and blood bag production.
--- @param entry Entry
--- @param delta_ticks integer
local function update_blood_donations(entry, delta_ticks)
    if not storage.technologies["transfusion-medicine"] then
        return
    end

    local donations =
        update_progress(entry, EK.blood_donation_progress, get_blood_donation_progress(entry, delta_ticks))

    if donations > 0 then
        local hospitals = Neighborhood.get_by_type(entry, Type.improvised_hospital)
        Arrays.merge(hospitals, Neighborhood.get_by_type(entry, Type.hospital))

        for _, hospital in pairs(hospitals) do
            if Hospital.try_blood_donation(hospital, entry) then
                donations = donations - 1
                if donations < 1 then
                    return
                end
            end
        end
    end
end
Inhabitants.update_blood_donations = update_blood_donations
