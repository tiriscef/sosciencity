-- [pure] Needs no game: requires only enums, constants, domain and tirislib (hooks/check_architecture.py).
local Assert = Tirislib.Testing.Assert
local AgeLink = require("enums.age-link")
local DeathCause = require("enums.death-cause")
local DiseaseCategory = require("enums.disease-category")
local DiseasedCause = require("enums.diseased-cause")
local DomainEvent = require("enums.domain-event")
local EK = require("enums.entry-key")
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

-- Unit tests for the inhabitant group classes. They need no game, so they also run in the
-- testlab's standalone Lua (only AgeGroup.current_day reads game.tick).

local Table = Tirislib.Tables

local HEALTHY = DiseaseGroup.HEALTHY

-- << DiseaseGroup tests >>

Tirislib.Testing.add_test_case(
    "DiseaseGroup.new creates a group with the given healthy count",
    "groups",
    function()
        local group = DiseaseGroup.new(10)
        Assert.equals(group[HEALTHY], 10)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.make_sick moves people from healthy to sick",
    "groups",
    function()
        local group = DiseaseGroup.new(10)
        local sickened = DiseaseGroup.make_sick(group, 1, 3, DiseasedCause.debug)

        Assert.equals(sickened, 3)
        Assert.equals(group[HEALTHY], 7)
        Assert.equals(group[1], 3)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.make_sick caps at healthy count",
    "groups",
    function()
        local group = DiseaseGroup.new(2)
        local sickened = DiseaseGroup.make_sick(group, 1, 5, DiseasedCause.debug)

        Assert.equals(sickened, 2)
        Assert.equals(group[HEALTHY], 0)
        Assert.equals(group[1], 2)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.cure moves people from sick to healthy",
    "groups",
    function()
        local group = DiseaseGroup.new(10)
        DiseaseGroup.make_sick(group, 1, 5, DiseasedCause.debug)

        local cured = DiseaseGroup.cure(group, 1, 3, RecoveryCause.debug)

        Assert.equals(cured, 3)
        Assert.equals(group[HEALTHY], 8)
        Assert.equals(group[1], 2)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.cure removes disease key when all are cured",
    "groups",
    function()
        local group = DiseaseGroup.new(10)
        DiseaseGroup.make_sick(group, 1, 3, DiseasedCause.debug)
        DiseaseGroup.cure(group, 1, 3, RecoveryCause.debug)

        Assert.equals(group[HEALTHY], 10)
        Assert.is_nil(group[1])
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.merge combines two groups",
    "groups",
    function()
        local lh = DiseaseGroup.new(5)
        DiseaseGroup.make_sick(lh, 1, 2, DiseasedCause.debug)

        local rh = DiseaseGroup.new(3)
        DiseaseGroup.make_sick(rh, 1, 1, DiseasedCause.debug)
        DiseaseGroup.make_sick(rh, 2, 1, DiseasedCause.debug)

        DiseaseGroup.merge(lh, rh)

        Assert.equals(lh[HEALTHY], 4)
        Assert.equals(lh[1], 3)
        Assert.equals(lh[2], 1)

        -- rh should be emptied
        Assert.equals(rh[HEALTHY], 0)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.merge with keep_rh preserves rh",
    "groups",
    function()
        local lh = DiseaseGroup.new(5)
        local rh = DiseaseGroup.new(3)

        DiseaseGroup.merge(lh, rh, true)

        Assert.equals(lh[HEALTHY], 8)
        Assert.equals(rh[HEALTHY], 3, "rh should be preserved")
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.take extracts proportional sample",
    "groups",
    function()
        local group = DiseaseGroup.new(10)
        DiseaseGroup.make_sick(group, 1, 2, DiseasedCause.debug)
        -- total: 8 healthy + 2 sick = 10

        local taken = DiseaseGroup.take(group, 5, 10)

        -- taken + remaining should equal the original total
        local taken_total = Table.sum(taken)
        local remaining_total = Table.sum(group)
        Assert.equals(taken_total + remaining_total, 10)
        Assert.equals(taken_total, 5)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.take takes from every disease in proportion to its count",
    "groups",
    function()
        local group = {[HEALTHY] = 60, [1] = 30, [2] = 10}

        local taken = DiseaseGroup.take(group, 50)

        Assert.equals(taken, {[HEALTHY] = 30, [1] = 15, [2] = 5})
        Assert.equals(group, {[HEALTHY] = 30, [1] = 15, [2] = 5})
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.take removes emptied diseases but keeps the healthy count at 0",
    "groups",
    function()
        local group = {[HEALTHY] = 2, [1] = 2}

        local taken = DiseaseGroup.take(group, 4)

        Assert.equals(taken, {[HEALTHY] = 2, [1] = 2})
        Assert.equals(group, {[HEALTHY] = 0})
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.take with to_take exceeding total takes everything",
    "groups",
    function()
        local group = DiseaseGroup.new(3)
        local taken = DiseaseGroup.take(group, 10)

        Assert.equals(Table.sum(taken), 3)
        Assert.equals(group[HEALTHY], 0)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.subtract removes counts correctly",
    "groups",
    function()
        local lh = DiseaseGroup.new(10)
        DiseaseGroup.make_sick(lh, 1, 5, DiseasedCause.debug)

        local rh = {[HEALTHY] = 3, [1] = 2}
        DiseaseGroup.subtract(lh, rh)

        Assert.equals(lh[HEALTHY], 2)
        Assert.equals(lh[1], 3)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.subtract removes disease key when count reaches zero",
    "groups",
    function()
        local lh = DiseaseGroup.new(5)
        DiseaseGroup.make_sick(lh, 1, 3, DiseasedCause.debug)

        local rh = {[1] = 3}
        DiseaseGroup.subtract(lh, rh)

        Assert.is_nil(lh[1])
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.subtract keeps a disease with one case left",
    "groups",
    function()
        local lh = {[HEALTHY] = 0, [1] = 3}

        DiseaseGroup.subtract(lh, {[1] = 2})

        Assert.equals(lh, {[HEALTHY] = 0, [1] = 1})
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.subtract errors on incompatible groups",
    "groups",
    function()
        local lh = DiseaseGroup.new(5)
        local rh = {[HEALTHY] = 10}

        Assert.throws(function()
            DiseaseGroup.subtract(lh, rh)
        end)
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.not_healthy returns false for HEALTHY, true otherwise",
    "groups",
    function()
        Assert.is_false(DiseaseGroup.not_healthy(HEALTHY))
        Assert.is_true(DiseaseGroup.not_healthy(1))
        Assert.is_true(DiseaseGroup.not_healthy(999))
    end
)

