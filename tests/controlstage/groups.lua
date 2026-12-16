-- [pure] Needs no game: requires only enums, constants, domain and tirislib (hooks/check_architecture.py).
local Assert = Tirislib.Testing.Assert
local DeathCause = require("enums.death-cause")
local DiseaseCategory = require("enums.disease-category")
local DiseasedCause = require("enums.diseased-cause")
local DomainEvent = require("enums.domain-event")
local EK = require("enums.entry-key")
local Gender = require("enums.gender")
local RecoveryCause = require("enums.recovery-cause")
local Type = require("enums.type")

local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local InhabitantsConstants = require("constants.inhabitants")
local Time = require("constants.time")

local DomainEvents = require("domain.domain-events")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local GenderGroup = require("domain.groups.gender-group")
local ImmunityGroup = require("domain.groups.immunity-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitant = require("domain.groups.inhabitant")

-- Unit tests for the inhabitant group classes. They need no game, so they also run in the
-- testlab's standalone Lua (only AgeGroup.current_day reads game.tick).

local Table = Tirislib.Tables

local HEALTHY = DiseaseGroup.HEALTHY
local RECOVERED = ImmunityGroup.kind_ids.recovered
local VACCINATED = ImmunityGroup.kind_ids.vaccinated

-- Use clockwork (type 1) as a stand-in caste for tests.
local TEST_CASTE = Type.clockwork

-- test-disease-simple: no lethality, no immunity, not distributed by frailty
local SIMPLE_DISEASE = 99001
-- test-disease-immunity(-2): short immunity after recovery, lifelong immunity from the vaccine
local IMMUNITY_DISEASE = 99005
local IMMUNITY_DISEASE_2 = 99006
-- test-disease-frail: lethality 1, distributed by frailty
local FRAIL_DISEASE = 99007
-- so far apart that the frailty decides who gets a disease distributed by frailty (the old are 2^40 times as frail)
local OLD_AGE = 2000

---------------------------------------------------------------------------------------------------
-- << helpers >>

--- Asserts that the count tables of the group summarize its people.
local function assert_counts_match(group)
    local people = group[EK.people]
    Assert.equals(#people, group[EK.inhabitants], "the inhabitant count should match the people")

    local diseases = DiseaseGroup.new(0)
    local genders = GenderGroup.new()
    local ages = {}
    local immunities = ImmunityGroup.new()
    for _, inhabitant in pairs(people) do
        local inhabitant_diseases = Inhabitant.get_diseases(inhabitant)
        if inhabitant_diseases then
            Assert.not_nil(next(inhabitant_diseases), "an empty disease set should be nil")
            for disease_id in pairs(inhabitant_diseases) do
                diseases[disease_id] = (diseases[disease_id] or 0) + 1
            end
        else
            diseases[HEALTHY] = diseases[HEALTHY] + 1
        end
        local gender = inhabitant[Inhabitant.GENDER]
        genders[gender] = genders[gender] + 1
        local hatch_day = inhabitant[Inhabitant.HATCH_DAY]
        ages[hatch_day] = (ages[hatch_day] or 0) + 1
        for disease_id, kind in pairs(inhabitant[Inhabitant.IMMUNITIES] or {}) do
            local counts = immunities[ImmunityGroup.kind_names[kind]]
            counts[disease_id] = (counts[disease_id] or 0) + 1
        end
        if inhabitant[Inhabitant.IMMUNITIES] then
            Assert.not_nil(next(inhabitant[Inhabitant.IMMUNITIES]), "an empty immunity table should be nil")
        end
    end

    Assert.equals(group[EK.diseases], diseases, "the disease counts should match the people")
    Assert.equals(group[EK.genders], genders, "the gender counts should match the people")
    Assert.equals(group[EK.ages], ages, "the age counts should match the people")
    Assert.equals(group[EK.immunities], immunities, "the immunity counts should match the people")
end

--- Returns the disease of an inhabitant with at most one disease, HEALTHY for a healthy one.
local function disease_of(inhabitant)
    local diseases = Inhabitant.get_diseases(inhabitant)
    if not diseases then
        return HEALTHY
    end
    local disease_id = next(diseases)
    Assert.is_nil(next(diseases, disease_id), "the inhabitant should have only one disease")
    return disease_id
end

--- Returns a disease set for the test data: a single disease id (HEALTHY for none) or a list of ids.
local function disease_set(disease)
    if type(disease) == "table" then
        local set = {}
        for _, disease_id in pairs(disease) do
            set[disease_id] = true
        end
        return set
    end
    return (disease and disease ~= HEALTHY) and {[disease] = true} or nil
end

--- Returns how many people of the group fulfill the predicate.
local function count_people(group, predicate)
    local count = 0
    for _, inhabitant in pairs(group[EK.people]) do
        if predicate(inhabitant) then
            count = count + 1
        end
    end
    return count
end

--- Returns a group of the given people, each given as {hatch_day, gender, disease, immunities}. The disease is a
--- disease id (HEALTHY for none) or a list of disease ids.
local function group_of(people_data)
    local people = {}
    for i, data in pairs(people_data) do
        people[i] = Inhabitant.new(data[1], data[2], disease_set(data[3]), data[4] and Table.copy(data[4]))
    end
    return InhabitantGroup.from_people(TEST_CASTE, people)
end

--- Returns a group of the given count with the given immunities against IMMUNITY_DISEASE.
local function group_with_immunity(count, recovered, vaccinated)
    local immunities = ImmunityGroup.new()
    immunities.recovered[IMMUNITY_DISEASE] = recovered
    immunities.vaccinated[IMMUNITY_DISEASE] = vaccinated
    return InhabitantGroup.new(TEST_CASTE, count, nil, nil, nil, nil, nil, nil, immunities)
end

---------------------------------------------------------------------------------------------------
-- << count table modules >>

Tirislib.Testing.add_test_case(
    "DiseaseGroup.new creates a group with the given healthy count",
    "groups",
    function()
        Assert.equals(DiseaseGroup.new(10), {[HEALTHY] = 10})
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.not_healthy returns false for HEALTHY, true otherwise",
    "groups",
    function()
        Assert.is_false(DiseaseGroup.not_healthy(HEALTHY))
        Assert.is_true(DiseaseGroup.not_healthy(1))
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.new creates a group with specified counts, zero by default",
    "groups",
    function()
        Assert.equals(GenderGroup.new(1, 2, 3, 4), {1, 2, 3, 4})
        Assert.equals(GenderGroup.new(), {0, 0, 0, 0})
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.get_immune sums both kinds",
    "groups",
    function()
        local group = ImmunityGroup.new()
        group.recovered[IMMUNITY_DISEASE] = 3
        group.vaccinated[IMMUNITY_DISEASE] = 4

        Assert.equals(ImmunityGroup.get_immune(group, IMMUNITY_DISEASE), 7)
        Assert.equals(ImmunityGroup.get_immune(group, IMMUNITY_DISEASE_2), 0)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "AgeGroup.new(%s, %s) holds the count at the given age",
    "groups",
    {
        {5, 3, 3},
        {5, nil, 0, name = "the age defaults to 0"},
        {1, 7, 7, name = "a single inhabitant"},
    },
    function(count, age, expected_age)
        Assert.equals(AgeGroup.new(count, age), {[AgeGroup.current_day() - expected_age] = count})
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.new with 0 count creates empty group",
    "groups",
    function()
        Assert.is_table_empty(AgeGroup.new(0))
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.current_day counts nauvis days since the start of the game",
    "groups",
    function()
        Assert.equals(AgeGroup.current_day(), math.floor(game.tick / Time.nauvis_day))
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.get_age is the difference between today and the hatch day",
    "groups",
    function()
        Assert.equals(AgeGroup.get_age(80, 100), 20)
        Assert.equals(AgeGroup.get_age(AgeGroup.current_day() - 7), 7)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.get_frailty is 1 at the onset and doubles every doubling time",
    "groups",
    function()
        local doubling = InhabitantsConstants.frailty_doubling
        Assert.is_number_close(AgeGroup.get_frailty(0, 100, 100), 1, 1e-9)
        Assert.is_number_close(AgeGroup.get_frailty(0, 100 + doubling, 100), 2, 1e-9)
        Assert.is_number_close(AgeGroup.get_frailty(doubling, 100, 100), 0.5, 1e-9)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.random_new produces the correct total count",
    "groups",
    function()
        local group = AgeGroup.random_new(50, function() return 25 end)
        Assert.equals(Table.sum(group), 50)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.random_new keys the rolled ages by hatch day",
    "groups",
    function()
        local group = AgeGroup.random_new(10, function() return 25 end)
        Assert.equals(group[AgeGroup.current_day() - 25], 10)
    end
)

Tirislib.Testing.add_test_case(
    "Diseases without complication_lethality get the default, capped by their lethality",
    "groups",
    function()
        Assert.equals(Diseases.values[FRAIL_DISEASE].complication_lethality, Diseases.default_complication_lethality)
        Assert.is_nil(
            Diseases.values[SIMPLE_DISEASE].complication_lethality,
            "a disease that can't kill untreated should stay harmless when treated"
        )
    end
)

Tirislib.Testing.add_test_case(
    "Old age diseases are distributed by frailty",
    "groups",
    function()
        local count = 0
        for disease_id in pairs(Diseases.categories[DiseaseCategory.old_age]) do
            Assert.not_nil(Diseases.values[disease_id])
            Assert.is_true(Diseases.values[disease_id].distributed_by_frailty)
            count = count + 1
        end
        Assert.greater_than(count, 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << InhabitantGroup construction >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new creates a group with correct defaults",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 5)

        Assert.equals(group[EK.type], TEST_CASTE)
        Assert.equals(group[EK.inhabitants], 5)
        Assert.equals(group[EK.happiness], 10)
        Assert.equals(group[EK.health], 10)
        Assert.equals(group[EK.sanity], 10)
        Assert.equals(group[EK.diseases], {[HEALTHY] = 5})
        Assert.equals(group[EK.ages], {[AgeGroup.current_day()] = 5})
        Assert.equals(Table.sum(group[EK.genders]), 5)
        Assert.equals(group[EK.immunities], ImmunityGroup.new())
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new with 0 count",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE)

        Assert.equals(group[EK.inhabitants], 0)
        Assert.equals(group[EK.diseases], {[HEALTHY] = 0})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new draws its people from the given count tables",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local diseases = {[HEALTHY] = 6, [SIMPLE_DISEASE] = 4}
        local genders = GenderGroup.new(1, 2, 3, 4)
        local ages = {[today - 10] = 3, [today] = 7}
        local immunities = ImmunityGroup.new()
        immunities.recovered[IMMUNITY_DISEASE] = 2
        immunities.vaccinated[IMMUNITY_DISEASE] = 3

        local group = InhabitantGroup.new(TEST_CASTE, 10, 11, 12, 13, diseases, genders, ages, immunities)

        Assert.equals(group[EK.diseases], diseases)
        Assert.equals(group[EK.genders], genders)
        Assert.equals(group[EK.ages], ages)
        Assert.equals(group[EK.immunities], immunities)
        Assert.equals(group[EK.happiness], 11)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new gives a disease distributed by frailty to the frail",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local ages = {[today - OLD_AGE] = 3, [today - 50] = 4, [today] = 3}

        local group = InhabitantGroup.new(TEST_CASTE, 10, nil, nil, nil, {[HEALTHY] = 7, [FRAIL_DISEASE] = 3}, nil, ages)

        Assert.equals(count_people(group, function(inhabitant)
            return disease_of(inhabitant) == FRAIL_DISEASE and inhabitant[Inhabitant.HATCH_DAY] == today - OLD_AGE
        end), 3)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new gives nobody immunity to their own disease and drops the immunities that don't fit",
    "groups",
    function()
        local immunities = ImmunityGroup.new()
        immunities.recovered[IMMUNITY_DISEASE] = 10

        local group = InhabitantGroup.new(
            TEST_CASTE, 10, nil, nil, nil, {[HEALTHY] = 6, [IMMUNITY_DISEASE] = 4}, nil, nil, immunities
        )

        Assert.equals(group[EK.immunities].recovered[IMMUNITY_DISEASE], 6, "only the healthy can be immune")
        Assert.equals(count_people(group, function(inhabitant)
            return disease_of(inhabitant) == IMMUNITY_DISEASE and Inhabitant.is_immune(inhabitant, IMMUNITY_DISEASE)
        end), 0)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new fills up count tables that hold fewer people than the group",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(TEST_CASTE, 10, nil, nil, nil, nil, GenderGroup.new(0, 2), {[today - 5] = 4})

        Assert.equals(group[EK.genders], GenderGroup.new(0, 10), "the missing genders should be drawn from the given ones")
        Assert.equals(group[EK.ages], {[today - 5] = 10}, "the missing ages should be drawn from the given ones")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new cuts count tables that hold more people than the group",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(TEST_CASTE, 3, nil, nil, nil, nil, GenderGroup.new(5, 5), {[today] = 10})

        Assert.equals(Table.sum(group[EK.genders]), 3)
        Assert.equals(group[EK.ages], {[today] = 3})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new draws random genders when the gender table is empty",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 40, nil, nil, nil, nil, GenderGroup.new())

        assert_counts_match(group)
        -- 40 random genders miss one of the four with a chance of about 1 in 25000
        for gender = 1, 4 do
            Assert.greater_than(group[EK.genders][gender], 0, "every gender should be drawn")
        end
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new_immigrants creates the given count with random ages",
    "groups",
    function()
        local group = InhabitantGroup.new_immigrants(TEST_CASTE, 20)

        Assert.equals(group[EK.inhabitants], 20)
        Assert.is_nil(group[EK.ages][AgeGroup.current_day()], "immigrants aren't newly hatched")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.from_people holds the given people",
    "groups",
    function()
        local group = group_of({{5, Gender.fale, SIMPLE_DISEASE}, {6, Gender.ga, HEALTHY, {[IMMUNITY_DISEASE] = RECOVERED}}})

        Assert.equals(group[EK.inhabitants], 2)
        Assert.equals(group[EK.diseases], {[HEALTHY] = 1, [SIMPLE_DISEASE] = 1})
        Assert.equals(group[EK.immunities].recovered, {[IMMUNITY_DISEASE] = 1})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.empty zeroes everything",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10, 15, 12, 8)
        InhabitantGroup.empty(group)

        Assert.equals(group[EK.inhabitants], 0)
        Assert.equals(group[EK.happiness], 0)
        Assert.equals(group[EK.health], 0)
        Assert.equals(group[EK.sanity], 0)
        Assert.is_table_empty(group[EK.people])
        Assert.equals(group[EK.type], TEST_CASTE, "type should be preserved")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.redraw replaces the people and keeps count and genders",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(TEST_CASTE, 10, nil, nil, nil, nil, GenderGroup.new(10))

        InhabitantGroup.redraw(group, {[HEALTHY] = 8, [SIMPLE_DISEASE] = 2}, nil, {[today - 30] = 10})

        Assert.equals(group[EK.inhabitants], 10)
        Assert.equals(group[EK.genders], GenderGroup.new(10))
        Assert.equals(group[EK.ages], {[today - 30] = 10})
        Assert.equals(group[EK.diseases][SIMPLE_DISEASE], 2)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.migrate_to_people draws people from the count tables of an old group",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local immunities = ImmunityGroup.new()
        immunities.recovered[IMMUNITY_DISEASE] = 3
        local old = {
            [EK.type] = TEST_CASTE,
            [EK.inhabitants] = 10,
            [EK.happiness] = 5,
            [EK.health] = 6,
            [EK.sanity] = 7,
            [EK.diseases] = {[HEALTHY] = 8, [FRAIL_DISEASE] = 2},
            [EK.genders] = GenderGroup.new(4, 3, 2, 1),
            [EK.ages] = {[today - OLD_AGE] = 2, [today] = 8},
            [EK.immunities] = immunities
        }

        InhabitantGroup.migrate_to_people(old)

        Assert.equals(old[EK.inhabitants], 10)
        Assert.equals(old[EK.happiness], 5)
        Assert.equals(old[EK.diseases], {[HEALTHY] = 8, [FRAIL_DISEASE] = 2})
        Assert.equals(old[EK.genders], GenderGroup.new(4, 3, 2, 1))
        Assert.equals(old[EK.immunities].recovered[IMMUNITY_DISEASE], 3)
        Assert.equals(count_people(old, function(inhabitant)
            return disease_of(inhabitant) == FRAIL_DISEASE and inhabitant[Inhabitant.HATCH_DAY] == today - OLD_AGE
        end), 2, "the frailty should decide who has the disease")
        assert_counts_match(old)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.migrate_to_people leaves groups with people alone",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 5)
        local people = group[EK.people]

        InhabitantGroup.migrate_to_people(group)

        Assert.is_true(group[EK.people] == people)
    end
)

---------------------------------------------------------------------------------------------------
-- << InhabitantGroup moves >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.can_be_merged checks caste match",
    "groups",
    function()
        local a = InhabitantGroup.new(TEST_CASTE, 5)
        local b = InhabitantGroup.new(TEST_CASTE, 3)
        local c = InhabitantGroup.new(Type.orchid, 3)

        Assert.is_true(InhabitantGroup.can_be_merged(a, b))
        Assert.is_false(InhabitantGroup.can_be_merged(a, c))
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge moves the people with weighted average stats and empties rh",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 6, 12, 10, 10)
        local rh = InhabitantGroup.new(TEST_CASTE, 4, 7, 10, 10, {[HEALTHY] = 3, [SIMPLE_DISEASE] = 1})
        local rh_inhabitant = rh[EK.people][1]

        InhabitantGroup.merge(lh, rh)

        Assert.equals(lh[EK.inhabitants], 10)
        Assert.is_number_close(lh[EK.happiness], (6 * 12 + 4 * 7) / 10, 1e-9)
        Assert.equals(lh[EK.diseases], {[HEALTHY] = 9, [SIMPLE_DISEASE] = 1})
        Assert.contains(lh[EK.people], rh_inhabitant)
        assert_counts_match(lh)
        Assert.equals(rh[EK.inhabitants], 0)
        assert_counts_match(rh)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge errors on caste mismatch",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 5)
        local rh = InhabitantGroup.new(Type.orchid, 3)

        Assert.throws(function()
            InhabitantGroup.merge(lh, rh)
        end)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge with allow_caste_mismatch skips the check",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 5)
        local rh = InhabitantGroup.new(Type.orchid, 3)

        InhabitantGroup.merge(lh, rh, true)

        Assert.equals(lh[EK.inhabitants], 8)
        assert_counts_match(lh)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take conserves population and preserves stats",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10, 15, 12, 8)
        local taken = InhabitantGroup.take(group, 4)

        Assert.equals(taken[EK.inhabitants], 4)
        Assert.equals(group[EK.inhabitants], 6)

        -- happiness/health/sanity should be copied, not split
        Assert.equals(taken[EK.happiness], 15)
        Assert.equals(taken[EK.health], 12)
        Assert.equals(taken[EK.sanity], 8)
        assert_counts_match(group)
        assert_counts_match(taken)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.take of %s from 3 takes %s",
    "groups",
    {
        {100, 3, name = "more than there are takes everyone"},
        {3, 3, name = "exactly everyone"},
        {1, 1, name = "a single inhabitant"},
        {0, 0, name = "nobody"},
    },
    function(count, expected)
        local group = InhabitantGroup.new(TEST_CASTE, 3)
        local taken = InhabitantGroup.take(group, count)

        Assert.equals(taken[EK.inhabitants], expected)
        Assert.equals(group[EK.inhabitants], 3 - expected)
        assert_counts_match(group)
        assert_counts_match(taken)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take and merge keep the properties of an inhabitant together",
    "groups",
    function()
        local today = AgeGroup.current_day()
        -- a fale patient and a pachin patient share a sanatorium, the fale goes home
        local sanatorium = group_of({{today - 40, Gender.fale, SIMPLE_DISEASE}, {today - 2, Gender.pachin, IMMUNITY_DISEASE}})

        local home = InhabitantGroup.new(TEST_CASTE)
        local taken = InhabitantGroup.take_matching(sanatorium, function(inhabitant)
            return Inhabitant.has_disease(inhabitant, SIMPLE_DISEASE)
        end, 1)
        InhabitantGroup.merge(home, taken)

        Assert.equals(home[EK.people], {Inhabitant.new(today - 40, Gender.fale, disease_set(SIMPLE_DISEASE))})
        Assert.equals(sanatorium[EK.people], {Inhabitant.new(today - 2, Gender.pachin, disease_set(IMMUNITY_DISEASE))})
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.take_matching of %s",
    "groups",
    {
        {2, 2, 3, name = "fewer than match"},
        {3, 3, 2, name = "all that match"},
        {9, 3, 2, name = "more than match"},
        {0, 0, 5, name = "nobody"},
    },
    function(count, expected_taken, expected_kept)
        -- two people have SIMPLE_DISEASE, one of them and one other have IMMUNITY_DISEASE
        local group = group_of({
            {0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE}},
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, HEALTHY},
            {0, Gender.fale, HEALTHY}
        })
        local function is_sick(inhabitant)
            return not Inhabitant.is_healthy(inhabitant)
        end

        local taken = InhabitantGroup.take_matching(group, is_sick, count)

        Assert.equals(taken[EK.inhabitants], expected_taken)
        Assert.equals(group[EK.inhabitants], expected_kept)
        Assert.equals(count_people(taken, is_sick), expected_taken, "only the matching ones should be taken")
        assert_counts_match(group)
        assert_counts_match(taken)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.count_matching with limit %s counts %s",
    "groups",
    {
        {nil, 3},
        {2, 2, name = "stops at the limit"},
        {3, 3, name = "limit equal to the count"},
        {9, 3, name = "limit above the count"},
        {0, 0, name = "limit 0"},
    },
    function(limit, expected)
        local group = group_of({
            {0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE}},
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, HEALTHY}
        })

        Assert.equals(InhabitantGroup.count_matching(group, function(inhabitant)
            return Inhabitant.has_any_disease(inhabitant, {[SIMPLE_DISEASE] = true, [IMMUNITY_DISEASE] = true})
        end, limit), expected)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_disease_combinations counts someone with several diseases once, after the single diseases",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, {IMMUNITY_DISEASE, SIMPLE_DISEASE}},
            {0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE}},
            {0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE, IMMUNITY_DISEASE_2}},
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, HEALTHY}
        })

        Assert.equals(InhabitantGroup.get_disease_combinations(group), {
            {disease_ids = {SIMPLE_DISEASE}, count = 2},
            {disease_ids = {IMMUNITY_DISEASE}, count = 1},
            {disease_ids = {SIMPLE_DISEASE, IMMUNITY_DISEASE}, count = 2},
            {disease_ids = {SIMPLE_DISEASE, IMMUNITY_DISEASE, IMMUNITY_DISEASE_2}, count = 1}
        })
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.get_disease_combinations with %s",
    "groups",
    {
        {{{0, Gender.fale, HEALTHY}}, {}, name = "only healthy people"},
        {
            {{0, Gender.fale, IMMUNITY_DISEASE}, {0, Gender.fale, SIMPLE_DISEASE}, {0, Gender.fale, SIMPLE_DISEASE}},
            {{disease_ids = {SIMPLE_DISEASE}, count = 2}, {disease_ids = {IMMUNITY_DISEASE}, count = 1}},
            name = "one disease each"
        },
    },
    function(people_data, expected)
        Assert.equals(InhabitantGroup.get_disease_combinations(group_of(people_data)), expected)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_matching takes someone with several diseases only once",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE}},
            {0, Gender.fale, HEALTHY}
        })

        local taken = InhabitantGroup.take_matching(group, function(inhabitant)
            return Inhabitant.has_any_disease(inhabitant, {[SIMPLE_DISEASE] = true, [IMMUNITY_DISEASE] = true})
        end, 2)

        Assert.equals(taken[EK.inhabitants], 1)
        Assert.equals(taken[EK.diseases], {[HEALTHY] = 0, [SIMPLE_DISEASE] = 1, [IMMUNITY_DISEASE] = 1})
        Assert.equals(group[EK.diseases], {[HEALTHY] = 1})
        assert_counts_match(group)
        assert_counts_match(taken)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_matching leaves the immunities of the others behind",
    "groups",
    function()
        -- the healthy are immune to the disease, the sick can't be
        local group = group_of({
            {0, Gender.fale, HEALTHY, {[IMMUNITY_DISEASE] = RECOVERED}},
            {0, Gender.fale, HEALTHY, {[IMMUNITY_DISEASE] = RECOVERED}},
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, IMMUNITY_DISEASE}
        })

        local taken = InhabitantGroup.take_matching(group, function(inhabitant)
            return Inhabitant.has_disease(inhabitant, IMMUNITY_DISEASE)
        end, 2)

        Assert.is_table_empty(taken[EK.immunities].recovered, "the sick shouldn't carry immunity to their own disease")
        Assert.equals(group[EK.immunities].recovered[IMMUNITY_DISEASE], 2)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.take_youngest_healthy of %s",
    "groups",
    {
        {2, {[-1] = 2}, {[-10] = 2, [-1] = 1, [0] = 1}, name = "fewer than the youngest age has"},
        {4, {[-1] = 3, [-10] = 1}, {[-10] = 1, [0] = 1}, name = "more than the youngest age has"},
        {9, {[-1] = 3, [-10] = 2}, {[0] = 1}, name = "more than there are healthy"},
        {0, {}, {[-10] = 2, [-1] = 3, [0] = 1}, name = "nobody"},
    },
    function(count, taken_ages, kept_ages)
        -- the youngest one is sick and stays
        local group = group_of({
            {-10, Gender.fale, HEALTHY},
            {-10, Gender.fale, HEALTHY},
            {-1, Gender.fale, HEALTHY},
            {-1, Gender.fale, HEALTHY},
            {-1, Gender.fale, HEALTHY},
            {0, Gender.fale, SIMPLE_DISEASE},
        })

        local taken = InhabitantGroup.take_youngest_healthy(group, count)

        Assert.equals(taken[EK.ages], taken_ages)
        Assert.equals(group[EK.ages], kept_ages)
        Assert.equals(taken[EK.diseases][SIMPLE_DISEASE], nil, "the sick should stay")
        assert_counts_match(group)
        assert_counts_match(taken)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge_partially takes and merges in one step",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 5, 10, 10, 10)
        local rh = InhabitantGroup.new(TEST_CASTE, 10, 10, 10, 10)

        InhabitantGroup.merge_partially(lh, rh, 3)

        Assert.equals(lh[EK.inhabitants], 8)
        Assert.equals(rh[EK.inhabitants], 7)
        assert_counts_match(lh)
        assert_counts_match(rh)
    end
)

