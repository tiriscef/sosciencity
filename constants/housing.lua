local HousingTrait = require("enums.housing-trait")

--- @class HouseDefinition
--- @field name string internal entity name
--- @field localised_name LocalisedString
--- @field localised_description LocalisedString
--- @field room_count number number of rooms; the inhabitant capacity of the house
--- @field comfort number base comfort level (0–10) before upgrades
--- @field starting_comfort number comfort level the house has right after being built
--- @field max_comfort number highest comfort level reachable through furniture upgrades
--- @field traits HousingTrait[] housing traits influencing caste preferences (sorted in postprocessing)
--- @field is_improvised boolean whether this is improvised housing (a hut); defaults to false in postprocessing
--- @field one_room_per_inhabitant boolean? if true, each inhabitant occupies a full room regardless of room_count math
--- @field alternatives string[]? other entity names that share this definition (e.g. graphical variants)

--- Things that people live in.
local Housing = {}

-- Per-level cost per room to upgrade from (level-1) to level.
-- Multiply by room_count and ceil to get actual item amounts.
Housing.furniture_costs = {
    [1]  = {
        {name = "furniture", amount = 1}
    },
    [2]  = {
        {name = "furniture", amount = 3}
    },
    [3]  = {
        {name = "bed",       amount = 1},
        {name = "furniture", amount = 2}
    },
    [4]  = {
        {name = "bathroom-furniture", amount = 1}
    },
    [5]  = {
        {name = "curtain", amount = 1},
        {name = "carpet",  amount = 1}
    },
    [6]  = {
        {name = "kitchen-furniture", amount = 1}
    },
    [7]  = {
        {name = "furniture", amount = 5},
        {name = "sofa",      amount = 1}
    },
    [8]  = {
        {name = "air-conditioner", amount = 1}
    },
    [9]  = {
        {name = "bathroom-furniture", amount = 3},
        {name = "kitchen-furniture",  amount = 3}
    },
    [10] = {
        {name = "bed",     amount = 1},
        {name = "curtain", amount = 5},
        {name = "carpet",  amount = 5}
    },
}

-- Per-room cost to add a quality tag (one-time). Keyed by HousingTrait enum value.
Housing.tag_costs = {
    [HousingTrait.green]     = {
        {name = "phytofall-blossom", amount = 5}
    },
    [HousingTrait.technical] = {
        {name = "advanced-circuit", amount = 2}
    },
    [HousingTrait.decorated] = {
        {name = "painting", amount = 1},
        {name = "statue",   amount = 1}
    },
}

-- Maps quality tag → required architecture technology name.
Housing.tag_required_tech = {
    [HousingTrait.green]     = "architecture-3",
    [HousingTrait.technical] = "architecture-3",
    [HousingTrait.decorated] = "architecture-3",
}

-- Maps comfort level → required architecture technology name.
Housing.required_tech = {
    [1]  = "architecture-1",
    [2]  = "architecture-1",
    [3]  = "architecture-1",
    [4]  = "architecture-2",
    [5]  = "architecture-2",
    [6]  = "architecture-3",
    [7]  = "architecture-4",
    [8]  = "architecture-5",
    [9]  = "architecture-6",
    [10] = "architecture-7",
}

-- Highest comfort level defined by furniture_costs.
Housing.max_level = Tirislib.LazyLuaq.from_keyset(Housing.required_tech):max()

