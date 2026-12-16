local EK = require("enums.entry-key")
local MoveCause = require("enums.move-cause")

local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local Housing = require("constants.housing")
local InhabitantsConstants = require("constants.inhabitants")
local Type = require("enums.type")

local Inhabitants = require("classes.inhabitants")
local late_require = require("classes.late-require")
local DiseaseGroup = require("domain.groups.disease-group")
local InhabitantGroup = require("domain.groups.inhabitant-group")
local Inhabitant = require("domain.groups.inhabitant")
local HousingCore = require("classes.inhabitants.housing-core")
local Technologies = require("classes.technologies")
local Communication = require("classes.communication")
local Neighborhood = require("classes.neighborhood")
local Register = require("classes.register")

local castes = Castes.values
local try_get = Register.try_get
local floor = math.floor
local max = math.max
local min = math.min
local HEALTHY = DiseaseGroup.HEALTHY
local is_healthy = Inhabitant.is_healthy
local has_any_disease = Inhabitant.has_any_disease
local disease_values = Diseases.values
local transport_eligibility_threshold = InhabitantsConstants.transport_eligibility_threshold
local sanatorium_recovery_stay = InhabitantsConstants.sanatorium_recovery_stay
local sanatorium_untreatable_grace = InhabitantsConstants.sanatorium_untreatable_grace
local moving_downtime = InhabitantsConstants.moving_downtime
local relocation_penalty_causes = InhabitantsConstants.relocation_penalty_causes
local moving_efficiency_applicability = InhabitantsConstants.moving_efficiency_applicability
local hospital_types = {Type.hospital, Type.improvised_hospital}

-- set during load
local add_to_homeless_pool
local hospital_can_treat
local get_moving_downtime_factor
local get_housing_details
local get_free_capacity

---------------------------------------------------------------------------------------------------
-- << lifecycle >>

function Inhabitants.init_housing_management()
    storage.free_houses = {
        [true] = Tirislib.LazyLuaq.from(Castes.all)
            :select(function(caste) return {}, caste.type end)
            :to_table(),
        [false] = Tirislib.LazyLuaq.from(Castes.all)
            :select(function(caste) return {}, caste.type end)
            :to_table()
    }
    storage.transport_eligible_houses = Tirislib.LazyLuaq.from(Castes.all)
        :select(function(caste) return {}, caste.type end)
        :to_table()
end

function Inhabitants.load_housing_management()
    add_to_homeless_pool = Inhabitants.add_to_homeless_pool
    hospital_can_treat = late_require("classes.entities.hospital").can_treat
    get_moving_downtime_factor = Technologies.get_moving_downtime_factor
    get_housing_details = HousingCore.get
    get_free_capacity = HousingCore.get_free_capacity
end

---------------------------------------------------------------------------------------------------
-- << housing space management >>

--- Updates whether this house is tracked as having free capacity.
--- @param entry Entry
local function update_free_space_status(entry)
    local caste_id = entry[EK.type]
    local unit_number = entry[EK.unit_number]
    local is_improvised = get_housing_details(entry).is_improvised

    if get_free_capacity(entry) > 0 then
        storage.free_houses[is_improvised][caste_id][unit_number] = unit_number
    else
        storage.free_houses[is_improvised][caste_id][unit_number] = nil
    end
end
Inhabitants.update_free_space_status = update_free_space_status

--- Tries to add the specified amount of inhabitants to the house-entry.
--- Returns the number of inhabitants that were added.
--- @param entry Entry
--- @param group InhabitantGroup
--- @param silent boolean?
--- @return integer count of inhabitants added
local function try_add_to_house(entry, group, silent)
    local count_moving_in = min(group[EK.inhabitants], get_free_capacity(entry))

    if count_moving_in == 0 then
        return 0
    end

    InhabitantGroup.merge_partially(entry, group, count_moving_in)
    update_free_space_status(entry)

    if not silent then
        Communication.create_flying_text(entry, {"sosciencity.inhabitants-moved-in", count_moving_in})
    end

    return count_moving_in
