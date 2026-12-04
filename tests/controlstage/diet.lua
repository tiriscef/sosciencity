-- [pure] Needs no game: requires only enums, constants, domain and tirislib (hooks/check_architecture.py).
local Assert = Tirislib.Testing.Assert

local EatingBehavior = require("enums.eating-behavior")
local EK = require("enums.entry-key")
local HappinessFactor = require("enums.happiness-factor")
local HappinessSummand = require("enums.happiness-summand")
local HealthFactor = require("enums.health-factor")
local HealthSummand = require("enums.health-summand")
local NutritionTag = require("enums.nutrition-tag")
local SanitySummand = require("enums.sanity-summand")
local Taste = require("enums.taste")
local WarningType = require("enums.warning-type")

local InhabitantsConstants = require("constants.inhabitants")

local Diet = require("domain.diet")

-- Unit tests for the pure diet logic. Foods and castes are defined here instead of taken from
-- the constants, so balancing changes don't break them. Only the nutrition tag effects, the
-- starvation factors and the diet constants (InhabitantsConstants.diet) come from the constants.

local PROTEIN = NutritionTag.protein_rich
local FAT = NutritionTag.fat_rich
local CARB = NutritionTag.carb_rich

local function food(taste, tags, appeal, group, extra)
    local definition = {
        taste_category = taste,
        nutrition_tags = Tirislib.Tables.to_lookup(tags),
        appeal = appeal,
        group = group,
        healthiness = 5,
        poisoning_risk = 0,
        serving_size = 1
    }
    for key, value in pairs(extra or {}) do
        definition[key] = value
    end
    return definition
end

local foods = {
    fruity_carb = food(Taste.fruity, {CARB}, 6, "a"),
    fruity_fat = food(Taste.fruity, {FAT}, 6, "b"),
    neutral_protein_fat = food(Taste.neutral, {PROTEIN, FAT}, 7, "c"),
    neutral_carb = food(Taste.neutral, {CARB}, 5, "d"),
    salty_protein = food(Taste.salty, {PROTEIN}, 6, "e", {poisoning_risk = 0.6}),
    spicy_alltags = food(Taste.spicy, {PROTEIN, FAT, CARB}, 8, "f", {healthiness = 9}),
    umami_carb = food(Taste.umami, {CARB}, 5, "g"),
    umami_notag = food(Taste.umami, {}, 5, "h"),
    neutral_huwan_nutrients = food(
        Taste.neutral, {NutritionTag.lucidin_rich, NutritionTag.purpurin_rich, NutritionTag.ovolin_rich}, 5, "i"
    ),
    salty_low_appeal = food(Taste.salty, {}, 2, "j"),
    salty_mid_appeal = food(Taste.salty, {}, 5, "m"),
    salty_high_appeal = food(Taste.salty, {}, 9, "k"),
    neutral_high_appeal = food(Taste.neutral, {}, 9, "l"),
    neutral_low_appeal = food(Taste.neutral, {}, 3, "n"),
    spicy_notag = food(Taste.spicy, {}, 4, "o"),
    salty_fat = food(Taste.salty, {FAT}, 4, "p"),
    umami_carb_healthy = food(Taste.umami, {CARB}, 4, "q", {healthiness = 8}),
    neutral_protein_plain = food(Taste.neutral, {PROTEIN}, 4, "r"),
    neutral_protein_appealing = food(Taste.neutral, {PROTEIN}, 8, "s")
}

local diet_constants = InhabitantsConstants.diet

--- Returns the test foods plus the given extra ones.
local function with_foods(extra)
    local result = Tirislib.Tables.copy(foods)
    for name, definition in pairs(extra) do
        result[name] = definition
    end
    return result
end

-- health-conscious: umami favored, spicy disliked
local health_conscious = {
    eating_behavior = EatingBehavior.health_conscious,
    favored_taste = Taste.umami,
    least_favored_taste = Taste.spicy,
    minimum_food_count = 1,
    happiness_per_favored_food = 0,
    happiness_per_disliked_food = -1,
    essential_nutrition_tags = {PROTEIN, FAT, CARB},
    happiness_per_nutrition_tag = 1,
    happiness_per_missing_food = -1,
    happiness_per_extra_food_group = 0,
    food_distress_factor = 0.8
}