---------------------------------------------------------------------------------------------------
-- << age and death >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_frailty_onset is delayed by health and sanity up to the cap",
    "groups",
    function()
        local C = InhabitantsConstants
        local group = InhabitantGroup.new(TEST_CASTE, 1)
        group[EK.health] = C.frailty_neutral_value
        group[EK.sanity] = C.frailty_neutral_value
        Assert.equals(InhabitantGroup.get_frailty_onset(group), C.frailty_onset)

        group[EK.health] = C.frailty_neutral_value + 2
        Assert.is_number_close(
            InhabitantGroup.get_frailty_onset(group),
            C.frailty_onset + 2 * C.frailty_health_shift,
            1e-9
        )

        group[EK.health] = C.frailty_shift_cap + 100
        group[EK.sanity] = C.frailty_shift_cap + 100
        local capped = C.frailty_shift_cap - C.frailty_neutral_value
        Assert.is_number_close(
            InhabitantGroup.get_frailty_onset(group),
            C.frailty_onset + capped * (C.frailty_health_shift + C.frailty_sanity_shift),
            1e-9
        )
    end
)

--- Returns a hatch day so long ago that the frailty of the group's inhabitants is 2^doublings.
local function hatch_day_with_frailty(group, doublings)
    local onset = InhabitantGroup.get_frailty_onset(group)
    return AgeGroup.current_day() - onset - doublings * InhabitantsConstants.frailty_doubling
