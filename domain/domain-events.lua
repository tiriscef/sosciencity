--- Minimal dispatcher for domain events: domain functions emit what happened (someone fell sick, ...),
--- outer modules like Communication subscribe and turn it into reports, statistics or alerts.
--- The domain doesn't know who listens, tests can listen with a recording listener or not at all.
---
--- Rules:
--- - Subscribe only at file scope and unconditionally. Listeners are functions, which can't be
---   saved in `storage`, so every peer must register the same ones while loading - a listener
---   added later or behind a condition causes desyncs.
--- - Events are notifications only (statistics, alerts). Game logic that must happen never
---   depends on a listener.
local DomainEvents = {}

--- @type table<DomainEvent, function[]>
local listeners = {}

--- Registers a listener for the given event. Only call this at file scope.
--- @param event DomainEvent
--- @param listener function called with the event's arguments
function DomainEvents.subscribe(event, listener)
    local event_listeners = listeners[event]
    if not event_listeners then
        event_listeners = {}
        listeners[event] = event_listeners
    end
    event_listeners[#event_listeners + 1] = listener
end

--- Calls every listener of the given event with the given arguments.
--- @param event DomainEvent
function DomainEvents.emit(event, ...)
    local event_listeners = listeners[event]
    if event_listeners then
        for _, listener in pairs(event_listeners) do
            listener(...)
        end
    end
end

return DomainEvents