-- mixed: fruity favored, salty disliked
local mixed = {
    eating_behavior = EatingBehavior.mixed,
    favored_taste = Taste.fruity,
    least_favored_taste = Taste.salty,
    minimum_food_count = 3,
    happiness_per_favored_food = 1.5,
    happiness_per_disliked_food = -2,
    essential_nutrition_tags = {PROTEIN, FAT, CARB},
    happiness_per_nutrition_tag = 0.5,
    happiness_per_missing_food = -2,
    happiness_per_extra_food_group = 0.5,
    food_distress_factor = 0.75
}

-- foodie: fruity favored, salty disliked
local foodie = {
    eating_behavior = EatingBehavior.foodie,
    favored_taste = Taste.fruity,
    least_favored_taste = Taste.salty,
    minimum_food_count = 5,
    happiness_per_favored_food = 1,
    happiness_per_disliked_food = 0,
    essential_nutrition_tags = {PROTEIN, FAT, CARB},
    happiness_per_nutrition_tag = 0,
    happiness_per_missing_food = -3,
    happiness_per_extra_food_group = 0.5,
    food_distress_factor = 0.7
}

--- Returns a copy of the caste with the given fields replaced.
local function with(caste, changes)
    local copy = Tirislib.Tables.copy(caste)
    for key, value in pairs(changes) do
        copy[key] = value
    end
    return copy
end

--- Chooses the diet from the available foods and applies its effects to a fresh target.
--- @return table target, DietChoice choice, WarningType|nil warning
local function evaluate(caste, available)
    local choice = Diet.choose(caste, available, foods)
    local target = {
        [EK.happiness_summands] = {},
        [EK.happiness_factors] = {},
        [EK.health_summands] = {},
        [EK.health_factors] = {},
        [EK.sanity_summands] = {}
    }
    local warning = Diet.apply_effects(target, choice, caste, foods)
    return target, choice, warning
end

local tag_effects = InhabitantsConstants.nutrition_tag_effects
local carb_bonus = tag_effects[CARB].health_bonus
local protein_bonus = tag_effects[PROTEIN].health_bonus
local fat_bonus = tag_effects[FAT].health_bonus
local protein_malus = tag_effects[PROTEIN].health_malus
local fat_malus = tag_effects[FAT].health_malus
local full_tag_bonus = carb_bonus + protein_bonus + fat_bonus

local GROUP = "inhabitants|inhabitants.diet"

---------------------------------------------------------------------------------------------------
-- << serving sizes >>

Tirislib.Testing.add_parameterized_test_case(
    "Diet serving size %s is filling: %s, small: %s",
    GROUP,
    {
        {diet_constants.filling_serving_size + 1, true, false, name = "above the filling threshold"},
        {diet_constants.filling_serving_size, true, false, name = "at the filling threshold"},
        {diet_constants.filling_serving_size - 0.01, false, false, name = "just below the filling threshold"},
        {1, false, false, name = "default serving size"},
        {diet_constants.small_serving_size + 0.01, false, false, name = "just above the small threshold"},
        {diet_constants.small_serving_size, false, true, name = "at the small threshold"},
        {0, false, true, name = "zero"}
    },
    function(serving_size, filling, small)
        local definition = food(Taste.neutral, {}, 5, "x", {serving_size = serving_size})

        Assert.equals(Diet.is_filling(definition), filling)
        Assert.equals(Diet.is_small_serving(definition), small)
    end
)

---------------------------------------------------------------------------------------------------
-- << no food >>

Tirislib.Testing.add_parameterized_test_case(
    "Diet.choose returns an empty regular diet without food for %s",
    GROUP,
    {
        {health_conscious, name = "health-conscious"},
        {mixed, name = "mixed"},
        {foodie, name = "foodie"}
    },
    function(caste)
        local choice = Diet.choose(caste, {}, foods)

        Assert.equals(choice.diet, {})
        Assert.is_false(choice.is_distress, "no food at all is starvation, not distress")
    end
)

Tirislib.Testing.add_test_case(
    "Diet.apply_effects applies starvation and asks for the no-food warning when the diet is empty",
    GROUP,
    function()
        local target, _, warning = evaluate(mixed, {})

        Assert.equals(target[EK.happiness_factors][HappinessFactor.hunger],
            InhabitantsConstants.starvation.happiness_factor)
        Assert.equals(target[EK.health_factors][HealthFactor.hunger],
            InhabitantsConstants.starvation.health_factor)
        Assert.equals(warning, WarningType.no_food)
        Assert.equals(target[EK.food_poisoning_risk], 0, "without food there should be no poisoning risk")
        Assert.equals(target[EK.conception_rate_factor], 1)
    end
)

