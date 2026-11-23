local Assert = Tirislib.Testing.Assert
local DiseasedCause = require("enums.diseased-cause")
local DomainEvent = require("enums.domain-event")

local DomainEvents = require("domain.domain-events")
require("classes.communication")

-- Communication turns domain events into reports. These tests emit the events directly.

local TEST_DISEASE = 99101

local function get_report(name, key)
    return storage.reports[name][key] or 0
end

Tirislib.Testing.add_test_case(
    "A diseased event is counted in the healthcare report by disease and by cause",
    "communication",
    function()
        local by_disease = get_report("diseases", TEST_DISEASE)
        local by_cause = get_report("disease-cause", DiseasedCause.infection)

        DomainEvents.emit(DomainEvent.diseased, TEST_DISEASE, 3, DiseasedCause.infection)

        Assert.equals(get_report("diseases", TEST_DISEASE), by_disease + 3)
        Assert.equals(get_report("disease-cause", DiseasedCause.infection), by_cause + 3)
    end,
    nil,
    function()
        storage.reports["diseases"][TEST_DISEASE] = nil
    end
)

Tirislib.Testing.add_test_case(
    "A diseased event with the debug cause isn't reported",
    "communication",
    function()
        DomainEvents.emit(DomainEvent.diseased, TEST_DISEASE, 3, DiseasedCause.debug)

        Assert.equals(get_report("diseases", TEST_DISEASE), 0)
        Assert.equals(get_report("disease-cause", DiseasedCause.debug), 0)
    end
)
