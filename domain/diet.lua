local EatingBehavior = require("enums.eating-behavior")
local EK = require("enums.entry-key")
local HappinessFactor = require("enums.happiness-factor")
local HappinessSummand = require("enums.happiness-summand")
local HealthFactor = require("enums.health-factor")
local HealthSummand = require("enums.health-summand")
local NutritionTag = require("enums.nutrition-tag")
local SanitySummand = require("enums.sanity-summand")
local WarningType = require("enums.warning-type")

local InhabitantsConstants = require("constants.inhabitants")

--- Pure diet logic: which foods a caste eats and what that diet does to them.
--- Knows nothing about entities, inventories or the game. The food definitions are passed in
--- (`Food.values` in the mod, small hand-made tables in tests), so this can be tested without
--- any prototypes.
local Diet = {}

local nutrition_tag_effects = InhabitantsConstants.nutrition_tag_effects
local diet_constants = InhabitantsConstants.diet
local all_nutrition_tags = Tirislib.Tables.values(NutritionTag)

---------------------------------------------------------------------------------------------------
-- << serving sizes >>

--- Filling foods are eaten in big servings and carry a large part of the calories.
--- @param food FoodDefinition
--- @return boolean
function Diet.is_filling(food)
    return food.serving_size >= diet_constants.filling_serving_size
end

--- Sweets and condiments are eaten in small servings.
--- @param food FoodDefinition
--- @return boolean
function Diet.is_small_serving(food)
    return food.serving_size <= diet_constants.small_serving_size
end

---------------------------------------------------------------------------------------------------
-- << diet choice >>