---------------------------------------------------------------------------------------------------
-- << taste classification >>

Tirislib.Testing.add_test_case(
    "Diet.choose classifies the available foods by the caste's tastes",
    GROUP,
    function()
        local choice = Diet.choose(mixed, {"fruity_carb", "neutral_carb", "salty_protein", "spicy_alltags"}, foods)

        Assert.equals(choice.favored, {"fruity_carb"})
        Assert.equals(choice.neutral, {"neutral_carb", "spicy_alltags"}, "tastes the caste has no opinion on are neutral")
        Assert.equals(choice.disliked, {"salty_protein"})
    end
)

---------------------------------------------------------------------------------------------------
-- << mixed behavior >>

Tirislib.Testing.add_test_case(
    "Diet mixed eater with one tag covered gets that bonus and the maluses of the missing essential tags",
    GROUP,
    function()
        local target = evaluate(mixed, {"fruity_carb"})

        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], carb_bonus + protein_malus + fat_malus)
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater gets happiness_per_favored_food per favored food, with a soft ceiling",
    GROUP,
    function()
        local target = evaluate(mixed, {"fruity_carb"})

        Assert.equals(target[EK.happiness_summands][HappinessSummand.taste],
            Diet.soft_ceiling(1, mixed.happiness_per_favored_food))
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater with all tags covered gets every tag bonus",
    GROUP,
    function()
        local target, choice = evaluate(mixed, {"fruity_carb", "neutral_protein_fat"})

        Assert.equals(choice.diet, {"fruity_carb", "neutral_protein_fat"})
        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], full_tag_bonus)
        Assert.equals(target[EK.happiness_summands][HappinessSummand.nutrition_tags],
            3 * mixed.happiness_per_nutrition_tag)
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater eats disliked food only when it covers a missing essential tag",
    GROUP,
    function()
        local target, choice = evaluate(mixed, {"fruity_carb", "neutral_carb", "salty_protein", "salty_low_appeal"})

        Assert.contains(choice.diet, "salty_protein", "the disliked food is the only protein source")
        Assert.is_false(Tirislib.Tables.contains(choice.diet, "salty_low_appeal"), "a disliked food without a tag is skipped")
        Assert.equals(choice.disliked_count, 1)
        Assert.equals(target[EK.happiness_summands][HappinessSummand.disliked_food], mixed.happiness_per_disliked_food)
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater adds the neutral foods that improve its top 3 appeal",
    GROUP,
    function()
        -- fruity_carb (6) + neutral_protein_fat (7) cover all tags. neutral_high_appeal (9) improves the top 3,
        -- neutral_carb (5) doesn't beat the third best (6).
        local target, choice = evaluate(mixed, {"fruity_carb", "neutral_protein_fat", "neutral_carb", "neutral_high_appeal"})

        Assert.equals(choice.diet, {"fruity_carb", "neutral_protein_fat", "neutral_high_appeal"})
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.food_variety],
            "exactly minimum_food_count groups should leave the variety summand unset")
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "Diet mixed fill step with minimum_food_count %s adds the most appealing remaining neutral foods",
    GROUP,
    {
        -- after the tag and quality steps the diet is fruity_carb, fruity_fat, neutral_protein_fat, neutral_high_appeal
        {5, {"neutral_carb"}, name = "5 takes neutral_carb (5) over neutral_low_appeal (3)"},
        {6, {"neutral_carb", "neutral_low_appeal"}, name = "6 takes both in order of appeal"},
    },
    function(minimum_food_count, filled)
        local choice = Diet.choose(with(mixed, {minimum_food_count = minimum_food_count}),
            {"neutral_low_appeal", "fruity_fat", "neutral_carb", "neutral_high_appeal", "fruity_carb", "neutral_protein_fat"},
            foods)

        local expected = {"fruity_carb", "fruity_fat", "neutral_protein_fat", "neutral_high_appeal"}
        Tirislib.Arrays.merge(expected, filled)
        Assert.equals(choice.diet, expected)
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater covers a missing tag with the most appealing neutral food",
    GROUP,
    function()
        local choice = Diet.choose(mixed,
            {"neutral_protein_plain", "fruity_carb", "neutral_protein_appealing", "fruity_fat"}, foods)

        Assert.equals(choice.diet, {"fruity_carb", "fruity_fat", "neutral_protein_appealing"},
            "the plain protein food adds no tag and doesn't improve the top 3 appeal")
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater adds the most appealing filling neutral foods, but no disliked or regular ones",
    GROUP,
    function()
        local threshold = diet_constants.filling_serving_size
        local extra = {
            regular = food(Taste.neutral, {}, 2, "regular", {serving_size = threshold - 0.5}),
            disliked_filling = food(Taste.salty, {}, 2, "disliked", {serving_size = threshold})
        }
        local available = {"fruity_carb", "neutral_protein_fat", "neutral_high_appeal", "regular", "disliked_filling"}
        local expected = {"fruity_carb", "neutral_protein_fat", "neutral_high_appeal"}
        -- one more filling food than the caste picks, the least appealing one is left out
        -- (appeal 2 to 4, too low for the quality step)
        for i = 1, diet_constants.staple_picks + 1 do
            local name = "filling_" .. i
            extra[name] = food(Taste.neutral, {}, 5 - i, name, {serving_size = threshold})
            available[#available + 1] = name
            if i <= diet_constants.staple_picks then
                expected[#expected + 1] = name
            end
        end

        local choice = Diet.choose(mixed, available, with_foods(extra))

        Assert.equals(choice.diet, expected)
        Assert.equals(choice.disliked_count, 0)
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater without favored food gets no taste happiness",
    GROUP,
    function()
        local target = evaluate(mixed, {"neutral_carb", "neutral_protein_fat"})

        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.taste])
    end
)

