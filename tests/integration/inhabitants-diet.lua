local EK = require("enums.entry-key")
local HappinessFactor = require("enums.happiness-factor")
local HappinessSummand = require("enums.happiness-summand")
local HealthFactor = require("enums.health-factor")
local HealthSummand = require("enums.health-summand")
local NutritionTag = require("enums.nutrition-tag")
local Type = require("enums.type")

local Castes = require("constants.castes")
local InhabitantsConstants = require("constants.inhabitants")
local Time = require("constants.time")

local Diet = require("domain.diet")

local Helpers = require("tests.integration.helpers")
local Inventories = require("classes.inventories")
local Inhabitants = require("classes.inhabitants")
local Assert = Tirislib.Testing.Assert

-- Checks that evaluate_diet and get_diet_info connect the house to the diet logic: foods from the
-- house chest reach Diet, the results land on the entry. The diet logic itself (which foods get
-- eaten, what they do) is unit tested in tests/controlstage/diet.lua.
--
-- All tests use dedicated test food items (defined in constants/food.lua, prototyped under
-- sosciencity-debug) so that balancing changes to real food values don't break behavior tests.
--
-- Test castes and their relevant taste preferences:
--   Clockwork  health-conscious  umami=favored   spicy=disliked
--   Ember      mixed             fruity=favored  salty=disliked
--   Orchid     foodie            fruity=favored  salty=disliked
--
-- Test food items:
--   test-food-fruity-carb         fruity   carb                    appeal 6
--   test-food-fruity-fat          fruity   fat                     appeal 6
--   test-food-neutral-protein-fat neutral  protein+fat             appeal 7
--   test-food-neutral-carb        neutral  carb                    appeal 5
--   test-food-salty-protein       salty    protein                 appeal 6   poisoning risk 0.6
--   test-food-spicy-alltags       spicy    protein+fat+carb        appeal 8
--   test-food-umami-carb          umami    carb                    appeal 5
--   test-food-umami-notag         umami    (none)                  appeal 5

local test_surface

local function setup()
    test_surface = Helpers.create_test_surface()
    storage.technologies["upbringing"] = 1
end

local function teardown()
    Helpers.clean_up()
end

--- Initialises summand/factor tables on the entry and runs evaluate_diet.
--- Returns happiness_summands, happiness_factors, health_summands, health_factors, sanity_summands.
local function run_evaluate_diet(house, delta_ticks)
    house[EK.happiness_summands] = {}
    house[EK.happiness_factors] = {}
    house[EK.health_summands] = {}
    house[EK.health_factors] = {}
    house[EK.sanity_summands] = {}
    house[EK.sanity_factors] = {}
    Inhabitants.evaluate_diet(house, delta_ticks)
    return house[EK.happiness_summands], house[EK.happiness_factors],
           house[EK.health_summands], house[EK.health_factors],
           house[EK.sanity_summands]
end

local tag_effects = InhabitantsConstants.nutrition_tag_effects
local full_tag_bonus = tag_effects[NutritionTag.carb_rich].health_bonus
    + tag_effects[NutritionTag.protein_rich].health_bonus
    + tag_effects[NutritionTag.fat_rich].health_bonus

local ember = Castes.values[Type.ember]

Tirislib.Testing.add_test_case(
    "evaluate_diet applies starvation factors when no food is available",
    "integration|integration.inhabitants",
    function()
        local house = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.ember, 5)

        local _, hf, _, thf, _ = run_evaluate_diet(house, Time.minute)

        Assert.equals(hf[HappinessFactor.hunger], InhabitantsConstants.starvation.happiness_factor,
            "hunger happiness factor should be applied with no food")
        Assert.equals(thf[HealthFactor.hunger], InhabitantsConstants.starvation.health_factor,
            "hunger health factor should be applied with no food")
        Assert.is_false(house[EK.has_food], "a house without food should not count as fed")
    end,
    setup,
    teardown
)

-- Ember mixed + test-food-fruity-carb (fruity/carb) + test-food-neutral-protein-fat (neutral/protein+fat).
-- Diet: [fruity-carb, neutral-protein-fat]. All 3 tags covered.

Tirislib.Testing.add_test_case(
    "evaluate_diet eats the food in the house chest and applies its effects to the house",
    "integration|integration.inhabitants",
    function()
        local house = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.ember, 5)
        local inventory = Inventories.get_chest_inventory(house)
        inventory.insert {name = "test-food-fruity-carb", count = 100}
        inventory.insert {name = "test-food-neutral-protein-fat", count = 100}

        local hs, hf, ths, _, _ = run_evaluate_diet(house, Time.minute)

        Assert.is_true(house[EK.has_food], "a house with plenty of food should count as fed")
        Assert.is_nil(hf[HappinessFactor.hunger], "a fed house should not starve")
        Assert.equals(ths[HealthSummand.nutrients], full_tag_bonus,
            "nutrients health should equal the sum of all tag bonuses when all three tags are covered")
        Assert.equals(hs[HappinessSummand.taste], Diet.soft_ceiling(1, ember.happiness_per_favored_food),
            "one favored food should give the taste bonus for one food")
    end,
    setup,
    teardown
)

Tirislib.Testing.add_test_case(
    "get_diet_info reports the diet and the taste sets of the foods in the house chest",
    "integration|integration.inhabitants",
    function()
        local house = Helpers.create_inhabited_house(test_surface, {0, 0}, Type.ember, 5)
        local inventory = Inventories.get_chest_inventory(house)
        inventory.insert {name = "test-food-fruity-carb", count = 100}        -- favored for Ember
        inventory.insert {name = "test-food-salty-protein", count = 100}      -- disliked for Ember
        inventory.insert {name = "test-food-neutral-protein-fat", count = 100}

        local info = Inhabitants.get_diet_info(house)

        Assert.equals(info.diet, {"test-food-fruity-carb", "test-food-neutral-protein-fat"})
        Assert.is_false(info.is_distress)
        Assert.is_false(info.no_food)
        Assert.equals(info.favored_set, {["test-food-fruity-carb"] = true})
        Assert.equals(info.disliked_set, {["test-food-salty-protein"] = true})
        Assert.equals(inventory.get_item_count("test-food-fruity-carb"), 100, "get_diet_info should not eat anything")
    end,
    setup,
    teardown
)