end

---------------------------------------------------------------------------------------------------
-- << moving cohort system >>

--- Expires finished cohorts and returns the still-moving totals.
--- @param entry Entry
--- @return integer still_moving total moving inhabitants not yet settled
--- @return integer still_moving_healthy how many of those are healthy
--- @return boolean has_penalized whether any active cohort carries a relocation penalty
local function expire_moving_cohorts(entry)
    local cohorts = entry[EK.moving_cohorts]
    if not cohorts then return 0, 0, false end

    local tick = game.tick
    local still_count = 0
    local still_healthy = 0
    local has_penalized = false

    for i = #cohorts, 1, -1 do
        local cohort = cohorts[i]
        if cohort.expires <= tick then
            table.remove(cohorts, i)
        else
            still_count = still_count + cohort.count
            still_healthy = still_healthy + cohort.healthy
            if cohort.penalized then has_penalized = true end
        end
    end

    if #cohorts == 0 then
        entry[EK.moving_cohorts] = nil
    end

    return still_count, still_healthy, has_penalized
end
Inhabitants.expire_moving_cohorts = expire_moving_cohorts

--- Returns the count of inhabitants currently in moving downtime, without expiring cohorts.
--- @param entry Entry
--- @return integer total all inhabitants in active cohorts
--- @return integer healthy healthy inhabitants in active cohorts
local function get_moving_count(entry)
    local cohorts = entry[EK.moving_cohorts]
    if not cohorts then return 0, 0 end

    local tick = game.tick
    local total = 0
    local healthy = 0
    for _, cohort in pairs(cohorts) do
        if cohort.expires > tick then
            total = total + cohort.count
            healthy = healthy + cohort.healthy
        end
    end
    return total, healthy
end
Inhabitants.get_moving_count = get_moving_count

--- Scales moving cohorts down proportionally after inhabitants are taken from a house.
--- @param entry Entry
--- @param taken integer number of inhabitants removed
--- @param total_before integer total inhabitants before removal
local function scale_moving_cohorts(entry, taken, total_before)
    local cohorts = entry[EK.moving_cohorts]
    if not cohorts or total_before == 0 then return end

    local remaining = total_before - taken
    if remaining == 0 then
        entry[EK.moving_cohorts] = nil
        return
    end

    local scale = remaining / total_before
    for i = #cohorts, 1, -1 do
        local cohort = cohorts[i]
        cohort.count = floor(cohort.count * scale)
        cohort.healthy = floor(cohort.healthy * scale)
        if cohort.count == 0 then
            table.remove(cohorts, i)
        end
    end

    if #cohorts == 0 then
        entry[EK.moving_cohorts] = nil
    end
end

---------------------------------------------------------------------------------------------------
-- << relocation wrappers >>

--- Takes inhabitants from a house, scaling moving cohorts proportionally.
--- @param house Entry
--- @param count integer
--- @param predicate (fun(inhabitant: Inhabitant): boolean)? takes only people it's true for (nil for random
--- inhabitants), at most as many as there are
--- @return InhabitantGroup
local function take_from_house(house, count, predicate)
    local total_before = house[EK.inhabitants]
    local taken_group
    if predicate then
        taken_group = InhabitantGroup.take_matching(house, predicate, count)
    else
        taken_group = InhabitantGroup.take(house, count)
    end
    local actually_taken = total_before - house[EK.inhabitants]
    if actually_taken > 0 then
        scale_moving_cohorts(house, actually_taken, total_before)
        update_free_space_status(house)
    end
    return taken_group
end
Inhabitants.take_from_house = take_from_house

