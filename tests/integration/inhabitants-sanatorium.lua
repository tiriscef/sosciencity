local DiseasedCause = require("enums.diseased-cause")
local EK = require("enums.entry-key")
local MoveCause = require("enums.move-cause")
local RecoveryCause = require("enums.recovery-cause")
local Type = require("enums.type")

local InhabitantsConstants = require("constants.inhabitants")

local Helpers = require("tests.integration.helpers")
local HousingCore = require("classes.inhabitants.housing-core")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitant = require("domain.groups.inhabitant")
local Inhabitants = require("classes.inhabitants")
local Assert = Tirislib.Testing.Assert

local test_surface
local HEALTHY = DiseaseGroup.HEALTHY

-- Disease 1: treatable, no special facility required
-- Disease 7: is_treatable = false
local TREATABLE_DISEASE = 1
local UNTREATABLE_DISEASE = 7
local THRESHOLD = InhabitantsConstants.transport_eligibility_threshold
local RECOVERY_STAY = InhabitantsConstants.sanatorium_recovery_stay
local UNTREATABLE_GRACE = InhabitantsConstants.sanatorium_untreatable_grace
-- an update this long lets everyone move out who has no reason to stay
local LONG_ENOUGH = math.max(RECOVERY_STAY, UNTREATABLE_GRACE)

local function setup()
    test_surface = Helpers.create_test_surface()
    Helpers.reset_inhabitants_state()
    storage.technologies["upbringing"] = 1
end

local function teardown()
    Helpers.clean_up()
end

local function create_house(position, count)
    local entry = Helpers.create_inhabited_house(test_surface, position, Type.clockwork, count)
    entry[EK.has_food] = true
    entry[EK.has_water] = true
    for category in pairs(entry[EK.disease_progress]) do
        entry[EK.disease_progress][category] = 0
    end
    return entry
end

local function make_sick(entry, disease_id, count)
    InhabitantGroup.make_sick(entry, disease_id, count, DiseasedCause.debug)
    entry[EK.inhabitants] = entry[EK.inhabitants]
end

---------------------------------------------------------------------------------------------------
-- << transport eligibility: unclaimed tick accumulation >>

