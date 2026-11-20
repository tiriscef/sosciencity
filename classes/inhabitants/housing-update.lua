local EK = require("enums.entry-key")
local RenderingType = require("enums.rendering-type")
local HappinessSummand = require("enums.happiness-summand")
local HappinessFactor = require("enums.happiness-factor")
local WarningType = require("enums.warning-type")

local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local Housing = require("constants.housing")

local DiseaseGroup = require("classes.groups.disease-group")
local InhabitantGroup = require("classes.groups.inhabitant-group")
local Inhabitants = require("classes.inhabitants")
local Workforce = require("classes.inhabitants.workforce")
local HousingCore = require("classes.inhabitants.housing-core")
local DebugPins = require("classes.inhabitants.debug-pins")
local Subentities = require("classes.subentities")
local Consumption = require("classes.consumption")
local Locale = require("classes.locale")
local Technologies = require("classes.technologies")
local Communication = require("classes.communication")

local castes = Castes.values
local disease_values = Diseases.values
local Utils = Tirislib.Utils
local Tables = Tirislib.Tables
local map_range = Utils.map_range
local set_power_usage = Subentities.set_power_usage
local apply_debug_pins = DebugPins.apply
local HEALTHY = DiseaseGroup.HEALTHY
local floor = math.floor
local max = math.max

local evaluate_diet

-- cross-submodule references, set during load
local evaluate_housing
local evaluate_water
local evaluate_sosciety
local evaluate_neighborhood
local evaluate_social_environment
local update_diseases
local update_blood_donations
local update_free_space_status
local unemploy_inhabitants
local get_caste_bonus_multiplier
local try_auto_upgrades
local update_sanatorium
local expire_moving_cohorts

function Inhabitants.load_housing_update()
    evaluate_diet = Inhabitants.evaluate_diet
    evaluate_housing = Inhabitants.evaluate_housing
    evaluate_water = Inhabitants.evaluate_water
    evaluate_sosciety = Inhabitants.evaluate_sosciety
    evaluate_neighborhood = Inhabitants.evaluate_neighborhood
    evaluate_social_environment = Inhabitants.evaluate_social_environment
    update_diseases = Inhabitants.update_diseases
    update_blood_donations = Inhabitants.update_blood_donations
    update_free_space_status = Inhabitants.update_free_space_status
    unemploy_inhabitants = Workforce.unemploy_inhabitants
    get_caste_bonus_multiplier = Inhabitants.get_caste_bonus_multiplier
    try_auto_upgrades = Inhabitants.try_auto_upgrades
    update_sanatorium = Inhabitants.update_sanatorium
    expire_moving_cohorts = Inhabitants.expire_moving_cohorts
end

---------------------------------------------------------------------------------------------------
-- << convergence functions >>

--- Reduces the difference between nominal and current happiness by roughly 3% per second. (~98% after 2 minutes.)
--- @param group Entry
--- @param target number nominal happiness to converge toward
--- @param delta_ticks number ticks since last update
local function update_happiness(group, target, delta_ticks)
    local current = group[EK.happiness]
    group[EK.happiness] = current + (target - current) * (1 - 0.9995 ^ delta_ticks)
end
Inhabitants.update_happiness = update_happiness

--- Reduces the difference between nominal and current health. (~98% after 10 minutes.)
--- @param group Entry
--- @param target number nominal health to converge toward
--- @param delta_ticks number ticks since last update
local function update_health(group, target, delta_ticks)
    local current = group[EK.health]
    group[EK.health] = current + (target - current) * (1 - 0.9999 ^ delta_ticks)
end
Inhabitants.update_health = update_health

--- Reduces the difference between nominal and current sanity. (~98% after 20 minutes.)
--- @param group Entry
--- @param target number nominal sanity to converge toward
--- @param delta_ticks number ticks since last update
local function update_sanity(group, target, delta_ticks)
    local current = group[EK.sanity]
    group[EK.sanity] = current + (target - current) * (1 - 0.99995 ^ delta_ticks)
end
Inhabitants.update_sanity = update_sanity

---------------------------------------------------------------------------------------------------
-- << nominal value >>