end

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased raises the lethality with frailty",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        -- frailty 2^10 far past the onset, so even a tiny lethality is capped at 1
        InhabitantGroup.redraw(group, nil, nil, {[hatch_day_with_frailty(group, 10)] = 10})

        local dead, survivors = InhabitantGroup.take_deceased(group, Table.copy(group[EK.people]), 1, 0.01)

        Assert.equals(dead, 10)
        Assert.is_table_empty(survivors)
        Assert.equals(group[EK.inhabitants], 0)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased takes exactly the people that died",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        local cases = {group[EK.people][2], group[EK.people][5]}

        local dead, survivors = InhabitantGroup.take_deceased(group, cases, 1, 1)

        Assert.equals(dead, 2)
        Assert.is_table_empty(survivors)
        Assert.equals(group[EK.inhabitants], 8)
        Assert.is_false(Table.contains(group[EK.people], cases[1]))
        Assert.is_false(Table.contains(group[EK.people], cases[2]))
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased uses the plain lethality for the young",
    "groups",
    function()
        -- lethality 0.5 for 20 newly hatched cases: someone survives, unless all 20 coins fail (1 in 10^6)
        local group = InhabitantGroup.new(TEST_CASTE, 20)

        local dead, survivors = InhabitantGroup.take_deceased(group, Table.copy(group[EK.people]), 1, 0.5)

        Assert.less_than(dead, 20, "the young should not die more often than the lethality says")
        Assert.equals(dead + #survivors, 20)
        for _, inhabitant in pairs(survivors) do
            Assert.contains(group[EK.people], inhabitant, "the survivors should stay in the group")
        end
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased kills no one without lethality",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        local dead, survivors = InhabitantGroup.take_deceased(group, Table.copy(group[EK.people]), 1, 0)

        Assert.equals(dead, 0)
        Assert.equals(#survivors, 10)
        Assert.equals(group[EK.inhabitants], 10)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_natural_deaths takes the very old",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        local very_old = hatch_day_with_frailty(group, 20)
        InhabitantGroup.redraw(group, nil, nil, {[very_old] = 4, [today] = 6})

        local dead = InhabitantGroup.take_natural_deaths(group, Time.nauvis_day)

        Assert.equals(dead, 4)
        Assert.equals(group[EK.ages], {[today] = 6}, "the newly hatched should survive")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_natural_deaths takes a single very old inhabitant",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 1)
        InhabitantGroup.redraw(group, nil, nil, {[hatch_day_with_frailty(group, 20)] = 1})

        Assert.equals(InhabitantGroup.take_natural_deaths(group, Time.nauvis_day), 1)
        Assert.equals(group[EK.inhabitants], 0)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_frailty_sum adds up the frailty of every inhabitant",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(TEST_CASTE, 5)
        local onset = InhabitantGroup.get_frailty_onset(group)
        local at_onset = today - math.floor(onset)
        InhabitantGroup.redraw(group, nil, nil, {[at_onset] = 3, [today] = 2})

        local expected =
            3 * AgeGroup.get_frailty(at_onset, today, onset) + 2 * AgeGroup.get_frailty(today, today, onset)
        Assert.is_number_close(InhabitantGroup.get_frailty_sum(group), expected, 1e-9)
        Assert.less_than(AgeGroup.get_frailty(today, today, onset), 0.1, "the newly hatched should barely count")
    end
)

---------------------------------------------------------------------------------------------------
-- << diseases >>

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.make_sick of %s with %s that have it sickens %s",
    "groups",
    {
        {3, 0, 3},
        {5, 8, 2, name = "caps at the people without it"},
        {1, 9, 1, name = "the last one without it"},
        {3, 10, 0, name = "everyone has it"},
        {0, 0, 0, name = "no cases"},
    },
    function(count, with_disease, expected)
        -- everyone is sick: the others with another disease
        local group = InhabitantGroup.new(
            TEST_CASTE, 10, nil, nil, nil, {[HEALTHY] = 0, [IMMUNITY_DISEASE] = with_disease, [SIMPLE_DISEASE] = 10 - with_disease}
        )

        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, count, DiseasedCause.debug), expected)
        local total = with_disease + expected
        Assert.equals(group[EK.diseases][IMMUNITY_DISEASE], (total > 0) and total or nil)
        Assert.equals(group[EK.diseases][SIMPLE_DISEASE], (with_disease < 10) and 10 - with_disease or nil, "the other disease should stay")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick gives a disease distributed by frailty to the frail",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(
            TEST_CASTE, 10, nil, nil, nil, nil, nil, {[today - OLD_AGE] = 3, [today - 50] = 4, [today] = 3}
        )

        Assert.equals(InhabitantGroup.make_sick(group, FRAIL_DISEASE, 3, DiseasedCause.debug), 3)
        Assert.equals(count_people(group, function(inhabitant)
            return disease_of(inhabitant) == FRAIL_DISEASE and inhabitant[Inhabitant.HATCH_DAY] == today - OLD_AGE
        end), 3)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.make_sick and frailty: %s",
    "groups",
    {
        -- one doubling apart: the older one is twice as frail, so they get two thirds of the cases
        {FRAIL_DISEASE, InhabitantsConstants.frailty_doubling, 2 / 3, name = "twice as frail, twice the chance"},
        {FRAIL_DISEASE, 0, 1 / 2, name = "same age, same chance"},
        {SIMPLE_DISEASE, OLD_AGE, 1 / 2, name = "other diseases ignore it"},
    },
    function(disease_id, age_difference, expected_share)
        local today = AgeGroup.current_day()
        local trials = 2000
        local older_hit = 0
        for _ = 1, trials do
            local group = group_of({{today - 200 - age_difference, Gender.fale, HEALTHY}, {today - 200, Gender.fale, HEALTHY}})
            local older = group[EK.people][1]

            InhabitantGroup.make_sick(group, disease_id, 1, DiseasedCause.debug)

            if disease_of(older) == disease_id then
                older_hit = older_hit + 1
            end
        end

        -- about 7 standard deviations, so it practically never fails by chance
        Assert.is_number_close(older_hit / trials, expected_share, 0.075)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick sickens nobody when every healthy inhabitant is immune",
    "groups",
    function()
        local group = group_with_immunity(10, 10)

        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 5, DiseasedCause.debug), 0)
        Assert.equals(group[EK.diseases][HEALTHY], 10)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick lets a case hit an immune inhabitant with their share of the healthy",
    "groups",
    function()
        -- half of the healthy are immune: each of 2 cases hits a susceptible inhabitant half of the time
        local some_missed, some_hit = false, false
        for _ = 1, 50 do
            local group = group_with_immunity(10, 5)

            local sickened = InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 2, DiseasedCause.debug)
            Assert.less_than(sickened, 3)
            if sickened < 2 then some_missed = true end
            if sickened > 0 then some_hit = true end
        end

        -- 50 tries: missing either outcome is less likely than 1 in 10^10
        Assert.is_true(some_missed, "some cases should hit immune inhabitants")
        Assert.is_true(some_hit, "some cases should hit susceptible inhabitants")
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick sickens all susceptible inhabitants, but no immune ones",
    "groups",
    function()
        local group = group_with_immunity(10, nil, 8)

        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 10, DiseasedCause.debug), 2)
        Assert.equals(count_people(group, function(inhabitant)
            return disease_of(inhabitant) == IMMUNITY_DISEASE and Inhabitant.is_immune(inhabitant, IMMUNITY_DISEASE)
        end), 0)
    end
)

