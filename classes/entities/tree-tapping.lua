local Comb = require("enums.performance-combination")
local Dim = require("enums.performance-dimension")
local EK = require("enums.entry-key")
local PE = require("enums.performance-effect")
local PK = require("enums.performance-key")
local Type = require("enums.type")

local Biology = require("constants.biology")
local Buildings = require("constants.buildings")

local Entity = require("classes.entity")
local Inventories = require("classes.inventories")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")
local Workforce = require("classes.inhabitants.workforce")

local get_building_details = Buildings.get
local evaluate_workforce = Workforce.evaluate
local evaluate_worker_happiness = Workforce.evaluate_worker_happiness
local effective_slots = Entity.effective_slots
local get_bottleneck_status = Entity.get_bottleneck_status
local get_chest_inventory = Inventories.get_chest_inventory
local try_insert = Inventories.try_insert
local try_get = Register.try_get
local flora = Biology.flora
local floor = math.floor
local min = math.min

--- Static class for tree tapping: tree tappers claim the taps that the trees of farms in range offer
--- and output what the trees give. The trees decide how many taps they offer (by biomass), the tapper
--- how many it can work (by performance). Claims are recorded on both sides and validated by both.
local TreeTapping = {}

--- Names of all products that trees can be tapped for, sorted. Tappers are allowed or forbidden to tap
--- by product, as several species can give the same one (budded fruit trees give their rootstock's syrup).
--- @type string[]
TreeTapping.products = {}

--- Names of the species that give each product, sorted.
--- @type table<string, string[]>
TreeTapping.species_by_product = {}

for species, details in pairs(flora) do
    local tapping = details.tapping
    if tapping then
        local product = tapping.product
        local species_list = TreeTapping.species_by_product[product]
        if not species_list then
            species_list = {}
            TreeTapping.species_by_product[product] = species_list
            TreeTapping.products[#TreeTapping.products + 1] = product
        end
        species_list[#species_list + 1] = species
    end
end
table.sort(TreeTapping.products)
for _, species_list in pairs(TreeTapping.species_by_product) do
    table.sort(species_list)
end

--- Returns the tapping definition of the species the farm grows, or nil if it grows nothing tappable.
--- @param farm Entry
--- @return table?
local function get_tapping(farm)
    local species = farm[EK.species]
    return species and flora[species].tapping
end

--- Returns the number of taps the trees of the given farm offer: 0 if it grows nothing tappable.
--- @param farm Entry
--- @return integer
function TreeTapping.get_offered_taps(farm)
    if not get_tapping(farm) then
        return 0
    end
    return Biology.get_tap_count(farm[EK.biomass] or 0)
end
local get_offered_taps = TreeTapping.get_offered_taps

--- Sums the tap counts of a claim table (farm or tapper side).
--- @param claims table<integer, integer>?
--- @return integer
local function count_taps(claims)
    local count = 0
    for _, taps in pairs(claims or {}) do
        count = count + taps
    end
    return count
end
TreeTapping.count_taps = count_taps

--- Removes the given number of taps of a tapper from a farm's claims.
--- @param farm Entry
--- @param tapper_uid integer
--- @param count integer
local function release_taps(farm, tapper_uid, count)
    local tapped_by = farm[EK.tapped_by]
    if not tapped_by then
        return
    end

    local remaining = (tapped_by[tapper_uid] or 0) - count
    tapped_by[tapper_uid] = remaining > 0 and remaining or nil
end

---------------------------------------------------------------------------------------------------
-- << farm side >>

--- Target-side validation, called by the farm updater. Drops the taps of tappers that are gone or inactive,
--- and taps beyond what the trees offer (a species change resets the biomass, so it releases all taps).
--- @param farm Entry
function TreeTapping.validate_farm(farm)
    local tapped_by = farm[EK.tapped_by]
    if not tapped_by then
        return
    end

    for tapper_uid in pairs(tapped_by) do
        local tapper = try_get(tapper_uid)
        if not (tapper and tapper[EK.active]) then
            tapped_by[tapper_uid] = nil
        end
    end

    local excess = count_taps(tapped_by) - get_offered_taps(farm)
    for tapper_uid, taps in pairs(tapped_by) do
        if excess <= 0 then
            break
        end
        local released = min(taps, excess)
        release_taps(farm, tapper_uid, released)
        excess = excess - released
    end

    if next(tapped_by) == nil then
        farm[EK.tapped_by] = nil
    end
end

---------------------------------------------------------------------------------------------------
-- << tree tapper >>

--- Returns whether the tapper is allowed to tap trees for the given product.
--- @param entry Entry tree tapper
--- @param product string
--- @return boolean
function TreeTapping.is_allowed(entry, product)
    return entry[EK.tapping_permissions][product] ~= false
end
local is_allowed = TreeTapping.is_allowed

--- Returns whether the tapper may hold taps on the farm right now.
local function is_valid_target(entry, farm)
    if not farm[EK.entity].valid then
        return false
    end
    local tapping = get_tapping(farm)
    return tapping ~= nil and is_allowed(entry, tapping.product)
end

--- Validates the tapper's claims: the farm must still be a neighbor, grow an allowed tappable species and
--- still record the taps (the farm side may have dropped some). Returns the number of taps kept.
local function validate_taps(entry, taps, unit_number)
    local neighbor_farms = (entry[EK.neighbors] and entry[EK.neighbors][Type.farm]) or {}
    local tap_count = 0

    for farm_uid, count in pairs(taps) do
        local farm = try_get(farm_uid)
        local recorded = farm and farm[EK.tapped_by] and farm[EK.tapped_by][unit_number] or 0

        if farm and recorded > 0 and neighbor_farms[farm_uid] and is_valid_target(entry, farm) then
            local kept = min(count, recorded)
            taps[farm_uid] = kept
            farm[EK.tapped_by][unit_number] = kept
            tap_count = tap_count + kept
        else
            taps[farm_uid] = nil
            if farm then
                release_taps(farm, unit_number, recorded)
            end
        end
    end

    return tap_count
end

--- Releases taps until the tapper holds no more than it can work. Returns the new tap count.
local function shrink_taps(taps, unit_number, tap_count, effective_taps)
    for farm_uid, count in pairs(taps) do
        if tap_count <= effective_taps then
            break
        end

        local released = min(count, tap_count - effective_taps)
        local remaining = count - released
        taps[farm_uid] = remaining > 0 and remaining or nil

        local farm = try_get(farm_uid)
        if farm then
            release_taps(farm, unit_number, released)
        end
        tap_count = tap_count - released
    end

    return tap_count
end

--- Claims free taps of the farms in range until the tapper works as many as it can. Returns the new tap count.
local function claim_taps(entry, taps, unit_number, tap_count, effective_taps)
    for farm_uid, farm in Neighborhood.iterate_type(entry, Type.farm) do
        if tap_count >= effective_taps then
            break
        end

        local free = get_offered_taps(farm) - count_taps(farm[EK.tapped_by])
        if free > 0 and is_valid_target(entry, farm) then
            local claimed = min(free, effective_taps - tap_count)

            local tapped_by = farm[EK.tapped_by]
            if not tapped_by then
                tapped_by = {}
                farm[EK.tapped_by] = tapped_by
            end
            tapped_by[unit_number] = (tapped_by[unit_number] or 0) + claimed
            taps[farm_uid] = (taps[farm_uid] or 0) + claimed
            tap_count = tap_count + claimed
        end
    end

    return tap_count
end

--- Adds what the taps yielded and puts the whole items into the tapper.
--- What doesn't fit is lost, so a full tapper doesn't bank its output. Returns whether something didn't fit.
local function output_products(entry, taps, delta_ticks)
    local progress = entry[EK.tapping_progress]

    for farm_uid, count in pairs(taps) do
        local tapping = get_tapping(try_get(farm_uid))
        local product = tapping.product
        progress[product] = (progress[product] or 0) + count * tapping.rate * delta_ticks
    end

    local inventory = get_chest_inventory(entry)
    local output_full = false
    for product, amount in pairs(progress) do
        local whole = floor(amount)
        if whole > 0 then
            if try_insert(inventory, product, whole) < whole then
                output_full = true
            end
            progress[product] = amount - whole
        end
    end

    return output_full
end

--- Writes a custom_status showing what the tapper is doing and how many taps it works.
--- @param inactive_status CustomEntityStatus why the tapper can't work a single tap, shown when it can't
local function set_tapping_custom_status(entry, tap_count, effective_taps, max_taps, output_full, inactive_status)
    local diode, label
    if effective_taps == 0 then
        diode = inactive_status.diode
        -- wrapped: Locales.append changes the table in place, and the status' label is shared
        label = {"", inactive_status.label}
    elseif tap_count == 0 then
        diode = defines.entity_status_diode.yellow
        label = {"sosciencity-custom-status.tapping-idle"}
    elseif output_full then
        diode = defines.entity_status_diode.yellow
        label = {"sosciencity-custom-status.tapping-output-full"}
    else
        diode = defines.entity_status_diode.green
        label = {"sosciencity-custom-status.tapping-tapping"}
    end

    if effective_taps < max_taps then
        Tirislib.Locales.append(label, {"sosciencity-custom-status.tapping-taps-capped", tap_count, effective_taps, max_taps})
    else
        Tirislib.Locales.append(label, {"sosciencity-custom-status.tapping-taps", tap_count, effective_taps})
    end

    entry[EK.entity].custom_status = {
        diode = diode,
        label = label
    }
end

--- Returns the products the tapper's taps currently yield.
--- @param entry Entry tree tapper
--- @return table<string, boolean>
function TreeTapping.get_tapped_products(entry)
    local products = {}
    for farm_uid in pairs(entry[EK.taps]) do
        local farm = try_get(farm_uid)
        local tapping = farm and get_tapping(farm)
        if tapping then
            products[tapping.product] = true
        end
    end
    return products
end

--- Returns how many taps the tapper can work at its current performance.
--- @param entry Entry
--- @return integer
function TreeTapping.get_effective_taps(entry)
    return effective_slots(entry[EK.performance] or 0, get_building_details(entry).taps)
end

local function update_tree_tapper(entry, delta_ticks)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)
    local performance = worker_performance * worker_happiness
    entry[EK.performance] = performance

    local max_taps = get_building_details(entry).taps
    local effective_taps = effective_slots(performance, max_taps)

    local taps = entry[EK.taps]
    local unit_number = entry[EK.unit_number]

    local tap_count = validate_taps(entry, taps, unit_number)
    tap_count = shrink_taps(taps, unit_number, tap_count, effective_taps)
    tap_count = claim_taps(entry, taps, unit_number, tap_count, effective_taps)

    entry[EK.active] = tap_count > 0

    local output_full = output_products(entry, taps, delta_ticks)

    set_tapping_custom_status(
        entry,
        tap_count,
        effective_taps,
        max_taps,
        output_full,
        get_bottleneck_status(worker_performance, Entity.no_workers_status, worker_happiness, Entity.unhappy_workers_status)
    )
end
Register.set_entity_updater(Type.tree_tapper, update_tree_tapper)

local function build_tree_tapper_report(entry)
    local worker_performance = evaluate_workforce(entry)
    local worker_happiness = evaluate_worker_happiness(entry)

    return {
        [PK.effects] = {
            {
                [PK.effect] = PE.workforce,
                [PK.value] = worker_performance,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.bottleneck
            },
            {
                [PK.effect] = PE.worker_happiness,
                [PK.value] = worker_happiness,
                [PK.dimension] = Dim.speed,
                [PK.combination] = Comb.multiplier
            }
        },
        [PK.results] = {[Dim.speed] = worker_performance * worker_happiness}
    }
end
Entity.set_performance_report_builder(Type.tree_tapper, build_tree_tapper_report)

Register.set_entity_creation_handler(
    Type.tree_tapper,
    function(entry)
        entry[EK.taps] = {}
        entry[EK.tapping_permissions] = {}
        entry[EK.tapping_progress] = {}
    end
)

Register.set_entity_copy_handler(
    Type.tree_tapper,
    function(source, destination)
        -- unit_numbers are stable across Register.clone, so the farms' records keep pointing at the destination
        destination[EK.taps] = Tirislib.Tables.copy(source[EK.taps])
        destination[EK.tapping_permissions] = Tirislib.Tables.copy(source[EK.tapping_permissions])
        destination[EK.tapping_progress] = Tirislib.Tables.copy(source[EK.tapping_progress])
    end
)

Register.set_settings_paste_handler(
    Type.tree_tapper,
    Type.tree_tapper,
    function(source, destination)
        destination[EK.tapping_permissions] = Tirislib.Tables.copy(source[EK.tapping_permissions])
    end
)

return TreeTapping
