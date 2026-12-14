-- [pure] Needs no game: requires only enums, constants, domain and tirislib (hooks/check_architecture.py).
local Assert = Tirislib.Testing.Assert
local EK = require("enums.entry-key")
local Type = require("enums.type")

local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local InhabitantsConstants = require("constants.inhabitants")

local DiseaseGroup = require("domain.groups.disease-group")
local GenderGroup = require("domain.groups.gender-group")
local SocialEnvironment = require("domain.social-environment")

-- Unit tests for the social environment rules. They need no game, so they also run in the
-- testlab's standalone Lua.

local HEALTHY = DiseaseGroup.HEALTHY
local CYCLE = InhabitantsConstants.ga_reproduction_cycle

--- Returns a house entry with the given caste and genders, as far as the social environment reads it.
local function new_house(caste, agender, fale, pachin, ga)
    return {
        [EK.type] = caste,
        [EK.inhabitants] = agender + fale + pachin + ga,
        [EK.genders] = GenderGroup.new(agender, fale, pachin, ga),
        [EK.diseases] = DiseaseGroup.new(agender + fale + pachin + ga),
        [EK.ga_conceptions] = 0,
        [EK.conception_rate_factor] = 1,
        [EK.social_progress] = 0,
        [EK.last_update] = 0
    }
end

--- Makes the given count of healthy inhabitants of a house from new_house sick.
local function make_sick(house, disease_id, count)
    local diseases = house[EK.diseases]
    diseases[HEALTHY] = diseases[HEALTHY] - count
    diseases[disease_id] = (diseases[disease_id] or 0) + count
end

--- Returns a get_house function that looks the unit numbers up in the given table.
local function lookup(houses)
    return function(unit_number)
        return houses[unit_number]
    end
end

--- A conception rate factor that makes a ga with a partner conceive in every meeting.
local ALWAYS = 1000000

--- Returns the id of the first disease that is (or isn't) contagious.
local function find_disease(contagious)
    for id, disease in pairs(Diseases.values) do
        if (disease.contagiousness ~= nil) == contagious then
            return id
        end
    end
end

---------------------------------------------------------------------------------------------------
-- << social value >>

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_social_value weights the inhabitants with their caste's social coefficient",
    "social-environment",
    function()
        local houses = {
            [1] = new_house(Type.gunfire, 1, 2, 3, 4),
            [2] = new_house(Type.ember, 0, 1, 1, 1)
        }
        local expected = 10 * Castes.values[Type.gunfire].social_coefficient
            + 3 * Castes.values[Type.ember].social_coefficient

        Assert.is_number_close(SocialEnvironment.get_social_value({1, 2}, lookup(houses)), expected, 1e-9)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_social_value skips houses that don't exist anymore",
    "social-environment",
    function()
        local houses = {[1] = new_house(Type.ember, 0, 1, 1, 1)}

        Assert.is_number_close(
            SocialEnvironment.get_social_value({1, 2, 3}, lookup(houses)),
            3 * Castes.values[Type.ember].social_coefficient,
            1e-9
        )
        Assert.equals(SocialEnvironment.get_social_value({}, lookup(houses)), 0)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_sanity grows with the social value",
    "social-environment",
    function()
        Assert.equals(SocialEnvironment.get_sanity(0), 0)
        Assert.is_number_close(SocialEnvironment.get_sanity(1000), 1000 ^ 0.3, 1e-9)
    end
)

---------------------------------------------------------------------------------------------------
-- << partner rate >>

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_partner_rate is the scarcer of fale and pachin per ga in the whole environment",
    "social-environment",
    function()
        local houses = {
            [1] = new_house(Type.clockwork, 5, 4, 1, 3),
            [2] = new_house(Type.orchid, 0, 2, 2, 1)
        }
        -- 6 fale, 3 pachin, 4 ga
        Assert.is_number_close(SocialEnvironment.get_partner_rate({1, 2}, lookup(houses)), 0.75, 1e-9)

        houses[2] = new_house(Type.orchid, 0, 0, 4, 1)
        -- 4 fale, 5 pachin, 4 ga
        Assert.is_number_close(SocialEnvironment.get_partner_rate({1, 2}, lookup(houses)), 1, 1e-9)

        houses[2] = new_house(Type.orchid, 0, 0, 2, 1)
        -- 4 fale, 3 pachin, 4 ga
        Assert.is_number_close(SocialEnvironment.get_partner_rate({1, 2}, lookup(houses)), 0.75, 1e-9)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_partner_rate is at most 1",
    "social-environment",
    function()
        local houses = {[1] = new_house(Type.clockwork, 0, 10, 8, 2)}

        Assert.equals(SocialEnvironment.get_partner_rate({1}, lookup(houses)), 1)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_partner_rate counts an environment without gas as having one",
    "social-environment",
    function()
        local houses = {[1] = new_house(Type.clockwork, 3, 0, 1, 0)}
        Assert.equals(SocialEnvironment.get_partner_rate({1}, lookup(houses)), 0)

        houses[1] = new_house(Type.clockwork, 0, 1, 3, 0)
        Assert.equals(SocialEnvironment.get_partner_rate({1}, lookup(houses)), 1)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_partner_rate skips houses that don't exist anymore",
    "social-environment",
    function()
        local houses = {[2] = new_house(Type.clockwork, 0, 1, 3, 4)}

        Assert.is_number_close(SocialEnvironment.get_partner_rate({1, 2}, lookup(houses)), 0.25, 1e-9)
    end
)

