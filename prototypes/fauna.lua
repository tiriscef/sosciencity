local Unlocks = require("constants.unlocks")
local Food = require("constants.food")

---------------------------------------------------------------------------------------------------
-- << items >>

local animal_configs = {
    {
        name = "primal-quackling",
        size = 20,
        bird = true,
        metabolism_coefficient = 1.7,
        unlock = Unlocks.get_tech_name("primal-quacker"),
        food_theme = "breed_birds"
    },
    {
        name = "primal-quacker",
        size = 40,
        bird = true,
        metabolism_coefficient = 1.5,
        unlock = Unlocks.get_tech_name("primal-quacker"),
        food_theme = "breed_birds"
    },
    {
        name = "primal-quackpa",
        size = 50,
        bird = true,
        metabolism_coefficient = 4,
        bred_only = true,
        unlock = Unlocks.get_tech_name("primal-quacker"),
        food_theme = "breed_birds"
    },
    {
        name = "nan-swanling",
        size = 20,
        bird = true,
        metabolism_coefficient = 1.7,
        unlock = Unlocks.get_tech_name("nan-swan"),
        food_theme = "breed_birds"
    },
    {
        name = "nan-swan",
        size = 60,
        bird = true,
        metabolism_coefficient = 1.5,
        unlock = Unlocks.get_tech_name("nan-swan"),
        food_theme = "breed_birds"
    },
    {
        name = "elder-nan",
        size = 70,
        bird = true,
        metabolism_coefficient = 3.5,
        bred_only = true,
        unlock = Unlocks.get_tech_name("nan-swan"),
        food_theme = "breed_birds"
    },
    {
        name = "smol-bonesnake",
        size = 20,
        bird = true,
        bred_only = true,
        unlock = Unlocks.get_tech_name("bonesnake"),
        food_theme = "breed_birds"
    },
    {
        name = "bonesnake",
        size = 160,
        bird = true,
        unlock = Unlocks.get_tech_name("bonesnake"),
        food_theme = "breed_birds"
    },
    {
        name = "elder-bonesnake",
        size = 170,
        bird = true,
        bred_only = true,
        unlock = Unlocks.get_tech_name("bonesnake"),
        food_theme = "breed_birds"
    },
    {
        name = "young-petunial",
        size = 2000,
        water_animal = true,
        metabolism_coefficient = 1.2,
        bred_only = true,
        unlock = Unlocks.get_tech_name("petunial"),
        food_theme = "breed_water_herbivores"
    },
    {
        name = "petunial",
        size = 10000,
        water_animal = true,
        unlock = Unlocks.get_tech_name("petunial"),
        food_theme = "breed_water_herbivores"
    },
    {
        name = "hellfin",
        size = 190,
        water_animal = true,
        group_size = 4,
        unlock = Unlocks.get_tech_name("hellfin"),
        food_theme = "breed_water_carnivores"
    },
    {
        name = "warnal",
        size = 1000,
        water_animal = true,
        unlock = Unlocks.get_tech_name("warnal"),
        food_theme = "breed_water_carnivores"
    },
    {
        name = "shellscript",
        size = 70,
        water_animal = true,
        group_size = 4,
        unlock = Unlocks.get_tech_name("shellscript"),
        food_theme = "breed_water_herbivores"
    },
    {
        name = "boofish",
        size = 20,
        fish = true,
        group_size = 5,
        -- no species technology: the fishing hut and the fishwhirl both give them (see the fishwhirl technology)
        unlock = "hunting-fishing",
        food_theme = "breed_fish"
    },
    {
        name = "fupper",
        size = 40,
        fish = true,
        unlock = "hunting-fishing",
        food_theme = "breed_fish"
    },
    {
        name = "dodkopus",
        size = 80,
        water_animal = true,
        slaughter_byproducts = {{type = "item", name = "dye", amount = 3}},
        unlock = Unlocks.get_tech_name("dodkopus"),
        food_theme = "breed_water_carnivores"
    },
    {
        name = "ultra-squibbel",
        size = 100,
        water_animal = true,
        slaughter_byproducts = {{type = "item", name = "dye", amount = 10}},
        not_breedable = true,
        unlock = Unlocks.get_tech_name("squibbel"),
        food_theme = "breed_water_omnivores"
    },
    {
        name = "miniscule-squibbel",
        size = 250,
        water_animal = true,
        slaughter_byproducts = {{type = "item", name = "dye", amount = 4}},
        unlock = Unlocks.get_tech_name("squibbel"),
        food_theme = "breed_water_omnivores"
    },
    {
        name = "cabar",
        size = 40,
        unlock = Unlocks.get_tech_name("cabar"),
        food_theme = "breed_herbivores"
    },
    {
        name = "caddle",
        size = 30,
        carnivore = true,
        unlock = Unlocks.get_tech_name("caddle"),
        food_theme = "breed_carnivores"
    },
    {
        name = "river-horse",
        size = 750,
        sprite_variations = {name = "river-horse-on-belt", count = 1},
        unlock = Unlocks.get_tech_name("river-horse"),
        food_theme = "breed_herbivores"
    }
    --[[    {
        name = "vels-ant",
        size = 10,
        insect = true,
        probability = 0.5
    }]]
}

