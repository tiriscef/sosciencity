local DeathCause = require("enums.death-cause")
local DiseasedCause = require("enums.diseased-cause")
local DomainEvent = require("enums.domain-event")
local EK = require("enums.entry-key")
local RecoveryCause = require("enums.recovery-cause")

local Castes = require("constants.castes")
local Diseases = require("constants.diseases")
local InhabitantsConstants = require("constants.inhabitants")

local DomainEvents = require("domain.domain-events")
local AgeGroup = require("domain.groups.age-group")
local DiseaseGroup = require("domain.groups.disease-group")
local GenderGroup = require("domain.groups.gender-group")
local ImmunityGroup = require("domain.groups.immunity-group")
local Inhabitant = require("domain.groups.inhabitant")

local castes = Castes.values
local disease_values = Diseases.values
local emit = DomainEvents.emit
local DIED = DomainEvent.died
local DISEASED = DomainEvent.diseased
local RECOVERED = DomainEvent.recovered
local Tables = Tirislib.Tables
local shuffle = Tirislib.Arrays.shuffle
local max = math.max
local min = math.min
local random = math.random
local log = math.log
local sort = table.sort
local weighted_average = Tirislib.Utils.weighted_average
local coin_flips = Tirislib.Utils.coin_flips
local occurrence_probability = Tirislib.Utils.occurrence_probability
local new_inhabitant = Inhabitant.new
local is_susceptible = Inhabitant.is_susceptible
local get_work_effectivity = Inhabitant.get_work_effectivity
local get_same_disease = Inhabitant.get_same_disease
local get_frailty = AgeGroup.get_frailty

--- Object class for holding groups of inhabitants.<br>
--- The inhabitants are individual Inhabitant records in `EK.people`. The count tables `EK.diseases`, `EK.genders`,
--- `EK.ages` and `EK.immunities` summarize them; the functions of this class keep them up to date, so code outside
--- may read them but must change people only through this class.
--- @class InhabitantGroup
local InhabitantGroup = {}

local HEALTHY = DiseaseGroup.HEALTHY
local HATCH_DAY = Inhabitant.HATCH_DAY
local GENDER = Inhabitant.GENDER
local DISEASES = Inhabitant.DISEASES
local IMMUNITIES = Inhabitant.IMMUNITIES
local KIND_NAMES = ImmunityGroup.kind_names
local KIND_IDS = ImmunityGroup.kind_ids
local immunity_kinds = ImmunityGroup.kinds
local get_immune = ImmunityGroup.get_immune

local DEFAULT_HAPPINESS = 10
local DEFAULT_HEALTH = 10
local DEFAULT_SANITY = 10

---------------------------------------------------------------------------------------------------
-- << people and count tables >>

local function decrement(counts, key)
    local count = counts[key] - 1
    counts[key] = (count > 0) and count or nil
end

local function increment(counts, key)
    counts[key] = (counts[key] or 0) + 1
end

--- Adds the inhabitant to the count tables of the group.
local function count_in(group, inhabitant)
    local disease_counts = group[EK.diseases]
    local diseases = inhabitant[DISEASES]
    if diseases then
        for disease_id in pairs(diseases) do
            increment(disease_counts, disease_id)
        end
    else
        disease_counts[HEALTHY] = disease_counts[HEALTHY] + 1
    end
    local genders = group[EK.genders]
    local gender = inhabitant[GENDER]
    genders[gender] = genders[gender] + 1
    increment(group[EK.ages], inhabitant[HATCH_DAY])

    local immunities = inhabitant[IMMUNITIES]
    if immunities then
        local immunity_group = group[EK.immunities]
        for disease_id, kind in pairs(immunities) do
            increment(immunity_group[KIND_NAMES[kind]], disease_id)
        end
    end
end

--- Removes the inhabitant from the count tables of the group.
local function count_out(group, inhabitant)
    local disease_counts = group[EK.diseases]
    local diseases = inhabitant[DISEASES]
    if diseases then
        for disease_id in pairs(diseases) do
            decrement(disease_counts, disease_id)
        end
    else
        disease_counts[HEALTHY] = disease_counts[HEALTHY] - 1
    end
    local genders = group[EK.genders]
    local gender = inhabitant[GENDER]
    genders[gender] = genders[gender] - 1
    decrement(group[EK.ages], inhabitant[HATCH_DAY])

    local immunities = inhabitant[IMMUNITIES]
    if immunities then
        local immunity_group = group[EK.immunities]
        for disease_id, kind in pairs(immunities) do
            decrement(immunity_group[KIND_NAMES[kind]], disease_id)
        end
    end
end

