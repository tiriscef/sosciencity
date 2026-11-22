local EK = require("enums.entry-key")

local Biology = require("constants.biology")
local Buildings = require("constants.buildings")

local Helpers = require("tests.integration.helpers")
local Entity = require("classes.entity")
local Inventories = require("classes.inventories")
local Register = require("classes.register")
local TreeTapping = require("classes.entities.tree-tapping")
local Assert = Tirislib.Testing.Assert

local test_surface

local TAPPABLE_RECIPE = "test-farming-perennial-tiriscefing-willow-wood"
local UNTAPPABLE_RECIPE = "test-farming-perennial-olive"

local thresholds = Biology.biomass_per_tap
local max_offered_taps = #thresholds

--- Creates a test farm growing the given recipe, updated once so it knows its species, with the given biomass.
local function create_farm(position, recipe_name, biomass)
    local entry = Helpers.create_and_register(test_surface, "test-farm", position)
    entry[EK.entity].set_recipe(recipe_name)
    Helpers.update_entry(entry)
    entry[EK.biomass] = biomass
    return entry
end

local function create_mature_farm(position, recipe_name)
    return create_farm(position, recipe_name or TAPPABLE_RECIPE, thresholds[max_offered_taps])
end

local function create_tapper(position)
    return Helpers.create_and_register(test_surface, "test-tree-tapper", position)
end

local function setup()
    test_surface = Helpers.create_test_surface()
end

local function teardown()
    Helpers.clean_up()
end

---------------------------------------------------------------------------------------------------
-- << Biology.get_tap_count >>

Tirislib.Testing.add_parameterized_test_case(
    "get_tap_count(%s) == %s",
    "integration|integration.tree-tapper",
    {
        {0, 0, name = "no biomass offers no taps"},
        {thresholds[1] - 1, 0, name = "just below the first threshold offers no taps"},
        {thresholds[1], 1, name = "the first threshold offers one tap"},
        {thresholds[2] - 1, 1, name = "just below the second threshold offers one tap"},
        {thresholds[max_offered_taps], max_offered_taps, name = "the last threshold offers all taps"},
        {thresholds[max_offered_taps] * 100, max_offered_taps, name = "more biomass doesn't offer more taps"}
    },
    function(biomass, expected)
        Assert.equals(Biology.get_tap_count(biomass), expected)
    end
)

---------------------------------------------------------------------------------------------------
-- << products >>