--- Classifies available food names into three lists by taste relation to the caste.
--- @return string[] favored, string[] neutral, string[] disliked
local function classify_by_taste(available_foods, caste, foods)
    local favored = {}
    local neutral = {}
    local disliked = {}
    local favored_taste = caste.favored_taste
    local least_favored_taste = caste.least_favored_taste

    for _, item_name in pairs(available_foods) do
        local taste = foods[item_name].taste_category
        if taste == favored_taste then
            favored[#favored + 1] = item_name
        elseif taste == least_favored_taste then
            disliked[#disliked + 1] = item_name
        else
            neutral[#neutral + 1] = item_name
        end
    end

    return favored, neutral, disliked
end

--- Updates covered_tags in place based on the nutrition_tags of all foods in the diet.
local function update_covered_tags(diet, covered_tags, foods)
    for _, item_name in pairs(diet) do
        for tag in pairs(foods[item_name].nutrition_tags) do
            covered_tags[tag] = true
        end
    end
end

--- Returns true if all of the given nutrition tags are covered.
local function all_tags_covered(covered_tags, tags)
    for _, tag in pairs(tags) do
        if not covered_tags[tag] then return false end
    end

    return true
end

--- Iterates food_list and adds each food to diet if it covers at least one uncovered tag of wanted_tags.
--- Updates covered_tags in place. Returns the number of foods added.
local function add_tag_covering_foods(food_list, diet, covered_tags, wanted_tags, foods)
    local added = 0
    for _, item_name in pairs(food_list) do
        if all_tags_covered(covered_tags, wanted_tags) then break end
        local food = foods[item_name]
        for _, tag in pairs(wanted_tags) do
            if food.nutrition_tags[tag] and not covered_tags[tag] then
                diet[#diet + 1] = item_name
                -- mark all of this food's tags as covered
                for t in pairs(food.nutrition_tags) do
                    covered_tags[t] = true
                end
                added = added + 1
                break
            end
        end
    end
    return added
end

--- Returns a copy of the given food names, sorted by the given numeric food field (descending).
--- Ties are sorted by name, so the order doesn't depend on the order of the inventories.
local function sorted_by(food_list, foods, field)
    local sorted = Tirislib.Tables.copy(food_list)
    table.sort(sorted, function(a, b)
        local value_a = foods[a][field]
        local value_b = foods[b][field]
        if value_a ~= value_b then
            return value_a > value_b
        end
        return a < b
    end)
    return sorted
end

local function sorted_by_appeal(food_list, foods)
    return sorted_by(food_list, foods, "appeal")
end

local function sorted_by_healthiness(food_list, foods)
    return sorted_by(food_list, foods, "healthiness")
end

local function average_healthiness(diet, foods)
    local sum = 0
    for _, item_name in pairs(diet) do
        sum = sum + foods[item_name].healthiness
    end
    return sum / #diet
end

--- Returns the lowest of the three highest appeals in the diet, or nil if the diet has less than 3 foods.
local function third_best_appeal(diet, foods)
    if #diet < 3 then return nil end
    local appeals = {}
    for _, item_name in pairs(diet) do
        appeals[#appeals + 1] = foods[item_name].appeal
    end
    table.sort(appeals, function(a, b) return a > b end)
    return appeals[3]
end

--- Adds the food to the diet and marks its nutrition tags as covered.
local function add_to_diet(item_name, diet, diet_set, covered_tags, foods)
    diet[#diet + 1] = item_name
    diet_set[item_name] = true
    for tag in pairs(foods[item_name].nutrition_tags) do
        covered_tags[tag] = true
    end
end

--- Quality step of health-conscious and mixed eaters: adds up to `quality_picks` foods that improve the diet,
--- healthier than its average (health-conscious) or more appealing than the third best food (mixed).
local function add_quality_foods(caste, candidates, diet, covered_tags, foods)
    local diet_set = Tirislib.Tables.to_lookup(diet)
    local health_conscious = (caste.eating_behavior == EatingBehavior.health_conscious)
    local sorted = health_conscious and sorted_by_healthiness(candidates, foods) or sorted_by_appeal(candidates, foods)
    local added = 0

    for _, item_name in pairs(sorted) do
        if added >= diet_constants.quality_picks then break end
        if not diet_set[item_name] then
            local better
            if health_conscious then
                better = foods[item_name].healthiness > average_healthiness(diet, foods)
            else
                local threshold = third_best_appeal(diet, foods)
                better = (threshold == nil) or foods[item_name].appeal > threshold
            end
            -- the candidates are sorted, so no later one can be better
            if not better then break end

            add_to_diet(item_name, diet, diet_set, covered_tags, foods)
            added = added + 1
        end
    end
end

--- Staple step of health-conscious and mixed eaters: adds up to `staple_picks` filling foods, the healthiest
--- (health-conscious) or most appealing (mixed) first.
--- Health-conscious eaters don't add a filling food that would lower the diet's average healthiness.
local function add_staple_foods(caste, candidates, diet, covered_tags, foods)
    local diet_set = Tirislib.Tables.to_lookup(diet)
    local health_conscious = (caste.eating_behavior == EatingBehavior.health_conscious)
    local filling = {}
    for _, item_name in pairs(candidates) do
        if Diet.is_filling(foods[item_name]) then
            filling[#filling + 1] = item_name
        end
    end
    local sorted = health_conscious and sorted_by_healthiness(filling, foods) or sorted_by_appeal(filling, foods)
    local added = 0

    for _, item_name in pairs(sorted) do
        if added >= diet_constants.staple_picks then break end

        if not diet_set[item_name] then
            -- sorted by healthiness, so no later one is healthy enough either
            if health_conscious and foods[item_name].healthiness < average_healthiness(diet, foods) then break end

            add_to_diet(item_name, diet, diet_set, covered_tags, foods)
            added = added + 1
        end
    end
end

--- Health-conscious: for every nutrition tag the healthiest food that covers it, favored foods first, then neutral.
--- Disliked foods are only eaten as a last resort to cover essential tags. Then a few healthier and filling foods,
--- but only on top of a diet that covers something - they don't save the caste from food distress.
--- @return string[] diet, integer disliked_count, table covered_tags
local function build_diet_health_conscious(caste, favored, neutral, disliked, foods)
    local diet = {}
    local covered_tags = {}

    add_tag_covering_foods(sorted_by_healthiness(favored, foods), diet, covered_tags, all_nutrition_tags, foods)
    add_tag_covering_foods(sorted_by_healthiness(neutral, foods), diet, covered_tags, all_nutrition_tags, foods)
    local disliked_count = add_tag_covering_foods(
        sorted_by_healthiness(disliked, foods), diet, covered_tags, caste.essential_nutrition_tags, foods
    )

    if #diet > 0 then
        local tolerable = Tirislib.Arrays.merge(Tirislib.Tables.copy(favored), neutral)
        add_quality_foods(caste, tolerable, diet, covered_tags, foods)
        add_staple_foods(caste, tolerable, diet, covered_tags, foods)
    end

    return diet, disliked_count, covered_tags
end

--- Mixed: includes all favored foods, covers missing essential tags with the most appealing neutral foods, then
--- disliked ones. Then a few more appealing and filling neutral foods, and finally fills to minimum_food_count with
--- the most appealing neutral foods not yet in the diet.
--- @return string[] diet, integer disliked_count, table covered_tags
local function build_diet_mixed(caste, favored, neutral, disliked, foods)
    local diet = sorted_by_appeal(favored, foods)
    local covered_tags = {}
    local essential_tags = caste.essential_nutrition_tags
    update_covered_tags(diet, covered_tags, foods)

    local neutral_by_appeal = sorted_by_appeal(neutral, foods)
    add_tag_covering_foods(neutral_by_appeal, diet, covered_tags, essential_tags, foods)
    local disliked_count = add_tag_covering_foods(
        sorted_by_appeal(disliked, foods), diet, covered_tags, essential_tags, foods
    )

    add_quality_foods(caste, neutral, diet, covered_tags, foods)
    add_staple_foods(caste, neutral, diet, covered_tags, foods)

    if #diet < caste.minimum_food_count then
        local diet_set = Tirislib.Tables.to_lookup(diet)
        for _, item_name in pairs(neutral_by_appeal) do
            if #diet >= caste.minimum_food_count then break end
            if not diet_set[item_name] then
                add_to_diet(item_name, diet, diet_set, covered_tags, foods)
            end
        end
    end

    return diet, disliked_count, covered_tags
end

--- Foodie: includes all favored and neutral foods unconditionally; never includes disliked.
--- @return string[] diet, integer disliked_count, table covered_tags
local function build_diet_foodie(favored, neutral, foods)
    local diet = {}
    local covered_tags = {}

    for _, item_name in pairs(favored) do
        diet[#diet + 1] = item_name
    end
    for _, item_name in pairs(neutral) do
        diet[#diet + 1] = item_name
    end
    update_covered_tags(diet, covered_tags, foods)

    return diet, 0, covered_tags
end

--- Constructs the diet for the caste's eating behavior.
--- @return string[] diet, integer disliked_count, table covered_tags
local function build_diet(caste, favored, neutral, disliked, foods)
    local behavior = caste.eating_behavior
    if behavior == EatingBehavior.health_conscious then
        return build_diet_health_conscious(caste, favored, neutral, disliked, foods)
    elseif behavior == EatingBehavior.mixed then
        return build_diet_mixed(caste, favored, neutral, disliked, foods)
    elseif behavior == EatingBehavior.foodie then
        return build_diet_foodie(favored, neutral, foods)
    else
        error("Unknown EatingBehavior specified")
    end
end

--- Builds the fallback diet (food distress) when the primary behavior produced an empty result
--- but food is available.
--- - health-conscious: the first non-empty taste tier (favored, neutral, disliked)
--- - mixed: disliked foods up to minimum_food_count, by descending appeal
--- - foodie: all disliked foods
--- @return string[] diet
local function build_fallback_diet(caste, favored, neutral, disliked, foods)
    local behavior = caste.eating_behavior
    if behavior == EatingBehavior.health_conscious then
        if #favored > 0 then return favored end
        if #neutral > 0 then return neutral end
        return disliked
    elseif behavior == EatingBehavior.mixed then
        local diet = {}
        for _, item_name in pairs(sorted_by_appeal(disliked, foods)) do
            if #diet >= caste.minimum_food_count then break end
            diet[#diet + 1] = item_name
        end
        return diet
    elseif behavior == EatingBehavior.foodie then
        return disliked
    else
        error("Unknown EatingBehavior specified")
    end
end

--- @class DietChoice
--- @field diet string[] the foods that get eaten
--- @field disliked_count integer number of disliked foods eaten in a regular diet (0 in distress)
--- @field covered_tags table<NutritionTag, boolean> nutrition tags the diet covers
--- @field is_distress boolean true when the caste has to eat outside its normal behavior
--- @field favored string[] available foods with the caste's favored taste
--- @field neutral string[] available foods with neither the favored nor the disliked taste
--- @field disliked string[] available foods with the caste's least favored taste

--- Chooses the diet the given caste eats from the available foods.
--- @param caste CasteDefinition
--- @param available_foods string[] names of the available foods
--- @param foods table<string, FoodDefinition> food definitions, usually `Food.values`
--- @return DietChoice
function Diet.choose(caste, available_foods, foods)
    local favored, neutral, disliked = classify_by_taste(available_foods, caste, foods)
    local diet, disliked_count, covered_tags = build_diet(caste, favored, neutral, disliked, foods)

    local is_distress = false
    if #diet == 0 and #available_foods > 0 then
        diet = build_fallback_diet(caste, favored, neutral, disliked, foods)
        covered_tags = {}
        update_covered_tags(diet, covered_tags, foods)
        disliked_count = 0
        is_distress = true
    end

    return {
        diet = diet,
        disliked_count = disliked_count,
        covered_tags = covered_tags,
        is_distress = is_distress,
        favored = favored,
        neutral = neutral,
        disliked = disliked
    }
end

---------------------------------------------------------------------------------------------------
-- << diet effects >>

--- Bonus for `count` items worth `per_item` each, with a soft ceiling: the first ones count nearly fully, every
--- further one a bit less, but the bonus keeps growing (see `InhabitantsConstants.diet.soft_ceiling_scale`).
--- @param count integer
--- @param per_item number
--- @return number
function Diet.soft_ceiling(count, per_item)
    if count <= 0 then return 0 end
    local scale = diet_constants.soft_ceiling_scale
    return per_item * scale * math.log(1 + count / scale)
end

--- Applies the happiness, health and sanity effects of the chosen diet to the target's summand
--- and factor tables (`EK.happiness_summands`, `EK.happiness_factors`, `EK.health_summands`,
--- `EK.health_factors`, `EK.sanity_summands`) and sets its `EK.conception_rate_factor` and
--- `EK.food_poisoning_risk`. The target is usually a housing entry, but any table with these
--- fields works.
--- In distress, per-food taste effects and the variety/nutrition_tags bonuses are suppressed;
--- only the distress factor, appeal, and health effects apply.
--- @param target table
--- @param choice DietChoice
--- @param caste CasteDefinition
--- @param foods table<string, FoodDefinition>
--- @return WarningType|nil warning the warning the caller should show, if any
function Diet.apply_effects(target, choice, caste, foods)
    local happiness = target[EK.happiness_summands]
    local happiness_factors = target[EK.happiness_factors]
    local health = target[EK.health_summands]
    local health_factors = target[EK.health_factors]
    local sanity = target[EK.sanity_summands]

    local diet = choice.diet
    local covered_tags = choice.covered_tags
    local disliked_count = choice.disliked_count
    local is_distress = choice.is_distress

    target[EK.conception_rate_factor] = 1
    target[EK.food_poisoning_risk] = 0

    if #diet == 0 then
        happiness_factors[HappinessFactor.hunger] = InhabitantsConstants.starvation.happiness_factor
        health_factors[HealthFactor.hunger] = InhabitantsConstants.starvation.health_factor
        return WarningType.no_food
    end

    local favored_taste = caste.favored_taste
    local least_favored_taste = caste.least_favored_taste
    local intrinsic_healthiness = 0
    local poisoning_risk = 0
    local favored_food_count = 0
    local taste_counts = {}
    local appeals = {}
    local groups = {}

    for _, item_name in pairs(diet) do
        local food = foods[item_name]
        intrinsic_healthiness = intrinsic_healthiness + food.healthiness
        poisoning_risk = poisoning_risk + food.poisoning_risk
        local taste = food.taste_category
        taste_counts[taste] = (taste_counts[taste] or 0) + 1
        appeals[#appeals + 1] = food.appeal
        groups[food.group] = true
        if taste == favored_taste then
            favored_food_count = favored_food_count + 1
        end
    end

    intrinsic_healthiness = intrinsic_healthiness / #diet
    target[EK.food_poisoning_risk] = poisoning_risk / #diet

    -- top-3 appeal average
    table.sort(appeals, function(a, b) return a > b end)
    local top_appeal_sum = 0
    local top_count = math.min(3, #appeals)
    for i = 1, top_count do
        top_appeal_sum = top_appeal_sum + appeals[i]
    end
    local top_appeal = top_appeal_sum / top_count

    -- the disliked taste dominates when more foods have it than any other taste; a tie doesn't count
    local disliked_taste_count = taste_counts[least_favored_taste] or 0
    local disliked_taste_dominates = disliked_taste_count > 0
    for taste, count in pairs(taste_counts) do
        if taste ~= least_favored_taste and count >= disliked_taste_count then
            disliked_taste_dominates = false
        end
    end

    -- variety relative to minimum_food_count
    local variety = Tirislib.Tables.count(groups) - caste.minimum_food_count

    -- happiness
    local warning
    happiness[HappinessSummand.food_appeal] = top_appeal
    if is_distress then
        happiness_factors[HappinessFactor.food_distress] = caste.food_distress_factor
        warning = WarningType.food_distress
    else
        if favored_food_count > 0 and caste.happiness_per_favored_food ~= 0 then
            happiness[HappinessSummand.taste] = Diet.soft_ceiling(favored_food_count, caste.happiness_per_favored_food)
        end
        if disliked_count > 0 and caste.happiness_per_disliked_food ~= 0 then
            happiness[HappinessSummand.disliked_food] = disliked_count * caste.happiness_per_disliked_food
        end
        if variety > 0 and caste.happiness_per_extra_food_group ~= 0 then
            happiness[HappinessSummand.food_variety] = Diet.soft_ceiling(variety, caste.happiness_per_extra_food_group)
        elseif variety < 0 then
            happiness[HappinessSummand.food_variety] = (-variety) * caste.happiness_per_missing_food
        end
        if caste.happiness_per_nutrition_tag ~= 0 then
            -- health-conscious eaters enjoy every covered tag, the others only their essential ones
            local rewarded_tags = (caste.eating_behavior == EatingBehavior.health_conscious)
                and all_nutrition_tags or caste.essential_nutrition_tags
            local nutrition_happiness = 0
            for _, tag in pairs(rewarded_tags) do
                if covered_tags[tag] then
                    nutrition_happiness = nutrition_happiness + caste.happiness_per_nutrition_tag
                end
            end
            if nutrition_happiness ~= 0 then
                happiness[HappinessSummand.nutrition_tags] = nutrition_happiness
            end
        end
    end

    -- nutrition tags: every covered tag gives its bonuses, every missing essential tag its malus
    local nutrients_health = 0
    local nutrients_sanity = 0
    local conception_rate_factor = 1
    for tag in pairs(covered_tags) do
        local effect = nutrition_tag_effects[tag]
        nutrients_health = nutrients_health + effect.health_bonus
        nutrients_sanity = nutrients_sanity + effect.sanity_bonus
        conception_rate_factor = conception_rate_factor * effect.conception_rate_factor
    end
    for _, tag in pairs(caste.essential_nutrition_tags) do
        if not covered_tags[tag] then
            nutrients_health = nutrients_health + nutrition_tag_effects[tag].health_malus
        end
    end
    target[EK.conception_rate_factor] = conception_rate_factor
    if nutrients_sanity ~= 0 then
        sanity[SanitySummand.nutrients] = nutrients_sanity
    end
    if nutrients_health ~= 0 then
        health[HealthSummand.nutrients] = nutrients_health
    end
    health[HealthSummand.food] = intrinsic_healthiness

    -- sanity
    sanity[SanitySummand.taste] = top_appeal * 0.5
    if favored_food_count > 0 then
        sanity[SanitySummand.favorite_taste] = 4
    end
    if disliked_taste_dominates then
        sanity[SanitySummand.disliked_taste] = -4
    end

    return warning
end

return Diet