Housing.values = {
    ["improvised-hut"] = {
        room_count = 4,
        comfort = 0,
        starting_comfort = 0,
        max_comfort = 1,
        is_improvised = true,
        one_room_per_inhabitant = true,
        traits = {HousingTrait.cheap, HousingTrait.individualistic, HousingTrait.low},
        alternatives = {"improvised-hut-2"}
    },
    --[[["improvised-hut-2"] = {
        room_count = 4,
        comfort = 0,
        starting_comfort = 0,
        max_comfort = 3,
        is_improvised = true,
        one_room_per_inhabitant = true,
        qualities = {"cheap", "individualistic", "low"}
    },]]
    --[[["boring-brick-house"] = {
        room_count = 32,
        comfort = 5,
        starting_comfort = 0,
        max_comfort = 8,
        traits = {HousingTrait.cheap, HousingTrait.simple, HousingTrait.copy_paste}
    },]]
    ["panel-block"] = {
        room_count = 40,
        comfort = 4,
        starting_comfort = 0,
        max_comfort = 6,
        traits = {HousingTrait.compact, HousingTrait.simple, HousingTrait.copy_paste, HousingTrait.cheap, HousingTrait.tall}
    },
    ["sheltered-house"] = {
        room_count = 48,
        comfort = 6,
        starting_comfort = 0,
        max_comfort = 7,
        traits = {HousingTrait.sheltered, HousingTrait.compact, HousingTrait.simple, HousingTrait.low}
    },
    ["small-prefabricated-house"] = {
        room_count = 25,
        comfort = 5,
        starting_comfort = 0,
        max_comfort = 8,
        traits = {HousingTrait.compact, HousingTrait.simple, HousingTrait.copy_paste, HousingTrait.cheap}
    },
    ["bunkerhouse"] = {
        room_count = 24,
        comfort = 4,
        starting_comfort = 0,
        max_comfort = 7,
        traits = {HousingTrait.sheltered, HousingTrait.compact, HousingTrait.simple, HousingTrait.low}
    },
    ["huwanic-mansion"] = {
        room_count = 50,
        comfort = 8,
        starting_comfort = 0,
        max_comfort = 10,
        traits = {HousingTrait.spacey, HousingTrait.individualistic, HousingTrait.pompous, HousingTrait.tall}
    },
    ["house5"] = {
        room_count = 180,
        comfort = 8,
        starting_comfort = 0,
        max_comfort = 10,
        traits = {HousingTrait.spacey, HousingTrait.individualistic, HousingTrait.tall}
    },
    ["house1"] = {
        room_count = 12,
        comfort = 3,
        starting_comfort = 0,
        max_comfort = 6,
        traits = {HousingTrait.spacey, HousingTrait.individualistic, HousingTrait.tall}
    },
    ["big-living-container"] = {
        room_count = 24,
        comfort = 1,
        starting_comfort = 0,
        max_comfort = 4,
        traits = {HousingTrait.compact, HousingTrait.simple, HousingTrait.cheap}
    },
    ["living-container"] = {
        room_count = 6,
        comfort = 0,
        starting_comfort = 0,
        max_comfort = 3,
        traits = {HousingTrait.compact, HousingTrait.simple, HousingTrait.cheap, HousingTrait.low, HousingTrait.copy_paste}
    },
    ["barrack-container"] = {
        room_count = 40,
        comfort = 3,
        starting_comfort = 0,
        max_comfort = 6,
        traits = {HousingTrait.compact, HousingTrait.simple, HousingTrait.copy_paste}
    },
    ["balcony-house"] = {
        room_count = 24,
        comfort = 7,
        starting_comfort = 0,
        max_comfort = 10,
        traits = {HousingTrait.spacey, HousingTrait.low, HousingTrait.individualistic}
    },
    ["octopus-complex"] = {
        room_count = 210,
        comfort = 9,
        starting_comfort = 0,
        max_comfort = 10,
        traits = {HousingTrait.low, HousingTrait.compact}
    },
    ["spring-house"] = {
        room_count = 15,
        comfort = 3,
        starting_comfort = 0,
        max_comfort = 6,
        traits = {HousingTrait.low}
    },
    ["summer-house"] = {
        room_count = 30,
        comfort = 5,
        starting_comfort = 0,
        max_comfort = 8,
        traits = {HousingTrait.low, HousingTrait.spacey}
    },
    ["barrack"] = {
        room_count = 40,
        comfort = 4,
        starting_comfort = 0,
        max_comfort = 6,
        traits = {HousingTrait.copy_paste, HousingTrait.cheap, HousingTrait.compact, HousingTrait.simple, HousingTrait.low}
    },
    ["test-house"] = {
        room_count = 200,
        comfort = 10,
        starting_comfort = 0,
        max_comfort = 10,
        traits = {}
    },
    ["test-house-2"] = {
        room_count = 10,
        comfort = 0,
        starting_comfort = 0,
        max_comfort = 3,
        traits = {HousingTrait.compact, HousingTrait.simple, HousingTrait.cheap, HousingTrait.copy_paste}
    },
    ["test-house-3"] = {
        room_count = 20,
        comfort = 3,
        starting_comfort = 0,
        max_comfort = 6,
        traits = {}
    }
}
local houses = Housing.values

--- Whether inhabitants of the caste can live in the house: it needs the rooms for at least one of them.
--- @param house HouseDefinition
--- @param caste CasteDefinition
--- @return boolean
function Housing.allows_caste(house, caste)
    return house.room_count >= caste.required_room_count
end

--- How many inhabitants of the caste the house holds.
--- @param house HouseDefinition
--- @param caste CasteDefinition
--- @return integer
function Housing.get_capacity(house, caste)
    if house.one_room_per_inhabitant then
        return house.room_count
    end
    return math.floor(house.room_count / caste.required_room_count)
end

-- values postprocessing
do
    local to_add = {}

    for _, house in pairs(houses) do
        if house.alternatives then
            for i = 1, #house.alternatives do
                to_add[house.alternatives[i]] = house
            end
        end

        table.sort(house.traits)

        house.is_improvised = house.is_improvised or false
    end

    Tirislib.Tables.set_fields(houses, to_add)

    for name, house in pairs(houses) do
        house.name = name
    end

    Housing.huts =
        Tirislib.LazyLuaq.from(Housing.values):where(
            function(house)
                return house.is_improvised
            end
        ):to_array()
end

return Housing