--- Adds the inhabitant to the group.
local function add_inhabitant(group, inhabitant)
    local people = group[EK.people]
    people[#people + 1] = inhabitant
    group[EK.inhabitants] = group[EK.inhabitants] + 1
    count_in(group, inhabitant)
end

--- Removes the given people from the group. They must be members of it.
--- @param group InhabitantGroup
--- @param removed Inhabitant[]
local function remove_people(group, removed)
    if #removed == 0 then
        return
    end

    local marked = {}
    for _, inhabitant in pairs(removed) do
        marked[inhabitant] = true
        count_out(group, inhabitant)
    end

    local people = group[EK.people]
    local count = #people
    local kept = 0
    for i = 1, count do
        local inhabitant = people[i]
        if not marked[inhabitant] then
            kept = kept + 1
            people[kept] = inhabitant
        end
    end
    for i = count, kept + 1, -1 do
        people[i] = nil
    end

    group[EK.inhabitants] = kept
end

--- Takes the given disease from an inhabitant of the group. They must have it.
local function remove_disease(group, inhabitant, disease_id)
    local disease_counts = group[EK.diseases]
    local diseases = inhabitant[DISEASES]
    diseases[disease_id] = nil
    decrement(disease_counts, disease_id)
    if next(diseases) == nil then
        inhabitant[DISEASES] = nil
        disease_counts[HEALTHY] = disease_counts[HEALTHY] + 1
    end
end

--- Gives an inhabitant of the group the given disease, replacing a milder stage of it. They must be susceptible.
local function add_disease(group, inhabitant, disease_id)
    local milder_stage = get_same_disease(inhabitant, disease_id)
    if milder_stage then
        remove_disease(group, inhabitant, milder_stage)
    end

    local disease_counts = group[EK.diseases]
    local diseases = inhabitant[DISEASES]
    if not diseases then
        diseases = {}
        inhabitant[DISEASES] = diseases
        disease_counts[HEALTHY] = disease_counts[HEALTHY] - 1
    end
    diseases[disease_id] = true
    increment(disease_counts, disease_id)
end

--- Gives an inhabitant of the group the given kind of immunity, unless they are already immune.
local function add_immunity(group, inhabitant, disease_id, kind_id)
    local immunities = inhabitant[IMMUNITIES]
    if immunities then
        if immunities[disease_id] then
            return
        end
    else
        immunities = {}
        inhabitant[IMMUNITIES] = immunities
    end

    immunities[disease_id] = kind_id
    increment(group[EK.immunities][KIND_NAMES[kind_id]], disease_id)
end

--- Takes the immunity against the given disease from an inhabitant of the group.
local function remove_immunity(group, inhabitant, disease_id)
    local immunities = inhabitant[IMMUNITIES]
    decrement(group[EK.immunities][KIND_NAMES[immunities[disease_id]]], disease_id)
    immunities[disease_id] = nil
    if next(immunities) == nil then
        inhabitant[IMMUNITIES] = nil
    end
end

--- Picks the given count of random elements of the array and returns them. Reorders and shortens the array.
--- @param candidates array
--- @param count integer
--- @return array
local function pick_random(candidates, count)
    local n = #candidates
    if count >= n then
        return candidates
    end

    for i = 1, count do
        local j = random(i, n)
        candidates[i], candidates[j] = candidates[j], candidates[i]
    end
    for i = n, count + 1, -1 do
        candidates[i] = nil
    end

    return candidates
end
InhabitantGroup.pick_random = pick_random

--- Picks the given count of people of the group from the candidates at random, each draw with a chance in
--- proportion to their frailty. Reorders and shortens the array.
--- @param group InhabitantGroup
--- @param candidates Inhabitant[] members of the group
--- @param count integer
--- @return Inhabitant[]
local function pick_by_frailty(group, candidates, count)
    local n = #candidates
    if count >= n then
        return candidates
    end

    -- weighted sampling without replacement (Efraimidis-Spirakis): the count biggest keys log(u) / weight win
    local today = AgeGroup.current_day()
    local onset = InhabitantGroup.get_frailty_onset(group)
    local keys = {}
    for i = 1, n do
        local inhabitant = candidates[i]
        keys[inhabitant] = log(random()) / get_frailty(inhabitant[HATCH_DAY], today, onset)
    end
    sort(candidates, function(a, b)
        return keys[a] > keys[b]
    end)
    for i = n, count + 1, -1 do
        candidates[i] = nil
    end

    return candidates
end

--- Picks the given count of people of the group from the candidates for the cases of the given disease.
--- Reorders and shortens the array.
--- @param group InhabitantGroup
--- @param candidates Inhabitant[] members of the group
--- @param count integer
--- @param disease_id DiseaseID
--- @return Inhabitant[]
local function pick_for_disease(group, candidates, count, disease_id)
    local disease = disease_values[disease_id]
    if disease and disease.distributed_by_frailty then
        return pick_by_frailty(group, candidates, count)
    end
    return pick_random(candidates, count)
end

--- Picks the given count of the youngest people from the candidates, random ones among people of the same age.
--- Reorders and shortens the array.
--- @param candidates Inhabitant[]
--- @param count integer
--- @return Inhabitant[]
local function pick_youngest(candidates, count)
    -- shuffled first, so people of the same age have the same chance
    shuffle(candidates)
    sort(candidates, function(a, b)
        return a[HATCH_DAY] > b[HATCH_DAY]
    end)
    for i = #candidates, count + 1, -1 do
        candidates[i] = nil
    end

    return candidates
end

---------------------------------------------------------------------------------------------------
-- << construction >>

--- Returns an array with every key of the count table repeated by its count, in random order, with exactly the
--- given length: cut short at random, or filled up with keys drawn from the counts (or from the fallback if they
--- are empty).
--- @param counts table
--- @param length integer
--- @param fallback function returns a key
--- @return array
local function expand_counts(counts, length, fallback)
    local ret = {}
    local n = 0
    for key, count in pairs(counts) do
        for _ = 1, count do
            n = n + 1
            ret[n] = key
        end
    end

    local sum = n
    while n < length do
        n = n + 1
        ret[n] = (sum > 0) and Tables.pick_random_key_weighted(counts) or fallback()
    end

    -- shuffled before the cut, so a surplus is taken from random keys and not from the ones pairs visits last
    shuffle(ret)
    for i = n, length + 1, -1 do
        ret[i] = nil
    end

    return ret
end

local function random_gender()
    return random(1, 4)
end

--- Adds the given count of new people to the group, drawn from the given count tables. Genders and ages are
--- paired randomly, diseases distributed by frailty go mostly to the old, other diseases and immunities to random
--- people. Diseases go to healthy people first; only when there aren't enough, people get several. Nobody gets
--- immunity to their own disease. Counts that don't fit the people are dropped.
--- @param group InhabitantGroup
--- @param count integer
--- @param diseases DiseaseGroup?
--- @param genders GenderGroup
--- @param ages AgeGroup
--- @param immunities ImmunityGroup?
local function draw_people(group, count, diseases, genders, ages, immunities)
    if count <= 0 then
        return
    end

    local today = AgeGroup.current_day()
    local gender_list = expand_counts(genders, count, random_gender)
    local age_list = expand_counts(ages, count, function()
        return today
    end)

    local people = {}
    for i = 1, count do
        people[i] = new_inhabitant(age_list[i], gender_list[i])
    end

    if diseases then
        -- the cases go to healthy people first, so the people only get several diseases when the counts don't fit
        -- otherwise; diseases distributed by frailty first, so the old are still there for them
        local function give(candidates, disease_id)
            for _, inhabitant in pairs(candidates) do
                local inhabitant_diseases = inhabitant[DISEASES] or {}
                inhabitant_diseases[disease_id] = true
                inhabitant[DISEASES] = inhabitant_diseases
            end
        end

        local function assign(disease_id, disease_count)
            local healthy = {}
            local sick = {}
            for _, inhabitant in pairs(people) do
                local inhabitant_diseases = inhabitant[DISEASES]
                if not inhabitant_diseases then
                    healthy[#healthy + 1] = inhabitant
                elseif not get_same_disease(inhabitant, disease_id) then
                    sick[#sick + 1] = inhabitant
                end
            end

            local rest = disease_count - #healthy
            give(pick_for_disease(group, healthy, disease_count, disease_id), disease_id)
            if rest > 0 then
                give(pick_for_disease(group, sick, rest, disease_id), disease_id)
            end
        end

        for disease_id, disease_count in pairs(diseases) do
            local disease = disease_values[disease_id]
            if disease_id ~= HEALTHY and disease and disease.distributed_by_frailty then
                assign(disease_id, disease_count)
            end
        end
        for disease_id, disease_count in pairs(diseases) do
            local disease = disease_values[disease_id]
            if disease_id ~= HEALTHY and not (disease and disease.distributed_by_frailty) then
                assign(disease_id, disease_count)
            end
        end
    end

    if immunities then
        for kind_name, counts in pairs(immunities) do
            local kind_id = KIND_IDS[kind_name]
            for disease_id, immune_count in pairs(counts) do
                local candidates = {}
                for _, inhabitant in pairs(people) do
                    if is_susceptible(inhabitant, disease_id) then
                        candidates[#candidates + 1] = inhabitant
                    end
                end

                for _, inhabitant in pairs(pick_random(candidates, immune_count)) do
                    local inhabitant_immunities = inhabitant[IMMUNITIES] or {}
                    inhabitant_immunities[disease_id] = kind_id
                    inhabitant[IMMUNITIES] = inhabitant_immunities
                end
            end
        end
    end

    for _, inhabitant in pairs(people) do
        add_inhabitant(group, inhabitant)
    end
end

--- Sets every field of the group to an empty group, except the type.
local function set_empty(group)
    group[EK.inhabitants] = 0
    group[EK.people] = {}
    group[EK.diseases] = DiseaseGroup.new(0)
    group[EK.genders] = GenderGroup.new()
    group[EK.ages] = {}
    group[EK.immunities] = ImmunityGroup.new()
end

--- Constructs a new InhabitantGroup object. The people are drawn from the given count tables (see the defaults
--- below), each table is expected to hold `count` people.
--- @param caste Type
--- @param count integer?
--- @param happiness number?
--- @param health number?
--- @param sanity number?
--- @param diseases DiseaseGroup? defaults to everyone healthy
--- @param genders GenderGroup? defaults to the caste's immigrant genders
--- @param ages AgeGroup? defaults to everyone hatched today
--- @param immunities ImmunityGroup? defaults to nobody immune
--- @return InhabitantGroup
function InhabitantGroup.new(caste, count, happiness, health, sanity, diseases, genders, ages, immunities)
    count = count or 0

    local group = {
        [EK.type] = caste,
        [EK.happiness] = happiness or DEFAULT_HAPPINESS,
        [EK.health] = health or DEFAULT_HEALTH,
        [EK.sanity] = sanity or DEFAULT_SANITY
    }
    set_empty(group)

    if count > 0 then
        draw_people(
            group,
            count,
            diseases,
            genders or GenderGroup.new_immigrants(count, caste),
            ages or AgeGroup.new(count),
            immunities
        )
    end

    return group
end

--- Returns a new InhabitantGroup object filled with immigrants.
--- @param caste Type
--- @param count integer
--- @return InhabitantGroup
function InhabitantGroup.new_immigrants(caste, count)
    count = count or 0
    return InhabitantGroup.new(caste, count, nil, nil, nil, nil, nil, AgeGroup.new_immigrants(count))
end

--- Returns a new InhabitantGroup that holds the given people. They must not belong to another group.
--- @param caste Type
--- @param people Inhabitant[]
--- @param happiness number?
--- @param health number?
--- @param sanity number?
--- @return InhabitantGroup
function InhabitantGroup.from_people(caste, people, happiness, health, sanity)
    local group = {
        [EK.type] = caste,
        [EK.happiness] = happiness or DEFAULT_HAPPINESS,
        [EK.health] = health or DEFAULT_HEALTH,
        [EK.sanity] = sanity or DEFAULT_SANITY
    }
    set_empty(group)

    for _, inhabitant in pairs(people) do
        add_inhabitant(group, inhabitant)
    end

    return group
end
local from_people = InhabitantGroup.from_people

--- Throws all inhabitants of the given InhabitantGroup in a shredder.<br>
--- Can also be used to initialize a table where the EK.type is already set as a InhabitantGroup
--- @param group InhabitantGroup
function InhabitantGroup.empty(group)
    set_empty(group)
    group[EK.happiness] = 0
    group[EK.health] = 0
    group[EK.sanity] = 0
end

--- Adds the necessary data so this house can also work as an InhabitantGroup.
--- @param house Entry
function InhabitantGroup.new_house(house)
    InhabitantGroup.empty(house)
end

--- Replaces the people of the group by new ones drawn from the given count tables, like InhabitantGroup.new
--- does. Keeps the inhabitant count, happiness, health and sanity, and by default the genders and ages; the new
--- people are healthy and not immune unless diseases and immunities are given. For test setups and debug tools
--- that need people with specific properties.
--- @param group InhabitantGroup
--- @param diseases DiseaseGroup?
--- @param genders GenderGroup?
--- @param ages AgeGroup?
--- @param immunities ImmunityGroup?
function InhabitantGroup.redraw(group, diseases, genders, ages, immunities)
    local count = group[EK.inhabitants]
    local old_genders = group[EK.genders]
    local old_ages = group[EK.ages]
    set_empty(group)
    draw_people(group, count, diseases, genders or old_genders, ages or old_ages, immunities)
end

--- Turns a group from before inhabitants were individual records into one with people, drawn from its count
--- tables. Does nothing if the group already has people.<br>
--- The old count tables could hold more than people can: recovered and vaccinated immunity against the same
--- disease were counted separately, so their sum could exceed the healthy people. A person holds one kind per
--- disease, so such a surplus is dropped (accepted, it only affects old saves once).
--- @param group InhabitantGroup
function InhabitantGroup.migrate_to_people(group)
    if group[EK.people] then
        return
    end

    local count = group[EK.inhabitants] or 0
    local diseases = group[EK.diseases] or DiseaseGroup.new(count)
    local genders = group[EK.genders] or GenderGroup.new()
    local ages = group[EK.ages] or {}
    local immunities = group[EK.immunities]

    set_empty(group)
    draw_people(group, count, diseases, genders, ages, immunities)
end

--- Turns the people of a group from when an inhabitant had a single disease id (DiseaseGroup.HEALTHY when
--- healthy) into people with a set of diseases. The count tables keep their shape, so they stay as they are.
--- Does nothing for groups without people or with people that already have sets.
--- @param group InhabitantGroup
function InhabitantGroup.migrate_to_disease_sets(group)
    local people = group[EK.people]
    if not people then
        return
    end

    for _, inhabitant in pairs(people) do
        local disease = inhabitant[DISEASES]
        if type(disease) == "number" then
            inhabitant[DISEASES] = (disease ~= HEALTHY) and {[disease] = true} or nil
        end
    end
end

---------------------------------------------------------------------------------------------------
-- << moving people >>

--- Checks if the given InhabitantGroup objects can be merged.
--- @param lh InhabitantGroup
--- @param rh InhabitantGroup
--- @return boolean
function InhabitantGroup.can_be_merged(lh, rh)
    return lh[EK.type] == rh[EK.type]
end
local groups_can_merge = InhabitantGroup.can_be_merged

--- Merges the inhabitants of the right InhabitantGroup into the left one and empties the right one.
--- @param lh InhabitantGroup
--- @param rh InhabitantGroup
--- @param allow_caste_mismatch boolean? If the check that both groups are of the same type should be ommitted.
function InhabitantGroup.merge(lh, rh, allow_caste_mismatch)
    if not allow_caste_mismatch and not groups_can_merge(lh, rh) then
        error("Sosciencity tried to merge two incompatible InhabitantGroup objects.")
    end

    local count_left = lh[EK.inhabitants]
    local count_right = rh[EK.inhabitants]

    lh[EK.inhabitants] = count_left + count_right

    lh[EK.happiness] = weighted_average(lh[EK.happiness], count_left, rh[EK.happiness], count_right)
    lh[EK.health] = weighted_average(lh[EK.health], count_left, rh[EK.health], count_right)
    lh[EK.sanity] = weighted_average(lh[EK.sanity], count_left, rh[EK.sanity], count_right)

    local lh_people = lh[EK.people]
    local n = #lh_people
    for _, inhabitant in pairs(rh[EK.people]) do
        n = n + 1
        lh_people[n] = inhabitant
    end

    Tables.add(lh[EK.diseases], rh[EK.diseases])
    Tables.add(lh[EK.ages], rh[EK.ages])
    Tables.add(lh[EK.genders], rh[EK.genders])
    for kind in pairs(immunity_kinds) do
        Tables.add(lh[EK.immunities][kind], rh[EK.immunities][kind])
    end

    InhabitantGroup.empty(rh)
end

--- Takes the specified number of random inhabitants out of the given InhabitantGroup.
--- Returns a new InhabitantGroup of the taken inhabitants.
--- @param group InhabitantGroup
--- @param count integer
--- @return InhabitantGroup
function InhabitantGroup.take(group, count)
    local taken = {}
    if count > 0 then
        for i, inhabitant in pairs(group[EK.people]) do
            taken[i] = inhabitant
        end
        pick_random(taken, count)
        remove_people(group, taken)
    end

    return from_people(group[EK.type], taken, group[EK.happiness], group[EK.health], group[EK.sanity])
end

--- Returns the number of people of the group for whom the predicate is true.
--- @param group InhabitantGroup
--- @param predicate fun(inhabitant: Inhabitant): boolean reads the inhabitant with the functions of Inhabitant
--- @param limit integer? stops counting at this number
--- @return integer
function InhabitantGroup.count_matching(group, predicate, limit)
    limit = limit or math.huge
    local count = 0
    if limit <= 0 then
        return 0
    end
    for _, inhabitant in pairs(group[EK.people]) do
        if predicate(inhabitant) then
            count = count + 1
            if count >= limit then
                break
            end
        end
    end
    return count
end

local function compare_disease_combinations(a, b)
    local ids_a, ids_b = a.disease_ids, b.disease_ids
    if #ids_a ~= #ids_b then
        return #ids_a < #ids_b
    end
    for i = 1, #ids_a do
        if ids_a[i] ~= ids_b[i] then
            return ids_a[i] < ids_b[i]
        end
    end
    return false
end

--- Returns the sick people of the group grouped by the diseases they have, so everyone is counted once: an array
--- of {disease_ids = sorted array of DiseaseIDs, count = integer}. Single diseases come first, then the
--- combinations of two, three and so on, each ordered by their DiseaseIDs.
--- @param group InhabitantGroup
--- @return {disease_ids: DiseaseID[], count: integer}[]
function InhabitantGroup.get_disease_combinations(group)
    local disease_group = group[EK.diseases]
    local healthy = DiseaseGroup.HEALTHY
    local cases = 0
    for disease_id, count in pairs(disease_group) do
        if disease_id ~= healthy then
            cases = cases + count
        end
    end

    local combinations = {}
    if cases == group[EK.inhabitants] - disease_group[healthy] then
        -- nobody has more than one disease, the counts are enough
        for disease_id, count in pairs(disease_group) do
            if disease_id ~= healthy and count > 0 then
                combinations[#combinations + 1] = {disease_ids = {disease_id}, count = count}
            end
        end
    else
        local by_key = {}
        for _, inhabitant in pairs(group[EK.people]) do
            local diseases = Inhabitant.get_diseases(inhabitant)
            if diseases then
                local disease_ids = {}
                for disease_id in pairs(diseases) do
                    disease_ids[#disease_ids + 1] = disease_id
                end
                sort(disease_ids)

                local key = table.concat(disease_ids, ",")
                local combination = by_key[key]
                if combination then
                    combination.count = combination.count + 1
                else
                    combination = {disease_ids = disease_ids, count = 1}
                    by_key[key] = combination
                    combinations[#combinations + 1] = combination
                end
            end
        end
    end

    sort(combinations, compare_disease_combinations)
    return combinations
end

--- Takes the given number of random people for whom the predicate is true out of the given InhabitantGroup, at
--- most as many as there are. Returns a new InhabitantGroup of the taken inhabitants.
--- @param group InhabitantGroup
--- @param predicate fun(inhabitant: Inhabitant): boolean reads the inhabitant with the functions of Inhabitant
--- @param count integer
--- @return InhabitantGroup
function InhabitantGroup.take_matching(group, predicate, count)
    local taken = {}
    if count > 0 then
        for _, inhabitant in pairs(group[EK.people]) do
            if predicate(inhabitant) then
                taken[#taken + 1] = inhabitant
            end
        end
        pick_random(taken, count)
        remove_people(group, taken)
    end

    return from_people(group[EK.type], taken, group[EK.happiness], group[EK.health], group[EK.sanity])
end

--- Takes the youngest healthy inhabitants out of the given InhabitantGroup, at most as many as there are.
--- Returns a new InhabitantGroup of the taken inhabitants.
--- @param group InhabitantGroup
--- @param count integer
--- @return InhabitantGroup
function InhabitantGroup.take_youngest_healthy(group, count)
    local candidates = {}
    for _, inhabitant in pairs(group[EK.people]) do
        if not inhabitant[DISEASES] then
            candidates[#candidates + 1] = inhabitant
        end
    end

    local taken = pick_youngest(candidates, count)
    remove_people(group, taken)

    return from_people(group[EK.type], taken, group[EK.happiness], group[EK.health], group[EK.sanity])
end

--- Merges the given number of inhabitants from the right InhabitantGroup in to the left one.
--- @param lh InhabitantGroup
--- @param rh InhabitantGroup
--- @param count integer
function InhabitantGroup.merge_partially(lh, rh, count)
    InhabitantGroup.merge(lh, InhabitantGroup.take(rh, count))
end

---------------------------------------------------------------------------------------------------
-- << age and death >>

--- Returns the age in nauvis days at which the frailty of the given group's inhabitants is 1. Good health and
--- sanity delay it.
--- @param group InhabitantGroup
--- @return number
function InhabitantGroup.get_frailty_onset(group)
    local C = InhabitantsConstants
    local neutral = C.frailty_neutral_value
    local cap = C.frailty_shift_cap

    return C.frailty_onset + C.frailty_health_shift * (min(group[EK.health], cap) - neutral) +
        C.frailty_sanity_shift * (min(group[EK.sanity], cap) - neutral)
end

--- Rolls which of the given people don't survive the given disease and takes them out of the group. They have to
--- be cured of it already, like the people InhabitantGroup.cure returns. The lethality rises with their frailty.
--- Emits the dead as a `died` domain event.
--- @param group InhabitantGroup
--- @param people Inhabitant[] members of the group
--- @param disease_id DiseaseID
--- @param lethality number death chance of a case at a frailty of 1 or less
--- @return integer dead_count
--- @return Inhabitant[] survivors
function InhabitantGroup.take_deceased(group, people, disease_id, lethality)
    local today = AgeGroup.current_day()
    local onset = InhabitantGroup.get_frailty_onset(group)
    local dead = {}
    local survivors = {}

    for _, inhabitant in pairs(people) do
        local frailty = AgeGroup.get_frailty(inhabitant[HATCH_DAY], today, onset)
        if random() < min(1, lethality * max(1, frailty)) then
            dead[#dead + 1] = inhabitant
        else
            survivors[#survivors + 1] = inhabitant
        end
    end

    local dead_count = #dead
    if dead_count > 0 then
        remove_people(group, dead)
        emit(DIED, dead_count, DeathCause.illness, disease_id)
    end

    return dead_count, survivors
end

--- Returns the summed frailty of the group's inhabitants, which scales everything that comes with old age.
--- @param group InhabitantGroup
--- @return number
function InhabitantGroup.get_frailty_sum(group)
    local today = AgeGroup.current_day()
    local onset = InhabitantGroup.get_frailty_onset(group)
    local ret = 0

    for hatch_day, count in pairs(group[EK.ages]) do
        ret = ret + count * AgeGroup.get_frailty(hatch_day, today, onset)
    end

    return ret
end

--- Rolls which inhabitants of the group die a natural death during the given ticks and takes them out of the
--- group. The chance follows their frailty, so it is negligible for young inhabitants. Returns the number of dead
--- and emits them as a `died` domain event.
--- @param group InhabitantGroup
--- @param delta_ticks integer
--- @return integer
function InhabitantGroup.take_natural_deaths(group, delta_ticks)
    local today = AgeGroup.current_day()
    local onset = InhabitantGroup.get_frailty_onset(group)
    local rate = InhabitantsConstants.natural_death_rate
    local dead_per_day
    local dead_count = 0

    for hatch_day, count in pairs(group[EK.ages]) do
        local rate_per_tick = min(1, rate * AgeGroup.get_frailty(hatch_day, today, onset))
        local dead = coin_flips(occurrence_probability(rate_per_tick, delta_ticks), count)
        if dead > 0 then
            dead_per_day = dead_per_day or {}
            dead_per_day[hatch_day] = dead
            dead_count = dead_count + dead
        end
    end

    if dead_count > 0 then
        local candidates = {}
        for hatch_day in pairs(dead_per_day) do
            candidates[hatch_day] = {}
        end
        for _, inhabitant in pairs(group[EK.people]) do
            local list = candidates[inhabitant[HATCH_DAY]]
            if list then
                list[#list + 1] = inhabitant
            end
        end

        local dead_people = {}
        for hatch_day, list in pairs(candidates) do
            for _, inhabitant in pairs(pick_random(list, dead_per_day[hatch_day])) do
                dead_people[#dead_people + 1] = inhabitant
            end
        end

        remove_people(group, dead_people)
        emit(DIED, dead_count, DeathCause.natural)
    end

    return dead_count
end

---------------------------------------------------------------------------------------------------
-- << diseases >>

--- Tries to make the given number of people sick with the given disease. The cases hit random people that
--- don't have the disease yet, sick ones too, mostly old ones for a disease distributed by frailty. A worse stage
--- of a disease replaces a milder one (see Diseases.stages). Immune people and people with a stage that is as bad
--- or worse don't get sick when they are hit, the case doesn't move on to someone else.
--- Returns the number of people that were actually sickened and emits them as a `diseased` domain event with the given cause.
--- @param group InhabitantGroup
--- @param disease_id DiseaseID
--- @param count integer
--- @param cause DiseasedCause
--- @return integer
function InhabitantGroup.make_sick(group, disease_id, count, cause)
    if count <= 0 or (group[EK.diseases][disease_id] or 0) >= group[EK.inhabitants] then
        return 0
    end

    local candidates = {}
    for _, inhabitant in pairs(group[EK.people]) do
        local diseases = inhabitant[DISEASES]
        if not (diseases and diseases[disease_id]) then
            candidates[#candidates + 1] = inhabitant
        end
    end

    local sickened = 0
    for _, inhabitant in pairs(pick_for_disease(group, candidates, count, disease_id)) do
        if is_susceptible(inhabitant, disease_id) then
            add_disease(group, inhabitant, disease_id)
            sickened = sickened + 1
        end
    end

    if sickened > 0 then
        emit(DISEASED, disease_id, sickened, cause)
    end

    return sickened
end
local make_group_sick = InhabitantGroup.make_sick

--- Makes the given people of the group sick with the given disease, unless they already have it (or a stage that is
--- as bad or worse) or are immune. A worse stage replaces a milder one.
--- Returns the number of people that were actually sickened and emits them as a `diseased` domain event with the given cause.
--- @param group InhabitantGroup
--- @param people Inhabitant[] members of the group
--- @param disease_id DiseaseID
--- @param cause DiseasedCause
--- @return integer
function InhabitantGroup.make_people_sick(group, people, disease_id, cause)
    local sickened = 0
    for _, inhabitant in pairs(people) do
        if is_susceptible(inhabitant, disease_id) then
            add_disease(group, inhabitant, disease_id)
            sickened = sickened + 1
        end
    end

    if sickened > 0 then
        emit(DISEASED, disease_id, sickened, cause)
    end

    return sickened
end

--- Tries to make the given number of people sick with random diseases of the given category, respecting their immunities.
--- @param group InhabitantGroup
--- @param disease_category DiseaseCategory
--- @param count integer
--- @param actual_count integer?
--- @param cause DiseasedCause? defaults to the cause of the disease category
--- @return table<DiseaseID, integer> new_cases people actually sickened per disease
function InhabitantGroup.make_sick_randomly(group, disease_category, count, actual_count, cause)
    return DiseaseGroup.sicken_randomly(make_group_sick, group, disease_category, count, actual_count, cause)
end

--- Cures the given number of random people of the given disease, at most as many as have it. Their other diseases
--- stay. Returns the cured people and emits them as a `recovered` domain event with the given cause.<br>
--- Only the disease goes away: a real recovery goes through InhabitantGroup.recover, which adds the follow-ups.
--- @param group InhabitantGroup
--- @param disease_id DiseaseID
--- @param count integer
--- @param cause RecoveryCause
--- @return Inhabitant[] cured
function InhabitantGroup.cure(group, disease_id, count, cause)
    if count <= 0 or not group[EK.diseases][disease_id] then
        return {}
    end

    local candidates = {}
    for _, inhabitant in pairs(group[EK.people]) do
        local diseases = inhabitant[DISEASES]
        if diseases and diseases[disease_id] then
            candidates[#candidates + 1] = inhabitant
        end
    end

    local cured = pick_random(candidates, count)
    for _, inhabitant in pairs(cured) do
        remove_disease(group, inhabitant, disease_id)
    end

    if #cured > 0 then
        emit(RECOVERED, disease_id, #cured, cause)
    end

    return cured
end

--- Cures everyone in the group of every disease, without the follow-ups of InhabitantGroup.recover.
--- @param group InhabitantGroup
--- @param cause RecoveryCause
function InhabitantGroup.cure_everyone(group, cause)
    for disease_id, count in pairs(group[EK.diseases]) do
        if disease_id ~= HEALTHY then
            InhabitantGroup.cure(group, disease_id, count, cause)
        end
    end
end

--- Follow-ups of single diseases that the disease definitions can't express.
--- (DiseaseID -> function(group, survivors))
local special_recovery_effects = {
    -- 4001 = gender dysphoria
    [4001] = function(group, survivors)
        for _, inhabitant in pairs(survivors) do
            InhabitantGroup.change_gender(group, inhabitant, Tirislib.Utils.random_different(1, 4, inhabitant[GENDER]))
        end
    end
}

--- Adds a case of a follow-up disease to the collection of new cases.
local function add_new_case(new_cases, cause, disease_id, inhabitant)
    local cases = new_cases[cause]
    if not cases then
        cases = {}
        new_cases[cause] = cases
    end
    local people = cases[disease_id]
    if not people then
        people = {}
        cases[disease_id] = people
    end
    people[#people + 1] = inhabitant
end

--- Makes the people sick with the collected follow-up cases.<br>
--- With someone_died, people may have died of another disease since their case was collected: their cases are
--- dropped, they're no longer members of the group.
local function apply_new_cases(group, new_cases, someone_died)
    local members
    if someone_died and next(new_cases) then
        members = {}
        for _, inhabitant in pairs(group[EK.people]) do
            members[inhabitant] = true
        end
    end

    for cause, cases in pairs(new_cases) do
        for disease_id, people in pairs(cases) do
            if members then
                local living = {}
                for _, inhabitant in pairs(people) do
                    if members[inhabitant] then
                        living[#living + 1] = inhabitant
                    end
                end
                people = living
            end
            InhabitantGroup.make_people_sick(group, people, disease_id, cause)
        end
    end
end

--- Applies the follow-ups of a disease to the people who just recovered from it: some die of it, the survivors
--- become immune, and an escalation or complication can make them sick again. Treatment prevents escalations and
--- uses the complication lethality instead of the lethality.<br>
--- The follow-up diseases are only collected in new_cases, so the caller can apply them after it has finished
--- looping over the diseases of the group.
--- @param group InhabitantGroup
--- @param disease_id DiseaseID
--- @param people Inhabitant[] members of the group that were just cured of the disease
--- @param cause RecoveryCause
--- @param immortal boolean? nobody dies
--- @param new_cases table<DiseasedCause, table<DiseaseID, Inhabitant[]>>
--- @return integer dead_count
local function apply_recovery_effects(group, disease_id, people, cause, immortal, new_cases)
    local disease = disease_values[disease_id]
    local treated = cause ~= RecoveryCause.natural

    -- no and/or idiom here: a nil complication_lethality must not fall back to the lethality
    local lethality
    if treated then
        lethality = disease.complication_lethality
    else
        lethality = disease.lethality
    end
    -- the following effects cannot occur when the inhabitants died
    local survivors = people
    local dead_count = 0
    if lethality and not immortal then
        dead_count, survivors = InhabitantGroup.take_deceased(group, people, disease_id, lethality)
    end

    if #survivors == 0 then
        return dead_count
    end

    -- living through the disease grants immunity, even when it escalates
    if disease.immunity_duration then
        InhabitantGroup.grant_immunity(group, survivors, disease_id)
    end

    local escalation_disease = (not treated) and disease.escalation
    local escalation_probability = disease.escalation_probability
    local complication_disease = disease.complication
    local complication_probability = disease.complication_probability
    if escalation_disease or complication_disease then
        for _, inhabitant in pairs(survivors) do
            if escalation_disease and random() < escalation_probability then
                add_new_case(new_cases, DiseasedCause.escalation, escalation_disease, inhabitant)
            elseif complication_disease and random() < complication_probability then
                add_new_case(new_cases, DiseasedCause.complication, complication_disease, inhabitant)
            end
        end
    end

    local special_effect = special_recovery_effects[disease_id]
    if special_effect then
        special_effect(group, survivors)
    end

    return dead_count
end

--- Lets the given number of random people recover from the given disease, at most as many as have it, and applies
--- the follow-ups: some die of it, the survivors become immune, and an escalation or complication can make them
--- sick again. Treatment (every cause but natural recovery) prevents escalations and uses the complication
--- lethality instead of the lethality.<br>
--- Emits the recovered people as a `recovered` domain event with the given cause, like InhabitantGroup.cure.
--- @param group InhabitantGroup
--- @param disease_id DiseaseID
--- @param count integer
--- @param cause RecoveryCause
--- @param immortal boolean? nobody dies of the disease
--- @return integer recovered
function InhabitantGroup.recover(group, disease_id, count, cause, immortal)
    local people = InhabitantGroup.cure(group, disease_id, count, cause)
    if #people == 0 then
        return 0
    end

    local new_cases = {}
    apply_recovery_effects(group, disease_id, people, cause, immortal, new_cases)
    apply_new_cases(group, new_cases)

    return #people
end

--- Rolls which sick people of the group recover on their own during the given ticks and lets them recover with
--- InhabitantGroup.recover's follow-ups. Diseases without a natural recovery time stay. Every disease rolls on
--- its own, so someone with several diseases can recover from (or die of) more than one in the same update.
--- @param group InhabitantGroup
--- @param delta_ticks integer
--- @param immortal boolean? nobody dies of a disease
function InhabitantGroup.recover_naturally(group, delta_ticks, immortal)
    -- roll first, the recoveries change the disease counts
    local recoveries
    for disease_id, count in pairs(group[EK.diseases]) do
        if disease_id ~= HEALTHY then
            local natural_recovery = disease_values[disease_id].natural_recovery
            if natural_recovery then
                local recovered = coin_flips(occurrence_probability(natural_recovery, delta_ticks), count, 5)
                if recovered > 0 then
                    recoveries = recoveries or {}
                    recoveries[disease_id] = recovered
                end
            end
        end
    end

    if not recoveries then
        return
    end

    -- the follow-up diseases start after everyone recovered, so nobody recovers from them in the same update;
    -- someone can die of a later disease in the loop after their follow-up case of an earlier one was collected
    local new_cases = {}
    local dead_count = 0
    for disease_id, count in pairs(recoveries) do
        local people = InhabitantGroup.cure(group, disease_id, count, RecoveryCause.natural)
        dead_count = dead_count + apply_recovery_effects(group, disease_id, people, RecoveryCause.natural, immortal, new_cases)
    end
    apply_new_cases(group, new_cases, dead_count > 0)
end

---------------------------------------------------------------------------------------------------
-- << immunity >>

--- Gives the given people of the group immunity against the given disease after they lived through it, unless
--- they are already immune.
--- @param group InhabitantGroup
--- @param people Inhabitant[] members of the group
--- @param disease_id DiseaseID
function InhabitantGroup.grant_immunity(group, people, disease_id)
    for _, inhabitant in pairs(people) do
        add_immunity(group, inhabitant, disease_id, KIND_IDS.recovered)
    end
end

--- Lets the immunities of the group wane over the given time.
--- @param group InhabitantGroup
--- @param delta_ticks integer
function InhabitantGroup.wane_immunities(group, delta_ticks)
    local immunity_group = group[EK.immunities]

    for kind_id, kind_name in pairs(KIND_NAMES) do
        local rate_field = immunity_kinds[kind_name]

        for disease_id, count in pairs(immunity_group[kind_name]) do
            local disease = disease_values[disease_id]
            local rate = disease and disease[rate_field]

            local lost
            if not rate then
                -- the disease no longer grants this kind of immunity
                lost = count
            elseif rate > 0 then
                lost = coin_flips(occurrence_probability(rate, delta_ticks), count, 5)
            else
                lost = 0
            end

            if lost > 0 then
                local candidates = {}
                for _, inhabitant in pairs(group[EK.people]) do
                    local immunities = inhabitant[IMMUNITIES]
                    if immunities and immunities[disease_id] == kind_id then
                        candidates[#candidates + 1] = inhabitant
                    end
                end

                for _, inhabitant in pairs(pick_random(candidates, lost)) do
                    remove_immunity(group, inhabitant, disease_id)
                end
            end
        end
    end
end

--- Checks if the inhabitant is healthy and susceptible to at least one of the given diseases.
local function could_use_vaccine(inhabitant, disease_ids)
    if inhabitant[DISEASES] then
        return false
    end
    for _, disease_id in pairs(disease_ids) do
        if is_susceptible(inhabitant, disease_id) then
            return true
        end
    end
    return false
end

--- Returns the number of healthy people that a vaccine against the given diseases would still protect,
--- that is the healthy people that are susceptible to at least one of the diseases.
--- @param group InhabitantGroup
--- @param disease_ids DiseaseID[]
--- @param limit integer? stops counting at this number, for callers that only need to know if there are enough
--- @return integer
function InhabitantGroup.get_vaccinable(group, disease_ids, limit)
    if group[EK.diseases][HEALTHY] == 0 then
        return 0
    end

    -- cheap check on the count tables first: once everyone is immune to every covered disease, the hospital asks
    -- this on every update, so it shouldn't walk through all the people
    local inhabitants = group[EK.inhabitants]
    local immunities = group[EK.immunities]
    local anyone_susceptible = false
    for _, disease_id in pairs(disease_ids) do
        if get_immune(immunities, disease_id) < inhabitants then
            anyone_susceptible = true
            break
        end
    end
    if not anyone_susceptible then
        return 0
    end

    limit = limit or math.huge
    local vaccinable = 0
    for _, inhabitant in pairs(group[EK.people]) do
        if could_use_vaccine(inhabitant, disease_ids) then
            vaccinable = vaccinable + 1
            if vaccinable >= limit then
                break
            end
        end
    end
    return vaccinable
end

--- Gives a random healthy inhabitant that is susceptible to at least one of the given diseases a vaccine dose. It
--- makes them immune to every covered disease they weren't immune to yet.
--- Returns false if nobody could use the dose.
--- @param group InhabitantGroup
--- @param disease_ids DiseaseID[]
--- @return boolean vaccinated
function InhabitantGroup.vaccinate(group, disease_ids)
    local candidates = {}
    for _, inhabitant in pairs(group[EK.people]) do
        if could_use_vaccine(inhabitant, disease_ids) then
            candidates[#candidates + 1] = inhabitant
        end
    end

    if #candidates == 0 then
        return false
    end

    local inhabitant = candidates[random(#candidates)]
    for _, disease_id in pairs(disease_ids) do
        add_immunity(group, inhabitant, disease_id, KIND_IDS.vaccinated)
    end

    return true
end

---------------------------------------------------------------------------------------------------
-- << other properties >>

--- Changes the gender of an inhabitant of the group.
--- @param group InhabitantGroup
--- @param inhabitant Inhabitant member of the group
--- @param gender Gender
function InhabitantGroup.change_gender(group, inhabitant, gender)
    local genders = group[EK.genders]
    local before = inhabitant[GENDER]
    genders[before] = genders[before] - 1
    genders[gender] = genders[gender] + 1
    inhabitant[GENDER] = gender
end

--- Returns the number of inhabitants the group's caste points are based on: healthy inhabitants count fully,
--- sick ones with the work effectivity of their diseases (see Inhabitant.get_work_effectivity).
--- @param group InhabitantGroup
--- @return number
function InhabitantGroup.get_manpower(group)
    local disease_counts = group[EK.diseases]
    local healthy = disease_counts[HEALTHY]
    local inhabitants = group[EK.inhabitants]
    if healthy == inhabitants then
        return inhabitants
    end

    -- as long as nobody has several diseases, the count tables are enough
    local manpower = healthy
    local cases = 0
    for disease_id, count in pairs(disease_counts) do
        if disease_id ~= HEALTHY then
            manpower = manpower + count * disease_values[disease_id].work_effectivity
            cases = cases + count
        end
    end
    if cases == inhabitants - healthy then
        return manpower
    end

    manpower = healthy
    for _, inhabitant in pairs(group[EK.people]) do
        if inhabitant[DISEASES] then
            manpower = manpower + get_work_effectivity(inhabitant)
        end
    end
    return manpower
end

--- Returns the total power demand of the given InhabitantGroup.
--- @param group InhabitantGroup
--- @return number
function InhabitantGroup.get_power_usage(group)
    return group[EK.inhabitants] * castes[group[EK.type]].power_demand
end

return InhabitantGroup
