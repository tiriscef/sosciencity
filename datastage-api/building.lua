local Building = require("constants.buildings")
local Castes = require("constants.castes")
local Time = require("constants.time")
local Types = require("constants.types")
local Type = require("enums.type")

local range_descriptions = {
    [Type.manufactory] = {"range-description.manufactory"},
    [Type.animal_farm] = {"range-description.animal-farm"},
    [Type.hunting_hut] = {"range-description.hunting-hut"},
    [Type.fishery] = {"range-description.fishery"},
    [Type.dumpster] = {"range-description.dumpster"},
    [Type.market] = {"range-description.market"},
    [Type.water_distributer] = {"range-description.water-distributer"},
    [Type.nightclub] = {"range-description.nightclub"},
    [Type.waterwell] = {"range-description.waterwell"},
    [Type.fertilization_station] = {"range-description.plant-care-station"},
    [Type.pruning_station] = {"range-description.plant-care-station"},
    [Type.tree_tapper] = {"range-description.tree-tapper"},
    [Type.apiary] = {"range-description.apiary"},
    [Type.salt_pond] = {"range-description.fishery"},
    [Type.hospital] = {"range-description.hospital"},
    [Type.improvised_hospital] = {"range-description.hospital"},
    [Type.composter_output] = {"range-description.composter-output"},
    [Type.pharmacy] = {"range-description.pharmacy"},
    [Type.general_ward] = {"range-description.hospital-ward"},
    [Type.psych_ward] = {"range-description.hospital-ward"},
    [Type.intensive_care_unit] = {"range-description.hospital-ward"},
    [Type.gene_clinic] = {"range-description.hospital-ward"},
    [Type.egg_collector] = {"range-description.egg-collector"},
    [Type.caste_education_building] = {"range-description.caste-education-building"},
    [Type.kitchen_for_all] = {"range-description.kitchen-for-all"},
    [Type.empty_house] = {"range-description.housing"}
}

local function apply_building_description(name, def)
    local entity, found = Tirislib.Entity.get_by_name(name)
    if not found then return end

    if def.power_usage then
        entity:append_localised_description(
            "\n\n",
            {"sosciencity-util.power-usage", tostring(def.power_usage * Time.second / 1000)}
        )
    end

    if def.workforce then
        local castes =
            Tirislib.Luaq.from(def.workforce.castes):select(
            function(_, caste_id)
                return Castes.values[caste_id].localised_name_short
            end
        ):call(Tirislib.Locales.create_enumeration, nil, {"sosciencity.or"})

        entity:append_localised_description(
            "\n\n",
            {
                "sosciencity-util.workforce-" .. Types.get_workforce_noun(def.type, def.workforce),
                tostring(def.workforce.count),
                castes
            }
        )
    end

    if def.inhabitant_count then
        entity:add_custom_tooltip {
            name = {"sosciencity.inhabitants-needed"},
            value = tostring(def.inhabitant_count)
        }
    end

    if def.range then
        entity:append_localised_description(
            "\n\n",
            {
                "sosciencity-util.official-looking-point",
                {"sosciencity.range"},
                def.range == "global" and {"sosciencity.global-range"} or
                    {"sosciencity.show-range", tostring(def.range * 2)}
            }
        )

        if range_descriptions[def.type] then
            entity:append_localised_description("\n", {"sosciencity.grey", range_descriptions[def.type]})
        end
    end
end

--- Factorio prototype types whose entities can receive effects.
local CRAFTING_MACHINE_TYPES = {
    ["assembling-machine"] = true,
    ["furnace"] = true,
    ["mining-drill"] = true,
    ["rocket-silo"] = true
}

--- Sosciencity drives the speed and productivity of its citizen-run buildings through
--- LuaEntity::local_effect, which the engine adds on top of module and beacon effects. A building
--- whose output is set by its workers shouldn't also be set by its surroundings.
local CITIZEN_RUN_RECEIVER = {
    uses_beacon_effects = false,
    uses_surface_effects = false
}

--- The lowest limit the engine accepts. Citizen-run buildings need it to get past the default -80%
--- floor, so a barely staffed building can crawl instead of stopping short.
local LOWEST_LIMIT = -0.9999

--- A crafting machine without any allowed effect (the prototype default) ignores local_effect
--- completely, so the runtime couldn't drive it. Any non-empty list lifts that - the script's
--- productivity gets through even when only speed is allowed. Speed only, so a building with module
--- slots doesn't suddenly take productivity modules.
local DEFAULT_ALLOWED_EFFECTS = {"speed"}

