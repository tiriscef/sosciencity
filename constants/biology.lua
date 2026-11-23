local Time = require("constants.time")
local Unit = require("constants.unit")

--- Values regarding carbon-based life-forms
local Biology = {}

-- growth coefficient:\
--  persistent: biomass growth per tick\
--  non-persistent: divider for the 'energy_required'-field, coincidentally also the number of items yielded per second
-- tapping: what a tree tapper gets from this species (tree-tapping.lua), only for persistent species\
--  product: item name\
--  rate: items per tick and tap
Biology.flora = {
    ["apple"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 10 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 10 * Time.minute,
            slope_up_time =  Time.minute,
            time_offset = 0
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-perennial-apple"},
        -- budded onto ortrot rootstock, like its wood
        tapping = {product = "ortrot-syrup", rate = 1 * Unit.per_minute},
        required_module = "apple-sapling"
    },
    ["avocado"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 12 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 8 * Time.minute,
            slope_up_time = 2 * Time.minute,
            time_offset = 3 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.5,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.5,
        recipes = {"farming-perennial-avocado"},
        required_module = "avocado-sapling"
    },
    ["bell-pepper"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 6 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 2 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-annual-bell-pepper", "test-farming-annual-bell-pepper"}
    },
    ["blue-grapes"] = {
        persistent = false,
        growth_coefficient = 1.25,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 7 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 4 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.95,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.75,
        recipes = {"farming-annual-blue-grapes"}
    },
    ["birdsnake"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.75,
            hold_time_max = 8 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 3 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-mushroom-birdsnake"}
    },
    ["brutal-pumpkin"] = {
        persistent = false,
        growth_coefficient = 0.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.7,
            hold_time_max = 8 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 6 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-annual-brutal-pumpkin"}
    },
    ["cherry"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 8 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 8 * Time.minute,
            slope_up_time = 2 * Time.minute,
            time_offset = 5 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.7,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-perennial-cherry"},
        required_module = "cherry-sapling"
    },
    ["chickpea"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 6 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 3 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.6,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-annual-chickpea"}
    },
    ["chromafall"] = {
        persistent = false,
        growth_coefficient = 1.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 7 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 4 * Time.minute
        },
        recipes = {
            "farming-annual-bloomhouse-chromafall"
        }
    },
    ["eggplant"] = {
        persistent = false,
        growth_coefficient = 2,
        growth_variance = {
            max_value = 1,
            min_value = 0.45,
            hold_time_max = 5 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-annual-eggplant"}
    },
    ["endower-flower"] = {
        persistent = false,
        growth_coefficient = 0.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 7 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 5 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 1,
        recipes = {"farming-algae-endower-flower"}
    },
    ["fawoxylas"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.8,
            hold_time_max = 8 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 3 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 4 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-mushroom-fawoxylas"}
    },
    ["gingil-hemp"] = {
        persistent = false,
        growth_coefficient = 1.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.65,
            hold_time_max = 7 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 5 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-annual-gingil-hemp"}
    },
    ["hardcorn-punk"] = {
        persistent = false,
        growth_coefficient = 2,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 6 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 7 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-annual-hardcorn-punk"}
    },
    ["heliofall"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 8 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 6 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 10 * Time.minute
        },
        recipes = {
            "farming-annual-bloomhouse-heliofall"
        }
    },
    ["ignivern"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 10 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 8 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 3 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.5,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.5,
        recipes = {"farming-perennial-crop-ignivern"}
    },
    ["lemon"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.45,
            hold_time_max = 10 * Time.minute,
            slope_down_time = 3 * Time.minute,
            hold_time_min = 7 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 8 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.75,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.75,
        recipes = {"farming-perennial-lemon"},
        -- budded onto zetorn rootstock, like its wood
        tapping = {product = "zetorn-syrup", rate = 1 * Unit.per_minute},
        required_module = "lemon-sapling"
    },
    ["liontooth"] = {
        persistent = false,
        growth_coefficient = 1.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.7,
            hold_time_max = 8 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 2 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-annual-liontooth"}
    },
    ["manok"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 5 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 8 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-annual-manok"}
    },
    ["necrofall"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.4,
            hold_time_max = 6 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 9 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.7,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.7,
        recipes = {
            "farming-annual-bloomhouse-necrofall"
        }
    },
    ["olive"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.65,
            hold_time_max = 12 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 8 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 4 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-perennial-olive", "test-farming-perennial-olive"}
    },
    ["orange"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 10 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 8 * Time.minute,
            slope_up_time = 2 * Time.minute,
            time_offset = 6 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.75,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.75,
        recipes = {"farming-perennial-orange"},
        -- budded onto zetorn rootstock, like its wood
        tapping = {product = "zetorn-syrup", rate = 1 * Unit.per_minute},
        required_module = "orange-sapling"
    },
    ["ortrot"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 10 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 10 * Time.minute,
            slope_up_time = 2 * Time.minute,
            time_offset = 11 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.95,
        recipes = {"farming-perennial-ortrot"},
        required_module = "ortrot-sapling",
        tapping = {product = "ortrot-syrup", rate = 1 * Unit.per_minute}
    },
    ["phytofall-blossom"] = {
        persistent = false,
        growth_coefficient = 2,
        growth_variance = {
            max_value = 1,
            min_value = 0.45,
            hold_time_max = 6 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 6 * Time.minute,
            slope_up_time = 2 * Time.minute,
            time_offset = 2 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.7,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.7,
        recipes = {
            "farming-annual-bloomhouse-phytofall-blossom"
        }
    },
    ["pocelial"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.75,
            hold_time_max = 9 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 3 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 6 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-mushroom-pocelial"}
    },
    ["potato"] = {
        persistent = false,
        growth_coefficient = 1.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.65,
            hold_time_max = 7 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 3 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.7,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-annual-potato"}
    },
    ["pyrifera"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 6 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 2 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 1,
        recipes = {"farming-algae-pyrifera"}
    },
    ["queen-algae"] = {
        persistent = false,
        growth_coefficient = 1.5,
        growth_variance = {
            max_value = 1,
            min_value = 0.4,
            hold_time_max = 5 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 7 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.6,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 1,
        recipes = {"farming-algae-queen-algae"}
    },
    ["razha-bean"] = {
        persistent = false,
        growth_coefficient = 1.75,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 6 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 9 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-annual-razha-bean"}
    },
    ["sesame"] = {
        persistent = false,
        growth_coefficient = 0.8,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 5 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 4 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-annual-sesame"}
    },
    ["sugar-beet"] = {
        persistent = false,
        growth_coefficient = 1.25,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 6 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 6 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-annual-sugar-beet"}
    },
    ["sugar-cane"] = {
        persistent = false,
        growth_coefficient = 2,
        growth_variance = {
            max_value = 1,
            min_value = 0.4,
            hold_time_max = 5 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 4 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.7,
        recipes = {"farming-annual-sugar-cane"}
    },
    ["tello-fruit"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 6 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 10 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.7,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-annual-tello-fruit"}
    },
    ["tomato"] = {
        persistent = false,
        growth_coefficient = 2,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 5 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 5 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-annual-tomato"}
    },
    ["plemnemm-cotton"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.55,
            hold_time_max = 6 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 7 * Time.minute
        },
        --preferred_climate = Climate.temperate,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-annual-plemnemm-cotton"}
    },
    ["red-hatty"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.8,
            hold_time_max = 9 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 3 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 8 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.85,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-mushroom-red-hatty"}
    },
    ["tiriscefing-willow-wood"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.7,
            hold_time_max = 12 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 6 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 7 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.9,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-perennial-tiriscefing-willow-wood", "test-farming-perennial-tiriscefing-willow-wood"},
        tapping = {product = "tiriscefing-willow-syrup", rate = 1 * Unit.per_minute}
    },
    ["unnamed-fruit"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.6,
            hold_time_max = 7 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 8 * Time.minute
        },
        --preferred_climate = Climate.cold,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.moderate,
        --wrong_humidity_coefficient = 0.9,
        recipes = {"farming-annual-unnamed-fruit"}
    },
    ["weird-berry"] = {
        persistent = false,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 6 * Time.minute,
            slope_down_time = Time.minute,
            hold_time_min = 5 * Time.minute,
            slope_up_time = Time.minute,
            time_offset = 3 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.8,
        --preferred_humidity = Humidity.humid,
        --wrong_humidity_coefficient = 0.8,
        recipes = {"farming-annual-weird-berry"}
    },
    ["zetorn"] = {
        persistent = true,
        growth_coefficient = 1,
        growth_variance = {
            max_value = 1,
            min_value = 0.5,
            hold_time_max = 11 * Time.minute,
            slope_down_time = 2 * Time.minute,
            hold_time_min = 9 * Time.minute,
            slope_up_time = 2 * Time.minute,
            time_offset = 10 * Time.minute
        },
        --preferred_climate = Climate.hot,
        --wrong_climate_coefficient = 0.85,
        --preferred_humidity = Humidity.dry,
        --wrong_humidity_coefficient = 0.85,
        recipes = {"farming-perennial-zetorn"},
        required_module = "zetorn-sapling",
        tapping = {product = "zetorn-syrup", rate = 1 * Unit.per_minute}
    }
}

