local EK = require("enums.entry-key")
local PE = require("enums.performance-effect")

local Buildings = require("constants.buildings")

local Helpers = require("tests.integration.helpers")
local Apiary = require("classes.entities.apiary")
local Entity = require("classes.entity")
local Assert = Tirislib.Testing.Assert

local test_surface
local find_effect = Helpers.find_effect

local FLOWERING_RECIPE = "test-farming-annual-bell-pepper"

--- Creates a farm of the given prototype, with the given recipe set and updated once, so it knows its species
--- and is active.
local function create_farm(position, name, recipe_name)
    local entry = Helpers.create_and_register(test_surface, name or "test-farm", position)
    if recipe_name ~= false then
        entry[EK.entity].set_recipe(recipe_name or FLOWERING_RECIPE)
    end
    Helpers.update_entry(entry)
    return entry
end

local function create_apiary(position)
    local entry = Helpers.create_and_register(test_surface, "test-apiary", position)
    entry[EK.entity].set_recipe("apiary-honeycomb")
    return entry
end

--- The apiary's performance for the given forage, read from its constants.
local function expected_performance(apiary, forage)
    return math.min(1, forage / Buildings.get(apiary).forage_needed)
end

local function setup()
    test_surface = Helpers.create_test_surface()
end

local function teardown()
    Helpers.clean_up()
end

---------------------------------------------------------------------------------------------------
-- << forage >>

Tirislib.Testing.add_test_case(
    "An apiary without farms in range is inactive",
    "integration|integration.apiary",
    function()
        local apiary = create_apiary({0, 0})

        Helpers.update_entry(apiary)

        Assert.equals(Apiary.get_forage(apiary), 0)
        Assert.is_false(apiary[EK.active])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "An apiary without forage names the missing forage as its status",
    "integration|integration.apiary",
    function()
        local apiary = create_apiary({0, 0})

        Helpers.update_entry(apiary)

        local status = apiary[EK.entity].custom_status
        Assert.not_nil(status, "an idle apiary should have a custom status")
        Assert.equals(status.label[1], "sosciencity-custom-status.no-forage")
        Assert.equals(status.diode, defines.entity_status_diode.red)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "The missing forage status clears once a farm in range offers forage",
    "integration|integration.apiary",
    function()
        local apiary = create_apiary({3, 0})
        Helpers.update_entry(apiary)
        Assert.not_nil(apiary[EK.entity].custom_status)

        create_farm({0, 0})
        Helpers.update_entry(apiary)

        Assert.is_true(apiary[EK.active])
        Assert.is_nil(apiary[EK.entity].custom_status)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A working field in range gives the apiary its forage",
    "integration|integration.apiary",
    function()
        local farm = create_farm({0, 0})
        local apiary = create_apiary({3, 0})

        Helpers.update_entry(apiary)

        local forage = Buildings.get(farm).forage
        Assert.equals(Apiary.get_forage(apiary), forage)
        Assert.is_number_close(apiary[EK.performance], expected_performance(apiary, forage), 0.0001)
        Assert.is_true(apiary[EK.active])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Two apiaries share the forage of one field",
    "integration|integration.apiary",
    function()
        local farm = create_farm({0, 0})
        local first = create_apiary({3, 0})
        local second = create_apiary({-3, 0})

        Helpers.update_entry(first)
        Helpers.update_entry(second)

        local half = Buildings.get(farm).forage / 2
        Assert.is_number_close(Apiary.get_forage(first), half, 0.0001)
        Assert.is_number_close(Apiary.get_forage(second), half, 0.0001)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A closed farm offers its building's forage",
    "integration|integration.apiary",
    function()
        local farm = create_farm({0, 0}, "test-closed-farm")
        local apiary = create_apiary({3, 0})

        Helpers.update_entry(apiary)

        Assert.equals(Apiary.get_forage(apiary), Buildings.get(farm).forage)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A farm without forage, like a mushroom farm, offers none",
    "integration|integration.apiary",
    function()
        create_farm({0, 0}, "test-forageless-farm")
        local apiary = create_apiary({3, 0})

        Helpers.update_entry(apiary)

        Assert.equals(Apiary.get_forage(apiary), 0)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A field without a recipe offers no forage",
    "integration|integration.apiary",
    function()
        create_farm({0, 0}, nil, false)
        local apiary = create_apiary({3, 0})

        Helpers.update_entry(apiary)

        Assert.equals(Apiary.get_forage(apiary), 0)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << pollination >>

Tirislib.Testing.add_test_case(
    "A field next to an active apiary gets the pollination bonus",
    "integration|integration.apiary",
    function()
        local farm = create_farm({0, 0})
        local apiary = create_apiary({3, 0})
        Helpers.update_entry(apiary)
        Assert.is_true(apiary[EK.active], "precondition: the apiary should be active")

        Helpers.update_entry(farm)

        Assert.equals(Apiary.get_pollination_bonus(farm), Apiary.pollination)
        Assert.not_nil(find_effect(Entity.build_performance_report(farm), PE.pollination))
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A second apiary doesn't add to the pollination bonus",
    "integration|integration.apiary",
    function()
        local farm = create_farm({0, 0})
        local first = create_apiary({3, 0})
        local second = create_apiary({-3, 0})
        Helpers.update_entry(first)
        Helpers.update_entry(second)

        Assert.equals(Apiary.get_pollination_bonus(farm), Apiary.pollination)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "An inactive apiary doesn't pollinate",
    "integration|integration.apiary",
    function()
        local farm = create_farm({0, 0}, nil, false)
        local apiary = create_apiary({3, 0})
        Helpers.update_entry(apiary)
        Assert.is_false(apiary[EK.active], "precondition: the apiary should be inactive")

        Assert.equals(Apiary.get_pollination_bonus(farm), 0)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A closed farm is pollinated as well",
    "integration|integration.apiary",
    function()
        create_farm({0, 0})
        local closed_farm = create_farm({0, 4}, "test-closed-farm")
        local apiary = create_apiary({3, 0})
        Helpers.update_entry(apiary)
        Assert.is_true(apiary[EK.active], "precondition: the apiary should be active")

        Assert.equals(Apiary.get_pollination_bonus(closed_farm), Apiary.pollination)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A farm without forage isn't pollinated",
    "integration|integration.apiary",
    function()
        create_farm({0, 0})
        local forageless_farm = create_farm({0, 4}, "test-forageless-farm")
        local apiary = create_apiary({3, 0})
        Helpers.update_entry(apiary)
        Assert.is_true(apiary[EK.active], "precondition: the apiary should be active")

        Assert.equals(Apiary.get_pollination_bonus(forageless_farm), 0)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << the real prototype >>

Tirislib.Testing.add_test_case(
    "The forage sets the crafting speed of the real apiary",
    "integration|integration.apiary",
    function()
        -- the test-apiary has module slots and allowed effects, the real one has neither: this checks that the
        -- script's speed reaches the real machine
        local farm = create_farm({0, 0})
        local apiary = Helpers.create_and_register(test_surface, "apiary", {4, 0})

        Helpers.update_entry(apiary)

        local performance = expected_performance(apiary, Buildings.get(farm).forage)
        Assert.is_true(performance < 1, "precondition: one field shouldn't be enough forage")
        Assert.is_number_close(apiary[EK.entity].crafting_speed, performance, 0.01)
    end,
    setup,
    teardown
)