Tirislib.Testing.add_test_case(
    "Diet applies a flat malus per food group below minimum_food_count",
    GROUP,
    function()
        local target = evaluate(mixed, {"fruity_carb"})

        Assert.equals(target[EK.happiness_summands][HappinessSummand.food_variety], 2 * mixed.happiness_per_missing_food)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "Diet with 3 food groups and minimum_food_count %s sets the variety summand to %s",
    GROUP,
    {
        {4, foodie.happiness_per_missing_food, name = "one group missing gives one malus"},
        {3, nil, name = "exactly minimum_food_count groups set no variety summand"},
        {2, Diet.soft_ceiling(1, foodie.happiness_per_extra_food_group),
            name = "one group above minimum_food_count gives one bonus"},
        {1, Diet.soft_ceiling(2, foodie.happiness_per_extra_food_group),
            name = "two groups above minimum_food_count give two bonuses"},
    },
    function(minimum_food_count, expected)
        local target = evaluate(with(foodie, {minimum_food_count = minimum_food_count}),
            {"fruity_carb", "fruity_fat", "neutral_protein_fat"})

        Assert.equals(target[EK.happiness_summands][HappinessSummand.food_variety], expected)
    end
)

---------------------------------------------------------------------------------------------------
-- << health-conscious behavior >>

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater gets nutrition tag happiness but no favored-food happiness",
    GROUP,
    function()
        local target = evaluate(health_conscious, {"neutral_carb"})

        Assert.equals(target[EK.happiness_summands][HappinessSummand.nutrition_tags],
            health_conscious.happiness_per_nutrition_tag)
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.taste])
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater prefers a favored food over a neutral one for the same tag",
    GROUP,
    function()
        local target, choice = evaluate(health_conscious, {"neutral_carb", "umami_carb"})

        Assert.equals(choice.diet, {"umami_carb"}, "the neutral food adds no new tag")
        Assert.is_nil(target[EK.happiness_factors][HappinessFactor.hunger])
        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], carb_bonus + protein_malus + fat_malus)
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.taste],
            "health-conscious eaters get no happiness for favored foods")
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater eats disliked food when it is the only way to cover essential tags",
    GROUP,
    function()
        local target, choice = evaluate(health_conscious, {"spicy_alltags"})

        Assert.equals(choice.diet, {"spicy_alltags"})
        Assert.equals(target[EK.happiness_summands][HappinessSummand.disliked_food],
            health_conscious.happiness_per_disliked_food)
        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], full_tag_bonus)
        Assert.equals(target[EK.happiness_summands][HappinessSummand.nutrition_tags],
            3 * health_conscious.happiness_per_nutrition_tag)
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater covers a tag with the healthiest food",
    GROUP,
    function()
        local choice = Diet.choose(health_conscious, {"umami_carb", "umami_carb_healthy"}, foods)

        Assert.equals(choice.diet, {"umami_carb_healthy"}, "umami_carb adds no tag and isn't healthier")
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater adds foods that are healthier than the diet's average",
    GROUP,
    function()
        local extra = {
            healthiness_9 = food(Taste.neutral, {}, 5, "h9", {healthiness = 9}),
            healthiness_8 = food(Taste.neutral, {}, 5, "h8", {healthiness = 8}),
            healthiness_7 = food(Taste.neutral, {}, 5, "h7", {healthiness = 7}),
            disliked_healthy = food(Taste.spicy, {}, 5, "dh", {healthiness = 10})
        }
        local choice = Diet.choose(health_conscious,
            {"healthiness_7", "disliked_healthy", "umami_carb", "healthiness_8", "healthiness_9"}, with_foods(extra))

        -- average 5 -> 7 -> 7.33, so the food with healthiness 7 doesn't make it better anymore
        Assert.equals(choice.diet, {"umami_carb", "healthiness_9", "healthiness_8"})
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater adds at most quality_picks healthier foods",
    GROUP,
    function()
        local extra = {}
        local available = {"umami_carb"}
        for i = 1, diet_constants.quality_picks + 1 do
            local name = "healthy_" .. i
            extra[name] = food(Taste.neutral, {}, 5, name, {healthiness = 9})
            available[#available + 1] = name
        end

        local choice = Diet.choose(health_conscious, available, with_foods(extra))

        Assert.equals(#choice.diet, 1 + diet_constants.quality_picks)
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater skips filling foods that would lower the diet's healthiness",
    GROUP,
    function()
        local filling = diet_constants.filling_serving_size
        local extra = {
            filling_unhealthy = food(Taste.neutral, {}, 5, "fu", {serving_size = filling, healthiness = 2}),
            filling_healthy = food(Taste.neutral, {}, 5, "fh", {serving_size = filling, healthiness = 5})
        }
        local choice = Diet.choose(
            health_conscious, {"filling_unhealthy", "umami_carb", "filling_healthy"}, with_foods(extra)
        )

        Assert.equals(choice.diet, {"umami_carb", "filling_healthy"}, "a filling food as healthy as the average is fine")
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater gets no variety bonus",
    GROUP,
    function()
        local target, choice = evaluate(health_conscious, {"umami_carb", "neutral_protein_fat"})

        Assert.equals(#choice.diet, 2, "two food groups, one more than minimum_food_count")
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.food_variety])
    end
)

