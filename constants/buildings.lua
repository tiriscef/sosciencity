local DiseaseCategory = require("enums.disease-category")
local EK = require("enums.entry-key")
local SubentityType = require("enums.subentity-type")
local Type = require("enums.type")

local Time = require("constants.time")
local Unit = require("constants.unit")
local Housing = require("constants.housing")

--- Defines the general custom properties for various entities.
local Building = {}

--- Definition table for a Custom Building
--- @class BuildingDefinition
--- @field type Type
--- @field range integer|string tiles in every direction or 'global'
--- @field power_usage number in J/tick
--- @field speed number in 1/tick, depends on type
--- @field workforce WorkforceDefinition
--- @field auto_name string? name of the auto-naming scheme in AutoNames (see classes/auto-names.lua); omit to skip auto-naming
--- @field eei boolean? if true, an EEI is registered so the building can consume power
--- @field inhabitant_count integer? number of inhabitants the building needs to function (shown as a tooltip)
--- @field recipe_visualisation RecipeVisualisationDefinition? shows what the building is currently working on (crafting machines only)
--- @field taps integer? how many taps a tree tapper works at full performance
--- @field forage_needed number? forage an apiary needs to work at full speed
--- @field forage number? forage a farm offers to the apiaries in range while it grows something, shared by all of them; absent means bees find nothing there
--- @field daytime_visualisation DaytimeVisualisationDefinition? a sprite or animation on top of the building that changes with the daytime

--- Definition table for a building's workforce
--- @class WorkforceDefinition
--- @field count integer Count of workers needed
--- @field castes Type[] array of casteIDs that can work in this building
--- @field disease_category DiseaseCategory the category of diseases that this work can cause
--- @field disease_frequency_fully_staffed number? disease progress per tick for a fully staffed building; postprocess divides by count to derive disease_frequency
--- @field disease_frequency number disease progress per worker per tick
--- @field happiness_weight number how much worker happiness affects this building's performance (0 = none, 1 = full effect)
--- @field noun string? stem for the workforce labels (e.g. "recruits"); overrides the type-level default, which itself falls back to "staff". Requires locale keys <noun>, target-<noun>, show-<noun>, not-enough-<noun> (and sosciencity-util.workforce-<noun> for the entity tooltip)