Tirislib.Testing.add_test_case(
    "Every tappable species is listed under the product it gives",
    "integration|integration.tree-tapper",
    function()
        local listed = 0
        for product, species_list in pairs(TreeTapping.species_by_product) do
            for _, species in pairs(species_list) do
                Assert.equals(Biology.flora[species].tapping.product, product)
                listed = listed + 1
            end
        end

        local tappable = 0
        for _, details in pairs(Biology.flora) do
            if details.tapping then
                tappable = tappable + 1
            end
        end
        Assert.equals(listed, tappable)
        Assert.equals(#TreeTapping.products, table_size(TreeTapping.species_by_product))
    end
)

---------------------------------------------------------------------------------------------------
-- << claiming >>

Tirislib.Testing.add_test_case(
    "Tree tapper claims the taps of a mature tappable farm",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local tapper = create_tapper({3, 0})

        Helpers.update_entry(tapper)

        local expected = math.min(max_offered_taps, Buildings.get(tapper).taps)
        Assert.equals(tapper[EK.taps][farm[EK.unit_number]], expected)
        Assert.equals(farm[EK.tapped_by][tapper[EK.unit_number]], expected)
        Assert.is_true(tapper[EK.active])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Tree tapper ignores farms growing an untappable species",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0}, UNTAPPABLE_RECIPE)
        local tapper = create_tapper({3, 0})

        Helpers.update_entry(tapper)

        Assert.is_table_empty(tapper[EK.taps])
        Assert.is_nil(farm[EK.tapped_by])
        Assert.is_false(tapper[EK.active])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Tree tapper doesn't tap young trees",
    "integration|integration.tree-tapper",
    function()
        local farm = create_farm({0, 0}, TAPPABLE_RECIPE, thresholds[1] - 1)
        local tapper = create_tapper({3, 0})

        Helpers.update_entry(tapper)

        Assert.is_table_empty(tapper[EK.taps])
        Assert.is_nil(farm[EK.tapped_by])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A second tapper only gets the taps the first one left",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local first = create_tapper({3, 0})
        local second = create_tapper({-3, 0})

        Helpers.update_entry(first)
        Helpers.update_entry(second)

        local first_taps = TreeTapping.count_taps(first[EK.taps])
        local second_taps = TreeTapping.count_taps(second[EK.taps])
        Assert.equals(first_taps + second_taps, math.min(max_offered_taps, 2 * Buildings.get(first).taps))
        Assert.equals(TreeTapping.count_taps(farm[EK.tapped_by]), first_taps + second_taps)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << releasing >>

Tirislib.Testing.add_test_case(
    "Forbidding a product releases the taps of the trees that give it",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local tapper = create_tapper({3, 0})
        Helpers.update_entry(tapper)
        Assert.not_nil(farm[EK.tapped_by], "precondition: the farm should be tapped")

        tapper[EK.tapping_permissions][Biology.flora[farm[EK.species]].tapping.product] = false
        Helpers.update_entry(tapper)

        Assert.is_table_empty(tapper[EK.taps])
        Assert.is_nil(farm[EK.tapped_by] and farm[EK.tapped_by][tapper[EK.unit_number]])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Changing the farm's species releases all taps",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local tapper = create_tapper({3, 0})
        Helpers.update_entry(tapper)
        Assert.not_nil(farm[EK.tapped_by], "precondition: the farm should be tapped")

        farm[EK.entity].set_recipe(UNTAPPABLE_RECIPE)
        Helpers.update_entry(farm)
        Assert.is_nil(farm[EK.tapped_by], "the farm should drop the taps")

        Helpers.update_entry(tapper)
        Assert.is_table_empty(tapper[EK.taps], "the tapper should drop the taps")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A farm drops the taps of a removed tapper",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local tapper = create_tapper({3, 0})
        Helpers.update_entry(tapper)
        Assert.not_nil(farm[EK.tapped_by], "precondition: the farm should be tapped")

        Helpers.destroy_entry(tapper)
        Helpers.update_entry(farm)

        Assert.is_nil(farm[EK.tapped_by])
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << output >>

Tirislib.Testing.add_test_case(
    "Tree tapper reports only the products its taps yield",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local tapper = create_tapper({3, 0})
        Assert.is_table_empty(TreeTapping.get_tapped_products(tapper))

        Helpers.update_entry(tapper)

        local tapped_product = Biology.flora[farm[EK.species]].tapping.product
        local products = TreeTapping.get_tapped_products(tapper)
        Assert.is_true(products[tapped_product])
        Assert.equals(table_size(products), 1)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "Tree tapper puts the tapped product into its inventory",
    "integration|integration.tree-tapper",
    function()
        local farm = create_mature_farm({0, 0})
        local tapper = create_tapper({3, 0})
        Helpers.update_entry(tapper)

        local taps = tapper[EK.taps][farm[EK.unit_number]]
        local tapping = Biology.flora[farm[EK.species]].tapping
        -- long enough for a few items; the first update already tapped for one tick
        local delta = math.ceil(3 / (taps * tapping.rate))
        Register.update_entry(tapper, tapper[EK.last_update] + delta)

        local expected = math.floor(taps * tapping.rate * (delta + 1))
        local inventory = Inventories.get_chest_inventory(tapper)
        Assert.equals(inventory.get_item_count(tapping.product), expected)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << custom status >>

Tirislib.Testing.add_test_case(
    "A tree tapper without workers names the missing workers in front of its taps",
    "integration|integration.tree-tapper",
    function()
        local tapper = Helpers.create_and_register(test_surface, "test-staffed-tree-tapper", {0, 0})

        Helpers.update_entry(tapper)

        local status = tapper[EK.entity].custom_status
        Assert.equals(status.diode, defines.entity_status_diode.red)
        Assert.equals(status.label[2], Entity.no_workers_status.label)
        Assert.equals(Entity.no_workers_status.label, {"sosciencity-custom-status.no-workers"},
            "building the status must not change the shared label")
    end,
    setup,
    teardown
)
