local EK = require("enums.entry-key")

local DrinkingWater = require("constants.drinking-water")
local Food = require("constants.food")

local Helpers = require("tests.integration.helpers")
local DevMode = require("classes.dev-mode")
local Dumpster = require("classes.entities.dumpster")
local Market = require("classes.entities.market")
local WaterDistributer = require("classes.entities.water-distributer")
local Inventories = require("classes.inventories")
local Register = require("classes.register")
local Assert = Tirislib.Testing.Assert

local test_surface
local original_is_active = DevMode.is_active

local function setup()
    test_surface = Helpers.create_test_surface()
end

local function teardown()
    DevMode.is_active = original_is_active
    Helpers.clean_up()
end

--- The test environment always runs with sosciencity-debug, so dev mode is on. Stubs it off for the gate tests.
local function turn_dev_mode_off()
    DevMode.is_active = function()
        return false
    end
end

--- Returns the names of two foods that exist as items.
local function get_two_foods()
    local names = {}
    for name in pairs(Food.values) do
        if prototypes.item[name] then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names[1], names[2]
end

--- Returns the names of two different drinking waters.
local function get_two_waters()
    local names = {}
    for name in pairs(DrinkingWater.values) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names[1], names[2]
end

local function create(name)
    return Helpers.create_and_register(test_surface, name, Helpers.next_position())
end

---------------------------------------------------------------------------------------------------
-- << market >>

Tirislib.Testing.add_test_case(
    "A market tops the foods it keeps stocked up to one stack and leaves the other foods alone",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-market")
        local stocked, other = get_two_foods()
        local inventory = Inventories.get_chest_inventory(entry)
        inventory.insert {name = stocked, count = 3}
        Market.set_debug_stocked(entry, stocked, true)

        Helpers.update_entry(entry)

        Assert.equals(inventory.get_item_count(stocked), prototypes.item[stocked].stack_size)
        Assert.equals(inventory.get_item_count(other), 0)
        Assert.not_nil(entry[EK.inventory_contents][stocked], "the cached contents include the new food")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A market removes what its stocked foods spoiled into",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-market")
        local food = get_two_foods()
        local spoil_result = prototypes.item[food].spoil_result
        Assert.not_nil(spoil_result, "the test needs a food that spoils")
        local inventory = Inventories.get_chest_inventory(entry)
        inventory.insert {name = spoil_result.name, count = 5}
        Market.set_debug_stocked(entry, food, true)

        Helpers.update_entry(entry)

        Assert.equals(inventory.get_item_count(spoil_result.name), 0)
        Assert.equals(inventory.get_item_count(food), prototypes.item[food].stack_size)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A market forgets its stocked foods table when the last food is unchecked",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-market")
        local food = get_two_foods()
        Market.set_debug_stocked(entry, food, true)
        Assert.is_true(Market.is_debug_stocked(entry, food))

        Market.set_debug_stocked(entry, food, false)

        Assert.is_false(Market.is_debug_stocked(entry, food))
        Assert.is_nil(entry[EK.debug_stocked_foods])
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A market doesn't stock anything while dev mode is off",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-market")
        local food = get_two_foods()
        Market.set_debug_stocked(entry, food, true)
        turn_dev_mode_off()

        Helpers.update_entry(entry)

        Assert.equals(Inventories.get_chest_inventory(entry).get_item_count(food), 0)
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << water distributer >>

Tirislib.Testing.add_test_case(
    "A water distributer fills itself to the brim with its debug water and provides it in the same update",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-water-distributer")
        local water = get_two_waters()
        WaterDistributer.set_debug_water(entry, water)

        Helpers.update_entry(entry)

        local entity = entry[EK.entity]
        Assert.equals(entity.get_fluid_count(water), entity.get_fluid_capacity(1))
        Assert.equals(entry[EK.water_name], water)
        Assert.equals(entry[EK.water_quality], DrinkingWater.values[water].healthiness)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A water distributer's debug water replaces the water it held",
    "integration|integration.debug-building-options",
    function()
        local entity = Helpers.create_unregistered(test_surface, "test-water-distributer", Helpers.next_position())
        local water, old_water = get_two_waters()
        entity.insert_fluid {name = old_water, amount = 100}
        local entry = Register.add(entity)
        WaterDistributer.set_debug_water(entry, water)

        Helpers.update_entry(entry)

        Assert.equals(entity.get_fluid_count(old_water), 0)
        Assert.equals(entry[EK.water_name], water)
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A water distributer doesn't fill itself while dev mode is off",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-water-distributer")
        local water = get_two_waters()
        WaterDistributer.set_debug_water(entry, water)
        turn_dev_mode_off()

        Helpers.update_entry(entry)

        Assert.equals(entry[EK.entity].get_fluid_count(water), 0)
        Assert.is_nil(entry[EK.water_name])
    end,
    setup,
    teardown
)

---------------------------------------------------------------------------------------------------
-- << trash site >>

Tirislib.Testing.add_test_case(
    "An emptying trash site deletes its contents on the update",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-dumpster")
        local inventory = Inventories.get_chest_inventory(entry)
        inventory.insert {name = "garbage", count = 20}
        Dumpster.set_debug_emptying(entry, true)

        Helpers.update_entry(entry)

        Assert.is_true(inventory.is_empty())
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "A trash site keeps its contents while dev mode is off",
    "integration|integration.debug-building-options",
    function()
        local entry = create("test-dumpster")
        local inventory = Inventories.get_chest_inventory(entry)
        inventory.insert {name = "garbage", count = 20}
        Dumpster.set_debug_emptying(entry, true)
        turn_dev_mode_off()

        Helpers.update_entry(entry)

        Assert.equals(inventory.get_item_count("garbage"), 20)
    end,
    setup,
    teardown
)