---------------------------------------------------------------------------------------------------
-- << AgeGroup tests >>

Tirislib.Testing.add_test_case(
    "AgeGroup.new creates a group with given count at given age",
    "groups",
    function()
        local group = AgeGroup.new(5, 30)
        Assert.equals(group[AgeGroup.current_day() - 30], 5)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.new defaults to age 0",
    "groups",
    function()
        local group = AgeGroup.new(3)
        Assert.equals(group[AgeGroup.current_day()], 3)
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
    "AgeGroup.new with a single person",
    "groups",
    function()
        Assert.equals(AgeGroup.new(1), {[AgeGroup.current_day()] = 1})
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.merge combines two groups",
    "groups",
    function()
        local lh = {[20] = 3}
        local rh = {[20] = 2, [30] = 1}

        AgeGroup.merge(lh, rh)

        Assert.equals(lh[20], 5)
        Assert.equals(lh[30], 1)

        -- rh should be emptied
        Assert.equals(Table.sum(rh), 0)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.merge with keep_rh preserves rh",
    "groups",
    function()
        local lh = {[20] = 3}
        local rh = {[30] = 2}

        AgeGroup.merge(lh, rh, true)

        Assert.equals(lh[20], 3)
        Assert.equals(lh[30], 2)
        Assert.equals(rh[30], 2, "rh should be preserved")
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take conserves total population",
    "groups",
    function()
        local group = {[20] = 5, [30] = 3, [40] = 2}
        local taken = AgeGroup.take(group, 4)

        Assert.equals(Table.sum(taken) + Table.sum(group), 10)
        Assert.equals(Table.sum(taken), 4)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take takes from every hatch day in proportion to its count",
    "groups",
    function()
        local group = {[20] = 60, [30] = 30, [40] = 10}
        local taken = AgeGroup.take(group, 50)

        Assert.equals(taken, {[20] = 30, [30] = 15, [40] = 5})
        Assert.equals(group, {[20] = 30, [30] = 15, [40] = 5})
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take removes nil entries for zero-count ages",
    "groups",
    function()
        local group = {[20] = 1}
        local taken = AgeGroup.take(group, 1)

        Assert.is_nil(group[20])
        Assert.equals(taken[20], 1)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.subtract removes counts correctly",
    "groups",
    function()
        local lh = {[20] = 5, [30] = 3}
        local rh = {[20] = 2, [30] = 1}

        AgeGroup.subtract(lh, rh)

        Assert.equals(lh[20], 3)
        Assert.equals(lh[30], 2)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.subtract errors on incompatible groups",
    "groups",
    function()
        local lh = {[20] = 1}
        local rh = {[20] = 5}

        Assert.throws(function()
            AgeGroup.subtract(lh, rh)
        end)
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

-- test-disease-oldest / test-disease-youngest, see the test diseases in constants/diseases.lua
local OLDEST_DISEASE = 99007
local YOUNGEST_DISEASE = 99008

Tirislib.Testing.add_test_case(
    "Diseases without complication_lethality get the default, capped by their lethality",
    "groups",
    function()
        Assert.equals(Diseases.values[OLDEST_DISEASE].complication_lethality, Diseases.default_complication_lethality)
        Assert.is_nil(
            Diseases.values[99001].complication_lethality,
            "a disease that can't kill untreated should stay harmless when treated"
        )
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_extreme takes the oldest first",
    "groups",
    function()
        local group = {[30] = 2, [10] = 1, [20] = 4}
        local taken = AgeGroup.take_extreme(group, 4, AgeLink.oldest)

        Assert.equals(taken[10], 1)
        Assert.equals(taken[20], 3)
        Assert.is_nil(taken[30])
        Assert.is_nil(group[10])
        Assert.equals(group[20], 1)
        Assert.equals(group[30], 2)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_extreme takes the youngest first",
    "groups",
    function()
        local group = {[30] = 2, [10] = 1, [20] = 4}
        local taken = AgeGroup.take_extreme(group, 3, AgeLink.youngest)

        Assert.equals(taken[30], 2)
        Assert.equals(taken[20], 1)
        Assert.equals(group[20], 3)
        Assert.equals(group[10], 1)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_extreme takes at most everyone",
    "groups",
    function()
        local group = {[30] = 2, [10] = 1}
        local taken = AgeGroup.take_extreme(group, 10, AgeLink.oldest)

        Assert.equals(Table.sum(taken), 3)
        Assert.equals(Table.sum(group), 0)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_for_diseases takes linked diseases from their end and the rest proportionally",
    "groups",
    function()
        local group = {[10] = 2, [20] = 6, [30] = 2}
        local diseases = {[HEALTHY] = 2, [OLDEST_DISEASE] = 2, [YOUNGEST_DISEASE] = 1}
        local taken = AgeGroup.take_for_diseases(group, diseases, 5, 10)

        Assert.equals(Table.sum(taken), 5)
        Assert.equals(Table.sum(taken) + Table.sum(group), 10)
        Assert.equals(taken[10], 2, "the two oldest should be taken for the oldest-linked disease")
        Assert.greater_than(taken[30] or 0, 0, "the youngest should be taken for the youngest-linked disease")
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "AgeGroup.take_for_diseases: %s",
    "groups",
    {
        -- group {[10] = 9, [20] = 1}: 10 is the oldest hatch day, 20 the youngest
        {{[HEALTHY] = 1}, 1, {[10] = 1}, name = "a healthy person is taken proportionally"},
        {{[OLDEST_DISEASE] = 1}, 1, {[10] = 1}, name = "a single oldest-linked case takes the oldest"},
        {{[YOUNGEST_DISEASE] = 1}, 1, {[20] = 1}, name = "a single youngest-linked case takes the youngest"},
        {{[OLDEST_DISEASE] = 1, [YOUNGEST_DISEASE] = 1}, 2, {[10] = 1, [20] = 1},
            name = "one case of each link takes one from each end"},
        {{[OLDEST_DISEASE] = 2, [YOUNGEST_DISEASE] = 1}, 2, {[10] = 2},
            name = "linked cases beyond to_take are not taken"},
    },
    function(diseases, to_take, expected)
        local group = {[10] = 9, [20] = 1}

        Assert.equals(AgeGroup.take_for_diseases(group, diseases, to_take), expected)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_for_diseases takes the rest in proportion to what the linked cases left",
    "groups",
    function()
        local group = {[10] = 1, [20] = 4, [30] = 4, [40] = 3}

        local taken = AgeGroup.take_for_diseases(group, {[HEALTHY] = 4, [OLDEST_DISEASE] = 1}, 5, 12)

        Assert.equals(taken, {[10] = 1, [20] = 2, [30] = 2})
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_for_diseases without linked diseases is proportional",
    "groups",
    function()
        local group = {[10] = 5, [20] = 5}
        local taken = AgeGroup.take_for_diseases(group, {[HEALTHY] = 4}, 4, 10)

        Assert.equals(taken[10], 2)
        Assert.equals(taken[20], 2)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_specific takes the ages of age-linked diseases",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 10)
        group[EK.ages] = {[10] = 3, [20] = 4, [30] = 3}
        DiseaseGroup.make_sick(group[EK.diseases], YOUNGEST_DISEASE, 3, DiseasedCause.debug)

        local taken = InhabitantGroup.take_specific(group, 3, {[YOUNGEST_DISEASE] = 3})

        Assert.equals(taken[EK.ages][30], 3, "the youngest should leave with the disease")
        Assert.is_nil(group[EK.ages][30])
        Assert.equals(Table.sum(group[EK.ages]), 7)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased takes the ages of the disease's age link",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 10)
        group[EK.ages] = {[10] = 3, [20] = 4, [30] = 3}

        local dead = InhabitantGroup.take_deceased(group, 2, OLDEST_DISEASE, 1)

        Assert.equals(dead, 2)
        Assert.equals(group[EK.ages][10], 1, "the oldest should die of an oldest-linked disease")
        Assert.equals(group[EK.inhabitants], 8)
        Assert.equals(group[EK.diseases][HEALTHY], 8)
        Assert.equals(Table.sum(group[EK.ages]), 8, "ages should be subtracted only once")
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased takes random ages for unlinked diseases",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 10)
        group[EK.ages] = {[10] = 5, [20] = 5}

        local dead = InhabitantGroup.take_deceased(group, 4, 1, 1)

        Assert.equals(dead, 4)
        Assert.equals(group[EK.inhabitants], 6)
        Assert.equals(Table.sum(group[EK.ages]), 6)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased raises the lethality with frailty",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(Type.clockwork, 10)
        -- frailty 2^10 far past the onset, so even a tiny lethality is capped at 1
        local onset = InhabitantGroup.get_frailty_onset(group)
        group[EK.ages] = {[today - onset - 10 * InhabitantsConstants.frailty_doubling] = 10}

        Assert.equals(InhabitantGroup.take_deceased(group, 10, 1, 0.01), 10)
        Assert.equals(group[EK.inhabitants], 0)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased takes a single dead",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 10)

        Assert.equals(InhabitantGroup.take_deceased(group, 1, 1, 1), 1)
        Assert.equals(group[EK.inhabitants], 9)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased uses the plain lethality for the young",
    "groups",
    function()
        -- lethality 0.5 for 20 newly hatched cases: someone survives, unless all 20 coins fail (1 in 10^6)
        local anyone_survived = false
        for _ = 1, 5 do
            local group = InhabitantGroup.new(Type.clockwork, 20)
            if InhabitantGroup.take_deceased(group, 20, 1, 0.5) < 20 then
                anyone_survived = true
            end
        end

        Assert.is_true(anyone_survived, "the young should not die more often than the lethality says")
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased kills no one without lethality",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 10)

        Assert.equals(InhabitantGroup.take_deceased(group, 10, 1, 0), 0)
        Assert.equals(group[EK.inhabitants], 10)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_natural_deaths takes the very old",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(Type.clockwork, 10)
        local onset = InhabitantGroup.get_frailty_onset(group)
        local very_old = today - onset - 20 * InhabitantsConstants.frailty_doubling
        group[EK.ages] = {[very_old] = 4, [today] = 6}

        local dead = InhabitantGroup.take_natural_deaths(group, Time.nauvis_day)

        Assert.equals(dead, 4)
        Assert.is_nil(group[EK.ages][very_old])
        Assert.equals(group[EK.ages][today], 6, "the newly hatched should survive")
        Assert.equals(group[EK.inhabitants], 6)
        Assert.equals(Table.sum(group[EK.genders]), 6)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_natural_deaths takes a single very old inhabitant",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(Type.clockwork, 1)
        local onset = InhabitantGroup.get_frailty_onset(group)
        group[EK.ages] = {[today - onset - 20 * InhabitantsConstants.frailty_doubling] = 1}

        Assert.equals(InhabitantGroup.take_natural_deaths(group, Time.nauvis_day), 1)
        Assert.equals(group[EK.inhabitants], 0)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_frailty_sum adds up the frailty of every inhabitant",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(Type.clockwork, 5)
        local onset = InhabitantGroup.get_frailty_onset(group)
        local at_onset = today - math.floor(onset)
        group[EK.ages] = {[at_onset] = 3, [today] = 2}

        local expected =
            3 * AgeGroup.get_frailty(at_onset, today, onset) + 2 * AgeGroup.get_frailty(today, today, onset)
        Assert.is_number_close(InhabitantGroup.get_frailty_sum(group), expected, 1e-9)
        Assert.less_than(AgeGroup.get_frailty(today, today, onset), 0.1, "the newly hatched should barely count")
    end
)

Tirislib.Testing.add_test_case(
    "Old age diseases are linked to the oldest inhabitants",
    "groups",
    function()
        local count = 0
        for disease_id in pairs(Diseases.categories[DiseaseCategory.old_age]) do
            Assert.not_nil(Diseases.values[disease_id])
            Assert.equals(Diseases.values[disease_id].age_link, AgeLink.oldest)
            count = count + 1
        end
        Assert.greater_than(count, 0)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_random takes the given count",
    "groups",
    function()
        local group = {[10] = 1, [20] = 1, [30] = 1}
        local taken = AgeGroup.take_random(group, 2)

        Assert.equals(Table.sum(taken), 2)
        Assert.equals(Table.sum(group), 1)
        for hatch_day, count in pairs(taken) do
            Assert.equals(count, 1)
            Assert.is_nil(group[hatch_day])
        end
        Assert.equals(Table.sum(AgeGroup.take_random(group, 5)), 1, "should take at most everyone")
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_random lowers the counts of the hatch days it takes from",
    "groups",
    function()
        local group = {[10] = 3}

        Assert.equals(AgeGroup.take_random(group, 2), {[10] = 2})
        Assert.equals(group, {[10] = 1})
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_random can take everyone, one after the other",
    "groups",
    function()
        -- repeated, because a wrong running total only fails some of the random picks
        for _ = 1, 20 do
            local group = {[10] = 1, [20] = 1, [30] = 1}

            Assert.equals(AgeGroup.take_random(group, 3), {[10] = 1, [20] = 1, [30] = 1})
            Assert.is_table_empty(group)
        end
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take_random gives every person the same chance",
    "groups",
    function()
        local picked_single = 0
        for _ = 1, 400 do
            if AgeGroup.take_random({[10] = 1, [20] = 3}, 1)[10] then
                picked_single = picked_single + 1
            end
        end

        -- binomial(400, 0.25): mean 100, standard deviation 8.7
        Assert.greater_than(picked_single, 50)
        Assert.less_than(picked_single, 150)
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
    "InhabitantGroup.get_frailty_onset is delayed by health and sanity up to the cap",
    "groups",
    function()
        local C = InhabitantsConstants
        local group = InhabitantGroup.new(Type.clockwork, 1)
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

---------------------------------------------------------------------------------------------------
-- << GenderGroup tests >>

Tirislib.Testing.add_test_case(
    "GenderGroup.new creates a group with specified counts",
    "groups",
    function()
        local group = GenderGroup.new(1, 2, 3, 4)
        Assert.equals(group, {1, 2, 3, 4})
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.new defaults to all zeros",
    "groups",
    function()
        local group = GenderGroup.new()
        Assert.equals(group, {0, 0, 0, 0})
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.merge combines two groups",
    "groups",
    function()
        local lh = GenderGroup.new(1, 2, 3, 4)
        local rh = GenderGroup.new(4, 3, 2, 1)

        GenderGroup.merge(lh, rh)

        Assert.equals(lh, {5, 5, 5, 5})
        -- rh should be zeroed
        Assert.equals(rh, {0, 0, 0, 0})
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.merge with keep_rh preserves rh",
    "groups",
    function()
        local lh = GenderGroup.new(1, 2, 3, 4)
        local rh = GenderGroup.new(4, 3, 2, 1)

        GenderGroup.merge(lh, rh, true)

        Assert.equals(lh, {5, 5, 5, 5})
        Assert.equals(rh, {4, 3, 2, 1}, "rh should be preserved")
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.take conserves total population",
    "groups",
    function()
        local group = GenderGroup.new(5, 5, 5, 5)
        local taken = GenderGroup.take(group, 8)

        local taken_total = Table.sum(taken)
        local remaining_total = Table.sum(group)
        Assert.equals(taken_total + remaining_total, 20)
        Assert.equals(taken_total, 8)
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.take takes from every gender in proportion to its count and keeps all four slots",
    "groups",
    function()
        local group = GenderGroup.new(40, 30, 20, 10)

        local taken = GenderGroup.take(group, 50)

        Assert.equals(taken, {20, 15, 10, 5})
        Assert.equals(group, {20, 15, 10, 5})

        local emptied = GenderGroup.new(1, 0, 0, 0)
        Assert.equals(GenderGroup.take(emptied, 1), {1, 0, 0, 0})
        Assert.equals(emptied, {0, 0, 0, 0}, "an emptied gender stays at 0")
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.take with more than total takes everything",
    "groups",
    function()
        local group = GenderGroup.new(1, 1, 1, 1)
        local taken = GenderGroup.take(group, 100)

        Assert.equals(Table.sum(taken), 4)
        Assert.equals(Table.sum(group), 0)
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.subtract removes counts correctly",
    "groups",
    function()
        local lh = GenderGroup.new(5, 5, 5, 5)
        local rh = GenderGroup.new(2, 1, 3, 0)

        GenderGroup.subtract(lh, rh)

        Assert.equals(lh, {3, 4, 2, 5})
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.subtract down to exactly 0 is fine",
    "groups",
    function()
        local lh = GenderGroup.new(2, 1, 0, 0)

        GenderGroup.subtract(lh, GenderGroup.new(2, 1, 0, 0))

        Assert.equals(lh, {0, 0, 0, 0})
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.subtract errors on incompatible groups",
    "groups",
    function()
        local lh = GenderGroup.new(1, 1, 1, 1)
        local rh = GenderGroup.new(2, 0, 0, 0)

        Assert.throws(function()
            GenderGroup.subtract(lh, rh)
        end)
    end
)

---------------------------------------------------------------------------------------------------
-- << InhabitantGroup tests >>

-- Use clockwork (type 1) as a stand-in caste for tests.
local TEST_CASTE = 1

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
        Assert.equals(group[EK.diseases][HEALTHY], 5)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.new with 0 count",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE)

        Assert.equals(group[EK.inhabitants], 0)
        Assert.equals(group[EK.diseases][HEALTHY], 0)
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
        Assert.equals(group[EK.diseases][HEALTHY], 0)
        Assert.is_table_empty(group[EK.ages])
        Assert.equals(Table.sum(group[EK.genders]), 0)
        Assert.equals(group[EK.type], TEST_CASTE, "type should be preserved")
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.can_be_merged checks caste match",
    "groups",
    function()
        local a = InhabitantGroup.new(TEST_CASTE, 5)
        local b = InhabitantGroup.new(TEST_CASTE, 3)
        local c = InhabitantGroup.new(2, 3)

        Assert.is_true(InhabitantGroup.can_be_merged(a, b))
        Assert.is_false(InhabitantGroup.can_be_merged(a, c))
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge combines populations with weighted average stats",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 6, 12, 10, 10)
        local rh = InhabitantGroup.new(TEST_CASTE, 4, 8, 10, 10)

        InhabitantGroup.merge(lh, rh)

        Assert.equals(lh[EK.inhabitants], 10)
        -- weighted average: (6*12 + 4*8) / 10 = 10.4
        Assert.greater_than(lh[EK.happiness], 10)
        Assert.less_than(lh[EK.happiness], 12)

        -- rh should be emptied
        Assert.equals(rh[EK.inhabitants], 0)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge errors on caste mismatch",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 5)
        local rh = InhabitantGroup.new(2, 3)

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
        local rh = InhabitantGroup.new(2, 3)

        -- should not error
        InhabitantGroup.merge(lh, rh, false, true)

        Assert.equals(lh[EK.inhabitants], 8)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take conserves population and preserves stats",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10, 15, 12, 8)
        local taken = InhabitantGroup.take(group, 4)

        Assert.equals(group[EK.inhabitants] + taken[EK.inhabitants], 10)
        Assert.equals(taken[EK.inhabitants], 4)
        Assert.equals(group[EK.inhabitants], 6)

        -- happiness/health/sanity should be copied, not split
        Assert.equals(taken[EK.happiness], 15)
        Assert.equals(taken[EK.health], 12)
        Assert.equals(taken[EK.sanity], 8)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take caps at available count",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 3)
        local taken = InhabitantGroup.take(group, 100)

        Assert.equals(taken[EK.inhabitants], 3)
        Assert.equals(group[EK.inhabitants], 0)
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
    end
)

---------------------------------------------------------------------------------------------------
-- << take with zero-count entries (infinite loop guard) >>

Tirislib.Testing.add_test_case(
    "DiseaseGroup.take does not infinite loop on zero-count entries",
    "groups",
    function()
        -- Simulate a corrupted state where total_count doesn't match actual counts
        local group = {[HEALTHY] = 0, [1] = 0}
        local taken = DiseaseGroup.take(group, 5, 5)

        -- Should return without hanging, having taken nothing
        Assert.equals(Table.sum(taken), 0)
    end
)

Tirislib.Testing.add_test_case(
    "AgeGroup.take does not infinite loop on zero-count entries",
    "groups",
    function()
        local group = {[20] = 0, [30] = 0}
        local taken = AgeGroup.take(group, 5, 5)

        Assert.equals(Table.sum(taken), 0)
    end
)

Tirislib.Testing.add_test_case(
    "GenderGroup.take does not infinite loop on zero-count entries",
    "groups",
    function()
        local group = {0, 0, 0, 0}
        local taken = GenderGroup.take(group, 5, 5)

        Assert.equals(Table.sum(taken), 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << ImmunityGroup tests >>

-- test-disease-immunity: short immunity after recovery, lifelong immunity from the vaccine
local IMMUNITY_DISEASE = 99005

--- Returns an ImmunityGroup with the given recovered and vaccinated counts for IMMUNITY_DISEASE.
local function immunity_group(recovered, vaccinated)
    local group = ImmunityGroup.new()
    group.recovered[IMMUNITY_DISEASE] = recovered
    group.vaccinated[IMMUNITY_DISEASE] = vaccinated
    return group
end

Tirislib.Testing.add_test_case(
    "ImmunityGroup.merge combines both kinds and empties rh",
    "groups",
    function()
        local lh = immunity_group(2, nil)
        local rh = immunity_group(3, 4)

        ImmunityGroup.merge(lh, rh)

        Assert.equals(lh.recovered[IMMUNITY_DISEASE], 5)
        Assert.equals(lh.vaccinated[IMMUNITY_DISEASE], 4)
        Assert.is_table_empty(rh.recovered, "rh should be emptied")
        Assert.is_table_empty(rh.vaccinated, "rh should be emptied")
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.merge with keep_rh preserves rh",
    "groups",
    function()
        local lh = ImmunityGroup.new()
        local rh = immunity_group(3, 4)

        ImmunityGroup.merge(lh, rh, true)

        Assert.equals(lh.recovered[IMMUNITY_DISEASE], 3)
        Assert.equals(rh.recovered[IMMUNITY_DISEASE], 3)
        Assert.equals(rh.vaccinated[IMMUNITY_DISEASE], 4)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.take takes the proportional share",
    "groups",
    function()
        local group = immunity_group(10, 4)

        local taken = ImmunityGroup.take(group, 10, 20)

        Assert.equals(taken.recovered[IMMUNITY_DISEASE], 5)
        Assert.equals(taken.vaccinated[IMMUNITY_DISEASE], 2)
        Assert.equals(group.recovered[IMMUNITY_DISEASE], 5)
        Assert.equals(group.vaccinated[IMMUNITY_DISEASE], 2)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.take never takes more than exists and conserves the total",
    "groups",
    function()
        for _ = 1, 50 do
            local group = immunity_group(3, nil)
            local taken = ImmunityGroup.take(group, 7, 10)

            local taken_count = taken.recovered[IMMUNITY_DISEASE] or 0
            local remaining = group.recovered[IMMUNITY_DISEASE] or 0
            Assert.equals(taken_count + remaining, 3, "immune people should neither appear nor vanish")
            Assert.less_than(taken_count, 4, "should not take more than exists")
        end
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.take of everyone takes all immunities",
    "groups",
    function()
        local group = immunity_group(3, 2)

        local taken = ImmunityGroup.take(group, 15, 10)

        Assert.equals(taken.recovered[IMMUNITY_DISEASE], 3)
        Assert.equals(taken.vaccinated[IMMUNITY_DISEASE], 2)
        Assert.is_table_empty(group.recovered)
        Assert.is_table_empty(group.vaccinated)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.take of one person from one takes everything, also single immunities",
    "groups",
    function()
        local group = immunity_group(1, 1)

        local taken = ImmunityGroup.take(group, 1, 1)

        Assert.equals(taken.recovered, {[IMMUNITY_DISEASE] = 1})
        Assert.equals(taken.vaccinated, {[IMMUNITY_DISEASE] = 1})
        Assert.is_table_empty(group.recovered)
        Assert.is_table_empty(group.vaccinated)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "ImmunityGroup.take of %s people out of %s takes nothing",
    "groups",
    {
        {0, 10, name = "taking nobody takes nothing"},
        {3, 0, name = "an empty group gives nothing"},
    },
    function(to_take, total_count)
        local group = immunity_group(2, nil)

        local taken = ImmunityGroup.take(group, to_take, total_count)

        Assert.is_table_empty(taken.recovered)
        Assert.equals(group.recovered, {[IMMUNITY_DISEASE] = 2})
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.take rounds a fractional share randomly",
    "groups",
    function()
        -- two immune people, a quarter of the group is taken: the exact share is half a person,
        -- so one of them goes along half of the time
        local taken_count = 0
        for _ = 1, 400 do
            local group = immunity_group(2, nil)
            local taken = ImmunityGroup.take(group, 1, 4)

            if taken.recovered[IMMUNITY_DISEASE] then
                Assert.equals(taken.recovered[IMMUNITY_DISEASE], 1)
                Assert.equals(group.recovered[IMMUNITY_DISEASE], 1)
                taken_count = taken_count + 1
            else
                Assert.is_table_empty(taken.recovered, "nothing taken should leave no entry")
                Assert.equals(group.recovered[IMMUNITY_DISEASE], 2)
            end
        end

        -- 400 tries with p = 0.5: being outside [140, 260] is less likely than 1 in 10^9
        Assert.greater_than(taken_count, 140)
        Assert.less_than(taken_count, 260)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.subtract down to 0 removes the entry and keeps a remaining 1",
    "groups",
    function()
        local lh = immunity_group(3, 3)

        ImmunityGroup.subtract(lh, immunity_group(3, 2))

        Assert.is_nil(lh.recovered[IMMUNITY_DISEASE])
        Assert.equals(lh.vaccinated[IMMUNITY_DISEASE], 1)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.subtract errors when lh lacks the disease",
    "groups",
    function()
        Assert.throws(function()
            ImmunityGroup.subtract(ImmunityGroup.new(), immunity_group(1, nil))
        end)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.subtract errors on incompatible groups",
    "groups",
    function()
        local lh = immunity_group(2, nil)
        local rh = immunity_group(3, nil)

        Assert.throws(function()
            ImmunityGroup.subtract(lh, rh)
        end)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.get_immune sums both kinds and caps at the group size",
    "groups",
    function()
        local group = immunity_group(6, 3)

        Assert.equals(ImmunityGroup.get_immune(group, IMMUNITY_DISEASE, 20), 9)
        Assert.equals(ImmunityGroup.get_immune(group, IMMUNITY_DISEASE, 5), 5)
        Assert.equals(ImmunityGroup.get_immune(group, 1, 20), 0)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.grant caps at the group size",
    "groups",
    function()
        local group = immunity_group(4, nil)

        ImmunityGroup.grant(group, "recovered", IMMUNITY_DISEASE, 10, 8)

        Assert.equals(group.recovered[IMMUNITY_DISEASE], 8)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.grant of nobody adds no entry",
    "groups",
    function()
        local group = ImmunityGroup.new()

        ImmunityGroup.grant(group, "recovered", IMMUNITY_DISEASE, 0, 10)

        Assert.is_table_empty(group.recovered)
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.wane takes some of the immunities away, never adds any",
    "groups",
    function()
        -- the time in which every immunity wanes with probability 0.5
        local rate = Diseases.values[IMMUNITY_DISEASE].immunity_waning_rate
        local delta_ticks = math.log(0.5) / math.log(1 - rate)

        for _ = 1, 20 do
            local group = immunity_group(5, nil)

            ImmunityGroup.wane(group, delta_ticks)

            Assert.less_than(group.recovered[IMMUNITY_DISEASE] or 0, 6)
        end
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.wane removes temporary immunity but keeps lifelong immunity",
    "groups",
    function()
        local group = immunity_group(10, 10)

        ImmunityGroup.wane(group, 100000)

        Assert.is_nil(group.recovered[IMMUNITY_DISEASE], "temporary immunity should wane")
        Assert.equals(group.vaccinated[IMMUNITY_DISEASE], 10, "lifelong immunity should never wane")
    end
)

Tirislib.Testing.add_test_case(
    "ImmunityGroup.wane drops immunities to diseases that grant none",
    "groups",
    function()
        local group = ImmunityGroup.new()
        group.recovered[1] = 5

        ImmunityGroup.wane(group, 1)

        Assert.is_nil(group.recovered[1])
    end
)

---------------------------------------------------------------------------------------------------
-- << make_sick_randomly >>

-- A disease category with only test diseases, so that balancing changes to the real categories
-- don't matter. Registered for the tests that use it.
local TEST_CATEGORY = "test-category"
local TEST_DISEASE = 99001
local TEST_DISEASE_2 = 99002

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
    "DiseaseGroup.make_sick_randomly sickens the given count and returns them as new cases",
    "groups",
    function()
        local group = DiseaseGroup.new(10)

        local new_cases = DiseaseGroup.make_sick_randomly(group, TEST_CATEGORY, 4)

        Assert.equals(new_cases, {[TEST_DISEASE] = 4})
        Assert.equals(group, {[HEALTHY] = 6, [TEST_DISEASE] = 4})
    end,
    add_test_category({[TEST_DISEASE] = 1}),
    remove_test_category
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.make_sick_randomly returns exactly the cases it added to the group",
    "groups",
    function()
        local group = DiseaseGroup.new(30)

        local new_cases = DiseaseGroup.make_sick_randomly(group, TEST_CATEGORY, 30)

        Assert.equals(Table.sum(new_cases), 30)
        for disease_id, count in pairs(new_cases) do
            Assert.equals(group[disease_id], count)
        end
    end,
    add_test_category({[TEST_DISEASE] = 1, [TEST_DISEASE_2] = 1}),
    remove_test_category
)

Tirislib.Testing.add_parameterized_test_case(
    "DiseaseGroup.make_sick_randomly with %s healthy people returns %s",
    "groups",
    {
        {2, {[TEST_DISEASE] = 2}, name = "fewer healthy people than rolled cases returns only the sickened"},
        {1, {[TEST_DISEASE] = 1}, name = "a single sickened person is a case"},
        {0, {}, name = "no healthy people returns no cases"},
    },
    function(healthy, expected)
        local group = DiseaseGroup.new(healthy)

        Assert.equals(DiseaseGroup.make_sick_randomly(group, TEST_CATEGORY, 5), expected)
    end,
    add_test_category({[TEST_DISEASE] = 1}),
    remove_test_category
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick_randomly returns no cases for the immune",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

        local new_cases = InhabitantGroup.make_sick_randomly(group, TEST_CATEGORY, 5)

        Assert.equals(new_cases, {})
        Assert.equals(group[EK.diseases][HEALTHY], 10)
    end,
    add_test_category({[IMMUNITY_DISEASE] = 1}),
    remove_test_category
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
    "DiseaseGroup.make_sick emits the people that actually fell sick with the cause",
    "groups",
    function()
        local group = DiseaseGroup.new(4)

        DiseaseGroup.make_sick(group, 1, 3, DiseasedCause.debug)
        DiseaseGroup.make_sick(group, 2, 5, DiseasedCause.debug)
        DiseaseGroup.make_sick(group, 3, 1, DiseasedCause.debug)

        Assert.equals(
            recorded[DomainEvent.diseased],
            {{1, 3, DiseasedCause.debug}, {2, 1, DiseasedCause.debug}},
            "only the last healthy person falls sick in the second call, nobody is left for the third"
        )
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick emits nothing when every healthy inhabitant is immune",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

        InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 5, DiseasedCause.debug)

        Assert.equals(recorded[DomainEvent.diseased], {})
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "make_sick_randomly emits the new cases with the cause of the disease category",
    "groups",
    function()
        DiseaseGroup.make_sick_randomly(DiseaseGroup.new(10), TEST_CATEGORY, 4)
        InhabitantGroup.make_sick_randomly(InhabitantGroup.new(TEST_CASTE, 10), TEST_CATEGORY, 2)

        Assert.equals(recorded[DomainEvent.diseased], {
            {TEST_DISEASE, 4, Diseases.disease_causes[TEST_CATEGORY]},
            {TEST_DISEASE, 2, Diseases.disease_causes[TEST_CATEGORY]}
        })
    end,
    function()
        add_test_category({[TEST_DISEASE] = 1})()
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
        DiseaseGroup.make_sick_randomly(DiseaseGroup.new(10), TEST_CATEGORY, 4, nil, DiseasedCause.infection)
        InhabitantGroup.make_sick_randomly(InhabitantGroup.new(TEST_CASTE, 10), TEST_CATEGORY, 2, nil, DiseasedCause.infection)

        Assert.equals(recorded[DomainEvent.diseased], {
            {TEST_DISEASE, 4, DiseasedCause.infection},
            {TEST_DISEASE, 2, DiseasedCause.infection}
        })
    end,
    function()
        add_test_category({[TEST_DISEASE] = 1})()
        start_recording()
    end,
    function()
        remove_test_category()
        stop_recording()
    end
)

Tirislib.Testing.add_test_case(
    "DiseaseGroup.cure emits the people that actually recovered with the cause",
    "groups",
    function()
        local group = DiseaseGroup.new(0)
        group[1] = 4
        group[2] = 1

        DiseaseGroup.cure(group, 1, 3, RecoveryCause.debug)
        DiseaseGroup.cure(group, 2, 5, RecoveryCause.debug)
        DiseaseGroup.cure(group, 1, 0, RecoveryCause.debug)

        Assert.equals(
            recorded[DomainEvent.recovered],
            {{1, 3, RecoveryCause.debug}, {2, 1, RecoveryCause.debug}},
            "only the one sick person recovers in the second call, nobody in the third"
        )
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_deceased emits the dead as illness deaths of the disease",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 10)

        InhabitantGroup.take_deceased(group, 1, 1, 1)
        InhabitantGroup.take_deceased(group, 3, 2, 1)
        InhabitantGroup.take_deceased(group, 3, 3, 0)

        Assert.equals(recorded[DomainEvent.died], {{1, DeathCause.illness, 1}, {3, DeathCause.illness, 2}}, "a lethality of 0 kills nobody")
    end,
    start_recording,
    stop_recording
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_natural_deaths emits the dead as natural deaths",
    "groups",
    function()
        local today = AgeGroup.current_day()
        local group = InhabitantGroup.new(Type.clockwork, 7)
        local onset = InhabitantGroup.get_frailty_onset(group)
        group[EK.ages] = {[today - onset - 20 * InhabitantsConstants.frailty_doubling] = 1, [today] = 6}

        InhabitantGroup.take_natural_deaths(group, Time.nauvis_day)
        InhabitantGroup.take_natural_deaths(group, Time.nauvis_day)

        Assert.equals(recorded[DomainEvent.died], {{1, DeathCause.natural}}, "the newly hatched survive")
    end,
    start_recording,
    stop_recording
)

---------------------------------------------------------------------------------------------------
-- << InhabitantGroup immunity tests >>

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick sickens nobody when every healthy inhabitant is immune",
    "groups",
    function()
        -- repeated, because a wrong susceptible count would only sicken someone now and then
        for _ = 1, 20 do
            local group = InhabitantGroup.new(TEST_CASTE, 10)
            ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

            local sickened = InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 5, DiseasedCause.debug)

            Assert.equals(sickened, 0)
            Assert.equals(group[EK.diseases][HEALTHY], 10)
        end
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick without immunities sickens like DiseaseGroup.make_sick",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        local sickened = InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 3, DiseasedCause.debug)

        Assert.equals(sickened, 3)
        Assert.equals(group[EK.diseases][IMMUNITY_DISEASE], 3)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "InhabitantGroup.make_sick with %s healthy of 3 sickens %s",
    "groups",
    {
        {1, 1, name = "a single healthy inhabitant can get sick"},
        {0, 0, name = "nobody healthy, nobody sickened"},
    },
    function(healthy, expected)
        local group = InhabitantGroup.new(TEST_CASTE, 3)
        DiseaseGroup.make_sick(group[EK.diseases], 1, 3 - healthy, DiseasedCause.debug)

        Assert.equals(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 1, DiseasedCause.debug), expected)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick respects a single immune inhabitant",
    "groups",
    function()
        for _ = 1, 20 do
            local group = InhabitantGroup.new(TEST_CASTE, 2)
            ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 1, 2)

            Assert.less_than(InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 2, DiseasedCause.debug), 2)
        end
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick lets a case hit an immune inhabitant with their share of the healthy",
    "groups",
    function()
        -- half of the healthy are immune: each of 2 cases hits a susceptible inhabitant half of the time
        local some_missed, some_hit = false, false
        for _ = 1, 50 do
            local group = InhabitantGroup.new(TEST_CASTE, 10)
            ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 5, 10)

            local sickened = InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 2, DiseasedCause.debug)
            Assert.less_than(sickened, 3)
            if sickened < 2 then some_missed = true end
            if sickened > 0 then some_hit = true end
        end

        -- 50 tries: missing either outcome is less likely than 1 in 10^15
        Assert.is_true(some_missed, "some cases should hit immune inhabitants")
        Assert.is_true(some_hit, "some cases should hit susceptible inhabitants")
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.make_sick never sickens more than the susceptible inhabitants",
    "groups",
    function()
        for _ = 1, 20 do
            local group = InhabitantGroup.new(TEST_CASTE, 10)
            ImmunityGroup.grant(group[EK.immunities], "vaccinated", IMMUNITY_DISEASE, 8, 10)

            local sickened = InhabitantGroup.make_sick(group, IMMUNITY_DISEASE, 10, DiseasedCause.debug)

            Assert.less_than(sickened, 3, "only 2 inhabitants are susceptible")
        end
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.merge and take carry the immunities",
    "groups",
    function()
        local lh = InhabitantGroup.new(TEST_CASTE, 10)
        local rh = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(rh[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

        InhabitantGroup.merge(lh, rh)
        Assert.equals(lh[EK.immunities].recovered[IMMUNITY_DISEASE], 10)
        Assert.is_table_empty(rh[EK.immunities].recovered)

        local taken = InhabitantGroup.take(lh, 10)
        Assert.equals(taken[EK.immunities].recovered[IMMUNITY_DISEASE], 5)
        Assert.equals(lh[EK.immunities].recovered[IMMUNITY_DISEASE], 5)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.take_specific subtracts the given immunities",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 6, 10)

        local taken = InhabitantGroup.take_specific(group, 2, nil, nil, nil, immunity_group(2, nil))

        Assert.equals(taken[EK.immunities].recovered[IMMUNITY_DISEASE], 2)
        Assert.equals(group[EK.immunities].recovered[IMMUNITY_DISEASE], 4)
    end
)

---------------------------------------------------------------------------------------------------
-- << vaccination >>

-- test-disease-immunity-2: like test-disease-immunity, for vaccines against two diseases
local IMMUNITY_DISEASE_2 = 99006

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_vaccinable counts the healthy inhabitants susceptible to one of the diseases",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        DiseaseGroup.make_sick(group[EK.diseases], 1, 2, DiseasedCause.debug)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 6, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE_2, 3, 10)

        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE}), 2)
        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE, IMMUNITY_DISEASE_2}), 5)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_vaccinable is 0 when everybody is immune",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

        Assert.equals(InhabitantGroup.get_vaccinable(group, {IMMUNITY_DISEASE}), 0)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate works for the last susceptible inhabitant",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 9, 10)

        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], 1)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.get_power_usage is the caste's demand per inhabitant",
    "groups",
    function()
        local group = InhabitantGroup.new(Type.clockwork, 4)

        Assert.equals(InhabitantGroup.get_power_usage(group), 4 * Castes.values[Type.clockwork].power_demand)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate grants one vaccinated immunity per dose",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)

        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE}))
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], 1)
        Assert.is_nil(group[EK.immunities].recovered[IMMUNITY_DISEASE])
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate refuses when nobody can use the dose",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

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

        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], 1)
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE_2], 1)
    end
)

Tirislib.Testing.add_test_case(
    "InhabitantGroup.vaccinate against two diseases still helps when one of them is covered",
    "groups",
    function()
        local group = InhabitantGroup.new(TEST_CASTE, 10)
        ImmunityGroup.grant(group[EK.immunities], "recovered", IMMUNITY_DISEASE, 10, 10)

        Assert.is_true(InhabitantGroup.vaccinate(group, {IMMUNITY_DISEASE, IMMUNITY_DISEASE_2}))
        Assert.equals(group[EK.immunities].vaccinated[IMMUNITY_DISEASE_2], 1)
        Assert.is_nil(group[EK.immunities].vaccinated[IMMUNITY_DISEASE], "nobody is susceptible to the covered disease")
    end
)