--- A sprite on top of the building that follows the active recipe
--- (the atelier's focus corner shows the piece the artists are working on).
--- Each variant needs sprite prototypes named by Building.get_recipe_visualisation_sprite.
--- @class RecipeVisualisationDefinition
--- @field default string variant shown when no recipe is set or the recipe has no variant of its own
--- @field by_recipe table<string, string> recipe name -> variant

--- A sprite or animation on top of the building that changes with the daytime of its surface. The day is split into
--- equal slices, one variant each. The prototypes come from Sosciencity.create_daytime_visualisation.
--- @class DaytimeVisualisationDefinition
--- @field variants integer number of variants; variant 0 starts at noon (daytime 0)
--- @field interval integer ticks between two checks for a new variant (a script.on_nth_tick, so not 10: the update cycle has it)
--- @field count_down boolean? the variants follow each other in descending order
--- @field animation_speed number? frames per tick: animations if set, otherwise sprites
--- @field half_cycle_offset integer? the variants cover half a cycle: each time they wrap around, the animation jumps by this many frames

--- The standard range for connections where the huwans are supposed to walk to the entity.
local range_by_foot = 50

--- Values of various custom behaviours I implemented for the Custom Buildings.<br>
--- **range:** number (tiles in every direction) or "global"<br>
--- **power_usage:** number (J/tick; use Unit.kW, e.g. 50 * Unit.kW)<br>
--- **speed:** number (1/tick)<br>
--- **workforce:** WorkforceDefinition<br>
--- **disease_frequency_fully_staffed:** define the rate for a full crew; postprocess divides by count into disease_frequency (per-worker-per-tick)
Building.values = {
    ["algae-farm"] = {
        type = Type.farm,
        accepts_plant_care = false
    },
    ["aquafarm"] = {
        type = Type.animal_farm,
        range = 50
    },
    ["apiary"] = {
        type = Type.apiary,
        range = 20,
        forage_needed = 2
    },
    ["arboretum"] = {
        type = Type.farm,
        open_environment = true,
        accepts_plant_care = true,
        forage = 1
    },
    ["architectural-office"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 8,
            castes = {Type.clockwork, Type.gleam, Type.foundry},
            disease_category = DiseaseCategory.office_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "architects"
        }
    },
    ["atelier"] = {
        type = Type.manufactory,
        workforce = {
            count = 8,
            castes = {Type.ember},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "artists"
        },
        recipe_visualisation = {
            default = "idle",
            by_recipe = {
                ["sketch"] = "sketch",
                ["mosaic"] = "mosaic",
                ["painting"] = "painting",
                ["statue"] = "statue",
                ["jewellery"] = "jewellery",
                ["mixtape"] = "mixtape",
                ["found-art"] = "found-art",
                ["kinetic-sculpture"] = "kinetic-sculpture",
                ["novel"] = "novel"
            }
        }
    },
    ["bloomhouse"] = {
        type = Type.farm,
        forage = 0.5,
        workforce = {
            count = 2,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "gardeners"
        },
        accepts_plant_care = true
    },
    ["city-combinator"] = {
        type = Type.city_combinator
    },
    ["clockwork-hq"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 20,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.hard_work,
            disease_frequency_fully_staffed = 0.2 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["clockwork-mine"] = {
        type = Type.manufactory,
        profits_from_mining_productivity = true,
        workforce = {
            count = 10,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.hard_work,
            disease_frequency_fully_staffed = 0.2 * Unit.per_minute,
            happiness_weight = 1,
            noun = "miners"
        }
    },
    ["clockwork-quarry"] = {
        type = Type.manufactory,
        profits_from_mining_productivity = true,
        workforce = {
            count = 10,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.hard_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "miners"
        }
    },
    ["composting-silo"] = {
        type = Type.composter,
        capacity = 5000
    },
    ["composting-silo-output"] = {
        type = Type.composter_output,
        range = 5
    },
    ["cold-storage-warehouse"] = {
        type = Type.cold_storage,
        power_usage = 300 * Unit.kW,
        spoil_slowdown = 0.9,
        eei = true
    },
    ["egg-collecting-station"] = {
        type = Type.egg_collector,
        range = 40
    },
    ["ember-hq"] = {
        type = Type.manufactory,
        range = range_by_foot,
        auto_name = "ember-hq",
        workforce = {
            count = 20,
            castes = {Type.ember},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "artists"
        }
    },
    ["experimental-workshop"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 8,
            castes = {Type.foundry},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "researchers"
        }
    },
    ["farm"] = {
        type = Type.farm,
        open_environment = true,
        accepts_plant_care = true,
        forage = 1
    },
    ["fertilization-station"] = {
        type = Type.fertilization_station,
        range = 30,
        humus_capacity = 100, -- Keep that fairly small. The purpose is mainly to create a buffer for fractions of humus items and reducing the number of inventory API calls.
        eei = true
    },
    ["fishing-hut"] = {
        type = Type.fishery,
        range = 30,
        water_tiles = 300,
        workforce = {
            count = 4,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.fishing_hut,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "gatherers"
        }
    },
    ["foundry-hq"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 20,
            castes = {Type.foundry},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "researchers"
        }
    },
    ["general-ward"] = {
        type = Type.general_ward,
        range = 15,
        slots = 5,
        speed = 1 / Time.minute,
        workforce = {
            count = 5,
            castes = {Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 50 * Unit.kW,
        eei = true
    },
    ["gene-clinic"] = {
        type = Type.gene_clinic,
        range = 15,
        slots = 2,
        speed = 1 / Time.minute,
        workforce = {
            count = 4,
            castes = {Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 200 * Unit.kW,
        eei = true
    },
    ["gleam-hq"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 20,
            castes = {Type.gleam},
            disease_category = DiseaseCategory.office_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "researchers"
        }
    },
    ["greenhouse"] = {
        type = Type.farm,
        accepts_plant_care = true,
        forage = 0.5
    },
    ["groundwater-pump"] = {
        type = Type.waterwell,
        range = 30
    },
    ["gunfire-hq"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 10,
            castes = {Type.gunfire},
            disease_category = DiseaseCategory.hard_work,
            disease_frequency_fully_staffed = 0.2 * Unit.per_minute,
            happiness_weight = 1
        },
        subentities = {
            SubentityType.turret_gunfire_hq1,
            SubentityType.turret_gunfire_hq2,
            SubentityType.turret_gunfire_hq3,
            SubentityType.turret_gunfire_hq4
        },
        subentity_offsets = {
            [SubentityType.turret_gunfire_hq1] = {x = 3.9, y = 0.4},
            [SubentityType.turret_gunfire_hq2] = {x = 3.9, y = -5.25},
            [SubentityType.turret_gunfire_hq3] = {x = -3.9, y = 0.4},
            [SubentityType.turret_gunfire_hq4] = {x = -3.9, y = -5.25}
        }
    },
    ["hospital"] = {
        type = Type.hospital,
        range = 150,
        slots = 10,
        speed = 1 / Time.minute,
        workforce = {
            count = 10,
            castes = {Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 100 * Unit.kW,
        eei = true
    },
    ["hunting-hut"] = {
        type = Type.hunting_hut,
        range = 30,
        tree_count = 100,
        workforce = {
            count = 4,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.hunting_hut,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "gatherers"
        }
    },
    ["huwanities-faculty"] = {
        type = Type.caste_education_building,
        range = range_by_foot,
        workforce = {
            count = 5,
            castes = {Type.ember},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.01 * Unit.per_minute,
            happiness_weight = 1
        },
        result_caste = Type.gleam
    },
    ["industrial-animal-farm"] = {
        type = Type.animal_farm,
        range = 50
    },
    ["intensive-care-unit"] = {
        type = Type.intensive_care_unit,
        range = 15,
        slots = 3,
        speed = 1 / Time.minute,
        workforce = {
            count = 8,
            castes = {Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 150 * Unit.kW,
        eei = true
    },
    ["kitchen-for-all"] = {
        type = Type.kitchen_for_all,
        range = range_by_foot,
        inhabitant_count = 20,
        auto_name = "kitchen-for-all"
    },
    ["market-hall"] = {
        type = Type.market,
        range = range_by_foot,
        eei = true
    },
    ["medbay"] = {
        type = Type.improvised_hospital,
        range = 50,
        slots = 3,
        speed = 1 / Time.minute,
        workforce = {
            count = 5,
            castes = {Type.orchid, Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 50 * Unit.kW,
        eei = true
    },
    ["medical-school"] = {
        type = Type.caste_education_building,
        range = range_by_foot,
        workforce = {
            count = 5,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.01 * Unit.per_minute,
            happiness_weight = 1
        },
        result_caste = Type.plasma
    },
    ["military-school"] = {
        type = Type.caste_education_building,
        range = range_by_foot,
        workforce = {
            count = 10,
            castes = {Type.ember, Type.orchid, Type.clockwork},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.01 * Unit.per_minute,
            happiness_weight = 1,
            noun = "recruits"
        },
        result_caste = Type.gunfire
    },
    ["mushroom-farm"] = {
        type = Type.farm,
        accepts_plant_care = false
    },
    ["natural-sciences-faculty"] = {
        type = Type.caste_education_building,
        range = range_by_foot,
        workforce = {
            count = 5,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.01 * Unit.per_minute,
            happiness_weight = 1
        },
        result_caste = Type.foundry,
        -- the Foucault pendulum: the bob passes the centre every 120 ticks, at the same frame in every variant
        daytime_visualisation = {
            variants = 16,
            interval = 120,
            count_down = true,
            animation_speed = 0.4,
            half_cycle_offset = 48
        }
    },
    ["nightclub"] = {
        type = Type.nightclub,
        range = range_by_foot,
        auto_name = "nightclub",
        power_usage = 100 * Unit.kW,
        eei = true
    },
    ["orangery"] = {
        type = Type.farm,
        accepts_plant_care = true,
        forage = 0.5
    },
    ["orchid-food-factory"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 10,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "cooks"
        }
    },
    ["orchid-hq"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 20,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.05 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["orchid-paradise"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 4,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.05 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["pharmacy"] = {
        type = Type.pharmacy,
        range = 15
    },
    ["psych-ward"] = {
        type = Type.psych_ward,
        range = 15,
        slots = 5,
        speed = 1 / Time.minute,
        workforce = {
            count = 5,
            castes = {Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 50 * Unit.kW,
        eei = true
    },
    ["psychology-institute"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 8,
            castes = {Type.gleam},
            disease_category = DiseaseCategory.office_work,
            disease_frequency_fully_staffed = 0.05 * Unit.per_minute,
            happiness_weight = 1,
            noun = "researchers"
        }
    },
    ["robo-pruning-station"] = {
        type = Type.pruning_station,
        range = 30,
        slots = 5,
        power_usage = 150 * Unit.kW,
        eei = true
    },
    ["salt-pond"] = {
        type = Type.salt_pond,
        range = 10.5,
        water_tiles = 45
    },
    ["social-observatory"] = {
        type = Type.social_observatory,
        range = range_by_foot,
        workforce = {
            count = 8,
            castes = {Type.gleam},
            disease_category = DiseaseCategory.office_work,
            disease_frequency_fully_staffed = 0.05 * Unit.per_minute,
            happiness_weight = 1,
            noun = "researchers"
        },
        target_population = 200,
        min_castes = 3,
        caste_bonus = 10
    },
    ["storage-cellar"] = {
        type = Type.cold_storage,
        spoil_slowdown = 0.6,
        eei = true
    },
    ["tech-institute"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 8,
            castes = {Type.foundry},
            disease_category = DiseaseCategory.office_work,
            disease_frequency_fully_staffed = 0.05 * Unit.per_minute,
            happiness_weight = 1,
            noun = "researchers"
        }
    },
    ["tinkering-workshop"] = {
        type = Type.manufactory,
        range = range_by_foot,
        workforce = {
            count = 8,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["trash-site"] = {
        type = Type.dumpster,
        range = range_by_foot
    },
    ["tree-tapper"] = {
        type = Type.tree_tapper,
        range = 25,
        taps = 8,
        workforce = {
            count = 2,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1,
            noun = "tappers"
        }
    },
    ["upbringing-station"] = {
        type = Type.upbringing_station,
        power_usage = 150 * Unit.kW,
        power_drain = 5,
        capacity = 20,
        eei = true
    },
    ["waste-dump"] = {
        type = Type.waste_dump,
        capacity = 200000,
        eei = true
    },
    ["water-tower"] = {
        type = Type.water_distributer,
        range = 70
    },
    ["zeppelin-port"] = {
        type = Type.immigration_port,
        interval = 1000,
        random_interval = 1000,
        capacity = 100,
        materials = {
            ["rope"] = 20
        }
    },
    ["test-dumpster"] = {
        type = Type.dumpster,
        range = 42,
        eei = true
    },
    -- only variant 0 has a lightmap
    ["test-daytime-sprite"] = {
        type = Type.dumpster,
        range = 42,
        daytime_visualisation = {
            variants = 4,
            interval = 60
        }
    },
    ["test-market"] = {
        type = Type.market,
        range = 42,
        eei = true
    },
    ["test-hospital"] = {
        type = Type.hospital,
        range = 42,
        slots = 5,
        speed = 20 / Time.second,
        workforce = {
            count = 20,
            castes = {Type.plasma},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        power_usage = 50 * Unit.kW,
        eei = true
    },
    ["test-hospital-no-workforce"] = {
        type = Type.hospital,
        range = 42,
        slots = 5,
        speed = 20 / Time.second,
        eei = true
    },
    ["test-hospital-workforce-no-power"] = {
        type = Type.hospital,
        range = 42,
        slots = 5,
        speed = 20 / Time.second,
        workforce = {
            count = 20,
            castes = {Type.plasma}
        }
    },
    ["test-psych-ward"] = {
        type = Type.psych_ward,
        range = 42,
        slots = 5,
        speed = 20 / Time.second,
        power_usage = 50 * Unit.kW,
        eei = true
    },
    ["test-psych-ward-no-workforce"] = {
        type = Type.psych_ward,
        range = 42,
        slots = 2,
        speed = 20 / Time.second,
        eei = true
    },
    ["test-general-ward-no-workforce"] = {
        type = Type.general_ward,
        range = 42,
        slots = 2,
        speed = 20 / Time.second,
        eei = true
    },
    ["test-night-club"] = {
        type = Type.nightclub,
        range = 42,
        auto_name = "nightclub",
        eei = true
    },
    ["test-water-distributer"] = {
        type = Type.water_distributer,
        range = 42
    },
    ["test-water-distributer-powered"] = {
        type = Type.water_distributer,
        range = 42,
        power_usage = 50 * Unit.kW,
        eei = true
    },
    ["test-fishery"] = {
        type = Type.fishery,
        range = 30,
        water_tiles = 300,
        workforce = {
            count = 20,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.fishing_hut,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["test-hunting-hut"] = {
        type = Type.hunting_hut,
        range = 30,
        tree_count = 50,
        workforce = {
            count = 5,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.hunting_hut,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["test-salt-pond"] = {
        type = Type.salt_pond,
        range = 10,
        water_tiles = 50
    },
    ["test-composter"] = {
        type = Type.composter,
        capacity = 5000,
        eei = true
    },
    ["test-compost-output"] = {
        type = Type.composter_output,
        range = 5,
        eei = true
    },
    ["test-pharmacy"] = {
        type = Type.pharmacy,
        range = "global",
        eei = true
    },
    ["test-upbringing-station"] = {
        type = Type.upbringing_station,
        power_usage = 100 * Unit.kW,
        capacity = 40,
        eei = true
    },
    ["test-egg-collector"] = {
        type = Type.egg_collector,
        range = 42,
        eei = true
    },
    ["test-kitchen-for-all"] = {
        type = Type.kitchen_for_all,
        range = 42,
        inhabitant_count = 0
    },
    ["test-ember-manufactory"] = {
        type = Type.manufactory,
        workforce = {
            count = 10,
            castes = {Type.ember},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        eei = true
    },
    ["test-orchid-manufactory"] = {
        type = Type.manufactory,
        workforce = {
            count = 10,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        },
        eei = true
    },
    ["test-mining-manufactory"] = {
        type = Type.manufactory,
        profits_from_mining_productivity = true,
        workforce = {
            count = 10,
            castes = {Type.clockwork},
            disease_category = DiseaseCategory.hard_work,
            disease_frequency_fully_staffed = 0.2 * Unit.per_minute,
            happiness_weight = 1
        },
        eei = true
    },
    ["test-animal-farm"] = {
        type = Type.animal_farm
    },
    ["test-farm"] = {
        type = Type.farm,
        open_environment = true,
        accepts_plant_care = true,
        forage = 1
    },
    -- with a workforce, for the code paths that need one (status without workers)
    ["test-staffed-farm"] = {
        type = Type.farm,
        open_environment = true,
        accepts_plant_care = true,
        forage = 1,
        workforce = {
            count = 2,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["test-fertilization-station"] = {
        type = Type.fertilization_station,
        range = 10,
        humus_capacity = 100,
        eei = true
    },
    ["test-pruning-station"] = {
        type = Type.pruning_station,
        range = 10,
        slots = 5,
        eei = true
    },
    ["test-apiary"] = {
        type = Type.apiary,
        range = 10,
        forage_needed = 2
    },
    ["test-closed-farm"] = {
        type = Type.farm,
        forage = 0.5
    },
    ["test-forageless-farm"] = {
        type = Type.farm
    },
    ["test-tree-tapper"] = {
        type = Type.tree_tapper,
        range = 10,
        taps = 4
    },
    -- with a workforce, for the code paths that need one (status without workers)
    ["test-staffed-tree-tapper"] = {
        type = Type.tree_tapper,
        range = 10,
        taps = 4,
        workforce = {
            count = 2,
            castes = {Type.orchid},
            disease_category = DiseaseCategory.moderate_work,
            disease_frequency_fully_staffed = 0.1 * Unit.per_minute,
            happiness_weight = 1
        }
    },
    ["test-waste-dump"] = {
        type = Type.waste_dump,
        capacity = 50,
        eei = true
    },
    ["test-immigration-port"] = {
        type = Type.immigration_port,
        interval = 100,
        random_interval = 1,
        capacity = 10,
        materials = {
            ["rope"] = 5
        }
    },
    ["test-social-observatory"] = {
        type = Type.social_observatory,
        range = 42,
        target_population = 50,
        min_castes = 2,
        caste_bonus = 10
    },
    ["test-cold-storage"] = {
        type = Type.cold_storage,
        spoil_slowdown = 0.6,
        eei = true
    },
    ["test-cold-storage-powered"] = {
        type = Type.cold_storage,
        power_usage = 300 * Unit.kW,
        spoil_slowdown = 0.9,
        eei = true
    },
    ["test-waterwell"] = {
        type = Type.waterwell,
        range = 30
    }
}
local buildings = Building.values

--- Logistic modes the cold storage warehouse has a logistic system variant for.
--- The variants are named like the vanilla chests ("passive-provider-cold-storage-warehouse")
--- and keep food fresh exactly like the plain warehouse.
Building.cold_storage_logistic_modes = {"passive-provider", "active-provider", "storage", "buffer", "requester"}
for _, mode in pairs(Building.cold_storage_logistic_modes) do
    buildings[mode .. "-cold-storage-warehouse"] = Tirislib.Tables.copy(buildings["cold-storage-warehouse"])
end

--- Applies unit conversions to a building definition in place.
--- disease_frequency_fully_staffed: per-minute for full crew to disease_frequency per-worker-per-tick.
--- @param def BuildingDefinition
function Building.postprocess(def)
    if def.workforce and def.workforce.disease_frequency_fully_staffed then
        def.workforce.disease_frequency = def.workforce.disease_frequency_fully_staffed / def.workforce.count
    end
end

-- values postprocessing
for _, details in pairs(Building.values) do
    Building.postprocess(details)
end

local houses = Housing.values
local housing_details = {
    range = range_by_foot, -- range 'by foot'
    power_usage = 1 * Unit.kW -- Will be set dynamically, depending on the number of inhabitants. This dummy value will assure the eei is spawned upon placement.
}

--- The maps a recipe visualisation variant can have (as in the sosciencity-blender-tools sprite-data.lua),
--- with the sprite name suffix and how the control stage draws them.
Building.recipe_visualisation_maps = {
    diffuse = {suffix = "", light_mode = "occluder"},
    glow = {suffix = "-glow", light_mode = "glow"},
    lightmap = {suffix = "-light", light_mode = "light"}
}

--- Name of the sprite prototype that shows the given map of a recipe visualisation variant.
--- @param building string entity name
--- @param variant string
--- @param map string key of Building.recipe_visualisation_maps
--- @return string
function Building.get_recipe_visualisation_sprite(building, variant, map)
    return building .. "-recipe-visualisation-" .. variant .. Building.recipe_visualisation_maps[map].suffix
end

--- Returns all variants of a recipe visualisation (the default and every recipe's variant).
--- @param visualisation RecipeVisualisationDefinition
--- @return table<string, boolean> set of variant names
function Building.get_recipe_visualisation_variants(visualisation)
    local variants = {[visualisation.default] = true}
    for _, variant in pairs(visualisation.by_recipe) do
        variants[variant] = true
    end
    return variants
end

--- Name of the sprite or animation prototype that shows the given map of a daytime visualisation variant.
--- @param building string entity name
--- @param variant integer 0-based
--- @param map string key of Building.recipe_visualisation_maps
--- @return string
function Building.get_daytime_visualisation_name(building, variant, map)
    return string.format("%s-daytime-%02d%s", building, variant, Building.recipe_visualisation_maps[map].suffix)
end

--- Returns the Custom Building specification of this entry or an empty table if this entry isn't an actual Custom Building.
function Building.get(entry)
    return Building.get_by_name(entry[EK.name])
end

--- Returns the Custom Building specification of the entity with this name, houses included,
--- or an empty table if it isn't an actual Custom Building.
--- @param name string entity name
--- @return table
function Building.get_by_name(name)
    return buildings[name] or (houses[name] and housing_details) or {}
end

return Building