--- Gives a citizen-run building the effect receiver its runtime logic needs. Fields that the
--- prototype declares itself win, so a building can opt back into beacons by writing
--- `effect_receiver = {uses_beacon_effects = true}`. A building without allowed effects gets
--- DEFAULT_ALLOWED_EFFECTS.
--- @param name string
--- @param def BuildingDefinition
local function apply_effect_receiver(name, def)
    -- catch-all types are ordinary machines that only take the clockwork bonus - modules and
    -- beacons are supposed to work on those just like on any vanilla machine
    if Types.definitions[def.type].is_catch_all then
        return
    end

    local entity, found = Tirislib.Entity.get_by_name(name)
    if not found or not CRAFTING_MACHINE_TYPES[entity.type] then
        return
    end

    local receiver = Tirislib.Tables.set_fields_passively(entity.effect_receiver or {}, CITIZEN_RUN_RECEIVER)

    -- merged one level deep, so a building that raises a limit's ceiling doesn't silently drop
    -- the floor along with it
    for _, limit in pairs {"speed_limits", "productivity_limits"} do
        receiver[limit] = Tirislib.Tables.set_fields_passively(receiver[limit] or {}, {low = LOWEST_LIMIT})
    end

    entity.effect_receiver = receiver

    if entity.allowed_effects == nil or next(entity.allowed_effects) == nil then
        entity.allowed_effects = Tirislib.Tables.copy(DEFAULT_ALLOWED_EFFECTS)
    end
end

--- Applies sosciencity-specific configuration to an already-registered building entity:
--- description fields (power usage, workforce, range), the effect receiver of citizen-run
--- buildings, and EEI registration.
--- For sosciencity's own buildings the name must already be in constants/buildings.lua.
--- For external buildings pass the definition explicitly; it will be stored in Building.values
--- after postprocessing (disease_frequency_fully_staffed per-minute-fully-staffed → disease_frequency per-tick-per-worker).
--- power_usage must be in J/tick; use Unit.kW to express in kilowatts (e.g. 50 * Unit.kW).
--- @param name string Entity name
--- @param def BuildingDefinition? Building definition; looked up in constants/buildings.lua by name if nil
function Sosciencity.configure_building(name, def)
    if def then
        Building.postprocess(def)
        Building.values[name] = def
    else
        def = Building.values[name]
        if not def then
            error("Sosciencity.configure_building: no building definition found for '" .. name .. "'")
        end
    end

    apply_building_description(name, def)
    apply_effect_receiver(name, def)

    if def.eei then
        Sosciencity.Config.add_eei(name)
    end
end

--- Creates the sprite or animation prototypes of a building's daytime visualisation, one per variant and map.
--- @param name string entity name with a daytime_visualisation in constants/buildings.lua
--- @param parts table[] one sprite-data part per variant, variant 0 first
function Sosciencity.create_daytime_visualisation(name, parts)
    local visualisation = Building.values[name].daytime_visualisation
    local animated = visualisation.animation_speed ~= nil
    local function fail(message)
        error("Sosciencity.create_daytime_visualisation: " .. name .. ": " .. message)
    end

    if not visualisation.interval then
        fail("no interval")
    end
    if #parts ~= visualisation.variants then
        fail(#parts .. " parts for " .. visualisation.variants .. " variants")
    end

    for index, part in pairs(parts) do
        if animated then
            if math.abs(part.animation_speed - visualisation.animation_speed) > 1e-9 then
                fail("the sprites' animation_speed doesn't match the definition's")
            end
            local loop = part.frame_sequence and #part.frame_sequence or part.frame_count
            if visualisation.half_cycle_offset and loop ~= 2 * visualisation.half_cycle_offset then
                fail("half_cycle_offset isn't half the loop")
            end
        end

        for map, sheet in pairs(part.maps) do
            if Building.recipe_visualisation_maps[map] then
                local prototype
                if animated then
                    -- the render object sets the speed and how the map is drawn
                    prototype = Tirislib.Entity.create_animation_from_sprite_data(part, {map}).layers[1]
                    prototype.draw_as_light = nil
                    prototype.draw_as_glow = nil
                    prototype.animation_speed = nil
                    prototype.type = "animation"
                else
                    prototype = {
                        type = "sprite",
                        filename = sheet.filenames[1],
                        width = sheet.width,
                        height = sheet.height,
                        shift = sheet.shift,
                        scale = sheet.scale or 0.5
                    }
                end
                prototype.name = Building.get_daytime_visualisation_name(name, index - 1, map)
                Tirislib.Prototype.create(prototype)
            end
        end
    end
end
