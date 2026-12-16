local DiseasedCause = require("enums.diseased-cause")
local EK = require("enums.entry-key")
local RecoveryCause = require("enums.recovery-cause")
local Type = require("enums.type")
local SubentityType = require("enums.subentity-type")

local Diseases = require("constants.diseases")

local Helpers = require("tests.integration.helpers")
local DiseaseGroup = require("domain.groups.disease-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitant = require("domain.groups.inhabitant")
local Inventories = require("classes.inventories")
local Inhabitants = require("classes.inhabitants")
local Assert = Tirislib.Testing.Assert

local test_surface

---------------------------------------------------------------------------------------------------
-- << disease group basics >>

Tirislib.Testing.add_test_case(
    "Making inhabitants sick reduces healthy count",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 20)
        local diseases = entry[EK.diseases]

        InhabitantGroup.make_sick(entry, 1, 5, DiseasedCause.debug)

        Assert.equals(diseases[DiseaseGroup.HEALTHY], 15, "healthy count should be 15 after sickening 5")
        Assert.equals(diseases[1], 5, "disease 1 count should be 5")
    end,
    function()
        test_surface = Helpers.create_test_surface()
        storage.technologies["upbringing"] = 1
    end,
    function()
        Helpers.clean_up()
    end
)

Tirislib.Testing.add_test_case(
    "Curing inhabitants restores healthy count",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 20)
        local diseases = entry[EK.diseases]

        InhabitantGroup.make_sick(entry, 1, 5, DiseasedCause.debug)
        InhabitantGroup.cure(entry, 1, 3, RecoveryCause.debug)

        Assert.equals(diseases[DiseaseGroup.HEALTHY], 18, "healthy count should be 18 after curing 3 of 5")
        Assert.equals(diseases[1], 2, "disease 1 count should be 2 after curing 3 of 5")
    end,
    function()
        test_surface = Helpers.create_test_surface()
        storage.technologies["upbringing"] = 1
    end,
    function()
        Helpers.clean_up()
    end
)

Tirislib.Testing.add_test_case(
    "get_nominal_health returns a number",
    "integration|integration.inhabitants",
    function()
        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 10)

        local health = Inhabitants.get_nominal_health(entry)
        Assert.not_nil(health, "get_nominal_health should return a value")
        Assert.equals(type(health), "number", "get_nominal_health should return a number")
    end,
    function()
        test_surface = Helpers.create_test_surface()
        storage.technologies["upbringing"] = 1
    end,
    function()
        Helpers.clean_up()
    end
)

---------------------------------------------------------------------------------------------------
-- << hospital >>

Tirislib.Testing.add_test_case(
    "Hospital claims slots for sick inhabitants",
    "integration|integration.inhabitants",
    function()
        local hospital_entry = Helpers.create_and_register(test_surface, "test-hospital-no-workforce", {0, 0})
        local house_entry = Helpers.create_inhabited_house(test_surface, {3, 0}, Type.plasma, 20)

        InhabitantGroup.make_sick(house_entry, 1, 3, DiseasedCause.debug)

        -- stock the hospital with enough cure items for disease 1 so the claim can proceed
        local inventory = Inventories.get_chest_inventory(hospital_entry)
        for item_name, count in pairs(Diseases.values[1].cure_items) do
            inventory.insert({name = item_name, count = count})
        end

        Helpers.update_entry(hospital_entry)

        Assert.greater_than(#hospital_entry[EK.slots], 0, "hospital should have claimed slots for sick inhabitants")
    end,
    function()
        test_surface = Helpers.create_test_surface()
        storage.technologies["upbringing"] = 1
        storage.technologies["plasma-caste"] = 1
    end,
    function()
        Helpers.clean_up()
    end
)

---------------------------------------------------------------------------------------------------
-- << multiple diseases >>

Tirislib.Testing.add_test_case(
    "Disease group tracks multiple diseases independently",
    "integration|integration.inhabitants",
    function()
        storage.technologies["upbringing"] = 1

        local entry = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.clockwork, 20)
        local diseases = entry[EK.diseases]

        -- make 3 sick with disease 1 and 2 sick with disease 2
        InhabitantGroup.make_sick(entry, 1, 3, DiseasedCause.debug)
        InhabitantGroup.make_sick(entry, 2, 2, DiseasedCause.debug)

        -- disease 2 can also hit someone who has disease 1 already
        local sick = InhabitantGroup.count_matching(entry, function(inhabitant)
            return not Inhabitant.is_healthy(inhabitant)
        end)
        Assert.equals(diseases[DiseaseGroup.HEALTHY], 20 - sick, "healthy should be everyone who isn't sick")
        Assert.greater_than(sick, 2, "at least the 3 with disease 1 are sick")
        Assert.less_than(sick, 6, "at most 5 are sick")
        Assert.equals(diseases[1], 3, "disease 1 count should be 3")
        Assert.equals(diseases[2], 2, "disease 2 count should be 2")

        -- cure all of disease 1
        InhabitantGroup.cure(entry, 1, 3, RecoveryCause.debug)

        Assert.is_nil(diseases[1], "disease 1 should be nil after full cure")
        Assert.equals(diseases[2], 2, "disease 2 should still be 2")
        Assert.equals(diseases[DiseaseGroup.HEALTHY], 18, "healthy should be 18 after curing disease 1")
    end,
    function()
        test_surface = Helpers.create_test_surface()
        storage.technologies["upbringing"] = 1
    end,
    function()
        Helpers.clean_up()
    end
)