local function get_stack_size(animal)
    local size = animal.size

    if size <= 20 then
        return 200
    elseif size <= 100 then
        return 50
    elseif size <= 500 then
        return 20
    else
        return 10
    end
end

local animal_prototypes = {}
for _, config in pairs(animal_configs) do
    local entry = {name = config.name, stack_size = get_stack_size(config)}
    if config.sprite_variations then
        entry.sprite_variations = config.sprite_variations
    end
    table.insert(animal_prototypes, entry)
end

Tirislib.Item.batch_create(animal_prototypes, {subgroup = "sosciencity-fauna", stack_size = 20})

local function get_animal_definition(name)
    for _, config in pairs(animal_configs) do
        if config.name == name then
            return config
        end
    end
end

local animal_calorie_values = {}

---------------------------------------------------------------------------------------------------
-- << slaughter recipes >>

local function get_required_energy_slaughter(animal)
    return math.ceil(animal.size ^ 0.5)
end

local function get_meat_type(animal)
    -- option to specify it
    if animal.meat then
        return animal.meat
    end

    return (animal.bird and "bird-meat") or (animal.fish and "fish-meat") or (animal.insect and "insect-meat") or
        "mammal-meat"
end

-- the meat, offal and waste products are about 10kg each
-- the size of the animals is in kg
local function get_meat_amount(animal)
    return animal.size * 0.05
end

local function get_offal_amount(animal)
    return animal.size * 0.03
end

---------------------------------------------------------------------------------------------------
-- << keeping technologies >>

-- Keeping and breeding a species needs the species itself (its trigger technology, researched by catching it)
-- and the farms and the food of animal-husbandry. Factorio unlocks a recipe with any one of its technologies,
-- so every species gets a keeping technology that needs both and gets researched by catching the species again.

local keeping_technologies = {}

--- Returns the name of the technology that unlocks keeping the species of the given animal.
--- Species with a trigger technology get a keeping technology, created on first use. Species without one
--- have nothing to combine with animal-husbandry.
--- @param animal table animal config
--- @return string
local function get_keeping_technology(animal)
    local trigger_technology_name = animal.unlock
    if not Unlocks.by_item_acquisition[trigger_technology_name] then
        return "animal-husbandry"
    end

    local name = keeping_technologies[trigger_technology_name]
    if name then
        return name
    end

    local details = Unlocks.by_item_acquisition[trigger_technology_name]
    local item = Tirislib.Item.get_by_name(details.item)
    local localised_name = item:get_localised_name()

    name = trigger_technology_name:gsub("^sosciencity%-unlock%-", "sosciencity-keeping-")
    Tirislib.Technology.create {
        name = name,
        icon = Tirislib.String.insert(item.icon, "-hr", -5),
        icon_size = 128,
        prerequisites = {trigger_technology_name, "animal-husbandry"},
        effects = {},
        research_trigger = Unlocks.get_research_trigger(details),
        upgrade = false,
        localised_name = {"technology-name.animal-keeping", localised_name},
        localised_description = {
            "",
            {"technology-description.animal-keeping"},
            "\n\n",
            {"sosciencity-util.unlock-condition"},
            "\n [img=tooltip-category-debug] ",
            {"sosciencity-util.acquisition", localised_name}
        }
    }

    keeping_technologies[trigger_technology_name] = name
    return name
end

--- The technology that unlocks keeping, breeding and slaughtering the given animal.
--- Animals the huts catch can be slaughtered as soon as the species is found, bred-only ones need the farms.
local function get_slaughter_unlock(animal)
    return animal.bred_only and get_keeping_technology(animal) or animal.unlock
end

local function get_slaughter_waste_amount(animal)
    return animal.size * 0.02
