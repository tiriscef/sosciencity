--- Enum for the diet construction personality of a caste.
--- Controls which foods are included in the diet and in what order.
--- @enum EatingBehavior
local EatingBehavior = {}

EatingBehavior.health_conscious = 1 -- healthiest food per nutrition tag (disliked only for essential tags), plus a few healthier and filling foods
EatingBehavior.mixed = 2 -- all favored-taste foods, then missing essential tags, a few more appealing and filling foods, minimum_food_count by appeal
EatingBehavior.foodie = 3 -- includes all favored and neutral foods; never eats disliked foods

return EatingBehavior