--- Biomass a tree needs for each tap it offers: the n-th tap needs the n-th value.
--- Biomass grows by 1 per second at full farm performance, so these are about 5 min, 20 min and 1 h of growing.
Biology.biomass_per_tap = {300, 1250, 4000}

--- Biomass at which the productivity bonus of perennial farms reaches Biology.biomass_bonus_at_breakpoint.
--- Below it the bonus grows by Biology.biomass_bonus_per_doubling_before for each doubling of biomass, above it by
--- Biology.biomass_bonus_per_doubling_after, so old farms keep growing a little without pulling far ahead.
--- 18000 is 5 h of growing at full farm performance.
Biology.biomass_breakpoint = 18000
Biology.biomass_bonus_at_breakpoint = 40
Biology.biomass_bonus_per_doubling_before = 10
Biology.biomass_bonus_per_doubling_after = 2

--- Returns the localised name of the given species: its flora-species locale, or else the name of its item.
--- @param species string
--- @param item_localised_name locale
--- @return locale
function Biology.get_species_localised_name(species, item_localised_name)
    return {"?", {"flora-species." .. species}, item_localised_name}
end

--- Returns the number of taps a tree of the given biomass offers.
--- @param biomass number
--- @return integer
function Biology.get_tap_count(biomass)
    local count = 0
    for i, threshold in pairs(Biology.biomass_per_tap) do
        if biomass >= threshold then
            count = i
        end
    end
    return count
end

-- create the lookup table
local species_lookup = {}
for _, family in pairs({"flora"}) do
    for name, details in pairs(Biology[family]) do
        for _, recipe_name in pairs(details.recipes) do
            species_lookup[recipe_name] = name
        end
    end
end

--- Returns the species table for the given recipe.
--- @param recipe string?
--- @return table?
function Biology.get_species(recipe)
    return recipe and species_lookup[recipe.name] or nil
end

return Biology
