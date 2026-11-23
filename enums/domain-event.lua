--- Enum table for the events the domain emits through DomainEvents
--- @enum DomainEvent
local DomainEvent = {}

--- (disease_id: DiseaseID, count: integer, cause: DiseasedCause) - people actually fell sick
DomainEvent.diseased = 1

return DomainEvent