---------------------------------------------------------------------------------------------------
-- << reproduction cycle >>

Tirislib.Testing.add_test_case(
    "SocialEnvironment.get_cycle numbers the reproduction cycles from 0",
    "social-environment",
    function()
        Assert.equals(SocialEnvironment.get_cycle(0), 0)
        Assert.equals(SocialEnvironment.get_cycle(CYCLE - 1), 0)
        Assert.equals(SocialEnvironment.get_cycle(CYCLE), 1)
        Assert.equals(SocialEnvironment.get_cycle(CYCLE * 5 / 2), 2)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.start_new_cycle makes the gas fertile again only in a new cycle",
    "social-environment",
    function()
        local house = new_house(Type.clockwork, 0, 5, 5, 5)
        house[EK.last_update] = CYCLE + 10
        house[EK.ga_conceptions] = 3

        SocialEnvironment.start_new_cycle(house, 2 * CYCLE - 1)
        Assert.equals(house[EK.ga_conceptions], 3, "same cycle")

        SocialEnvironment.start_new_cycle(house, 2 * CYCLE)
        Assert.equals(house[EK.ga_conceptions], 0, "new cycle")
    end
)

---------------------------------------------------------------------------------------------------
-- << meetings >>

Tirislib.Testing.add_test_case(
    "SocialEnvironment.advance_meetings returns the whole meetings and keeps the fraction",
    "social-environment",
    function()
        local social_value = 300
        local rate = InhabitantsConstants.meeting_coefficient * social_value ^ InhabitantsConstants.meeting_exponent
        local delta_ticks = 3
        while rate * delta_ticks < 2.5 do
            delta_ticks = delta_ticks * 2
        end
        local expected = 0.25 + rate * delta_ticks

        local house = new_house(Type.clockwork, 0, 1, 1, 1)
        house[EK.social_progress] = 0.25
        local meetings = SocialEnvironment.advance_meetings(house, social_value, delta_ticks)

        Assert.equals(meetings, math.floor(expected))
        Assert.is_number_close(house[EK.social_progress], expected - math.floor(expected), 1e-9)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.advance_meetings collects progress below one meeting",
    "social-environment",
    function()
        local social_value = 300
        local rate = InhabitantsConstants.meeting_coefficient * social_value ^ InhabitantsConstants.meeting_exponent

        local house = new_house(Type.clockwork, 0, 1, 1, 1)
        house[EK.social_progress] = 0.25
        local meetings = SocialEnvironment.advance_meetings(house, social_value, 7)

        Assert.equals(meetings, 0)
        Assert.is_number_close(house[EK.social_progress], 0.25 + rate * 7, 1e-12)
    end
)

---------------------------------------------------------------------------------------------------
-- << conception >>