Tirislib.Testing.add_test_case(
    "Immune inhabitants that caught another disease don't protect the healthy",
    "groups",
    function()
        -- the immune ones are sick with something else, the healthy ones are susceptible
        local group = group_of({
            {0, Gender.fale, SIMPLE_DISEASE, {[IMMUNITY_DISEASE] = RECOVERED}},
            {0, Gender.fale, SIMPLE_DISEASE, {[IMMUNITY_DISEASE] = RECOVERED}},
            {0, Gender.fale, HEALTHY},
            {0, Gender.fale, HEALTHY}
        })

        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE}), 2)
        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 4, DiseasedCause.debug), 2)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_people_sick sickens the given people unless they already have it or are immune",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, HEALTHY},
            {0, Gender.fale, HEALTHY, {[IMMUNITY_DISEASE] = VACCINATED}},
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, HEALTHY}
        })
        local people = group[EK.people]

        local sickened = InhabitantGroup.make_people_sick(
            group, {people[1], people[2], people[3], people[4]}, IMMUNITY_DISEASE, DiseasedCause.debug
        )

        Assert.equals(sickened, 2)
        Assert.equals(disease_of(people[1]), IMMUNITY_DISEASE)
        Assert.equals(disease_of(people[2]), HEALTHY)
        Assert.equals(Inhabitant.get_diseases(people[3]), {[SIMPLE_DISEASE] = true, [IMMUNITY_DISEASE] = true}, "the sick get it on top")
        Assert.equals(disease_of(people[4]), IMMUNITY_DISEASE)
        Assert.equals(disease_of(people[5]), HEALTHY, "people that weren't given stay healthy")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.cure of %s with 5 sick cures %s",
    "groups",
    {
        {3, 3},
        {5, 5, name = "everyone removes the disease"},
        {9, 5, name = "caps at the sick count"},
        {1, 1, name = "a single inhabitant"},
        {0, 0, name = "nobody"},
    },
    function(count, expected)
        local group = InhabitantGroup.new(TEST_CASTE, 10, nil, nil, nil, {[HEALTHY] = 5, [SIMPLE_DISEASE] = 5})

        local cured = InhabitantGroup.cure(group, SIMPLE_DISEASE, count, RecoveryCause.debug)

        Assert.equals(#cured, expected)
        for _, inhabitant in pairs(cured) do
            Assert.equals(disease_of(inhabitant), HEALTHY)
            Assert.contains(group[EK.people], inhabitant, "the cured should stay in the group")
        end
        Assert.equals(group[EK.diseases][SIMPLE_DISEASE], (expected < 5) and 5 - expected or nil)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.cure of a disease nobody has cures nobody",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 5)

        Assert.is_table_empty(InhabitantGroup.cure(group, SIMPLE_DISEASE, 3, RecoveryCause.debug))
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.cure_everyone cures every disease",
    "groups",
    function()
        local group = InhabitantGroup.new(
            TEST_CASTE, 10, nil, nil, nil, {[HEALTHY] = 5, [SIMPLE_DISEASE] = 3, [IMMUNITY_DISEASE] = 2}
        )

        InhabitantGroup.cure_everyone(group, RecoveryCause.debug)

        Assert.equals(group[EK.diseases], {[HEALTHY] = 10})
        assert_counts_match(group)
    end
)

