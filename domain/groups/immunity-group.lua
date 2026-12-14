--- Count tables of the immunities of an InhabitantGroup: one table per immunity kind, each with
--- (disease_id, count of immune people)-pairs. An inhabitant has at most one kind of immunity per disease, so the
--- counts of the two kinds don't overlap.<br>
--- The InhabitantGroup keeps it up to date from its people, so only read it - change immunities through
--- InhabitantGroup.grant_immunity, vaccinate and wane_immunities.
--- @class ImmunityGroup
local ImmunityGroup = {}

--- Kinds of immunity, mapped to the disease field with their waning rate per tick.
ImmunityGroup.kinds = {
    recovered = "immunity_waning_rate",
    vaccinated = "vaccine_immunity_waning_rate"
}

--- Ids of the immunity kinds, as an inhabitant stores them.
ImmunityGroup.kind_ids = {
    recovered = 1,
    vaccinated = 2
}

--- Names of the immunity kinds by id.
ImmunityGroup.kind_names = {"recovered", "vaccinated"}

--- Returns a new ImmunityGroup without any immune people.
--- @return ImmunityGroup
function ImmunityGroup.new()
    return {recovered = {}, vaccinated = {}}
end

--- Returns the number of people that are immune to the given disease.
--- @param group ImmunityGroup
--- @param disease_id DiseaseID
--- @return integer
function ImmunityGroup.get_immune(group, disease_id)
    return (group.recovered[disease_id] or 0) + (group.vaccinated[disease_id] or 0)
end

return ImmunityGroup