end

local function create_slaughter_recipe(animal, index)
    local item = Tirislib.Item.get_by_name(animal.name)

    local meat = get_meat_type(animal)
    local results = {
        {type = "item", name = meat, amount = get_meat_amount(animal)},
        {type = "item", name = "offal", amount = get_offal_amount(animal)},
        {type = "item", name = "slaughter-waste", amount = get_slaughter_waste_amount(animal)}
    }
    if animal.slaughter_byproducts then
        Tirislib.Tables.merge(results, animal.slaughter_byproducts)
    end

    local recipe =
        Tirislib.RecipeGenerator.create {
        name = "slaughter-" .. animal.name,
        category = "sosciencity-slaughter",
        energy_required = get_required_energy_slaughter(animal),
        ingredients = {
            {type = "item", name = animal.name, amount = 1}
        },
        results = results,
        icon = item.icon,
        icon_size = 64,
        subgroup = "sosciencity-slaughter",
        main_product = "",
        order = string.format("%03d", index),
        localised_name = {"recipe-name.slaughter", item:get_localised_name()},
        localised_description = {"recipe-description.slaughter"},
        unlock = get_slaughter_unlock(animal),
        auto_recycle = false,
        allow_productivity = false
    }:add_category_layer("slaughter")

    animal_calorie_values[animal.name] =
        Tirislib.Luaq.from(recipe.results):select(
        function(_, result)
            return Tirislib.RecipeEntry.get_average_yield(result) *
                (Food.values[result.name] and Food.values[result.name].calories or 0)
        end
    ):call(Tirislib.Tables.sum)
end

for index, animal in pairs(animal_configs) do
    create_slaughter_recipe(animal, index)
end

---------------------------------------------------------------------------------------------------
-- << breeding recipes >>

local function is_water_animal(animal)
    return animal.water_animal or animal.fish
end

local function get_calories_needed(recipe_data)
    local ret = 0

    for _, result in pairs(recipe_data.results) do
        local name = result.name
        local amount = Tirislib.RecipeEntry.get_max_yield(result)
        if Food.values[name] then
            ret = ret + Food.values[name].calories * amount
        end
        if animal_calorie_values[name] then
            ret = ret + animal_calorie_values[name] * amount
        end
    end

    for _, ingredient in pairs(recipe_data.ingredients) do
        local name = ingredient.name
        local amount = Tirislib.RecipeEntry.get_max_yield(ingredient)
        if Food.values[name] then
            ret = ret - Food.values[name].calories * amount
        end
        if animal_calorie_values[name] then
            ret = ret - animal_calorie_values[name] * amount * 0.9
        end
    end

    return ret
end

local CALORIES_PER_FOOD_ITEM = 3000

local function add_food(recipe, animal)
    local calories = get_calories_needed(recipe)

    Tirislib.RecipeGenerator.add_ingredient_theme(
        recipe,
        {
            animal.food_theme,
            calories / CALORIES_PER_FOOD_ITEM
        }
    )
end

local function create_husbandry_recipe(details)
    local product_name = details.product
    local style = details.style
    details.product = nil
    details.style = nil

    local animal = get_animal_definition(product_name)
    local animal_item = Tirislib.Item.get_by_name(product_name)

    Tirislib.RecipeGenerator.merge_prototypes(details, {
        name = Tirislib.Prototype.get_unique_name("sos-husbandry-" .. product_name, "recipe"),
        category = is_water_animal(animal) and "sosciencity-water-animal-farming" or "sosciencity-animal-farming",
        energy_required = 30,
        localised_name = {
            style == "breeding" and "recipe-name.animal-breeding" or "recipe-name.animal-keeping",
            animal_item:get_localised_name()
        },
        localised_description = "",
        icon = animal_item.icon,
        icon_size = 64,
        unlock = get_keeping_technology(animal),
        auto_recycle = false
    })

    local recipe = Tirislib.RecipeGenerator.create(details):add_category_layer(
        style == "breeding" and "breeding" or "keeping"
    )
    add_food(recipe, animal)
    return recipe
end

create_husbandry_recipe {
    product = "primal-quackling",
    results = {{type = "item", name = "primal-quackling", amount_min = 80, amount_max = 100}},
    ingredients = {
        {type = "item", name = "primal-egg", amount = 20}
    },
    style = "breeding"
}