-- << recover >>

-- Diseases with follow-ups, registered for the tests that use them.
-- lethality 1 untreated, harmless treated, short immunity
local LETHAL_DISEASE = 99901
-- escalates untreated, complicates treated, both certainly
local FOLLOW_UP_DISEASE = 99902
-- what FOLLOW_UP_DISEASE escalates into, recovers as quickly
local ESCALATED_DISEASE = 99903
-- escalates certainly, no complication
local ESCALATING_DISEASE = 99904

local function add_follow_up_diseases()
    Diseases.values[LETHAL_DISEASE] = {
        name = "test-disease-lethal",
        lethality = 1,
        complication_lethality = 0,
        immunity_duration = 600,
        natural_recovery = 1
    }
    Diseases.values[FOLLOW_UP_DISEASE] = {
        name = "test-disease-follow-up",
        escalation = ESCALATED_DISEASE,
        escalation_probability = 1,
        complication = SIMPLE_DISEASE,
        complication_probability = 1,
        natural_recovery = 1
    }
    Diseases.values[ESCALATED_DISEASE] = {
        name = "test-disease-escalated",
        natural_recovery = 1
    }
    Diseases.values[ESCALATING_DISEASE] = {
        name = "test-disease-escalating",
        escalation = ESCALATED_DISEASE,
        escalation_probability = 1
    }
end

local function remove_follow_up_diseases()
    Diseases.values[LETHAL_DISEASE] = nil
    Diseases.values[FOLLOW_UP_DISEASE] = nil
    Diseases.values[ESCALATED_DISEASE] = nil
    Diseases.values[ESCALATING_DISEASE] = nil
end

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.recover of a lethal disease: %s",
    "groups",
    {
        {RecoveryCause.natural, nil, 0, name = "natural recovery kills"},
        {RecoveryCause.natural, true, 4, name = "nobody dies when immortal"},
        {RecoveryCause.treatment, nil, 4, name = "treatment uses the complication lethality"},
        {RecoveryCause.debug, nil, 4, name = "debug cures count as treatment"},
    },
    function(cause, immortal, survivors)
        local group = InhabitantGroup.new(TEST_CASTE, 6, nil, nil, nil, {[HEALTHY] = 2, [LETHAL_DISEASE] = 4})

        local recovered = InhabitantGroup.recover(group, LETHAL_DISEASE, 4, cause, immortal)

        Assert.equals(recovered, 4, "everyone recovers, even those who die of it")
        Assert.equals(group[EK.inhabitants], 2 + survivors)
        Assert.equals(group[EK.diseases], {[HEALTHY] = 2 + survivors})
        Assert.equals(group[EK.immunities].recovered[LETHAL_DISEASE], (survivors > 0) and survivors or nil,
            "the survivors become immune")
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.recover with %s",
    "groups",
    {
        {RecoveryCause.natural, ESCALATED_DISEASE, name = "natural recovery escalates"},
        {RecoveryCause.treatment, SIMPLE_DISEASE, name = "treatment complicates instead"},
        {RecoveryCause.treatment, HEALTHY, ESCALATING_DISEASE, name = "treatment prevents an escalation"},
    },
    function(cause, follow_up, disease_id)
        disease_id = disease_id or FOLLOW_UP_DISEASE
        local group = InhabitantGroup.new(TEST_CASTE, 5, nil, nil, nil, {[HEALTHY] = 2, [disease_id] = 3})
        local sick = {}
        for _, inhabitant in pairs(group[EK.people]) do
            if disease_of(inhabitant) == disease_id then
                sick[#sick + 1] = inhabitant
            end
        end

        InhabitantGroup.recover(group, disease_id, 3, cause)

        Assert.equals(group[EK.diseases][follow_up], (follow_up == HEALTHY) and 5 or 3)
        for _, inhabitant in pairs(sick) do
            Assert.equals(disease_of(inhabitant), follow_up, "the follow-up hits those who were sick")
        end
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover of a disease nobody has recovers nobody",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 5)

        Assert.equals(InhabitantGroup.recover(group, LETHAL_DISEASE, 3, RecoveryCause.natural), 0)
        Assert.equals(group[EK.inhabitants], 5)
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover from gender dysphoria changes the gender",
    "groups",
    function()
        local GENDER_DYSPHORIA = 4001
        local group = group_of({
            {0, Gender.agender, GENDER_DYSPHORIA},
            {0, Gender.fale, GENDER_DYSPHORIA},
            {0, Gender.pachin, GENDER_DYSPHORIA},
            {0, Gender.ga, HEALTHY},
        })
        local people = group[EK.people]

        InhabitantGroup.recover(group, GENDER_DYSPHORIA, 3, RecoveryCause.treatment)

        Assert.unequal(people[1][Inhabitant.GENDER], Gender.agender)
        Assert.unequal(people[2][Inhabitant.GENDER], Gender.fale)
        Assert.unequal(people[3][Inhabitant.GENDER], Gender.pachin)
        Assert.equals(people[4][Inhabitant.GENDER], Gender.ga, "the healthy keep their gender")
        Assert.equals(group[EK.diseases], {[HEALTHY] = 4})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover_naturally lets the cases with natural recovery recover",
    "groups",
    function()
        local group = InhabitantGroup.new(
            TEST_CASTE, 10, nil, nil, nil, {[HEALTHY] = 2, [SIMPLE_DISEASE] = 3, [FOLLOW_UP_DISEASE] = 5}
        )

        InhabitantGroup.recover_naturally(group, 1000000)

        Assert.equals(
            group[EK.diseases],
            {[HEALTHY] = 2, [SIMPLE_DISEASE] = 3, [ESCALATED_DISEASE] = 5},
            "SIMPLE_DISEASE has no natural recovery, and the escalation doesn't recover in the same update"
        )
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.recover_naturally of a lethal disease: %s",
    "groups",
    {
        {nil, 4, 0, name = "kills"},
        {nil, 1, 0, name = "a single case"},
        {true, 4, 4, name = "nobody dies when immortal"},
    },
    function(immortal, sick, survivors)
        local group = InhabitantGroup.new(TEST_CASTE, sick, nil, nil, nil, {[HEALTHY] = 0, [LETHAL_DISEASE] = sick})

        InhabitantGroup.recover_naturally(group, 1000000, immortal)

        Assert.equals(group[EK.inhabitants], survivors)
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

-- << make_sick_randomly >>

-- A disease category with only test diseases, so that balancing changes to the real categories
-- don't matter. Registered for the tests that use it.
local TEST_CATEGORY = "test-category"

local function add_test_category(diseases)
    return function()
        Diseases.categories[TEST_CATEGORY] = diseases
        Diseases.disease_causes[TEST_CATEGORY] = DiseasedCause.debug
    end
end

local function remove_test_category()
    Diseases.categories[TEST_CATEGORY] = nil
    Diseases.disease_causes[TEST_CATEGORY] = nil
end

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick_randomly sickens the given count and returns them as new cases",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        local new_cases = InhabitantGroup.make_sick_randomly(group, TEST_CATEGORY, 4)

        Assert.equals(new_cases, {[SIMPLE_DISEASE] = 4})
        Assert.equals(group[EK.diseases], {[HEALTHY] = 6, [SIMPLE_DISEASE] = 4})
        assert_counts_match(group)
    end,
    add_test_category({[SIMPLE_DISEASE] = 1}),
    remove_test_category
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick_randomly returns exactly the cases it added to the group",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 30)

        local new_cases = InhabitantGroup.make_sick_randomly(group, TEST_CATEGORY, 30)

        Assert.equals(Table.sum(new_cases), 30)
        for disease_id, count in pairs(new_cases) do
            Assert.equals(group[EK.diseases][disease_id], count)
        end
    end,
    add_test_category({[SIMPLE_DISEASE] = 1, [IMMUNITY_DISEASE] = 1}),
    remove_test_category
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.make_sick_randomly with %s healthy people returns %s",
    "groups",
    {
        {2, {[SIMPLE_DISEASE] = 2}, name = "fewer healthy people than rolled cases returns only the sickened"},
        {1, {[SIMPLE_DISEASE] = 1}, name = "a single sickened inhabitant is a case"},
        {0, {}, name = "no healthy people returns no cases"},
    },
    function(healthy, expected)
        local group = InhabitantGroup.new(TEST_CASTE, healthy)

        Assert.equals(InhabitantGroup.make_sick_randomly(group, TEST_CATEGORY, 5), expected)
    end,
    add_test_category({[SIMPLE_DISEASE] = 1}),
    remove_test_category
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick_randomly returns no cases for the immune",
    "groups",
    function()
        local group = group_with_immunity(10, 10)

        local new_cases = InhabitantGroup.make_sick_randomly(group, TEST_CATEGORY, 5)

        Assert.equals(new_cases, {})
        Assert.equals(group[EK.diseases][HEALTHY], 10)
    end,
    add_test_category({[IMMUNITY_DISEASE] = 1}),
    remove_test_category
)