--- Computes the nominal value from summands and multiplicative factors.
--- @param influences number[] array of additive summands
--- @param factors number[] array of multiplicative factors (1.0 = neutral)
--- @return number nominal value, clamped to >= 0
local function get_nominal_value(influences, factors)
    return max(0, Tables.sum(influences) * Tables.product(factors))
end
Inhabitants.get_nominal_value = get_nominal_value

--- Returns the nominal happiness for a housing entry based on its current summands and factors.
--- @param entry Entry
--- @return number
function Inhabitants.get_nominal_happiness(entry)
    return get_nominal_value(entry[EK.happiness_summands], entry[EK.happiness_factors])
end

--- Returns the nominal health for a housing entry based on its current summands and factors.
--- @param entry Entry
--- @return number
function Inhabitants.get_nominal_health(entry)
    return get_nominal_value(entry[EK.health_summands], entry[EK.health_factors])
end

--- Returns the nominal sanity for a housing entry based on its current summands and factors.
--- @param entry Entry
--- @return number
function Inhabitants.get_nominal_sanity(entry)
    return get_nominal_value(entry[EK.sanity_summands], entry[EK.sanity_factors])
end

---------------------------------------------------------------------------------------------------
-- << strike >>

--- Shows the alert sprite that matches the strike level: none, partial or full strike.
--- @param entry Entry
--- @param strike_level number
local function update_strike_warning(entry, strike_level)
    if strike_level >= 1 then
        Subentities.remove_common_sprite(entry, RenderingType.strike_warning)
        Subentities.add_common_sprite(entry, RenderingType.full_strike_warning)
    elseif strike_level > 0 then
        Subentities.remove_common_sprite(entry, RenderingType.full_strike_warning)
        Subentities.add_common_sprite(entry, RenderingType.strike_warning)
    else
        Subentities.remove_common_sprite(entry, RenderingType.strike_warning)
        Subentities.remove_common_sprite(entry, RenderingType.full_strike_warning)
    end
end

--- Computes and stores the current strike level for a housing entry.
--- Strike level 0 means no strike, 1 means full strike.
--- @param entry Entry
--- @param happiness number current happiness
--- @param caste table caste definition from Castes.values
local function update_strike_level(entry, happiness, caste)
    -- empty houses shouldn't 'strike' so we return early
    if entry[EK.inhabitants] == 0 then
        entry[EK.strike_level] = 0
        update_strike_warning(entry, 0)
        return
    end

    local new_level
    if happiness >= caste.strike_begin_threshold then
        new_level = 0
    elseif happiness <= caste.full_strike_threshold then
        new_level = 1
    else
        new_level = map_range(happiness, caste.strike_begin_threshold, caste.full_strike_threshold, 0, 1)
    end
    entry[EK.strike_level] = new_level
    update_strike_warning(entry, new_level)

    if new_level > 0 then
        Communication.warning(WarningType.on_strike, entry[EK.type])
    end
end

--- Fires excess workers to match available capacity.
--- Accounts for sickness, strikes, and moving downtime all at once.
--- @param entry Entry
--- @param moving_healthy integer inhabitants currently in moving downtime (healthy)
local function validate_employment_capacity(entry, moving_healthy)
    local caste = castes[entry[EK.type]]
    local healthy = entry[EK.diseases][HEALTHY]
    local willing_fraction = 1 - entry[EK.strike_level] * (1 - caste.full_strike_worker_fraction)
    local available = floor((healthy - moving_healthy) * willing_fraction)
    local excess = entry[EK.employed] - available
    if excess > 0 then
        unemploy_inhabitants(entry, excess)
    end
end
Inhabitants.validate_employment_capacity = validate_employment_capacity

---------------------------------------------------------------------------------------------------
-- << garbage >>

--- Returns the garbage production progress for this tick, based on caste and inhabitant count.
--- @param entry Entry
--- @param delta_ticks integer
--- @return number progress increment
function Inhabitants.get_garbage_progress(entry, delta_ticks)
    return castes[entry[EK.type]].garbage_coefficient * entry[EK.inhabitants] * delta_ticks
end
local get_garbage_progress = Inhabitants.get_garbage_progress

