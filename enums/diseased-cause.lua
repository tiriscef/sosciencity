--- Enum table for disease causes
--- @enum DiseasedCause
local DiseasedCause = {}

--- Debug tools and test setups. Not reported.
DiseasedCause.debug = 0
DiseasedCause.health = 1
DiseasedCause.sanity = 2
DiseasedCause.accident = 3
DiseasedCause.infection = 4
DiseasedCause.escalation = 5
DiseasedCause.complication = 6
DiseasedCause.birth = 7
DiseasedCause.zoonosis = 8
DiseasedCause.malnutrition = 9
DiseasedCause.dehydration = 10
DiseasedCause.food_poisoning = 11
DiseasedCause.waterborne = 12
DiseasedCause.old_age = 13
DiseasedCause.workplace_accident = 20

return DiseasedCause
