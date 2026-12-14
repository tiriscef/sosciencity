local DiseasedCause = require("enums.diseased-cause")
local EK = require("enums.entry-key")
local RecoveryCause = require("enums.recovery-cause")
local Type = require("enums.type")

local Helpers = require("tests.integration.helpers")
local DevMode = require("classes.dev-mode")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local DebugPins = require("classes.inhabitants.debug-pins")
local Inhabitants = require("classes.inhabitants")
local Assert = Tirislib.Testing.Assert

local test_surface
local HEALTHY = DiseaseGroup.HEALTHY
local original_is_active = DevMode.is_active

-- test-disease-oldest: lethality 1, see the test diseases in constants/diseases.lua
local LETHAL_DISEASE = 99007

local function setup()
    test_surface = Helpers.create_test_surface()
    storage.technologies["upbringing"] = 1
    storage.debug_pins = nil
end

local function teardown()
    DevMode.is_active = original_is_active
    storage.debug_pins = nil
    Helpers.clean_up()
end

--- The test environment always runs with sosciencity-debug, so dev mode is on. Stubs it off for the gate tests.
local function turn_dev_mode_off()
    DevMode.is_active = function()
        return false
    end
end

local function create_house(count)
    return Helpers.create_inhabited_house(test_surface, Helpers.next_position(), Type.clockwork, count)
end

local function count_sick(entry)
    return entry[EK.inhabitants] - entry[EK.diseases][HEALTHY]
end

---------------------------------------------------------------------------------------------------
-- << storing pins >>

Tirislib.Testing.add_test_case(
    "DebugPins.set removes the pins table of a house when its last pin is removed",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(1)
        DebugPins.set(entry, "happiness", 12)
        DebugPins.set(entry, "healthy", true)
        Assert.equals(DebugPins.get_pins(entry), {happiness = 12, healthy = true})

        DebugPins.set(entry, "happiness", nil)
        DebugPins.set(entry, "healthy", false)
        Assert.is_nil(entry[EK.debug_pins])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "DebugPins.pin_all sets every pin, with the default for missing values, and unpin_all removes them",
    "integration|integration.debug-pins",
    function()
        DebugPins.pin_all(nil, {health = 15})
        Assert.equals(
            storage.debug_pins,
            {
                happiness = DebugPins.default_value,
                health = 15,
                sanity = DebugPins.default_value,
                healthy = true,
                population = true
            }
        )

        DebugPins.unpin_all(nil)
        Assert.is_nil(storage.debug_pins)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << value pins >>

Tirislib.Testing.add_test_case(
    "Value pins hold happiness, health and sanity after a house update, the nominal values stay real",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        DebugPins.set(entry, "happiness", 42)
        DebugPins.set(entry, "health", 17)
        DebugPins.set(entry, "sanity", 3)

        Helpers.update_entry(entry)

        Assert.equals(entry[EK.happiness], 42)
        Assert.equals(entry[EK.health], 17)
        Assert.equals(entry[EK.sanity], 3)
        Assert.not_nil(entry[EK.happiness_summands], "the breakdown is still calculated")
        Assert.is_true(Inhabitants.get_nominal_happiness(entry) ~= 42, "the nominal value isn't pinned")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A partial pin leaves the other values to the simulation",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        entry[EK.happiness] = 1000
        DebugPins.set(entry, "sanity", 20)

        Helpers.update_entry(entry)

        Assert.equals(entry[EK.sanity], 20)
        Assert.less_than(entry[EK.happiness], 1000, "happiness converges as usual")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "City-wide pins apply to houses without their own pins",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        DebugPins.set(nil, "happiness", 33)

        Helpers.update_entry(entry)

        Assert.equals(entry[EK.happiness], 33)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A house's own pin wins over the city-wide pin of the same kind",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        DebugPins.set(nil, "happiness", 33)
        DebugPins.set(nil, "health", 21)
        DebugPins.set(entry, "happiness", 5)

        Helpers.update_entry(entry)

        Assert.equals(entry[EK.happiness], 5)
        Assert.equals(entry[EK.health], 21, "the city-wide pin still applies for the other kinds")
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << healthy pin >>

Tirislib.Testing.add_test_case(
    "The healthy pin cures existing cases on the house update",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        InhabitantGroup.make_sick(entry, LETHAL_DISEASE, 4, DiseasedCause.debug)
        DebugPins.set(entry, "healthy", true)

        Helpers.update_entry(entry)

        Assert.equals(count_sick(entry), 0)
        Assert.equals(entry[EK.inhabitants], 10, "curing by pin has no side effects")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "The healthy pin stops new disease cases",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        DebugPins.set(entry, "healthy", true)
        for category in pairs(entry[EK.disease_progress]) do
            entry[EK.disease_progress][category] = 0.99
        end
        -- abysmal conditions, so every category gains progress
        entry[EK.health] = 0
        entry[EK.sanity] = 0

        Inhabitants.update_diseases(entry, 100000)

        Assert.equals(count_sick(entry), 0)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << population pin >>

Tirislib.Testing.add_test_case(
    "The population pin keeps huwans alive through a lethal disease",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        DebugPins.set(entry, "population", true)
        InhabitantGroup.make_sick(entry, LETHAL_DISEASE, 4, DiseasedCause.debug)

        local cured = InhabitantGroup.cure(entry, LETHAL_DISEASE, 4, RecoveryCause.debug)
        Inhabitants.apply_cure_side_effects(entry, LETHAL_DISEASE, cured, false)

        Assert.equals(entry[EK.inhabitants], 10)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "The population pin keeps very old huwans from passing away",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        DebugPins.set(entry, "population", true)
        local today = AgeGroup.current_day()
        InhabitantGroup.redraw(entry, nil, nil, {[today - 10000] = 3, [today] = 7})

        Inhabitants.update_diseases(entry, 60)

        Assert.equals(entry[EK.inhabitants], 10)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << dev mode gate >>

Tirislib.Testing.add_test_case(
    "Pins have no effect while dev mode is off",
    "integration|integration.debug-pins",
    function()
        local entry = create_house(10)
        entry[EK.happiness] = 1000
        InhabitantGroup.make_sick(entry, LETHAL_DISEASE, 4, DiseasedCause.debug)
        DebugPins.pin_all(entry, {happiness = 1000})
        turn_dev_mode_off()

        Helpers.update_entry(entry)

        Assert.less_than(entry[EK.happiness], 1000, "the value pin doesn't hold")
        Assert.greater_than(count_sick(entry), 0, "the healthy pin doesn't cure")

        local cured = InhabitantGroup.cure(entry, LETHAL_DISEASE, 1, RecoveryCause.debug)
        local before = entry[EK.inhabitants]
        Inhabitants.apply_cure_side_effects(entry, LETHAL_DISEASE, cured, false)
        Assert.equals(entry[EK.inhabitants], before - 1, "the population pin doesn't save anyone")
    end,
    setup,
    teardown
)