--- Accumulates garbage progress and produces garbage items when it reaches whole numbers.
--- @param entry Entry
--- @param delta_ticks integer
local function update_garbage_output(entry, delta_ticks)
    local garbage = Utils.update_progress(entry, EK.garbage_progress, get_garbage_progress(entry, delta_ticks))
    if garbage > 0 then
        Consumption.produce_garbage(entry, "garbage", garbage)
    end
end
Inhabitants.update_garbage_output = update_garbage_output

---------------------------------------------------------------------------------------------------
-- << housing census >>

--- Syncs the population count and caste bonus points for a housing entry.
--- Moving inhabitants count toward population but provide no caste points.
--- @param entry Entry
--- @param moving_still integer? total inhabitants currently in moving downtime
local function update_housing_census(entry, moving_still)
    local caste_id = entry[EK.type]
    local inhabitants = entry[EK.inhabitants]
    local official_inhabitants = entry[EK.official_inhabitants]

    if inhabitants ~= official_inhabitants then
        storage.population[caste_id] = storage.population[caste_id] - official_inhabitants + inhabitants
        entry[EK.official_inhabitants] = inhabitants

        update_free_space_status(entry)

        set_power_usage(entry, InhabitantGroup.get_power_usage(entry))
    end

    local caste = castes[caste_id]
    local efficiency = Technologies.get_caste_efficiency_multiplier(caste_id)
    local manpower = entry[EK.diseases][HEALTHY]
    for disease, count in pairs(entry[EK.diseases]) do
        if disease ~= HEALTHY then
            manpower = manpower + count * disease_values[disease].work_effectivity
        end
    end

    -- moving inhabitants provide no caste points; scale manpower proportionally
    if (moving_still or 0) > 0 and inhabitants > 0 then
        manpower = manpower * (inhabitants - moving_still) / inhabitants
    end

    local points = manpower * get_caste_bonus_multiplier(entry[EK.happiness], entry[EK.strike_level], caste) * efficiency
    storage.caste_points[caste_id] = storage.caste_points[caste_id] - entry[EK.caste_points] + points
    entry[EK.caste_points] = points
end
Inhabitants.update_housing_census = update_housing_census

--- Removes a housing entry from the census (on house destruction).
--- @param entry Entry
local function remove_housing_census(entry)
    local caste_id = entry[EK.type]

    storage.population[caste_id] = storage.population[caste_id] - entry[EK.official_inhabitants]
    storage.caste_points[caste_id] = storage.caste_points[caste_id] - entry[EK.caste_points]
end
Inhabitants.remove_housing_census = remove_housing_census