local carb_only = with(health_conscious, {essential_nutrition_tags = {CARB}})

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater eats neutral food for non-essential tags",
    GROUP,
    function()
        local target, choice = evaluate(carb_only, {"umami_carb", "neutral_protein_fat"})

        Assert.equals(choice.diet, {"umami_carb", "neutral_protein_fat"})
        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], full_tag_bonus,
            "every covered tag should give its health bonus, essential or not")
        Assert.equals(target[EK.happiness_summands][HappinessSummand.nutrition_tags],
            3 * carb_only.happiness_per_nutrition_tag)
    end
)

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater doesn't eat disliked food for non-essential tags",
    GROUP,
    function()
        local target, choice = evaluate(carb_only, {"umami_carb", "spicy_alltags"})

        Assert.equals(choice.diet, {"umami_carb"})
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.disliked_food])
        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], carb_bonus,
            "missing non-essential tags should not cost health")
    end
)

Tirislib.Testing.add_test_case(
    "Diet applies the sanity, health and conception effects of huwan-specific nutrients",
    GROUP,
    function()
        local target = evaluate(health_conscious, {"umami_carb", "neutral_huwan_nutrients"})

        local expected_health = carb_bonus + protein_malus + fat_malus
        local expected_sanity = 0
        local expected_conception_factor = 1
        for _, tag in pairs({NutritionTag.lucidin_rich, NutritionTag.purpurin_rich, NutritionTag.ovolin_rich}) do
            expected_health = expected_health + tag_effects[tag].health_bonus
            expected_sanity = expected_sanity + tag_effects[tag].sanity_bonus
            expected_conception_factor = expected_conception_factor * tag_effects[tag].conception_rate_factor
        end

        Assert.equals(target[EK.health_summands][HealthSummand.nutrients], expected_health)
        Assert.equals(target[EK.sanity_summands][SanitySummand.nutrients], expected_sanity)
        Assert.equals(target[EK.conception_rate_factor], expected_conception_factor)
        Assert.equals(target[EK.happiness_summands][HappinessSummand.nutrition_tags],
            4 * health_conscious.happiness_per_nutrition_tag,
            "carb and the three huwan nutrients should each give nutrition tag happiness")
    end
)