Tirislib.Testing.add_test_case(
    "SocialEnvironment.conceive lets every ga with a partner conceive once per cycle",
    "social-environment",
    function()
        local house = new_house(Type.clockwork, 0, 6, 6, 6)
        house[EK.conception_rate_factor] = ALWAYS
        local houses = {[1] = house}

        Assert.equals(SocialEnvironment.conceive(house, 1, {1}, lookup(houses)), 6)
        Assert.equals(house[EK.ga_conceptions], 6)
        Assert.equals(SocialEnvironment.conceive(house, 1, {1}, lookup(houses)), 0, "no ga is fertile anymore")
        Assert.equals(house[EK.ga_conceptions], 6)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.conceive caps the conception chance per meeting at 1",
    "social-environment",
    function()
        local house = new_house(Type.clockwork, 0, 4, 4, 4)
        house[EK.conception_rate_factor] = 2 / InhabitantsConstants.conception_rate
        local houses = {[1] = house}

        Assert.equals(SocialEnvironment.conceive(house, 2, {1}, lookup(houses)), 4)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.conceive only lets the gas with a partner conceive",
    "social-environment",
    function()
        local house = new_house(Type.clockwork, 0, 3, 5, 6)
        house[EK.conception_rate_factor] = ALWAYS
        house[EK.ga_conceptions] = 1
        local houses = {[1] = house}

        -- 3 of the 6 gas have a partner, one of them conceived already
        Assert.equals(SocialEnvironment.conceive(house, 1, {1}, lookup(houses)), 2)
        Assert.equals(house[EK.ga_conceptions], 3)

        house[EK.ga_conceptions] = 4
        Assert.equals(SocialEnvironment.conceive(house, 1, {1}, lookup(houses)), 0, "more conceptions than partners")
        Assert.equals(house[EK.ga_conceptions], 4)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.conceive finds the partners in the whole environment",
    "social-environment",
    function()
        local house = new_house(Type.clockwork, 0, 0, 0, 4)
        house[EK.conception_rate_factor] = ALWAYS
        local houses = {[1] = house, [2] = new_house(Type.orchid, 0, 4, 4, 0)}

        Assert.equals(SocialEnvironment.conceive(house, 1, {1, 2}, lookup(houses)), 4)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.conceive rounds the partners randomly",
    "social-environment",
    function()
        -- the environment has 4 gas and 1 partner pair, so the lone ga has a partner in a quarter of the calls
        local house = new_house(Type.clockwork, 0, 0, 0, 1)
        house[EK.conception_rate_factor] = ALWAYS
        local houses = {[1] = house, [2] = new_house(Type.orchid, 0, 1, 1, 3)}

        local trials = 2000
        local conceived = 0
        for _ = 1, trials do
            house[EK.ga_conceptions] = 0
            conceived = conceived + SocialEnvironment.conceive(house, 1, {1, 2}, lookup(houses))
        end

        Assert.greater_than(conceived, trials * 0.2)
        Assert.less_than(conceived, trials * 0.3)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.conceive gives every eligible ga the conception chance in every meeting",
    "social-environment",
    function()
        -- at most 5 eligible gas, so that coin_flips flips one coin per ga instead of extrapolating
        local chance = 0.02
        local meetings = 10
        local house = new_house(Type.clockwork, 0, 6, 6, 6)
        house[EK.conception_rate_factor] = chance / InhabitantsConstants.conception_rate
        local houses = {[1] = house}

        local trials = 2000
        local conceptions = 0
        for _ = 1, trials do
            house[EK.ga_conceptions] = 2
            local conceived = SocialEnvironment.conceive(house, meetings, {1}, lookup(houses))
            Assert.equals(house[EK.ga_conceptions], 2 + conceived)
            conceptions = conceptions + conceived
        end

        -- about 1465 expected, the standard deviation is about 35
        local expected = trials * 4 * (1 - (1 - chance) ^ meetings)
        Assert.greater_than(conceptions, expected - 150)
        Assert.less_than(conceptions, expected + 150)
    end
)

---------------------------------------------------------------------------------------------------
-- << infections >>

Tirislib.Testing.add_test_case(
    "SocialEnvironment.spread_infections spreads nothing without contagious diseases",
    "social-environment",
    function()
        local house = new_house(Type.clockwork, 10, 10, 10, 10)
        Assert.is_nil(SocialEnvironment.spread_infections(house, {1}))

        make_sick(house, find_disease(false), 20)
        Assert.is_nil(SocialEnvironment.spread_infections(house, {1}))
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.spread_infections infects with the contagiousness of each disease",
    "social-environment",
    function()
        -- 5 sick, so that coin_flips flips one coin per sick inhabitant instead of extrapolating
        local disease_id = find_disease(true)
        local contagiousness = Diseases.values[disease_id].contagiousness
        local house = new_house(Type.clockwork, 105, 0, 0, 0)
        make_sick(house, disease_id, 5)
        make_sick(house, find_disease(false), 100)

        local trials = 4000
        local infected = 0
        local nothing_spread = 0
        for _ = 1, trials do
            local infections = SocialEnvironment.spread_infections(house, {7, 8, 9})
            if not infections then
                nothing_spread = nothing_spread + 1
            else
                Assert.equals(#infections, 1, "only the contagious disease spreads")
                local infection = infections[1]
                Assert.contains({7, 8, 9}, infection[1])
                Assert.equals(infection[2], disease_id)
                infected = infected + infection[3]
            end
        end

        local expected = trials * 5 * contagiousness
        Assert.greater_than(nothing_spread, trials * (1 - contagiousness) ^ 5 * 0.8, "nil when nothing spreads")
        Assert.greater_than(infected, expected * 0.8)
        Assert.less_than(infected, expected * 1.2)
    end
)

Tirislib.Testing.add_test_case(
    "SocialEnvironment.spread_infections picks a random house of the environment",
    "social-environment",
    function()
        local disease_id = find_disease(true)
        local house = new_house(Type.clockwork, 10000, 0, 0, 0)
        make_sick(house, disease_id, 10000)

        local hits = {}
        for _ = 1, 2000 do
            local infections = SocialEnvironment.spread_infections(house, {4, 5, 6})
            if infections then
                local target = infections[1][1]
                hits[target] = (hits[target] or 0) + 1
            end
        end

        Assert.greater_than(hits[4] or 0, 150)
        Assert.greater_than(hits[5] or 0, 150)
        Assert.greater_than(hits[6] or 0, 150)
    end
)