---------------------------------------------------------------------------------------------------
-- << immunity >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.grant_immunity makes the given people immune, once",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, HEALTHY},
            {0, Gender.fale, HEALTHY, {[IMMUNITY_DISEASE] = VACCINATED}},
            {0, Gender.fale, HEALTHY}
        })
        local people = group[EK.people]

        InhabitantGroup.grant_immunity(group, {people[1], people[2]}, IMMUNITY_DISEASE)

        Assert.equals(people[1][Inhabitant.IMMUNITIES], {[IMMUNITY_DISEASE] = RECOVERED})
        Assert.equals(people[2][Inhabitant.IMMUNITIES], {[IMMUNITY_DISEASE] = VACCINATED}, "an existing immunity should stay")
        Assert.is_nil(people[3][Inhabitant.IMMUNITIES])
        Assert.equals(group[EK.immunities], {recovered = {[IMMUNITY_DISEASE] = 1}, vaccinated = {[IMMUNITY_DISEASE] = 1}})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.wane_immunities takes some of the immunities away, never adds any",
    "groups",
    function()
        -- the time in which every immunity wanes with probability 0.5
        local rate = Diseases.values[IMMUNITY_DISEASE].immunity_waning_rate
        local delta_ticks = math.log(0.5) / math.log(1 - rate)

        for _ = 1, 20 do
            local group = group_with_immunity(10, 5)

            InhabitantGroup.wane_immunities(group, delta_ticks)

            Assert.less_than(group[EK.immunities].recovered[IMMUNITY_DISEASE] or 0, 6)
            assert_counts_match(group)
        end
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.wane_immunities removes temporary immunity but keeps lifelong immunity",
    "groups",
    function()
        local group = group_with_immunity(20, 10, 10)

        InhabitantGroup.wane_immunities(group, 100000)

        Assert.is_nil(group[EK.immunities].recovered[IMMUNITY_DISEASE], "temporary immunity should wane")
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], 10, "lifelong immunity should never wane")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.wane_immunities drops immunities to diseases that grant none",
    "groups",
    function()
        local group = group_of({{0, Gender.fale, HEALTHY, {[SIMPLE_DISEASE] = RECOVERED, [IMMUNITY_DISEASE] = VACCINATED}}})

        InhabitantGroup.wane_immunities(group, 1)

        Assert.equals(group[EK.people][1][Inhabitant.IMMUNITIES], {[IMMUNITY_DISEASE] = VACCINATED})
        assert_counts_match(group)
    end
)

-- << vaccination >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_vaccinable counts the healthy inhabitants susceptible to one of the diseases",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, HEALTHY, {[IMMUNITY_DISEASE] = RECOVERED}},
            {0, Gender.fale, HEALTHY, {[IMMUNITY_DISEASE] = RECOVERED, [IMMUNITY_DISEASE_2] = VACCINATED}},
            {0, Gender.fale, HEALTHY},
            {0, Gender.fale, SIMPLE_DISEASE}
        })

        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE}), 1)
        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE, IMMUNITY_DISEASE_2}), 2)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_vaccinable stops counting at the limit",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE}, 3), 3)
        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE}, 20), 10)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_vaccinable is 0 when everybody is immune",
    "groups",
    function()
        Assert.equals(InhabitantGroup.get_vaccinable(group_with_immunity(10, 10), {IMMUNITY_DISEASE}), 0)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate grants one vaccinated immunity per dose",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))
        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))

        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], 2)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate works for the last susceptible inhabitant",
    "groups",
    function()
        local group = group_with_immunity(10, 9)

        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], 1)
        Assert.is_false(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}), "nobody is left to vaccinate")
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate refuses when nobody can use the dose",
    "groups",
    function()
        local group = group_with_immunity(10, 10)

        Assert.is_false(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))
        Assert.is_nil(group[EK.immunities].vaccinated[IMMUNITY_DISEASE])
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate against two diseases makes a non-immune huwan immune to both",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE, IMMUNITY_DISEASE_2})

        Assert.equals(count_people(group, function(inhabitant)
            return inhabitant[Inhabitant.IMMUNITIES] ~= nil
        end), 1, "one dose is for one huwan")
        Assert.equals(group[EK.immunities].vaccinated, {[IMMUNITY_DISEASE] = 1, [IMMUNITY_DISEASE_2] = 1})
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate against two diseases still helps when one of them is covered",
    "groups",
    function()
        local group = group_with_immunity(10, 10)

        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE, IMMUNITY_DISEASE_2}))
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE_2], 1)
        Assert.is_nil(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], "the recovered immunity should stay")
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate skips the sick",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 3, nil, nil, nil, {[HEALTHY] = 0, [SIMPLE_DISEASE] = 3})

        Assert.is_false(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))
    end
)

---------------------------------------------------------------------------------------------------
-- << other properties >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.change_gender changes the inhabitant and the counts",
    "groups",
    function()
        local group = group_of({{0, Gender.fale, HEALTHY}, {0, Gender.fale, HEALTHY}})
        local inhabitant = group[EK.people][1]

        InhabitantGroup.change_gender(group, inhabitant, Gender.ga)

        Assert.equals(inhabitant[Inhabitant.GENDER], Gender.ga)
        Assert.equals(group[EK.genders], GenderGroup.new(0, 1, 0, 1))
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_power_usage is the caste's demand per inhabitant",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 7)
        Assert.equals(InhabitantGroup.get_power_usage(group), 7 * Castes.values[TEST_CASTE].power_demand)
    end
)

---------------------------------------------------------------------------------------------------
-- << domain events >>

-- Subscribed at file scope like every listener. Records only while a test sets `recorded`.
local recorded
local function record(event)
    DomainEvents.subscribe(event, function(...)
        if recorded then
            local events = recorded[event]
            events[#events + 1] = {...}
        end
    end)
end
record(DomainEvent.diseased)
record(DomainEvent.recovered)
record(DomainEvent.died)

local function start_recording()
    recorded = {[DomainEvent.diseased] = {}, [DomainEvent.recovered] = {}, [DomainEvent.died] = {}}
end

local function stop_recording()
    recorded = nil
end

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick emits the people that actually fell sick with the cause",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 4)

        InhabitantGroup.make_sick(group, SIMPLE_DISEASE, 3, DiseasedCause.debug)
        InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 5, DiseasedCause.infection)
        InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 1, DiseasedCause.debug)

        Assert.equals(
            recorded[DomainEvent.diseased],
            {{SIMPLE_DISEASE, 3, DiseasedCause.debug}, {IMMUNITY_DISEASE, 4, DiseasedCause.infection}},
            "everyone falls sick in the second call, nobody is left without it for the third"
        )
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick emits nothing when every healthy inhabitant is immune",
    "groups",
    function()
        InhabitantGroup.make_sick(group_with_immunity(10, 10), IMMUNITY_DISEASE, 5, DiseasedCause.debug)

        Assert.equals(recorded[DomainEvent.diseased], {})
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_people_sick emits the people that actually fell sick with the cause",
    "groups",
    function()
        local group = group_of({{0, Gender.fale, HEALTHY}, {0, Gender.fale, SIMPLE_DISEASE}})

        InhabitantGroup.make_people_sick(group, group[EK.people], IMMUNITY_DISEASE, DiseasedCause.escalation)
        InhabitantGroup.make_people_sick(group, group[EK.people], IMMUNITY_DISEASE, DiseasedCause.escalation)

        Assert.equals(recorded[DomainEvent.diseased], {{IMMUNITY_DISEASE, 2, DiseasedCause.escalation}}, "nobody falls sick twice")
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "make_sick_randomly emits the new cases with the cause of the disease category",
    "groups",
    function()
        InhabitantGroup.make_sick_randomly(InhabitantGroup.new(TEST_CASTE, 10), TEST_CATEGORY, 2)

        Assert.equals(recorded[DomainEvent.diseased], {
            {SIMPLE_DISEASE, 2, Diseases.disease_causes[TEST_CATEGORY]}
        })
    end,
    function()
        add_test_category({[SIMPLE_DISEASE] = 1})()
        start_recording()
    end,
    function()
        remove_test_category()
        stop_recording()
    end
)