---------------------------------------------------------------------------------------------------
-- << foodie behavior >>

Tirislib.Testing.add_test_case(
    "Diet foodie never eats disliked food, even when it would cover a missing tag",
    GROUP,
    function()
        local target, choice = evaluate(foodie, {"spicy_alltags", "salty_protein"})

        Assert.equals(choice.diet, {"spicy_alltags"})
        Assert.equals(choice.disliked_count, 0)
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.disliked_food])
    end
)

Tirislib.Testing.add_test_case(
    "Diet foodie eats all favored and neutral foods",
    GROUP,
    function()
        local target, choice = evaluate(foodie, {"fruity_carb", "neutral_carb", "fruity_fat"})

        Assert.equals(choice.diet, {"fruity_carb", "fruity_fat", "neutral_carb"}, "favored foods come first")
        Assert.equals(target[EK.happiness_summands][HappinessSummand.taste],
            Diet.soft_ceiling(2, foodie.happiness_per_favored_food))
    end
)

---------------------------------------------------------------------------------------------------
-- << soft ceiling >>

Tirislib.Testing.add_test_case(
    "Diet.soft_ceiling counts the first items nearly fully and every further one a bit less",
    GROUP,
    function()
        Assert.equals(Diet.soft_ceiling(0, 1), 0)
        Assert.is_true(Diet.soft_ceiling(1, 1) > 0.9 and Diet.soft_ceiling(1, 1) < 1, "the first item counts nearly fully")
        local previous_increment = math.huge
        for count = 1, 50 do
            local increment = Diet.soft_ceiling(count, 1) - Diet.soft_ceiling(count - 1, 1)
            Assert.is_true(increment > 0, "every item adds something")
            Assert.is_true(increment < previous_increment, "every item adds less than the one before")
            previous_increment = increment
        end
        Assert.is_number_close(Diet.soft_ceiling(5, 2), 2 * Diet.soft_ceiling(5, 1), 1e-9)
    end
)

---------------------------------------------------------------------------------------------------
-- << sanity: taste >>

Tirislib.Testing.add_test_case(
    "Diet gives +4 sanity when at least one favored food is in the diet",
    GROUP,
    function()
        local target = evaluate(mixed, {"fruity_carb", "neutral_protein_fat", "neutral_carb"})

        Assert.equals(target[EK.sanity_summands][SanitySummand.favorite_taste], 4)
        Assert.is_nil(target[EK.sanity_summands][SanitySummand.disliked_taste])
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "Diet disliked taste sanity malus: %s",
    GROUP,
    {
        -- mixed: fruity_carb is favored, the two salty foods are needed for protein and fat
        {mixed, {"fruity_carb", "salty_protein", "salty_fat"}, -4, name = "disliked taste in more foods than any other applies"},
        -- health-conscious: umami_carb covers carb, the disliked spicy_alltags protein and fat
        {health_conscious, {"umami_carb", "spicy_alltags"}, nil, name = "a tie with another taste doesn't apply"},
        {mixed, {"fruity_carb", "neutral_protein_fat", "neutral_carb"}, nil, name = "no disliked food doesn't apply"},
    },
    function(caste, available, expected)
        local target, choice = evaluate(caste, available)

        Assert.equals(choice.diet, available, "the test setup expects every available food in the diet")
        Assert.equals(target[EK.sanity_summands][SanitySummand.disliked_taste], expected)
    end
)

Tirislib.Testing.add_test_case(
    "Diet gives -4 sanity when the disliked taste is dominant",
    GROUP,
    function()
        local target = evaluate(health_conscious, {"spicy_alltags"})

        Assert.equals(target[EK.sanity_summands][SanitySummand.disliked_taste], -4)
        Assert.is_nil(target[EK.sanity_summands][SanitySummand.favorite_taste])
    end
)

