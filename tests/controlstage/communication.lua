local Assert = Tirislib.Testing.Assert
local DeathCause = require("enums.death-cause")
local DiseasedCause = require("enums.diseased-cause")
local DomainEvent = require("enums.domain-event")
local RecoveryCause = require("enums.recovery-cause")

local DomainEvents = require("domain.domain-events")
require("classes.communication")

-- Communication turns domain events into reports. These tests emit the events directly.

local TEST_DISEASE = 99101

local function get_report(name, key, subkey)
    local report = storage.reports[name] or {}
    if subkey ~= nil then
        report = report[key] or {}
        key = subkey
    end
    return report[key] or 0
end

local function remove_test_disease()
    for _, name in pairs({"diseases", "disease-death"}) do
        if storage.reports[name] then
            storage.reports[name][TEST_DISEASE] = nil
        end
    end
    local recovery = storage.reports["disease-recovery"]
    if recovery then
        for _, report in pairs(recovery) do
            report[TEST_DISEASE] = nil
        end
    end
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
    remove_test_disease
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

Tirislib.Testing.add_test_case(
    "A recovered event is counted as natural recovery or treatment, the debug cause isn't",
    "communication",
    function()
        DomainEvents.emit(DomainEvent.recovered, TEST_DISEASE, 2, RecoveryCause.natural)
        DomainEvents.emit(DomainEvent.recovered, TEST_DISEASE, 5, RecoveryCause.treatment)
        DomainEvents.emit(DomainEvent.recovered, TEST_DISEASE, 7, RecoveryCause.debug)

        Assert.equals(get_report("disease-recovery", true, TEST_DISEASE), 2, "natural recoveries are under true")
        Assert.equals(get_report("disease-recovery", false, TEST_DISEASE), 5, "treatments are under false")
    end,
    remove_test_disease,
    remove_test_disease
)

Tirislib.Testing.add_test_case(
    "A died event is counted by cause, deaths from a disease also by disease",
    "communication",
    function()
        local illness = get_report("death", DeathCause.illness)
        local natural = get_report("death", DeathCause.natural)

        DomainEvents.emit(DomainEvent.died, 3, DeathCause.illness, TEST_DISEASE)
        DomainEvents.emit(DomainEvent.died, 2, DeathCause.natural)

        Assert.equals(get_report("death", DeathCause.illness), illness + 3)
        Assert.equals(get_report("death", DeathCause.natural), natural + 2)
        Assert.equals(get_report("disease-death", TEST_DISEASE), 3)
    end,
    remove_test_disease,
    remove_test_disease
)