--- Sets the entity's custom status display (diode color and inhabitant info).
--- @param entry Entry
local function set_custom_status(entry)
    local inhabitants = entry[EK.inhabitants]
    local capacity = HousingCore.get_capacity(entry)

    local current_comfort = entry[EK.current_comfort] or 0
    local max_comfort = HousingCore.get(entry).max_comfort
    local comfort_append = {
        "sosciencity-custom-status.comfort-status",
        {"color-scale." .. current_comfort, {"comfort-scale." .. current_comfort}},
        current_comfort,
        max_comfort
    }

    local diode, label
    if inhabitants == 0 then
        diode = defines.entity_status_diode.red
        label = {"sosciencity-custom-status.empty-house", inhabitants, capacity}
    else
        local locale_key
        if inhabitants == capacity then
            diode = defines.entity_status_diode.green
            locale_key = "sosciencity-custom-status.full-house"
        else
            diode = defines.entity_status_diode.yellow
            locale_key = "sosciencity-custom-status.inhabited-house"
        end
        label = {
            locale_key,
            inhabitants,
            capacity,
            Utils.round_to_step(entry[EK.happiness], 0.1),
            Utils.round_to_step(entry[EK.health], 0.1),
            Utils.round_to_step(entry[EK.sanity], 0.1)
        }
        local strike_level = entry[EK.strike_level]
        if strike_level >= 1 then
            Tirislib.Locales.append(label, {"sosciencity-custom-status.on-full-strike"})
        elseif strike_level > 0 then
            Tirislib.Locales.append(label, {"sosciencity-custom-status.on-strike", floor(strike_level * 100)})
        end
    end

    Tirislib.Locales.append(label, comfort_append)

    local trait_upgrades = entry[EK.trait_upgrades]
    if trait_upgrades then
        local trait_list = {""}
        for tag in pairs(trait_upgrades) do
            if #trait_list > 1 then trait_list[#trait_list + 1] = ", " end
            trait_list[#trait_list + 1] = Locale.housing_trait(tag)
        end
        Tirislib.Locales.append(label, {"sosciencity-custom-status.traits-status", trait_list})
    end

    entry[EK.entity].custom_status = {
        diode = diode,
        label = label
    }
end
Inhabitants.set_custom_status = set_custom_status

---------------------------------------------------------------------------------------------------
-- << housing update orchestrator >>

--- Updates the given housing entry.
--- @param entry Entry
--- @param delta_ticks integer
local function update_house(entry, delta_ticks)
    if entry[EK.is_sanatorium] then
        update_sanatorium(entry)
    end

    local moving_still, moving_healthy, has_penalized = expire_moving_cohorts(entry)

    local caste_id = entry[EK.type]
    local caste = castes[caste_id]

    local happiness_summands = {}
    local happiness_factors = {}
    local health_summands = {}
    local health_factors = {}
    local sanity_summands = {}
    local sanity_factors = {}

    entry[EK.happiness_summands] = happiness_summands
    entry[EK.happiness_factors] = happiness_factors
    entry[EK.health_summands] = health_summands
    entry[EK.health_factors] = health_factors
    entry[EK.sanity_summands] = sanity_summands
    entry[EK.sanity_factors] = sanity_factors

    local inhabitants = entry[EK.inhabitants]

    -- apply relocation penalty factor while penalized movers are still settling in
    if has_penalized and caste.relocation_penalty then
        happiness_factors[HappinessFactor.recently_relocated] = caste.relocation_penalty.factor
    end

    -- collect all the influences
    evaluate_diet(entry, delta_ticks)
    evaluate_housing(entry, happiness_summands, sanity_summands, happiness_factors, caste)
    evaluate_water(entry, delta_ticks, happiness_factors, health_factors, health_summands)
    evaluate_sosciety(happiness_summands, health_summands, sanity_summands, caste)
    evaluate_neighborhood(entry, happiness_summands, health_summands)
    evaluate_social_environment(entry, sanity_summands, delta_ticks)

    -- update health
    local nominal_health = get_nominal_value(health_summands, health_factors)
    update_health(entry, nominal_health, delta_ticks)

    local new_health = entry[EK.health]
    if inhabitants > 0 then
        if new_health > 10 then
            happiness_summands[HappinessSummand.health] = (new_health - 10) ^ 0.5
        elseif new_health < 10 then
            happiness_factors[HappinessFactor.bad_health] = map_range(new_health, 0, 10, 0, 1) ^ 0.5
        end
    end

    -- update sanity
    local nominal_sanity = get_nominal_value(sanity_summands, sanity_factors)
    update_sanity(entry, nominal_sanity, delta_ticks)

    local new_sanity = entry[EK.sanity]
    if inhabitants > 0 then
        if new_sanity > 10 then
            happiness_summands[HappinessSummand.sanity] = (new_sanity - 10) ^ 0.5
        elseif new_sanity < 10 then
            happiness_factors[HappinessFactor.bad_sanity] = map_range(new_sanity, 0, 10, 0, 1) ^ 0.5
        end
    end

    -- update happiness
    local nominal_happiness = get_nominal_value(happiness_summands, happiness_factors)
    update_happiness(entry, nominal_happiness, delta_ticks)

    -- after the values converged and before anything depends on them
    apply_debug_pins(entry)

    update_strike_level(entry, entry[EK.happiness], caste)
    validate_employment_capacity(entry, moving_healthy)
    update_housing_census(entry, moving_still)
    update_garbage_output(entry, delta_ticks)
    update_diseases(entry, delta_ticks)
    update_blood_donations(entry, delta_ticks)
    try_auto_upgrades(entry)

    set_custom_status(entry)
end
Inhabitants.update_house = update_house