Tirislib.Testing.add_test_case(
    "make_sick_randomly emits the new cases with the given cause instead of the category's",
    "groups",
    function()
        InhabitantGroup.make_sick_randomly(InhabitantGroup.new(TEST_CASTE, 10), TEST_CATEGORY, 2, nil, DiseasedCause.infection)

        Assert.equals(recorded[DomainEvent.diseased], {
            {SIMPLE_DISEASE, 2, DiseasedCause.infection}
        })
    end,
    function()
        add_test_category({[SIMPLE_DISEASE] = 1})()
        start_recording()
    end,
    function()
        remove_test_category()
        stop_recording()
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.cure emits the people that actually recovered with the cause",
    "groups",
    function()
        local group = InhabitantGroup.new(
            TEST_CASTE, 5, nil, nil, nil, {[HEALTHY] = 0, [SIMPLE_DISEASE] = 4, [IMMUNITY_DISEASE] = 1}
        )

        InhabitantGroup.cure(group, SIMPLE_DISEASE, 3, RecoveryCause.debug)
        InhabitantGroup.cure(group, IMMUNITY_DISEASE, 5, RecoveryCause.treatment)
        InhabitantGroup.cure(group, SIMPLE_DISEASE, 0, RecoveryCause.debug)

        Assert.equals(
            recorded[DomainEvent.recovered],
            {{SIMPLE_DISEASE, 3, RecoveryCause.debug}, {IMMUNITY_DISEASE, 1, RecoveryCause.treatment}},
            "only the one sick inhabitant recovers in the second call, nobody in the third"
        )
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover emits the recovery and the follow-up cases with their causes",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 5, nil, nil, nil, {[HEALTHY] = 2, [FOLLOW_UP_DISEASE] = 3})

        InhabitantGroup.recover(group, FOLLOW_UP_DISEASE, 2, RecoveryCause.natural)
        InhabitantGroup.recover(group, FOLLOW_UP_DISEASE, 1, RecoveryCause.treatment)

        Assert.equals(
            recorded[DomainEvent.recovered],
            {{FOLLOW_UP_DISEASE, 2, RecoveryCause.natural}, {FOLLOW_UP_DISEASE, 1, RecoveryCause.treatment}}
        )
        Assert.equals(
            recorded[DomainEvent.diseased],
            {{ESCALATED_DISEASE, 2, DiseasedCause.escalation}, {SIMPLE_DISEASE, 1, DiseasedCause.complication}}
        )
    end,
    function()
        add_follow_up_diseases()
        start_recording()
    end,
    function()
        remove_follow_up_diseases()
        stop_recording()
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased emits the dead as illness deaths of the disease",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        local people = group[EK.people]

        InhabitantGroup.take_deceased(group, {people[1]}, 1, 1)
        InhabitantGroup.take_deceased(group, {people[1], people[2], people[3]}, 2, 1)
        InhabitantGroup.take_deceased(group, {people[1], people[2], people[3]}, 3, 0)

        Assert.equals(recorded[DomainEvent.died], {{1, DeathCause.illness, 1}, {3, DeathCause.illness, 2}}, "a lethality of 0 kills nobody")
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_natural_deaths emits the dead as natural deaths",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 7)
        InhabitantGroup.redraw(group, nil, nil, {[hatch_day_with_frailty(group, 20)] = 1, [AgeGroup.current_day()] = 6})

        InhabitantGroup.take_natural_deaths(group, Time.nauvis_day)
        InhabitantGroup.take_natural_deaths(group, Time.nauvis_day)

        Assert.equals(recorded[DomainEvent.died], {{1, DeathCause.natural}}, "the newly hatched survive")
    end,
    start_recording,
    stop_recording
)

---------------------------------------------------------------------------------------------------
-- << several diseases >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick hits sick people too",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, SIMPLE_DISEASE}
        })

        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 3, DiseasedCause.debug), 3)
        Assert.equals(group[EK.diseases], {[HEALTHY] = 0, [SIMPLE_DISEASE] = 3, [IMMUNITY_DISEASE] = 3})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick doesn't count people that already have the disease",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, IMMUNITY_DISEASE},
            {0, Gender.fale, HEALTHY}
        })

        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 5, DiseasedCause.debug), 1)
        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 5, DiseasedCause.debug), 0, "everyone has it")
        Assert.equals(group[EK.diseases], {[HEALTHY] = 0, [IMMUNITY_DISEASE] = 3})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.cure keeps the other diseases",
    "groups",
    function()
        local group = group_of({{0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE}}})
        local inhabitant = group[EK.people][1]

        InhabitantGroup.cure(group, SIMPLE_DISEASE, 1, RecoveryCause.debug)
        Assert.equals(Inhabitant.get_diseases(inhabitant), {[IMMUNITY_DISEASE] = true})
        Assert.equals(group[EK.diseases], {[HEALTHY] = 0, [IMMUNITY_DISEASE] = 1}, "still sick")
        assert_counts_match(group)

        InhabitantGroup.cure(group, IMMUNITY_DISEASE, 1, RecoveryCause.debug)
        Assert.is_true(Inhabitant.is_healthy(inhabitant))
        Assert.equals(group[EK.diseases], {[HEALTHY] = 1})
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover_naturally drops the follow-up of someone who dies of another disease",
    "groups",
    function()
        -- FOLLOW_UP_DISEASE escalates for sure, LETHAL_DISEASE kills for sure, both recover in this update
        local group = group_of({
            {0, Gender.fale, {FOLLOW_UP_DISEASE, LETHAL_DISEASE}},
            {0, Gender.fale, {FOLLOW_UP_DISEASE, LETHAL_DISEASE}}
        })

        InhabitantGroup.recover_naturally(group, 1000000)

        Assert.equals(group[EK.inhabitants], 0)
        Assert.equals(group[EK.diseases], {[HEALTHY] = 0}, "the dead shouldn't get the escalation")
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover_naturally keeps the follow-ups of the survivors when someone dies",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, {FOLLOW_UP_DISEASE, LETHAL_DISEASE}},
            {0, Gender.fale, FOLLOW_UP_DISEASE}
        })
        local survivor = group[EK.people][2]

        InhabitantGroup.recover_naturally(group, 1000000)

        Assert.equals(group[EK.people], {survivor})
        Assert.equals(Inhabitant.get_diseases(survivor), {[ESCALATED_DISEASE] = true}, "the survivor's escalation should apply")
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover of one disease keeps the escalation of another one",
    "groups",
    function()
        local group = group_of({{0, Gender.fale, {SIMPLE_DISEASE, ESCALATING_DISEASE}}})
        local inhabitant = group[EK.people][1]

        InhabitantGroup.recover(group, ESCALATING_DISEASE, 1, RecoveryCause.natural)

        Assert.equals(
            Inhabitant.get_diseases(inhabitant), {[SIMPLE_DISEASE] = true, [ESCALATED_DISEASE] = true},
            "the escalation replaces its source, the other disease stays"
        )
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    remove_follow_up_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.recover with an escalation into a disease the inhabitant already has",
    "groups",
    function()
        local group = group_of({{0, Gender.fale, {ESCALATING_DISEASE, ESCALATED_DISEASE}}})
        local inhabitant = group[EK.people][1]
        start_recording()

        InhabitantGroup.recover(group, ESCALATING_DISEASE, 1, RecoveryCause.natural)

        Assert.equals(Inhabitant.get_diseases(inhabitant), {[ESCALATED_DISEASE] = true}, "they keep the one case they had")
        Assert.equals(recorded[DomainEvent.diseased], {}, "no new case")
        assert_counts_match(group)
    end,
    add_follow_up_diseases,
    function()
        stop_recording()
        remove_follow_up_diseases()
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.new with disease counts %s for 4 people",
    "groups",
    {
        {{[HEALTHY] = 1, [SIMPLE_DISEASE] = 2, [IMMUNITY_DISEASE] = 1}, 0, name = "counts that fit give nobody two"},
        {{[HEALTHY] = 0, [SIMPLE_DISEASE] = 3, [IMMUNITY_DISEASE] = 3}, 2, name = "overlapping counts"},
        {{[HEALTHY] = 0, [SIMPLE_DISEASE] = 3, [IMMUNITY_DISEASE] = 2}, 1, name = "one case too many"},
        {{[HEALTHY] = 0, [SIMPLE_DISEASE] = 4, [IMMUNITY_DISEASE] = 4}, 4, name = "everyone has both"},
    },
    function(diseases, expected_several)
        local group = InhabitantGroup.new(TEST_CASTE, 4, nil, nil, nil, Table.copy(diseases))

        Assert.equals(group[EK.diseases][SIMPLE_DISEASE], diseases[SIMPLE_DISEASE])
        Assert.equals(group[EK.diseases][IMMUNITY_DISEASE], diseases[IMMUNITY_DISEASE])
        Assert.equals(count_people(group, Inhabitant.has_several_diseases), expected_several)
        assert_counts_match(group)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.migrate_to_disease_sets turns single diseases into sets",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, SIMPLE_DISEASE},
            {0, Gender.fale, HEALTHY},
            {0, Gender.fale, {SIMPLE_DISEASE, IMMUNITY_DISEASE}}
        })
        local people = group[EK.people]
        -- the old format: a single disease id, HEALTHY for healthy people
        people[1][Inhabitant.DISEASES] = SIMPLE_DISEASE
        people[2][Inhabitant.DISEASES] = HEALTHY

        InhabitantGroup.migrate_to_disease_sets(group)

        Assert.equals(Inhabitant.get_diseases(people[1]), {[SIMPLE_DISEASE] = true})
        Assert.is_nil(Inhabitant.get_diseases(people[2]))
        Assert.equals(Inhabitant.get_diseases(people[3]), {[SIMPLE_DISEASE] = true, [IMMUNITY_DISEASE] = true}, "sets stay")
        assert_counts_match(group)
    end
)

