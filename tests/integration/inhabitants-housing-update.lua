local EK = require("enums.entry-key")
local RenderingType = require("enums.rendering-type")
local Type = require("enums.type")
local HappinessFactor = require("enums.happiness-factor")
local HappinessSummand = require("enums.happiness-summand")
local SanitySummand = require("enums.sanity-summand")

local Castes = require("constants.castes")
local Housing = require("constants.housing")
local Time = require("constants.time")

local Helpers = require("tests.integration.helpers")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local GenderGroup = require("domain.groups.gender-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitants = require("classes.inhabitants")
local Register = require("classes.register")

local HEALTHY = DiseaseGroup.HEALTHY
local Assert = Tirislib.Testing.Assert

local test_surface

local function setup()
    test_surface = Helpers.create_test_surface()
    storage.technologies["upbringing"] = 1
end

local function teardown()
    Helpers.clean_up()
end

---------------------------------------------------------------------------------------------------
-- << happiness/health/sanity convergence >>

Tirislib.Testing.add_test_case(
    "Housing update converges happiness toward nominal",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        entry[EK.happiness] = 0

        Inhabitants.update_happiness(entry, 10, 100)

        -- happiness should have moved toward nominal (increased from 0)
        Assert.greater_than(entry[EK.happiness], 0, "happiness should have increased from 0")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Housing update converges health toward nominal",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        entry[EK.health] = 0

        Inhabitants.update_health(entry, 10, 100)

        Assert.greater_than(entry[EK.health], 0, "health should have increased from 0")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Housing update converges sanity toward nominal",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        entry[EK.sanity] = 0

        Inhabitants.update_sanity(entry, 10, 100)

        Assert.greater_than(entry[EK.sanity], 0, "sanity should have increased from 0")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << update_housing_census >>

Tirislib.Testing.add_test_case(
    "update_housing_census syncs population count",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        -- manually add more inhabitants without updating census
        local group = InhabitantGroup.new(Type.clockwork, 5)
        InhabitantGroup.merge(entry, group)
        -- now entry has 15 inhabitants but official_inhabitants is still 10

        Inhabitants.update_housing_census(entry)

        Assert.equals(entry[EK.official_inhabitants], 15, "official_inhabitants should be synced")
        Assert.equals(storage.population[Type.clockwork], 15, "storage.population should reflect 15")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "update_housing_census updates caste_points",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        Inhabitants.update_housing_census(entry)

        Assert.not_nil(entry[EK.caste_points], "entry should have caste_points")
        -- with 10 healthy unemployed inhabitants and default happiness,
        -- caste_points should be > 0
        Assert.greater_than(entry[EK.caste_points], 0, "caste_points should be positive")
        Assert.greater_than(storage.caste_points[Type.clockwork], 0, "global caste_points should be positive")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << garbage >>

Tirislib.Testing.add_test_case(
    "Garbage progress advances with inhabitants",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        local progress_before = entry[EK.garbage_progress]

        Register.update_entry(entry, game.tick + 100)

        -- garbage_progress should have increased (inhabitants produce garbage)
        Assert.greater_than(entry[EK.garbage_progress], progress_before,
            "garbage progress should advance with inhabitants")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << strike >>

Tirislib.Testing.add_test_case(
    "Strike level is 0 when happiness is above strike_begin_threshold",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)
        local caste = Castes.values[Type.clockwork]

        entry[EK.happiness] = caste.strike_begin_threshold + 1

        Register.update_entry(entry, game.tick + 100)

        Assert.equals(entry[EK.strike_level], 0,
            "strike level should be 0 when happiness is above the begin threshold")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Strike level is 1 when happiness is below full_strike_threshold",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)
        local caste = Castes.values[Type.clockwork]

        entry[EK.happiness] = caste.full_strike_threshold - 1

        Register.update_entry(entry, game.tick + 100)

        Assert.equals(entry[EK.strike_level], 1,
            "strike level should be 1 when happiness is below the full strike threshold")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Strike level interpolates between thresholds",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)
        local caste = Castes.values[Type.clockwork]

        local midpoint = (caste.strike_begin_threshold + caste.full_strike_threshold) / 2
        entry[EK.happiness] = midpoint

        Register.update_entry(entry, game.tick + 100)

        Assert.greater_than(entry[EK.strike_level], 0,
            "strike level should be > 0 between thresholds")
        Assert.less_than(entry[EK.strike_level], 1,
            "strike level should be < 1 between thresholds")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Strike alert matches the strike level",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)
        local caste = Castes.values[Type.clockwork]

        local function assert_alerts(partial, full, situation)
            local renderings = entry[EK.attached_renderings] or {}
            Assert.equals(renderings[RenderingType.strike_warning] ~= nil, partial,
                "partial strike alert " .. (partial and "should" or "shouldn't") .. " be shown " .. situation)
            Assert.equals(renderings[RenderingType.full_strike_warning] ~= nil, full,
                "full strike alert " .. (full and "should" or "shouldn't") .. " be shown " .. situation)
        end

        entry[EK.happiness] = caste.full_strike_threshold - 1
        Helpers.update_entry(entry)
        assert_alerts(false, true, "at full strike")

        entry[EK.happiness] = (caste.strike_begin_threshold + caste.full_strike_threshold) / 2
        Helpers.update_entry(entry)
        assert_alerts(true, false, "at partial strike")

        entry[EK.happiness] = caste.strike_begin_threshold + 1
        Helpers.update_entry(entry)
        assert_alerts(false, false, "without strike")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << ages >>

Tirislib.Testing.add_test_case(
    "Ages grow with time without any update",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        -- new inhabitants are hatched today
        local today = AgeGroup.current_day()
        Assert.equals(entry[EK.ages][today], 10, "new inhabitants should be keyed by today's hatch day")
        Assert.equals(AgeGroup.get_age(today), 0, "new inhabitants should be age 0")

        -- the same hatch day reports an older age on a later day
        Assert.equals(AgeGroup.get_age(today, today + 12), 12, "age should be days since the hatch day")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "migrate_ages converts week ages to hatch days",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)
        local homeless = storage.homeless[Type.clockwork]
        local today = AgeGroup.current_day()

        -- old format: only count tables, age in weeks, last shift 3 days ago
        entry[EK.people] = nil
        entry[EK.ages] = {[0] = 4, [2] = 6}
        entry[EK.last_age_shift] = game.tick - 3 * Time.nauvis_day
        InhabitantGroup.take(homeless, homeless[EK.inhabitants])
        homeless[EK.people] = nil
        homeless[EK.inhabitants] = 2
        homeless[EK.diseases][HEALTHY] = 2
        homeless[EK.genders] = GenderGroup.new(2)
        homeless[EK.ages] = {[5] = 2}

        Inhabitants.migrate_ages()

        Assert.equals(entry[EK.ages][today - 3], 4, "age 0 weeks + 3 days since the shift")
        Assert.equals(entry[EK.ages][today - 17], 6, "age 2 weeks + 3 days since the shift")
        Assert.is_nil(entry[EK.last_age_shift], "the shift marker should be removed")
        Assert.equals(homeless[EK.ages][today - 35], 2, "homeless never aged, 5 weeks = 35 days")

        -- houses are marked by EK.last_age_shift, so a second call leaves them alone
        Inhabitants.migrate_ages()
        Assert.equals(entry[EK.ages][today - 17], 6, "converted houses should not be converted again")

        -- the later migration to individual records keeps the converted ages
        Inhabitants.migrate_to_people()
        Assert.equals(#entry[EK.people], 10)
        Assert.equals(entry[EK.ages], {[today - 3] = 4, [today - 17] = 6})
        Assert.equals(#homeless[EK.people], 2)
    end,
    setup,
    function()
        local homeless = storage.homeless[Type.clockwork]
        InhabitantGroup.migrate_to_people(homeless)
        InhabitantGroup.take(homeless, homeless[EK.inhabitants])
        teardown()
    end
)

---------------------------------------------------------------------------------------------------
-- << fear >>

Tirislib.Testing.add_test_case(
    "Fear creates a sanity malus",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        -- set fear to a significant value within the valid range
        storage.fear = 5

        Register.update_entry(entry, game.tick + 100)

        -- the fear sanity summand should be negative
        Assert.less_than(entry[EK.sanity_summands][SanitySummand.fear], 0,
            "fear summand should be negative when fear is present")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << evaluate_housing >>

Tirislib.Testing.add_test_case(
    "evaluate_housing sets comfort summand from current_comfort",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)
        entry[EK.current_comfort] = 7

        local happiness_summands = {}
        local sanity_summands = {}
        local happiness_factors = {}
        local caste = Castes.values[Type.clockwork]
        Inhabitants.evaluate_housing(entry, happiness_summands, sanity_summands, happiness_factors, caste)

        Assert.equals(happiness_summands[HappinessSummand.housing], 7,
            "housing comfort summand should match current_comfort")
        Assert.equals(sanity_summands[SanitySummand.housing], 7,
            "sanity housing summand should match current_comfort")
        Assert.is_nil(happiness_factors[HappinessFactor.comfort_malus],
            "no comfort_malus for clockwork (minimum_comfort=0)")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "evaluate_housing sets comfort_malus factor when current_comfort is below caste minimum",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_and_register(test_surface, "test-house-3", {0, 0}, Type.foundry)
        entry[EK.current_comfort] = 3

        local happiness_factors = {}
        local caste = Castes.values[Type.foundry]
        Inhabitants.evaluate_housing(entry, {}, {}, happiness_factors, caste)

        local expected_factor = 3 / caste.minimum_comfort
        Assert.not_nil(happiness_factors[HappinessFactor.comfort_malus],
            "comfort_malus should be set when current_comfort < minimum_comfort")
        Assert.equals(happiness_factors[HappinessFactor.comfort_malus], expected_factor,
            "comfort_malus factor should be current_comfort / minimum_comfort")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "evaluate_housing does not set comfort_malus when current_comfort exactly meets minimum",
    "integration|integration.inhabitants",
    function()
        -- plasma minimum_comfort=3; set current_comfort=3 to exactly meet it
        local entry = Helpers.create_and_register(test_surface, "test-house-3", {0, 0}, Type.plasma)
        entry[EK.current_comfort] = 3

        local happiness_factors = {}
        local caste = Castes.values[Type.plasma]
        Inhabitants.evaluate_housing(entry, {}, {}, happiness_factors, caste)

        Assert.is_nil(happiness_factors[HappinessFactor.comfort_malus],
            "no comfort_malus when current_comfort equals minimum_comfort")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "evaluate_housing does not set comfort_malus when caste minimum_comfort is 0",
    "integration|integration.inhabitants",
    function()
        -- clockwork minimum_comfort=0: condition minimum_comfort > 0 is false, no malus regardless
        local entry = Helpers.create_and_register(test_surface, "test-house-3", {0, 0}, Type.clockwork)
        entry[EK.current_comfort] = 0

        local happiness_factors = {}
        local caste = Castes.values[Type.clockwork]
        Inhabitants.evaluate_housing(entry, {}, {}, happiness_factors, caste)

        Assert.is_nil(happiness_factors[HappinessFactor.comfort_malus],
            "no comfort_malus when caste minimum_comfort is 0")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "comfort_malus factor appears in happiness_factors after full housing update",
    "integration|integration.inhabitants",
    function()
        storage.technologies["foundry-caste"] = 1
        local entry = Helpers.create_and_register(test_surface, "test-house-3", {0, 0})
        local housed = Inhabitants.try_allow_for_caste(entry, Type.foundry, false)
        housed[EK.current_comfort] = 3

        local group = InhabitantGroup.new(Type.foundry, 1)
        InhabitantGroup.merge(housed, group)

        Register.update_entry(housed, game.tick + 100)

        local expected_factor = 3 / Castes.values[Type.foundry].minimum_comfort
        Assert.equals(housed[EK.happiness_factors][HappinessFactor.comfort_malus], expected_factor,
            "comfort_malus factor should be set after a full housing update")
    end,
    setup,
    teardown
)