create_husbandry_recipe {
    product = "primal-quacker",
    results = {{type = "item", name = "primal-quacker", amount_min = 90, amount_max = 100}},
    ingredients = {
        {type = "item", name = "primal-quackling", amount = 100}
    },
    style = "breeding"
}

create_husbandry_recipe {
    product = "primal-quacker",
    results = {
        {type = "item", name = "primal-quacker", amount = 90, product = true},
        {type = "item", name = "primal-quackpa", amount_min = 8, amount_max = 10},
        {type = "item", name = "primal-egg", amount_min = 80, amount_max = 120}
    },
    ingredients = {
        {type = "item", name = "primal-quacker", amount = 100}
    }
}

create_husbandry_recipe {
    product = "nan-swanling",
    results = {{type = "item", name = "nan-swanling", amount_min = 80, amount_max = 100}},
    ingredients = {
        {type = "item", name = "nan-egg", amount = 20}
    },
    style = "breeding"
}

create_husbandry_recipe {
    product = "nan-swan",
    results = {{type = "item", name = "nan-swan", amount_min = 60, amount_max = 75}},
    ingredients = {
        {type = "item", name = "nan-swanling", amount = 75}
    },
    style = "breeding"
}

create_husbandry_recipe {
    product = "nan-swan",
    results = {
        {type = "item", name = "nan-swan", amount = 70, product = true},
        {type = "item", name = "elder-nan", amount_min = 4, amount_max = 5},
        {type = "item", name = "nan-egg", amount_min = 30, amount_max = 60}
    },
    ingredients = {
        {type = "item", name = "nan-swan", amount = 75}
    }
}

create_husbandry_recipe {
    product = "smol-bonesnake",
    results = {{type = "item", name = "smol-bonesnake", amount_min = 80, amount_max = 100}},
    ingredients = {
        {type = "item", name = "bone-egg", amount = 20}
    },
    style = "breeding"
}

create_husbandry_recipe {
    product = "bonesnake",
    results = {{type = "item", name = "bonesnake", amount_min = 23, amount_max = 25}},
    ingredients = {
        {type = "item", name = "smol-bonesnake", amount = 25}
    },
    style = "breeding"
}

create_husbandry_recipe {
    product = "bonesnake",
    results = {
        {type = "item", name = "bonesnake", amount = 20, product = true},
        {type = "item", name = "elder-bonesnake", amount_min = 4, amount_max = 5},
        {type = "item", name = "bone-egg", amount_min = 10, amount_max = 15}
    },
    ingredients = {
        {type = "item", name = "bonesnake", amount = 25}
    }
}

create_husbandry_recipe {
    product = "cabar",
    results = {{type = "item", name = "cabar", amount_min = 20, amount_max = 40}},
    ingredients = {
        {type = "item", name = "cabar", amount = 4}
    }
}

create_husbandry_recipe {
    product = "caddle",
    results = {{type = "item", name = "caddle", amount_min = 20, amount_max = 34}},
    ingredients = {
        {type = "item", name = "caddle", amount = 16}
    }
}

create_husbandry_recipe {
    product = "river-horse",
    results = {{type = "item", name = "river-horse", amount_min = 8, amount_max = 12}},
    ingredients = {
        {type = "item", name = "river-horse", amount = 6}
    }
}

create_husbandry_recipe {
    product = "young-petunial",
    results = {
        {type = "item", name = "young-petunial", amount_min = 0, amount_max = 2, product = true},
        {type = "item", name = "petunial", amount = 2, independent_probability = 0.95}
    },
    ingredients = {
        {type = "item", name = "petunial", amount = 2}
    },
    energy_required = 60,
    style = "breeding"
}

create_husbandry_recipe {
    product = "petunial",
    results = {
        {type = "item", name = "petunial", amount = 1, product = true},
        {type = "item", name = "young-petunial", amount = 7}
    },
    ingredients = {
        {type = "item", name = "young-petunial", amount = 8}
    },
    energy_required = 60
}

create_husbandry_recipe {
    product = "hellfin",
    results = {{type = "item", name = "hellfin", amount_min = 14, amount_max = 34}},
    ingredients = {
        {type = "item", name = "hellfin", amount = 18}
    }
}

create_husbandry_recipe {
    product = "warnal",
    results = {{type = "item", name = "warnal", amount_min = 5, amount_max = 7}},
    ingredients = {
        {type = "item", name = "warnal", amount = 5}
    }
}

create_husbandry_recipe {
    product = "shellscript",
    results = {{type = "item", name = "shellscript", amount_min = 30, amount_max = 60}},
    ingredients = {
        {type = "item", name = "shellscript", amount = 20}
    },
    energy_required = 60
}