-- diseases with work effectivities, registered for the tests that use them
local WORK_DISEASES = {[99921] = 0.5, [99922] = 0.5, [99923] = 1.5, [99924] = 1.3, [99925] = 0}

local function add_work_diseases()
    for disease_id, work_effectivity in pairs(WORK_DISEASES) do
        Diseases.values[disease_id] = {name = "test-disease-work-" .. disease_id, work_effectivity = work_effectivity}
    end
end

local function remove_work_diseases()
    for disease_id in pairs(WORK_DISEASES) do
        Diseases.values[disease_id] = nil
    end
end

Tirislib.Testing.add_parameterized_test_case(
    "Inhabitant.get_work_effectivity of %s is %s",
    "groups",
    {
        {{}, 1, name = "healthy"},
        {{99921}, 0.5, name = "one disease"},
        {{99921, 99922}, 0.25, name = "two sicknesses multiply"},
        {{99923, 99921}, 0.75, name = "overdrive and sickness multiply"},
        {{99923, 99924}, 1.5, name = "overdrives don't stack beyond the highest"},
        {{99923, 99925}, 0, name = "unfit for work stays unfit"},
    },
    function(disease_ids, expected)
        local inhabitant = Inhabitant.new(0, Gender.fale, disease_set(disease_ids))

        Assert.is_number_close(Inhabitant.get_work_effectivity(inhabitant), expected, 1e-9)
    end,
    add_work_diseases,
    remove_work_diseases
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.get_manpower: %s",
    "groups",
    {
        {{HEALTHY, HEALTHY}, 2, name = "everyone healthy"},
        {{HEALTHY, 99921, 99923}, 3, name = "one disease each"},
        {{HEALTHY, 99921, {99921, 99922}, {99923, 99924}}, 3.25, name = "several diseases"},
        {{}, 0, name = "nobody"},
    },
    function(diseases, expected)
        local people_data = {}
        for i, disease in pairs(diseases) do
            people_data[i] = {0, Gender.fale, disease}
        end
        local group = group_of(people_data)

        Assert.is_number_close(InhabitantGroup.get_manpower(group), expected, 1e-9)
    end,
    add_work_diseases,
    remove_work_diseases
)

Tirislib.Testing.add_parameterized_test_case(
    "Inhabitant disease checks for %s",
    "groups",
    {
        {HEALTHY, true, false, false, false},
        {SIMPLE_DISEASE, false, true, true, false},
        {IMMUNITY_DISEASE, false, false, false, false, name = "another disease"},
        {{IMMUNITY_DISEASE, SIMPLE_DISEASE}, false, true, true, true, name = "several diseases"},
    },
    function(disease, healthy, has_simple, has_any, several)
        local inhabitant = Inhabitant.new(0, Gender.fale, disease_set(disease))

        Assert.equals(Inhabitant.is_healthy(inhabitant), healthy, "is_healthy")
        Assert.equals(Inhabitant.has_disease(inhabitant, SIMPLE_DISEASE), has_simple, "has_disease")
        Assert.equals(Inhabitant.has_any_disease(inhabitant, {[SIMPLE_DISEASE] = true, [99999] = true}), has_any, "has_any_disease")
        Assert.equals(Inhabitant.has_several_diseases(inhabitant), several, "has_several_diseases")
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "Inhabitant immunity checks for %s with %s",
    "groups",
    {
        {HEALTHY, nil, false, true, name = "healthy, not immune"},
        {HEALTHY, {[IMMUNITY_DISEASE] = RECOVERED}, true, false, name = "healthy, immune"},
        {HEALTHY, {[SIMPLE_DISEASE] = RECOVERED}, false, true, name = "immune to another disease"},
        {SIMPLE_DISEASE, nil, false, true, name = "sick with another disease"},
        {IMMUNITY_DISEASE, nil, false, false, name = "has the disease"},
    },
    function(disease, immunities, immune, susceptible)
        local inhabitant = Inhabitant.new(0, Gender.fale, disease_set(disease), immunities)

        Assert.equals(Inhabitant.is_immune(inhabitant, IMMUNITY_DISEASE), immune, "is_immune")
        Assert.equals(Inhabitant.is_susceptible(inhabitant, IMMUNITY_DISEASE), susceptible, "is_susceptible")
    end
)

---------------------------------------------------------------------------------------------------
-- << stages of a disease >>

-- three stages of one disease, registered for the tests that use them
local STAGE_1 = 99931
local STAGE_2 = 99932
local STAGE_3 = 99933

local function add_stage_diseases()
    for stage, disease_id in pairs({STAGE_1, STAGE_2, STAGE_3}) do
        Diseases.values[disease_id] = {
            name = "test-disease-stage-" .. stage,
            work_effectivity = 0,
            staged_disease = "test-stages",
            stage = stage
        }
    end
end

local function remove_stage_diseases()
    Diseases.values[STAGE_1] = nil
    Diseases.values[STAGE_2] = nil
    Diseases.values[STAGE_3] = nil
end

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.make_people_sick with %s, catching %s",
    "groups",
    {
        {{STAGE_1}, STAGE_2, {STAGE_2}, 1, name = "a worse stage replaces the milder one"},
        {{STAGE_1}, STAGE_3, {STAGE_3}, 1, name = "skipping a stage"},
        {{STAGE_2}, STAGE_2, {STAGE_2}, 0, name = "the same stage doesn't take hold"},
        {{STAGE_3}, STAGE_1, {STAGE_3}, 0, name = "a milder stage doesn't take hold"},
        {{SIMPLE_DISEASE, STAGE_1}, STAGE_2, {SIMPLE_DISEASE, STAGE_2}, 1, name = "other diseases stay"},
        {{SIMPLE_DISEASE}, STAGE_2, {SIMPLE_DISEASE, STAGE_2}, 1, name = "first stage on top of another disease"},
    },
    function(before, caught, after, expected_sickened)
        local group = group_of({{0, Gender.fale, before}, {0, Gender.fale, HEALTHY}})
        local inhabitant = group[EK.people][1]

        Assert.equals(Inhabitant.is_susceptible(inhabitant, caught), expected_sickened == 1, "is_susceptible")
        Assert.equals(InhabitantGroup.make_people_sick(group, {inhabitant}, caught, DiseasedCause.debug), expected_sickened)
        Assert.equals(Inhabitant.get_diseases(inhabitant), disease_set(after))
        assert_counts_match(group)
    end,
    add_stage_diseases,
    remove_stage_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick with a worse stage replaces the milder stages in the house",
    "groups",
    function()
        local group = group_of({
            {0, Gender.fale, STAGE_1},
            {0, Gender.fale, STAGE_3},
            {0, Gender.fale, HEALTHY}
        })

        Assert.equals(InhabitantGroup.make_sick(group, STAGE_2, 3, DiseasedCause.debug), 2, "the one with stage 3 stays as they are")
        Assert.equals(group[EK.diseases], {[HEALTHY] = 0, [STAGE_2] = 2, [STAGE_3] = 1})
        assert_counts_match(group)
    end,
    add_stage_diseases,
    remove_stage_diseases
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new gives nobody two stages of a disease",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 2, nil, nil, nil, {[HEALTHY] = 0, [STAGE_1] = 2, [STAGE_2] = 2})

        Assert.equals(count_people(group, Inhabitant.has_several_diseases), 0)
        assert_counts_match(group)
    end,
    add_stage_diseases,
    remove_stage_diseases
)

Tirislib.Testing.add_parameterized_test_case(
    "Inhabitant.get_same_disease of %s for %s is %s",
    "groups",
    {
        {HEALTHY, STAGE_2, nil, name = "healthy"},
        {{SIMPLE_DISEASE}, STAGE_2, nil, name = "another disease"},
        {{SIMPLE_DISEASE, STAGE_3}, STAGE_2, STAGE_3, name = "another stage"},
        {{STAGE_2}, STAGE_2, STAGE_2, name = "the same stage"},
        {{SIMPLE_DISEASE}, SIMPLE_DISEASE, SIMPLE_DISEASE, name = "the same disease without stages"},
    },
    function(diseases, disease_id, expected)
        local inhabitant = Inhabitant.new(0, Gender.fale, disease_set(diseases))

        Assert.equals(Inhabitant.get_same_disease(inhabitant, disease_id), expected)
    end,
    add_stage_diseases,
    remove_stage_diseases
)