Tirislib.Testing.add_test_case(
    "Diet sets the appeal summands from the average of the three most appealing foods",
    GROUP,
    function()
        -- appeals 9, 7, 6, 5: the top three average to 22 / 3
        local target = evaluate(foodie, {"fruity_carb", "neutral_carb", "neutral_protein_fat", "neutral_high_appeal"})

        Assert.is_number_close(target[EK.happiness_summands][HappinessSummand.food_appeal], 22 / 3, 1e-9)
        Assert.is_number_close(target[EK.sanity_summands][SanitySummand.taste], 22 / 3 * 0.5, 1e-9)
    end
)

Tirislib.Testing.add_test_case(
    "Diet sets the food health summand to the average healthiness of the diet",
    GROUP,
    function()
        -- healthiness 5 and 9
        local target = evaluate(foodie, {"fruity_carb", "spicy_alltags"})

        Assert.equals(target[EK.health_summands][HealthSummand.food], 7)
    end
)

---------------------------------------------------------------------------------------------------
-- << food distress fallback >>

Tirislib.Testing.add_test_case(
    "Diet health-conscious eater with only tagless food falls back to its favored foods in distress",
    GROUP,
    function()
        local target, choice, warning = evaluate(health_conscious, {"umami_notag", "neutral_high_appeal"})

        Assert.equals(choice.diet, {"umami_notag"}, "the favored tier comes before the neutral one")
        Assert.is_true(choice.is_distress)
        Assert.equals(warning, WarningType.food_distress)
        local happiness = target[EK.happiness_summands]
        Assert.equals(target[EK.happiness_factors][HappinessFactor.food_distress], health_conscious.food_distress_factor)
        Assert.is_nil(happiness[HappinessSummand.nutrition_tags], "nutrition tag happiness is suppressed in distress")
        Assert.is_nil(happiness[HappinessSummand.taste], "taste happiness is suppressed in distress")
        Assert.is_nil(target[EK.happiness_factors][HappinessFactor.hunger], "the fallback diet prevents hunger")
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "Diet health-conscious eater in distress with %s eats %s",
    GROUP,
    {
        {{"spicy_notag", "neutral_high_appeal", "umami_notag"}, {"umami_notag"}, name = "the favored tier comes first"},
        {{"spicy_notag", "neutral_high_appeal"}, {"neutral_high_appeal"}, name = "without favored food the neutral tier is next"},
        {{"spicy_notag"}, {"spicy_notag"}, name = "a single disliked food is the last resort"},
    },
    function(available, expected)
        local choice = Diet.choose(health_conscious, available, foods)

        Assert.equals(choice.diet, expected)
        Assert.is_true(choice.is_distress)
    end
)

Tirislib.Testing.add_test_case(
    "Diet foodie with only disliked food falls back to all of it in distress",
    GROUP,
    function()
        local target, choice = evaluate(foodie, {"salty_protein", "salty_low_appeal"})

        Assert.equals(choice.diet, {"salty_protein", "salty_low_appeal"})
        Assert.equals(choice.disliked_count, 0, "disliked food in distress doesn't count as disliked food")
        Assert.equals(target[EK.happiness_factors][HappinessFactor.food_distress], foodie.food_distress_factor)
        Assert.is_nil(target[EK.happiness_summands][HappinessSummand.disliked_food])
        Assert.is_nil(target[EK.happiness_factors][HappinessFactor.hunger])
    end
)

Tirislib.Testing.add_test_case(
    "Diet mixed eater falls back to the most appealing disliked foods up to minimum_food_count",
    GROUP,
    function()
        local choice = Diet.choose(with(mixed, {minimum_food_count = 2}),
            {"salty_low_appeal", "salty_mid_appeal", "salty_high_appeal"}, foods)

        Assert.equals(choice.diet, {"salty_high_appeal", "salty_mid_appeal"})
        Assert.is_true(choice.is_distress)
    end
)

Tirislib.Testing.add_test_case(
    "Diet.choose rejects an unknown eating behavior",
    GROUP,
    function()
        Assert.throws(function()
            Diet.choose(with(mixed, {eating_behavior = -1}), {"fruity_carb"}, foods)
        end)
    end
)

---------------------------------------------------------------------------------------------------
-- << food poisoning risk >>

Tirislib.Testing.add_test_case(
    "Diet stores the average poisoning risk of the diet",
    GROUP,
    function()
        local target, choice = evaluate(health_conscious, {"umami_carb", "salty_protein"})

        Assert.equals(choice.diet, {"umami_carb", "salty_protein"})
        Assert.equals(target[EK.food_poisoning_risk], 0.6 / 2)
    end
)
