local EK = require("enums.entry-key")
local PE = require("enums.performance-effect")
local PK = require("enums.performance-key")

local Helpers = require("tests.integration.helpers")
local Biology = require("constants.biology")
local Farm = require("classes.entities.farm")
local Entity = require("classes.entity")
local Register = require("classes.register")
local Assert = Tirislib.Testing.Assert

local test_surface
local find_effect = Helpers.find_effect

--- Create a test farm at the given position with an optional recipe set on the entity.
local function create_farm(position, recipe_name)
    local entry = Helpers.create_and_register(test_surface, "test-farm", position)
    if recipe_name then
        entry[EK.entity].set_recipe(recipe_name)
    end
    return entry
end

local function setup_surface()
    test_surface = Helpers.create_test_surface()
end

local function clean_up()
    Helpers.clean_up()
end

---------------------------------------------------------------------------------------------------
-- << Farm.biomass_to_productivity >>

Tirislib.Testing.add_test_case(
    "biomass_to_productivity returns 0 without biomass",
    "integration|integration.farm",
    function()
        Assert.equals(Farm.biomass_to_productivity(0), 0)
    end
)

Tirislib.Testing.add_test_case(
    "biomass_to_productivity reaches the breakpoint bonus at the breakpoint",
    "integration|integration.farm",
    function()
        Assert.equals(Farm.biomass_to_productivity(Biology.biomass_breakpoint + 1), Biology.biomass_bonus_at_breakpoint)
    end
)

Tirislib.Testing.add_test_case(
    "biomass_to_productivity grows by the slow slope per doubling after the breakpoint",
    "integration|integration.farm",
    function()
        Assert.equals(
            Farm.biomass_to_productivity(2 * Biology.biomass_breakpoint + 1),
            Biology.biomass_bonus_at_breakpoint + Biology.biomass_bonus_per_doubling_after
        )
    end
)

Tirislib.Testing.add_test_case(
    "biomass_to_productivity never decreases",
    "integration|integration.farm",
    function()
        local previous = 0
        for biomass = 0, 4 * Biology.biomass_breakpoint, 500 do
            local result = Farm.biomass_to_productivity(biomass)
            Assert.is_integer(result)
            Assert.is_false(result < previous, "bonus decreased at biomass " .. biomass)
            previous = result
        end
    end
)

---------------------------------------------------------------------------------------------------
-- << Entity.effective_slots >>

Tirislib.Testing.add_test_case(
    "Entity.effective_slots returns max at full performance",
    "integration|integration.farm",
    function()
        Assert.equals(Entity.effective_slots(1.0, 5), 5)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.effective_slots returns 0 at zero performance",
    "integration|integration.farm",
    function()
        Assert.equals(Entity.effective_slots(0.0, 5), 0)
    end
)

Tirislib.Testing.add_test_case(
    "Entity.effective_slots scales linearly in 10% steps",
    "integration|integration.farm",
    function()
        Assert.equals(Entity.effective_slots(0.5, 10), 5)
    end
)

---------------------------------------------------------------------------------------------------
-- << farm creation >>