Tirislib.Testing.add_test_case(
    "Treatable unclaimed disease accumulates unclaimed ticks",
    "integration|integration.sanatorium",
    function()
        local entry = create_house({0, 0}, 10)
        make_sick(entry, TREATABLE_DISEASE, 3)

        Inhabitants.update_unclaimed_disease_ticks(entry, 100)

        local ticks = entry[EK.unclaimed_disease_ticks]
        Assert.not_nil(ticks, "unclaimed_disease_ticks should be set")
        Assert.not_nil(ticks[TREATABLE_DISEASE], "treatable disease should accumulate ticks")
        Assert.equals(ticks[TREATABLE_DISEASE], 100, "tick count should equal delta_ticks passed")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Untreatable disease does not accumulate unclaimed ticks",
    "integration|integration.sanatorium",
    function()
        local entry = create_house({0, 0}, 10)
        make_sick(entry, UNTREATABLE_DISEASE, 3)

        Inhabitants.update_unclaimed_disease_ticks(entry, THRESHOLD + 1)

        local ticks = entry[EK.unclaimed_disease_ticks]
        local unit_number = entry[EK.unit_number]
        local caste_id = entry[EK.type]

        Assert.is_nil(ticks, "untreatable disease should not create unclaimed_disease_ticks")
        Assert.is_nil(storage.transport_eligible_houses[caste_id][unit_number], "untreatable disease should not enter registry")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "House enters transport eligible registry after threshold",
    "integration|integration.sanatorium",
    function()
        local entry = create_house({0, 0}, 10)
        make_sick(entry, TREATABLE_DISEASE, 3)

        Inhabitants.update_unclaimed_disease_ticks(entry, THRESHOLD + 1)

        local unit_number = entry[EK.unit_number]
        local caste_id = entry[EK.type]
        Assert.not_nil(storage.transport_eligible_houses[caste_id][unit_number], "house should be in transport_eligible_houses after threshold")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "House does not enter transport eligible registry before threshold",
    "integration|integration.sanatorium",
    function()
        local entry = create_house({0, 0}, 10)
        make_sick(entry, TREATABLE_DISEASE, 3)

        Inhabitants.update_unclaimed_disease_ticks(entry, THRESHOLD - 1)

        local unit_number = entry[EK.unit_number]
        local caste_id = entry[EK.type]
        Assert.is_nil(storage.transport_eligible_houses[caste_id][unit_number], "house should not be in transport_eligible_houses before threshold")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Fully healthy house clears transport eligible registry entry",
    "integration|integration.sanatorium",
    function()
        local entry = create_house({0, 0}, 10)
        make_sick(entry, TREATABLE_DISEASE, 3)
        Inhabitants.update_unclaimed_disease_ticks(entry, THRESHOLD + 1)

        -- cure all disease
        InhabitantGroup.cure(entry, TREATABLE_DISEASE, 3, RecoveryCause.debug)
        Inhabitants.update_unclaimed_disease_ticks(entry, 1)

        local unit_number = entry[EK.unit_number]
        local caste_id = entry[EK.type]
        Assert.is_nil(storage.transport_eligible_houses[caste_id][unit_number], "fully healthy house should be removed from transport_eligible_houses")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << sanatorium: healthy inhabitant eviction >>

Tirislib.Testing.add_test_case(
    "Sanatorium evicts healthy inhabitants to non-sanatorium houses",
    "integration|integration.sanatorium",
    function()
        local destination = create_house({0, 0}, 10)
        local sanatorium = create_house({5, 0}, 10)
        sanatorium[EK.is_sanatorium] = true

        -- give sanatorium 5 healthy + 5 sick
        make_sick(sanatorium, TREATABLE_DISEASE, 5)
        local healthy_before = sanatorium[EK.diseases][HEALTHY]
        local dest_inhabitants_before = destination[EK.inhabitants]

        Inhabitants.update_sanatorium(sanatorium, LONG_ENOUGH)

        Assert.less_than(sanatorium[EK.diseases][HEALTHY], healthy_before, "sanatorium should have fewer healthy inhabitants after eviction")
        Assert.greater_than(destination[EK.inhabitants], dest_inhabitants_before, "destination house should have received evicted inhabitants")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium healthy inhabitants stay when no non-sanatorium space is available",
    "integration|integration.sanatorium",
    function()
        local full_house = create_house({0, 0}, 200) -- create_house uses test-house with 200 rooms, fill it
        -- fill it completely by adding more inhabitants
        local missing = 200 - full_house[EK.inhabitants]
        if missing > 0 then
            InhabitantGroup.merge(full_house, InhabitantGroup.new(full_house[EK.type], missing))
        end
        Inhabitants.update_free_space_status(full_house)

        local sanatorium = create_house({5, 0}, 5)
        sanatorium[EK.is_sanatorium] = true
        local healthy_before = sanatorium[EK.diseases][HEALTHY]

        Inhabitants.update_sanatorium(sanatorium, LONG_ENOUGH)

        Assert.equals(sanatorium[EK.diseases][HEALTHY], healthy_before, "healthy inhabitants should stay when no non-sanatorium house has free space")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium does not evict healthy inhabitants to other sanatoriums",
    "integration|integration.sanatorium",
    function()
        local other_sanatorium = create_house({0, 0}, 10)
        other_sanatorium[EK.is_sanatorium] = true
        local other_inhabitants_before = other_sanatorium[EK.inhabitants]

        local sanatorium = create_house({5, 0}, 10)
        sanatorium[EK.is_sanatorium] = true
        make_sick(sanatorium, TREATABLE_DISEASE, 5)

        Inhabitants.update_sanatorium(sanatorium, LONG_ENOUGH)

        Assert.equals(other_sanatorium[EK.inhabitants], other_inhabitants_before, "sanatorium should not evict to other sanatoriums")
    end,
    setup,
    teardown
)

--- Returns the people of the house with exactly the given diseases (a set).
local function people_with(entry, diseases)
    local ret = {}
    for _, inhabitant in pairs(entry[EK.people]) do
        if Tirislib.Tables.equal(Inhabitant.get_diseases(inhabitant) or {}, diseases) then
            ret[#ret + 1] = inhabitant
        end
    end
    return ret
end

Tirislib.Testing.add_test_case(
    "Sanatorium evicts patients without a disease it can treat, but keeps those with one",
    "integration|integration.sanatorium",
    function()
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        local destination = create_house({6, 0}, 10)
        local sanatorium = create_house({3, 0}, 6)
        sanatorium[EK.is_sanatorium] = true

        -- 4 with the treatable disease (one of them also with the untreatable one), 2 only with the untreatable one
        make_sick(sanatorium, TREATABLE_DISEASE, 4)
        local treatable_patients = people_with(sanatorium, {[TREATABLE_DISEASE] = true})
        local healthy = people_with(sanatorium, {})
        InhabitantGroup.make_people_sick(sanatorium, {treatable_patients[1], healthy[1], healthy[2]}, UNTREATABLE_DISEASE, DiseasedCause.debug)
        local dest_inhabitants_before = destination[EK.inhabitants]

        Inhabitants.update_sanatorium(sanatorium, LONG_ENOUGH)

        Assert.equals(sanatorium[EK.inhabitants], 4, "only the patients with a treatable disease should stay")
        Assert.equals(sanatorium[EK.diseases][TREATABLE_DISEASE], 4)
        Assert.equals(sanatorium[EK.diseases][UNTREATABLE_DISEASE], 1, "the one with both diseases should stay")
        Assert.equals(destination[EK.inhabitants], dest_inhabitants_before + 2)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
Tirislib.Testing.add_test_case(
    "Sanatorium keeps recovered inhabitants until the recovery stay is over",
    "integration|integration.sanatorium",
    function()
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        local destination = create_house({6, 0}, 10)
        local sanatorium = create_house({3, 0}, 6)
        sanatorium[EK.is_sanatorium] = true
        make_sick(sanatorium, TREATABLE_DISEASE, 4)

        Inhabitants.update_sanatorium(sanatorium, RECOVERY_STAY - 1)
        Assert.equals(sanatorium[EK.inhabitants], 6, "the healthy ones should still be there")

        Inhabitants.update_sanatorium(sanatorium, 1)
        Assert.equals(sanatorium[EK.inhabitants], 4, "the healthy ones should have moved out")
        Assert.equals(destination[EK.inhabitants], 12)
        Assert.is_nil(sanatorium[EK.eviction_ticks], "the timer should be gone with them")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium keeps patients during a short treatment stop and sends them away after a long one",
    "integration|integration.sanatorium",
    function()
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        local permissions = {}
        hospital_entity[EK.treatment_permissions] = permissions
        hospital_entity[EK.active] = true

        local destination = create_house({6, 0}, 10)
        local sanatorium = create_house({3, 0}, 4)
        sanatorium[EK.is_sanatorium] = true
        make_sick(sanatorium, TREATABLE_DISEASE, 4)

        permissions[TREATABLE_DISEASE] = false
        Inhabitants.update_sanatorium(sanatorium, UNTREATABLE_GRACE - 1)
        Assert.equals(sanatorium[EK.inhabitants], 4, "the patients should wait during the grace time")

        permissions[TREATABLE_DISEASE] = nil
        Inhabitants.update_sanatorium(sanatorium, 1)
        Assert.is_nil(sanatorium[EK.eviction_ticks], "treatable again: the timer should be gone")

        permissions[TREATABLE_DISEASE] = false
        Inhabitants.update_sanatorium(sanatorium, UNTREATABLE_GRACE - 1)
        Assert.equals(sanatorium[EK.inhabitants], 4, "the grace time should start again")

        Inhabitants.update_sanatorium(sanatorium, 1)
        Assert.equals(sanatorium[EK.inhabitants], 0, "after the grace time the patients should move on")
        Assert.equals(destination[EK.inhabitants], 14)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium starts the recovery stay again for the next recovered inhabitants",
    "integration|integration.sanatorium",
    function()
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        create_house({6, 0}, 10)
        local sanatorium = create_house({3, 0}, 6)
        sanatorium[EK.is_sanatorium] = true
        make_sick(sanatorium, TREATABLE_DISEASE, 4)

        Inhabitants.update_sanatorium(sanatorium, RECOVERY_STAY)
        Assert.equals(sanatorium[EK.inhabitants], 4, "the first healthy ones should have moved out")

        InhabitantGroup.cure(sanatorium, TREATABLE_DISEASE, 1, RecoveryCause.debug)
        Inhabitants.update_sanatorium(sanatorium, 1)
        Assert.equals(sanatorium[EK.inhabitants], 4, "the one who just recovered should stay")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Unflagging a sanatorium drops its eviction timers",
    "integration|integration.sanatorium",
    function()
        local sanatorium = create_house({3, 0}, 6)
        Inhabitants.set_sanatorium(sanatorium, true)
        Inhabitants.update_sanatorium(sanatorium, 1)
        Assert.not_nil(sanatorium[EK.eviction_ticks])

        Inhabitants.set_sanatorium(sanatorium, false)

        Assert.is_nil(sanatorium[EK.is_sanatorium])
        Assert.is_nil(sanatorium[EK.eviction_ticks])
    end,
    setup,
    teardown
)

-- << sanatorium: pulling transport-eligible sick inhabitants >>

Tirislib.Testing.add_test_case(
    "Sanatorium pulls a patient with a treatable disease together with their other disease",
    "integration|integration.sanatorium",
    function()
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        local sanatorium = create_house({3, 0}, 0)
        sanatorium[EK.is_sanatorium] = true

        -- one patient with both diseases, one only with the untreatable one
        local outpost = create_house({6, 0}, 10)
        make_sick(outpost, TREATABLE_DISEASE, 1)
        local patient = people_with(outpost, {[TREATABLE_DISEASE] = true})[1]
        local other = people_with(outpost, {})[1]
        InhabitantGroup.make_people_sick(outpost, {patient, other}, UNTREATABLE_DISEASE, DiseasedCause.debug)
        outpost[EK.unclaimed_disease_ticks] = {[TREATABLE_DISEASE] = THRESHOLD + 1}
        storage.transport_eligible_houses[outpost[EK.type]][outpost[EK.unit_number]] = true

        Inhabitants.update_sanatorium(sanatorium, 1)

        Assert.equals(sanatorium[EK.people], {patient}, "only the patient with the treatable disease should come")
        Assert.equals(sanatorium[EK.diseases][UNTREATABLE_DISEASE], 1, "they bring their other disease along")
        Assert.equals(outpost[EK.diseases][UNTREATABLE_DISEASE], 1)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium pulls transport-eligible sick inhabitants when hospital neighbor can treat",
    "integration|integration.sanatorium",
    function()
        -- hospital at center, sanatorium and outpost nearby
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        local sanatorium = create_house({3, 0}, 0)
        sanatorium[EK.is_sanatorium] = true

        local outpost = create_house({6, 0}, 10)
        make_sick(outpost, TREATABLE_DISEASE, 5)

        -- manually make outpost transport-eligible
        local caste_id = outpost[EK.type]
        outpost[EK.unclaimed_disease_ticks] = {[TREATABLE_DISEASE] = THRESHOLD + 1}
        storage.transport_eligible_houses[caste_id][outpost[EK.unit_number]] = true

        local sanatorium_inhabitants_before = sanatorium[EK.inhabitants]
        local outpost_sick_before = outpost[EK.diseases][TREATABLE_DISEASE]

        Inhabitants.update_sanatorium(sanatorium, 1)

        Assert.greater_than(sanatorium[EK.inhabitants], sanatorium_inhabitants_before, "sanatorium should have gained sick inhabitants")
        Assert.less_than(outpost[EK.diseases][TREATABLE_DISEASE] or 0, outpost_sick_before, "outpost should have fewer sick inhabitants after pull")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium with little free space pulls only as many patients as fit in",
    "integration|integration.sanatorium",
    function()
        local OTHER_TREATABLE_DISEASE = 99001 -- test-disease-simple

        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        -- one free place, the patients already there are sick so nobody gets evicted
        local sanatorium = create_house({3, 0}, 0)
        sanatorium[EK.is_sanatorium] = true
        local capacity = HousingCore.get_capacity(sanatorium)
        InhabitantGroup.merge(sanatorium, InhabitantGroup.new(sanatorium[EK.type], capacity - 1))
        make_sick(sanatorium, TREATABLE_DISEASE, capacity - 1)
        Inhabitants.update_free_space_status(sanatorium)

        -- two diseases with one case each, both would be rounded up to one patient
        local outpost = create_house({6, 0}, 10)
        make_sick(outpost, TREATABLE_DISEASE, 1)
        make_sick(outpost, OTHER_TREATABLE_DISEASE, 1)
        outpost[EK.unclaimed_disease_ticks] = {[TREATABLE_DISEASE] = THRESHOLD + 1, [OTHER_TREATABLE_DISEASE] = THRESHOLD + 1}
        storage.transport_eligible_houses[outpost[EK.type]][outpost[EK.unit_number]] = true

        Inhabitants.update_sanatorium(sanatorium, 1)

        Assert.equals(sanatorium[EK.inhabitants], capacity, "the sanatorium should be full")
        Assert.equals(outpost[EK.inhabitants], 9, "only one patient should have left the outpost")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium pulls the patients themselves, with their ages",
    "integration|integration.sanatorium",
    function()
        local hospital_entity = Helpers.create_and_register(test_surface, "test-hospital", {0, 0})
        hospital_entity[EK.treatment_permissions] = {}
        hospital_entity[EK.active] = true

        local sanatorium = create_house({3, 0}, 0)
        sanatorium[EK.is_sanatorium] = true

        local outpost = create_house({6, 0}, 10)
        local today = AgeGroup.current_day()
        InhabitantGroup.redraw(outpost, nil, nil, {[today - 100] = 7, [today] = 3})
        make_sick(outpost, TREATABLE_DISEASE, 3)
        local patients = {}
        local patient_ages = {}
        for _, inhabitant in pairs(outpost[EK.people]) do
            if Inhabitant.has_disease(inhabitant, TREATABLE_DISEASE) then
                patients[#patients + 1] = inhabitant
                local hatch_day = inhabitant[Inhabitant.HATCH_DAY]
                patient_ages[hatch_day] = (patient_ages[hatch_day] or 0) + 1
            end
        end

        outpost[EK.unclaimed_disease_ticks] = {[TREATABLE_DISEASE] = THRESHOLD + 1}
        storage.transport_eligible_houses[outpost[EK.type]][outpost[EK.unit_number]] = true

        Inhabitants.update_sanatorium(sanatorium, 1)

        Assert.equals(sanatorium[EK.inhabitants], 3, "all three patients should have been pulled")
        for _, inhabitant in pairs(patients) do
            Assert.contains(sanatorium[EK.people], inhabitant, "the patients themselves should have been pulled")
        end
        Assert.equals(sanatorium[EK.ages], patient_ages, "the patients should keep their ages")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Sanatorium does not pull when no hospital neighbor is present",
    "integration|integration.sanatorium",
    function()
        local sanatorium = create_house({0, 0}, 0)
        sanatorium[EK.is_sanatorium] = true

        local outpost = create_house({5, 0}, 10)
        make_sick(outpost, TREATABLE_DISEASE, 5)

        local caste_id = outpost[EK.type]
        outpost[EK.unclaimed_disease_ticks] = {[TREATABLE_DISEASE] = THRESHOLD + 1}
        storage.transport_eligible_houses[caste_id][outpost[EK.unit_number]] = true

        Inhabitants.update_sanatorium(sanatorium, 1)

        Assert.equals(sanatorium[EK.inhabitants], 0, "sanatorium without hospital neighbor should not pull sick inhabitants")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << distribution sort: sanatoriums last >>

Tirislib.Testing.add_test_case(
    "Normal distribution fills non-sanatorium houses before sanatoriums",
    "integration|integration.sanatorium",
    function()
        -- sanatorium has higher priority but should receive inhabitants last
        local normal_house = create_house({0, 0}, 0)
        normal_house[EK.housing_priority] = 1

        local sanatorium = create_house({5, 0}, 0)
        sanatorium[EK.is_sanatorium] = true
        sanatorium[EK.housing_priority] = 100

        Inhabitants.update_free_space_status(normal_house)
        Inhabitants.update_free_space_status(sanatorium)

        local immigrants = InhabitantGroup.new_immigrants(Type.clockwork, 5)
        Inhabitants.distribute(immigrants, false, MoveCause.immigration)

        Assert.greater_than(normal_house[EK.inhabitants], 0, "normal house should receive inhabitants despite lower priority than sanatorium")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Normal distribution fills sanatorium as last resort when no other space",
    "integration|integration.sanatorium",
    function()
        local sanatorium = create_house({0, 0}, 0)
        sanatorium[EK.is_sanatorium] = true
        Inhabitants.update_free_space_status(sanatorium)

        local immigrants = InhabitantGroup.new_immigrants(Type.clockwork, 5)
        Inhabitants.distribute(immigrants, false, MoveCause.immigration)

        Assert.greater_than(sanatorium[EK.inhabitants], 0, "sanatorium should accept inhabitants when it is the only available house")
    end,
    setup,
    teardown
)
