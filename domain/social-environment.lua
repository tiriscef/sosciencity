local EK = require("enums.entry-key")
local Gender = require("enums.gender")

local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local InhabitantsConstants = require("constants.inhabitants")

local DiseaseGroup = require("domain.groups.disease-group")

--- Pure rules of the social environment: how much the people a house can meet are worth, how
--- often its inhabitants meet them and what happens in these meetings (conceptions, infections).
---
--- A social environment is an array of house unit numbers. The houses are looked up with the
--- `get_house` function passed in (`Register.try_get` in the mod, a plain table lookup in tests),
--- which returns nil for houses that don't exist anymore.
local SocialEnvironment = {}

local castes = Castes.values
local disease_values = Diseases.values
local ga_reproduction_cycle = InhabitantsConstants.ga_reproduction_cycle
local meeting_coefficient = InhabitantsConstants.meeting_coefficient
local meeting_exponent = InhabitantsConstants.meeting_exponent
local conception_rate = InhabitantsConstants.conception_rate
local Utils = Tirislib.Utils
local coin_flips = Utils.coin_flips
local occurrence_probability = Utils.occurrence_probability
local HEALTHY = DiseaseGroup.HEALTHY
local floor = math.floor
local min = math.min
local random = math.random

---------------------------------------------------------------------------------------------------
-- << environment >>

--- Returns the social value of the given social environment: its inhabitants weighted by their caste's social coefficient.
--- @param environment integer[] unit numbers of the houses
--- @param get_house fun(unit_number: integer): Entry?
--- @return number
function SocialEnvironment.get_social_value(environment, get_house)
    local value = 0

    for _, unit_number in pairs(environment) do
        local house = get_house(unit_number)

        if house then
            value = value + house[EK.inhabitants] * castes[house[EK.type]].social_coefficient
        end
    end

    return value
end

--- Returns the sanity the given social value gives the inhabitants of a house.
--- @param social_value number
--- @return number
function SocialEnvironment.get_sanity(social_value)
    return social_value ^ 0.3
end

--- Returns the share of gas in the given social environment that find a partner: the scarcer of
--- fale and pachin per ga, at most 1. An environment without gas counts as having one.
--- @param environment integer[] unit numbers of the houses
--- @param get_house fun(unit_number: integer): Entry?
--- @return number
function SocialEnvironment.get_partner_rate(environment, get_house)
    local fale_count = 0
    local pachin_count = 0
    local ga_count = 0

    for _, unit_number in pairs(environment) do
        local house = get_house(unit_number)

        if house then
            local genders = house[EK.genders]
            fale_count = fale_count + genders[Gender.fale]
            pachin_count = pachin_count + genders[Gender.pachin]
            ga_count = ga_count + genders[Gender.ga]
        end
    end

    -- handle the edge case of no ga people
    if ga_count == 0 then
        ga_count = 1
    end

    return min(fale_count / ga_count, pachin_count / ga_count, 1)
end
local get_partner_rate = SocialEnvironment.get_partner_rate

---------------------------------------------------------------------------------------------------
-- << meetings >>

--- Returns the number of the reproduction cycle the given tick lies in.
--- @param tick integer
--- @return integer
local function get_cycle(tick)
    return floor(tick / ga_reproduction_cycle)
end
SocialEnvironment.get_cycle = get_cycle

--- Makes the gas of the house fertile again if a new reproduction cycle started since its last update.
--- @param house Entry
--- @param tick integer the current tick
function SocialEnvironment.start_new_cycle(house, tick)
    if get_cycle(house[EK.last_update]) ~= get_cycle(tick) then
        house[EK.ga_conceptions] = 0
    end
end

--- Advances the social progress of the house by the meetings it has in the given time and
--- returns the number of whole meetings that happened. The fraction is kept for the next call.
--- @param house Entry
--- @param social_value number social value of the house's environment
--- @param delta_ticks integer
--- @return integer meeting_count
function SocialEnvironment.advance_meetings(house, social_value, delta_ticks)
    local meeting_rate = meeting_coefficient * social_value ^ meeting_exponent
    local progress = house[EK.social_progress] + meeting_rate * delta_ticks
    local meeting_count = floor(progress)
    house[EK.social_progress] = progress - meeting_count
    return meeting_count
end

--- Lets the gas of the house conceive in the given number of meetings: every ga with a partner
--- that hasn't conceived this cycle can conceive in every meeting. Counts the conceptions on the
--- house and returns them.
--- @param house Entry
--- @param meeting_count integer
--- @param environment integer[] unit numbers of the houses
--- @param get_house fun(unit_number: integer): Entry?
--- @return integer conceptions
function SocialEnvironment.conceive(house, meeting_count, environment, get_house)
    local ga_count = house[EK.genders][Gender.ga]
    local past_conceptions = house[EK.ga_conceptions]
    if ga_count <= past_conceptions then
        return 0
    end

    -- rounded randomly, so that the gas of small houses get a partner as often as they should
    local exact_partners = get_partner_rate(environment, get_house) * ga_count
    local partnered = floor(exact_partners)
    if random() < exact_partners - partnered then
        partnered = partnered + 1
    end

    local eligible = partnered - past_conceptions
    if eligible <= 0 then
        return 0
    end

    local chance = min(1, conception_rate * house[EK.conception_rate_factor])
    local conceptions = coin_flips(occurrence_probability(chance, meeting_count), eligible, 5)
    house[EK.ga_conceptions] = past_conceptions + conceptions
    return conceptions
end

--- Rolls which contagious diseases of the house spread during a meeting. Every sick inhabitant
--- infects someone with the disease's contagiousness, all infections of a disease go to one
--- random house of the environment.
--- @param house Entry
--- @param environment integer[] unit numbers of the houses
--- @return table[]? infections `{unit_number, disease_id, count}` triples, nil if there are none
function SocialEnvironment.spread_infections(house, environment)
    local infections

    for disease_id, count in pairs(house[EK.diseases]) do
        if disease_id ~= HEALTHY then
            local contagiousness = disease_values[disease_id].contagiousness
            if contagiousness then
                local infected = coin_flips(contagiousness, count, 5)

                if infected > 0 then
                    infections = infections or {}
                    infections[#infections + 1] = {environment[random(#environment)], disease_id, infected}
                end
            end
        end
    end

    return infections
end

return SocialEnvironment