--- Adds inhabitants to a house, registering a moving cohort and applying any relocation penalty.
--- @param house Entry
--- @param group InhabitantGroup
--- @param move_cause MoveCause reason for the move, used to look up downtime
--- @param silent boolean? suppress flying text
--- @return integer number of inhabitants actually added
local function add_to_house(house, group, move_cause, silent)
    local group_count = group[EK.inhabitants]
    if group_count == 0 then return 0 end

    local group_healthy = group[EK.diseases][HEALTHY]

    local added = try_add_to_house(house, group, silent)
    if added == 0 then return 0 end

    local base_downtime = moving_downtime[move_cause]
    local penalized = relocation_penalty_causes[move_cause] == true

    if base_downtime > 0 then
        if penalized then
            local penalty = castes[house[EK.type]].relocation_penalty
            if penalty then
                house[EK.happiness] = max(0, house[EK.happiness] - penalty.shock)
            end
        end

        local reduction = (1 - get_moving_downtime_factor())
                        * moving_efficiency_applicability[move_cause]
        local downtime = floor(base_downtime * (1 - reduction))

        if downtime > 0 then
            local cohort_healthy = floor(group_healthy * added / group_count)
            local cohorts = house[EK.moving_cohorts] or {}
            house[EK.moving_cohorts] = cohorts
            cohorts[#cohorts + 1] = {
                count = added,
                healthy = cohort_healthy,
                expires = game.tick + downtime,
                penalized = penalized,
            }
        end
    end

    return added
end
Inhabitants.add_to_house = add_to_house

---------------------------------------------------------------------------------------------------
-- << pull / push >>

