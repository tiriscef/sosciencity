local DiseasedCause = require("enums.diseased-cause")
local EK = require("enums.entry-key")
local HappinessFactor = require("enums.happiness-factor")
local HappinessSummand = require("enums.happiness-summand")
local HealthSummand = require("enums.health-summand")
local SanitySummand = require("enums.sanity-summand")
local Type = require("enums.type")
local WarningType = require("enums.warning-type")

local Castes = require("constants.castes")
local TypeGroup = require("constants.type-groups")

local InhabitantGroup = require("domain.groups.inhabitant-group")
local SocialEnvironment = require("domain.social-environment")
local Inhabitants = require("classes.inhabitants")
local HousingCore = require("classes.inhabitants.housing-core")
local DebugPins = require("classes.inhabitants.debug-pins")
local Subentities = require("classes.subentities")
local Consumption = require("classes.consumption")
local Communication = require("classes.communication")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local get_garbage_value = Consumption.get_garbage_value
local has_power = Subentities.has_power
local try_get = Register.try_get
local Tables = Tirislib.Tables
local make_sick = InhabitantGroup.make_sick
local get_debug_pin = DebugPins.get
local get_social_value = SocialEnvironment.get_social_value
local get_social_sanity = SocialEnvironment.get_sanity
local start_new_cycle = SocialEnvironment.start_new_cycle
local advance_meetings = SocialEnvironment.advance_meetings
local conceive = SocialEnvironment.conceive
local spread_infections = SocialEnvironment.spread_infections
local max = math.max

---------------------------------------------------------------------------------------------------
-- << lifecycle >>

function Inhabitants.init_housing_environment()
    storage.last_social_change = game.tick
end

---------------------------------------------------------------------------------------------------
-- << housing evaluation >>

local function get_garbage_influence(entry)
    return max(get_garbage_value(entry) - 20, 0) * (-0.1)
end

local function evaluate_housing_traits(house_details, caste_details, trait_upgrades)
    local trait_assessment = 0
    local preferences = caste_details.housing_preferences
    for _, trait in pairs(house_details.traits) do
        trait_assessment = trait_assessment + (preferences[trait] or 0)
    end
    if trait_upgrades then
        for tag in pairs(trait_upgrades) do
            trait_assessment = trait_assessment + (preferences[tag] or 0)
        end
    end
    return trait_assessment
end
Inhabitants.evaluate_housing_traits = evaluate_housing_traits

--- Evaluates the effect of the housing on its inhabitants.
--- @param entry Entry
local function evaluate_housing(entry, happiness_summands, sanity_summands, happiness_factors, caste)
    local housing = HousingCore.get(entry)
    local current_comfort = entry[EK.current_comfort] or 0
    happiness_summands[HappinessSummand.housing] = current_comfort
    sanity_summands[SanitySummand.housing] = current_comfort

    local minimum_comfort = caste.minimum_comfort
    if minimum_comfort > 0 and current_comfort < minimum_comfort then
        happiness_factors[HappinessFactor.comfort_malus] = current_comfort / minimum_comfort
    end

    happiness_summands[HappinessSummand.suitable_housing] = evaluate_housing_traits(housing, caste, entry[EK.trait_upgrades])

    local garbage_influence = get_garbage_influence(entry)
    happiness_summands[HappinessSummand.garbage] = garbage_influence
    if garbage_influence < 0 then
        Communication.warning(WarningType.garbage, entry)
    end

    if has_power(entry) then
        happiness_summands[HappinessSummand.power] = caste.power_bonus
    else
        happiness_summands[HappinessSummand.no_power] = caste.no_power_malus
    end
end
Inhabitants.evaluate_housing = evaluate_housing

---------------------------------------------------------------------------------------------------
-- << society evaluation >>

local function evaluate_sosciety(happiness_summands, health_summands, sanity_summands, caste)
    local ember_bonus = storage.caste_bonuses[Type.ember]
    if ember_bonus ~= 0 then
        happiness_summands[HappinessSummand.ember] = ember_bonus
    end

    local plasma_bonus = storage.caste_bonuses[Type.plasma]
    if plasma_bonus ~= 0 then
        health_summands[HealthSummand.plasma] = plasma_bonus
    end

    local fear_malus = -storage.fear * caste.fear_susceptibility
    if fear_malus ~= 0 then
        sanity_summands[SanitySummand.fear] = fear_malus
    end

    sanity_summands[SanitySummand.innate] = caste.innate_sanity
end
Inhabitants.evaluate_sosciety = evaluate_sosciety

---------------------------------------------------------------------------------------------------
-- << neighborhood evaluation >>

local function evaluate_neighborhood(entry, happiness_summands, health_summands)
    local nightclub_bonus = 0
    for _, nightclub in Neighborhood.iterate_type(entry, Type.nightclub) do
        nightclub_bonus = max(nightclub_bonus, nightclub[EK.performance])
    end
    if nightclub_bonus ~= 0 then
        happiness_summands[HappinessSummand.nightclub] = nightclub_bonus
    end

    local animal_farm_count = 0
    for _, animal_farm in Neighborhood.iterate_type(entry, Type.animal_farm) do
        if animal_farm[EK.houses_animals] then
            animal_farm_count = animal_farm_count + 1
        end
    end
    if animal_farm_count > 0 then
        happiness_summands[HappinessSummand.gross_industry] = -1 * animal_farm_count ^ 0.5
        health_summands[HealthSummand.gross_industry] = -2 * animal_farm_count ^ 0.7
    end
end
Inhabitants.evaluate_neighborhood = evaluate_neighborhood

---------------------------------------------------------------------------------------------------
-- << social environment >>

--- Needs to be called when there is a potential change in neighborhood connections that affects the social environment.
function Inhabitants.social_environment_change()
    storage.last_social_change = game.tick
end

local function build_social_environment(entry)
    local itself = entry[EK.unit_number]
    local in_reach = {[itself] = itself}

    for _, _type in pairs(TypeGroup.social_places) do
        for _, building in Neighborhood.iterate_type(entry, _type) do
            for _, caste in pairs(Castes.all) do
                for _, house in Neighborhood.iterate_type(building, caste.type) do
                    local unit_number = house[EK.unit_number]
                    in_reach[unit_number] = unit_number
                end
            end
        end
    end

    entry[EK.social_environment] = Tables.get_keyset(in_reach)
end
Inhabitants.build_social_environment = build_social_environment

local function evaluate_social_environment(entry, sanity_summands, delta_ticks)
    start_new_cycle(entry, game.tick)

    if entry[EK.last_update] < storage.last_social_change then
        build_social_environment(entry)
    end

    local environment = entry[EK.social_environment]
    local social_value = get_social_value(environment, try_get)
    sanity_summands[SanitySummand.social_environment] = get_social_sanity(social_value)

    local meeting_count = advance_meetings(entry, social_value, delta_ticks)
    if meeting_count == 0 then
        return
    end

    local conceptions = conceive(entry, meeting_count, environment, try_get)
    if conceptions > 0 then
        Consumption.output_eggs(entry, conceptions)
    end

    local infections = spread_infections(entry, environment)
    if infections then
        for _, infection in pairs(infections) do
            local target = try_get(infection[1])
            if target and not get_debug_pin(target, "healthy") then
                local disease_id = infection[2]
                local infected = make_sick(target, disease_id, infection[3])
                Communication.report_diseased(disease_id, infected, DiseasedCause.infection)
            end
        end
    end
end
Inhabitants.evaluate_social_environment = evaluate_social_environment
