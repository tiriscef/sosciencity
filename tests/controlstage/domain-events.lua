-- [pure] Needs no game: requires only enums, constants, domain and tirislib (hooks/check_architecture.py).
local Assert = Tirislib.Testing.Assert

local DomainEvents = require("domain.domain-events")

-- Unit tests for the domain event dispatcher. Listeners are subscribed at file scope, like
-- everywhere else, to events that only these tests emit.

local TEST_EVENT = "domain-events-test"
local UNHEARD_EVENT = "domain-events-test-unheard"

local calls

DomainEvents.subscribe(TEST_EVENT, function(...)
    calls[#calls + 1] = {"first", ...}
end)
DomainEvents.subscribe(TEST_EVENT, function(...)
    calls[#calls + 1] = {"second", ...}
end)
DomainEvents.subscribe(TEST_EVENT, function(...)
    calls[#calls + 1] = {"third", ...}
end)

local function setup()
    calls = {}
end

Tirislib.Testing.add_test_case(
    "DomainEvents.emit calls every listener of the event in subscription order with the arguments",
    "domain-events",
    function()
        DomainEvents.emit(TEST_EVENT, 1, "two", 3)

        Assert.equals(calls, {{"first", 1, "two", 3}, {"second", 1, "two", 3}, {"third", 1, "two", 3}})
    end,
    setup
)

Tirislib.Testing.add_test_case(
    "DomainEvents.emit does nothing for an event without listeners",
    "domain-events",
    function()
        Assert.does_not_throw(function()
            DomainEvents.emit(UNHEARD_EVENT, 1)
        end)
        Assert.equals(calls, {})
    end,
    setup
)
