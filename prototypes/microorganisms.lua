local microorganisms = {
    {
        name = "mynellia",
        base_color = {r = 0.164, g = 0.813, b = 0.411},
        flow_color = {r = 0.164, g = 0.813, b = 0.411}
    },
    {
        name = "solfaen",
        base_color = {r = 0.944, g = 0.180, b = 0.063},
        flow_color = {r = 0.944, g = 0.383, b = 0.178}
    },
    {
        name = "pemtenn",
        base_color = {r = 0.000, g = 0.800, b = 1.000},
        flow_color = {r = 0.000, g = 0.478, b = 0.600}
    },
    {
        name = "flinnum",
        base_color = {r = 0.117, g = 0.667, b = 0.231},
        flow_color = {r = 0.273, g = 0.782, b = 0.632}
    },
    {
        name = "fiicorum",
        base_color = {r = 0.944, g = 0.180, b = 0.063},
        flow_color = {r = 0.944, g = 0.383, b = 0.178}
    },
}

Tirislib.Fluid.batch_create(
    microorganisms,
    {
        default_temperature = 10,
        max_temperature = 100,
        base_color = {r = 0.151, g = 0.483, b = 0.933},
        flow_color = {r = 0.151, g = 0.483, b = 0.933},
        subgroup = "sosciencity-microorganisms"
    }
)

local function create_enrichment_recipe(details)
    local product = Tirislib.Fluid.get_by_name(Tirislib.RecipeGenerator.get_product_entry(details).name)

    Tirislib.RecipeGenerator.merge_prototypes(details, {
        energy_required = 4,
        localised_name = {"recipe-name.enrichment", product:get_localised_name()},
        localised_description = {"recipe-description.enrichment", product:get_localised_name()},
        icon = product.icon,
        icon_size = 64,
        do_index_fluid_ingredients = true,
        do_index_fluid_results = true,
        auto_recycle = false
    })

    return Tirislib.RecipeGenerator.create(details):add_category_layer("enrichment")
end

local function create_pure_culture_recipe(details)
    local product = Tirislib.Fluid.get_by_name(Tirislib.RecipeGenerator.get_product_entry(details).name)

    Tirislib.RecipeGenerator.merge_prototypes(details, {
        ingredients = {{type = "fluid", name = product.name, amount = 10}},
        energy_required = 4,
        localised_name = {"recipe-name.pure-culture", product:get_localised_name()},
        localised_description = {"recipe-description.pure-culture", product:get_localised_name()},
        icon = product.icon,
        icon_size = 64,
        do_index_fluid_ingredients = true,
        do_index_fluid_results = true,
        auto_recycle = false
    })

    return Tirislib.RecipeGenerator.create(details):add_category_layer("pure-culture")
end

create_enrichment_recipe {
    results = {{type = "fluid", name = "mynellia", amount = 10}},
    ingredients = {
        {type = "fluid", name = "water", amount = 10}
    },
    category = "sosciencity-algae-farm",
    unlock = "basic-biotechnology"
}

create_pure_culture_recipe {
    results = {{type = "fluid", name = "mynellia", amount = 100}},
    ingredients = {
        {type = "fluid", name = "water", amount = 90}
    },
    category = "sosciencity-algae-farm",
    unlock = "basic-biotechnology"
}

create_enrichment_recipe {
    results = {{type = "fluid", name = "solfaen", amount = 10, independent_probability = 0.2}},
    ingredients = {
        {type = "fluid", name = "clean-water", amount = 10}
    },
    category = "sosciencity-algae-farm",
    unlock = "basic-biotechnology"
}

create_pure_culture_recipe {
    results = {{type = "fluid", name = "solfaen", amount = 100}},
    ingredients = {
        {type = "fluid", name = "clean-water", amount = 90}
    },
    category = "sosciencity-algae-farm",
    unlock = "basic-biotechnology"
}

create_enrichment_recipe {
    results = {{type = "fluid", name = "pemtenn", amount = 10}},
    ingredients = {
        {type = "fluid", name = "clean-water", amount = 10},
        {type = "item", name = "blue-grapes", amount = 2}
    },
    category = "sosciencity-fermentation-tank",
    unlock = "fermentation"
}

create_pure_culture_recipe {
    results = {{type = "fluid", name = "pemtenn", amount = 100}},
    ingredients = {
        {type = "fluid", name = "sugar-medium", amount = 90}
    },
    category = "sosciencity-fermentation-tank",
    unlock = "fermentation"
}

create_enrichment_recipe {
    results = {{type = "fluid", name = "flinnum", amount = 10, independent_probability = 0.2}},
    ingredients = {
        {type = "fluid", name = "sugar-medium", amount = 10},
        {type = "item", name = "mold", amount = 2}
    },
    category = "sosciencity-bioreactor",
    unlock = "basic-biotechnology"
}

create_pure_culture_recipe {
    results = {{type = "fluid", name = "flinnum", amount = 100}},
    ingredients = {
        {type = "fluid", name = "sugar-medium", amount = 90}
    },
    category = "sosciencity-bioreactor",
    unlock = "basic-biotechnology"
}

create_enrichment_recipe {
    results = {{type = "fluid", name = "fiicorum", amount = 10, independent_probability = 0.2}},
    ingredients = {
        {theme = "soil", amount = 2},
        {type = "fluid", name = "sugar-medium", amount = 10},
        {type = "fluid", name = "steam", amount = 50},
        {type = "item", name = "pemtenn-extract", amount = 1},
        {type = "item", name = "mold", amount = 2}
    },
    category = "sosciencity-bioreactor",
    unlock = "genetic-neogenesis"
}

create_pure_culture_recipe {
    results = {{type = "fluid", name = "fiicorum", amount = 100}},
    ingredients = {
        {type = "fluid", name = "sugar-medium", amount = 90},
        {type = "fluid", name = "steam", amount = 50},
        {type = "item", name = "pemtenn-extract", amount = 1}
    },
    category = "sosciencity-bioreactor",
    unlock = "genetic-neogenesis"
}

-- several native microorganisms on one gel, for the microorganism study of the Orchid Paradise (it has no fluid input)
Tirislib.Item.create {
    type = "item",
    name = "mixed-culture",
    use_placeholder_icon = true,
    subgroup = "sosciencity-microorganisms",
    stack_size = 100
}

Tirislib.RecipeGenerator.create {
    name = "mixed-culture",
    results = {
        {type = "item", name = "mixed-culture", amount = 1}
    },
    ingredients = {
        {type = "fluid", name = "flinnum", amount = 10},
        {type = "fluid", name = "fiicorum", amount = 10},
        {type = "fluid", name = "mynellia", amount = 10},
        {type = "item", name = "agarose", amount = 1}
    },
    energy_required = 10,
    category = "sosciencity-bioreactor",
    unlock = "microbial-ecology",
    auto_recycle = false
}