--- Fills this house from healthy inhabitants in other (non-sanatorium) houses.
--- Pulls from strictly lower-priority sources first; if `all_sources` is true, pulls from any house.
--- Returns the number of inhabitants pulled.
--- @param entry Entry
--- @param all_sources boolean if true, pull from any non-sanatorium house regardless of priority
--- @return integer count pulled
function Inhabitants.pull_to_house(entry, all_sources)
    local capacity = get_free_capacity(entry)
    if capacity == 0 then return 0 end

    local caste_id = entry[EK.type]
    local target_number = entry[EK.unit_number]
    local priority = entry[EK.housing_priority]
    local pulled = 0

    -- iterate all houses of this caste, ascending priority (take from lowest first)
    local sources = {}
    for _, house in Register.iterate_type(caste_id) do
        if house[EK.unit_number] ~= target_number and not house[EK.is_sanatorium] then
            local house_priority = house[EK.housing_priority]
            if all_sources or house_priority < priority then
                if house[EK.diseases][HEALTHY] > 0 then
                    sources[#sources + 1] = house
                end
            end
        end
    end

    table.sort(sources, function(a, b)
        return a[EK.housing_priority] < b[EK.housing_priority]
    end)

    for _, source in pairs(sources) do
        if capacity == 0 then break end

        local healthy = source[EK.diseases][HEALTHY]
        if healthy == 0 then goto continue end

        local to_take = min(healthy, capacity)
        local taken_group = take_from_house(source, to_take, is_healthy)
        local added = add_to_house(entry, taken_group, MoveCause.pull)
        pulled = pulled + added
        capacity = capacity - added

        ::continue::
    end

    return pulled
end

--- Evicts all inhabitants (healthy and sick) from this house and distributes them to free houses.
--- Remaining inhabitants who find no housing go to the homeless pool.
--- @param entry Entry
function Inhabitants.push_from_house(entry)
    local inhabitants = entry[EK.inhabitants]
    if inhabitants == 0 then return end

    local caste_id = entry[EK.type]
    local source_unit_number = entry[EK.unit_number]

    local evicted = take_from_house(entry, inhabitants, nil)

    -- distribute to free non-improvised houses with moving downtime; exclude source so we
    -- don't immediately move the evicted inhabitants back into the house we just emptied.
    local query = Tirislib.LazyLuaq.from(storage.free_houses[false][caste_id]):choose(
        function(unit_number)
            if unit_number == source_unit_number then return false end
            local house = try_get(unit_number)
            return house ~= nil, house
        end
    ):order_by(
        function(house)
            return house[EK.is_sanatorium] and 1 or 0
        end
    ):then_by_descending(
        function(house)
            return house[EK.housing_priority]
        end
    )

    for _, house in query:iterate() do
        if evicted[EK.inhabitants] == 0 then break end
        add_to_house(house, evicted, MoveCause.push)
    end

    if evicted[EK.inhabitants] > 0 then
        add_to_homeless_pool(evicted)
    end
end

---------------------------------------------------------------------------------------------------
-- << distribution >>

--- Distributes the given group to free houses, sorted by descending housing priority.
--- @param group InhabitantGroup
--- @param to_improvised boolean whether to distribute to improvised houses
--- @param move_cause MoveCause reason for the move, passed to add_to_house
--- @return integer count of inhabitants distributed
local function distribute(group, to_improvised, move_cause)
    local count_before = group[EK.inhabitants]
    local caste_id = group[EK.type]

    local query =
        Tirislib.LazyLuaq.from(storage.free_houses[to_improvised][caste_id]):choose(
        function(unit_number)
            local entry = try_get(unit_number)
            return entry ~= nil, entry
        end
    ):order_by(
        function(house)
            return house[EK.is_sanatorium] and 1 or 0
        end
    ):then_by_descending(
        function(house)
            return house[EK.housing_priority]
        end
    )

    local to_distribute = count_before
    for _, house in query:iterate() do
        to_distribute = to_distribute - add_to_house(house, group, move_cause)

        if to_distribute == 0 then
            break
        end
    end

    return count_before - to_distribute
end
Inhabitants.distribute = distribute

---------------------------------------------------------------------------------------------------
-- << transport eligibility >>

--- Updates whether this house is in storage.transport_eligible_houses.
--- A house is eligible when it has at least one treatable unclaimed disease over the threshold.
--- @param entry Entry
local function update_transport_eligible_status(entry)
    local unit_number = entry[EK.unit_number]
    local caste_id = entry[EK.type]
    local ticks = entry[EK.unclaimed_disease_ticks]

    local eligible = false
    if ticks then
        for _, tick_count in pairs(ticks) do
            if tick_count >= transport_eligibility_threshold then
                eligible = true
                break
            end
        end
    end

    storage.transport_eligible_houses[caste_id][unit_number] = eligible or nil
end
Inhabitants.update_transport_eligible_status = update_transport_eligible_status

--- Updates the unclaimed disease tick counters for a housing entry and refreshes transport eligibility.
--- Call this once per disease update cycle.
--- @param entry Entry
--- @param delta_ticks integer
local function update_unclaimed_disease_ticks(entry, delta_ticks)
    local diseases = entry[EK.diseases]
    if diseases[HEALTHY] == entry[EK.inhabitants] then
        -- fully healthy - clear timer and eligibility
        entry[EK.unclaimed_disease_ticks] = nil
        storage.transport_eligible_houses[entry[EK.type]][entry[EK.unit_number]] = nil
        return
    end

    local claims = entry[EK.treatment_claims]
    local ticks = entry[EK.unclaimed_disease_ticks] or {}
    local changed = false

    for disease_id, count in pairs(diseases) do
        if disease_id ~= HEALTHY and count > 0 and disease_values[disease_id].is_treatable then
            local is_claimed = claims and claims[disease_id] and #claims[disease_id] > 0
            if is_claimed then
                if ticks[disease_id] then
                    ticks[disease_id] = nil
                    changed = true
                end
            else
                ticks[disease_id] = (ticks[disease_id] or 0) + delta_ticks
                changed = true
            end
        else
            if ticks[disease_id] then
                ticks[disease_id] = nil
                changed = true
            end
        end
    end

    -- remove ticks for diseases that are no longer present
    for disease_id in pairs(ticks) do
        if not diseases[disease_id] or diseases[disease_id] == 0 then
            ticks[disease_id] = nil
            changed = true
        end
    end

    entry[EK.unclaimed_disease_ticks] = next(ticks) and ticks or nil

    if changed then
        update_transport_eligible_status(entry)
    end
end
Inhabitants.update_unclaimed_disease_ticks = update_unclaimed_disease_ticks

---------------------------------------------------------------------------------------------------
-- << sanatorium behavior >>

--- Returns whether any hospital neighbor of this sanatorium can treat the given disease.
--- @param sanatorium Entry
--- @param disease_id integer
--- @return boolean
local function sanatorium_can_treat_disease(sanatorium, disease_id)
    for _, hospital_type in pairs(hospital_types) do
        for _, hospital in Neighborhood.iterate_type(sanatorium, hospital_type) do
            if hospital_can_treat(hospital, disease_id) then
                return true
            end
        end
    end
    return false
end

--- Returns a function that tells for a disease if any hospital neighbor of this sanatorium can treat it, and
--- remembers the answers.
--- @param sanatorium Entry
--- @return fun(disease_id: DiseaseID): boolean
local function treatability_lookup(sanatorium)
    local known = {}
    return function(disease_id)
        local treatable = known[disease_id]
        if treatable == nil then
            treatable = sanatorium_can_treat_disease(sanatorium, disease_id)
            known[disease_id] = treatable
        end
        return treatable
    end
end

--- Returns the set of diseases in the given count table that the lookup says are treatable.
--- @param diseases DiseaseGroup
--- @param can_treat fun(disease_id: DiseaseID): boolean
--- @return table<DiseaseID, boolean> treatable
--- @return boolean all_treatable whether every disease of the table is treatable and nobody is healthy
local function get_treatable_diseases(diseases, can_treat)
    local treatable = {}
    local all_treatable = diseases[HEALTHY] == 0
    for disease_id, count in pairs(diseases) do
        if disease_id ~= HEALTHY and count > 0 then
            if can_treat(disease_id) then
                treatable[disease_id] = true
            else
                all_treatable = false
            end
        end
    end
    return treatable, all_treatable
end

--- Drops the eviction timers whose reason is gone: no healthy inhabitants anymore, no case of the disease anymore,
--- or the disease can be treated again.
--- @param entry Entry
--- @param treatable table<DiseaseID, boolean>? the diseases the sanatorium can treat now, nil to keep these timers
local function clean_up_eviction_ticks(entry, treatable)
    local ticks = entry[EK.eviction_ticks]
    if not ticks then return end

    local diseases = entry[EK.diseases]
    for key in pairs(ticks) do
        local count = diseases[key] or 0
        if count == 0 or (key ~= HEALTHY and treatable and treatable[key]) then
            ticks[key] = nil
        end
    end
    entry[EK.eviction_ticks] = next(ticks) and ticks or nil
end

--- Advances the eviction timers of the sanatorium: one for its healthy inhabitants and one for each disease it
--- can't treat at the moment. Returns them.
--- @param entry Entry
--- @param treatable table<DiseaseID, boolean> the diseases the sanatorium can treat now
--- @param delta_ticks integer
--- @return table<DiseaseID, integer>
local function update_eviction_ticks(entry, treatable, delta_ticks)
    local ticks = entry[EK.eviction_ticks] or {}
    entry[EK.eviction_ticks] = ticks

    for key, count in pairs(entry[EK.diseases]) do
        if count > 0 and (key == HEALTHY or not treatable[key]) then
            ticks[key] = (ticks[key] or 0) + delta_ticks
        end
    end
    clean_up_eviction_ticks(entry, treatable)

    return entry[EK.eviction_ticks] or {}
end

--- Evicts the inhabitants the sanatorium has no reason to keep to non-sanatorium free houses. Those that cannot be
--- placed stay. The healthy ones move out once the sanatorium has had healthy inhabitants for the recovery stay,
--- all at once. The sick ones move out when none of their diseases can be treated here and every one of them has
--- been untreatable for the grace time, so a ward that loses power for a moment doesn't send its patients away.
--- @param entry Entry
--- @param delta_ticks integer
local function evict_untreatable_from_sanatorium(entry, delta_ticks)
    local treatable, all_treatable = get_treatable_diseases(entry[EK.diseases], treatability_lookup(entry))
    if all_treatable then
        entry[EK.eviction_ticks] = nil
        return
    end

    local ticks = update_eviction_ticks(entry, treatable, delta_ticks)

    -- the diseases that are a reason to stay: treatable, or untreatable for less than the grace time
    local keeping = {}
    for disease_id in pairs(treatable) do
        keeping[disease_id] = true
    end
    for key, tick_count in pairs(ticks) do
        if key ~= HEALTHY and tick_count < sanatorium_untreatable_grace then
            keeping[key] = true
        end
    end
    local healthy_leave = (ticks[HEALTHY] or 0) >= sanatorium_recovery_stay

    local function is_evictable(inhabitant)
        if is_healthy(inhabitant) then
            return healthy_leave
        end
        return not has_any_disease(inhabitant, keeping)
    end
    local evictable = InhabitantGroup.count_matching(entry, is_evictable)
    if evictable == 0 then return end

    local caste_id = entry[EK.type]

    local query = Tirislib.LazyLuaq.from(storage.free_houses[false][caste_id]):choose(
        function(unit_number)
            local house = try_get(unit_number)
            return house ~= nil, house
        end
    ):order_by(
        function(house)
            return house[EK.is_sanatorium] and 1 or 0
        end
    ):then_by_descending(
        function(house)
            return house[EK.housing_priority]
        end
    )

    for _, house in query:iterate() do
        if house[EK.is_sanatorium] then break end
        if evictable == 0 then break end

        local capacity = get_free_capacity(house)
        if capacity == 0 then goto next_house end

        local to_move = min(evictable, capacity)
        local taken = take_from_house(entry, to_move, is_evictable)
        add_to_house(house, taken, MoveCause.sanatorium_eviction)
        evictable = evictable - to_move

        ::next_house::
    end

    -- a group that moved out completely starts a new timer with the next one
    clean_up_eviction_ticks(entry)
end

--- Pulls sick, transport-eligible inhabitants from anywhere in the city to fill this sanatorium.
--- Pulls everyone who has at least one disease that hospital neighbors of this sanatorium can treat.
--- @param entry Entry
local function pull_sick_to_sanatorium(entry)
    local free_capacity = get_free_capacity(entry)
    if free_capacity == 0 then return end

    local caste_id = entry[EK.type]
    local eligible_houses = storage.transport_eligible_houses[caste_id]
    local can_treat = treatability_lookup(entry)

    for unit_number in pairs(eligible_houses) do
        if free_capacity == 0 then break end

        local source = try_get(unit_number)
        if not source then
            eligible_houses[unit_number] = nil
            goto next_house
        end

        local treatable = get_treatable_diseases(source[EK.diseases], can_treat)
        if next(treatable) == nil then goto next_house end

        local function is_treatable(inhabitant)
            return has_any_disease(inhabitant, treatable)
        end
        local to_pull = InhabitantGroup.count_matching(source, is_treatable, free_capacity)
        if to_pull == 0 then goto next_house end

        local taken = take_from_house(source, to_pull, is_treatable)
        add_to_house(entry, taken, MoveCause.sanatorium_eviction)

        update_transport_eligible_status(source)
        free_capacity = free_capacity - to_pull

        ::next_house::
    end
end

--- Runs sanatorium-specific behavior: evict the inhabitants it can't treat, then pull transport-eligible sick ones.
--- Must be called at the beginning of update_house for sanatorium-flagged houses.
--- @param entry Entry
--- @param delta_ticks integer
function Inhabitants.update_sanatorium(entry, delta_ticks)
    evict_untreatable_from_sanatorium(entry, delta_ticks)
    pull_sick_to_sanatorium(entry)
end

--- Flags or unflags the given house as a sanatorium.
--- @param entry Entry
--- @param is_sanatorium boolean
function Inhabitants.set_sanatorium(entry, is_sanatorium)
    entry[EK.is_sanatorium] = is_sanatorium or nil
    entry[EK.eviction_ticks] = nil
end