Tirislib.Testing.add_test_case(
    "Farm creation initializes plant care modes and report builder is available",
    "integration|integration.farm",
    function()
        local entry = create_farm({0, 0})

        Assert.not_nil(Entity.build_performance_report(entry), "farm should have a performance report builder")
        Assert.is_true(entry[EK.humus_mode], "humus_mode defaults to true on a plant-care farm")
        Assert.is_true(entry[EK.pruning_mode], "pruning_mode defaults to true on a plant-care farm")
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << farm update: baseline factors >>

Tirislib.Testing.add_test_case(
    "Farm update populates baseline workforce, happiness and caste effects",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.not_nil(find_effect(report, PE.workforce), "workforce effect missing")
        Assert.not_nil(find_effect(report, PE.worker_happiness), "worker_happiness effect missing")
        Assert.not_nil(find_effect(report, PE.orchid_caste_bonus), "orchid_caste_bonus effect missing")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Farm update tracks species name from current recipe",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        Register.update_entry(farm, game.tick + 100)

        Assert.equals(farm[EK.species], "bell-pepper")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Changing species resets biomass to 0",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-perennial-olive")
        Register.update_entry(farm, game.tick + 1)
        farm[EK.biomass] = 50000

        farm[EK.entity].set_recipe("test-farming-annual-bell-pepper")
        Register.update_entry(farm, game.tick + 100)

        Assert.equals(farm[EK.species], "bell-pepper")
        Assert.equals(farm[EK.biomass], 0)
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << humus fertilization >>

Tirislib.Testing.add_test_case(
    "Farm with humus_mode disabled records no humus_fertilization effect",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        farm[EK.humus_mode] = false

        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.is_nil(find_effect(report, PE.humus_fertilization))
        Assert.is_nil(farm[EK.humus_bonus])
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Farm consumes humus from neighbor station and records humus_fertilization effect",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        local station = Helpers.create_and_register(test_surface, "test-fertilization-station", {3, 0})
        station[EK.humus_stored] = 50

        Register.update_entry(station, game.tick + 1)
        Assert.is_true(station[EK.active], "station should mark itself active")

        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.not_nil(find_effect(report, PE.humus_fertilization))
        Assert.less_than(station[EK.humus_stored], 50, "humus should have been drawn from the station")
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << pruning >>

Tirislib.Testing.add_test_case(
    "Pruning station claims neighbor farm with pruning_mode on",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        local station = Helpers.create_and_register(test_surface, "test-pruning-station", {3, 0})

        Register.update_entry(station, game.tick + 1)

        Assert.equals(farm[EK.pruned_by], station[EK.unit_number])
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Pruning station does not claim farm with pruning_mode off",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        farm[EK.pruning_mode] = false
        local station = Helpers.create_and_register(test_surface, "test-pruning-station", {3, 0})

        Register.update_entry(station, game.tick + 1)

        Assert.is_nil(farm[EK.pruned_by])
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Claimed farm records pruning productivity effect",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        local station = Helpers.create_and_register(test_surface, "test-pruning-station", {3, 0})
        Register.update_entry(station, game.tick + 1)

        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.not_nil(find_effect(report, PE.pruning))
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Disabling pruning_mode releases the station's claim on next farm update",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        local station = Helpers.create_and_register(test_surface, "test-pruning-station", {3, 0})
        Register.update_entry(station, game.tick + 1)
        Assert.not_nil(farm[EK.pruned_by], "precondition: claim should be in place")

        farm[EK.pruning_mode] = false
        Register.update_entry(farm, game.tick + 100)

        Assert.is_nil(farm[EK.pruned_by])
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << biomass productivity >>

Tirislib.Testing.add_test_case(
    "Persistent crop above biomass threshold records biomass productivity effect",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-perennial-olive")
        -- first update locks in the species; otherwise the next update would treat
        -- this as a species change and reset biomass back to 0
        Register.update_entry(farm, game.tick + 1)
        farm[EK.biomass] = 100000

        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.not_nil(find_effect(report, PE.biomass))
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Persistent crop without biomass records no biomass effect",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-perennial-olive")
        Register.update_entry(farm, game.tick + 1)
        farm[EK.biomass] = 0

        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.is_nil(find_effect(report, PE.biomass))
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Non-persistent crop never records biomass effect",
    "integration|integration.farm",
    function()
        local farm = create_farm({0, 0}, "test-farming-annual-bell-pepper")
        -- biomass field still gets set but the productivity factor should never appear
        farm[EK.biomass] = 100000

        Register.update_entry(farm, game.tick + 100)

        local report = Entity.build_performance_report(farm)
        Assert.is_nil(find_effect(report, PE.biomass))
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << custom status >>

Tirislib.Testing.add_test_case(
    "A farm without workers names the missing workers",
    "integration|integration.farm",
    function()
        local entry = Helpers.create_and_register(test_surface, "test-staffed-farm", {0, 0})
        entry[EK.entity].set_recipe("test-farming-annual-bell-pepper")

        Helpers.update_entry(entry)

        Assert.is_false(entry[EK.active])
        Assert.equals(entry[EK.entity].custom_status.label[1], "sosciencity-custom-status.no-workers")
    end,
    setup_surface,
    clean_up
)