create_husbandry_recipe {
    product = "boofish",
    results = {{type = "item", name = "boofish", amount_min = 150, amount_max = 200}},
    ingredients = {
        {type = "item", name = "boofish", amount = 100}
    }
}

create_husbandry_recipe {
    product = "fupper",
    results = {{type = "item", name = "fupper", amount_min = 60, amount_max = 90}},
    ingredients = {
        {type = "item", name = "fupper", amount = 50}
    }
}

create_husbandry_recipe {
    product = "dodkopus",
    results = {{type = "item", name = "dodkopus", amount_min = 18, amount_max = 22}},
    ingredients = {
        {type = "item", name = "dodkopus", amount = 18}
    }
}

create_husbandry_recipe {
    product = "ultra-squibbel",
    results = {
        {type = "item", name = "ultra-squibbel", amount_min = 12, amount_max = 16, product = true},
        {type = "item", name = "miniscule-squibbel", amount = 2},
        {type = "item", name = "miniscule-squibbel", amount = 1, independent_probability = 0.2}
    },
    ingredients = {
        {type = "item", name = "ultra-squibbel", amount = 10},
        {type = "item", name = "miniscule-squibbel", amount = 2}
    }
}

---------------------------------------------------------------------------------------------------
-- << entities >>

if settings.startup["sosciencity-modify-environment"].value then
    -- 'fish' entity to have ducks swimming on water bodies
    -- it seems like the factorio engine treats the order-string of the autoplace definition as some kind of ID, so I'm giving them a distinct one to be sure
    Tirislib.Entity.create {
        type = "fish",
        name = "fishwhirl",
        icon = "__sosciencity-graphics__/graphics/entity/fishwhirl/fishwhirl-1.png",
        icon_size = 128,
        flags = {"placeable-neutral", "not-on-map"},
        minable = {
            mining_time = 0.4,
            results = {
                {type = "item", name = "boofish", amount_min = 5, amount_max = 15},
                {type = "item", name = "fupper", amount_min = 4, amount_max = 10}
            }
        },
        max_health = 40,
        subgroup = "creatures",
        order = "b",
        collision_box = {{-1, -1}, {1, 1}},
        selection_box = {{-0.666, -0.666}, {0.666, 0.666}},
        pictures = {
            {
                filename = "__sosciencity-graphics__/graphics/entity/fishwhirl/fishwhirl-1.png",
                width = 128,
                height = 128,
                scale = 1. / 3.,
                tint = {r = 1, g = 1, b = 1, a = 0.25}
            },
            {
                filename = "__sosciencity-graphics__/graphics/entity/fishwhirl/fishwhirl-2.png",
                width = 128,
                height = 128,
                scale = 1. / 3.,
                tint = {r = 1, g = 1, b = 1, a = 0.25}
            }
        },
        autoplace = { 
            order = "sosciencity-fishwhirl",
            probability_expression = 0.003
        },
        created_effect = {
            type = "direct",
            action_delivery = {
                type = "instant",
                source_effects = {
                    type = "script",
                    effect_id = "sosciencity-fishwhirl-creation"
                }
            }
        }
    }

    -- since Factorio 2.0 a planet only places the entities its map gen settings list
    local nauvis = data.raw["planet"]["nauvis"]
    if nauvis then
        nauvis.map_gen_settings.autoplace_settings.entity.settings["fishwhirl"] = {}
    end

    -- mining a fishwhirl gives fish before the fishing hut, so it unlocks slaughtering them too
    Tirislib.Technology.create {
        name = "sosciencity-unlock-fishwhirl",
        icon = "__sosciencity-graphics__/graphics/icon/fupper-hr.png",
        icon_size = 128,
        prerequisites = {},
        effects = {},
        research_trigger = {type = "mine-entity", entities = {"fishwhirl"}},
        upgrade = false,
        localised_name = {"entity-name.fishwhirl"},
        localised_description = {
            "",
            {"sosciencity-util.unlock-condition"},
            "\n [img=tooltip-category-debug] ",
            {"sosciencity-util.acquisition", {"entity-name.fishwhirl"}}
        }
    }
    for _, recipe_name in pairs({"slaughter-boofish", "slaughter-fupper"}) do
        Tirislib.Recipe.get_by_name(recipe_name):add_unlock("sosciencity-unlock-fishwhirl")
    end
end
