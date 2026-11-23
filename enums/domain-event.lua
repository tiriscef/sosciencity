--- Enum table for the events the domain emits through DomainEvents
--- @enum DomainEvent
local DomainEvent = {}

--- (disease_id: DiseaseID, count: integer, cause: DiseasedCause) - people actually fell sick
DomainEvent.diseased = 1
--- (disease_id: DiseaseID, count: integer, cause: RecoveryCause) - sick people actually got healthy
DomainEvent.recovered = 2
--- (count: integer, cause: DeathCause, disease_id: DiseaseID?) - inhabitants died, disease_id for deaths from a disease
DomainEvent.died = 3

return DomainEvent
