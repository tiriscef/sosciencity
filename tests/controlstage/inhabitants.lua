local Assert = Tirislib.Testing.Assert
local Gender = require("enums.gender")
local Type = require("enums.type")

local InhabitantsConstants = require("constants.inhabitants")

local Inhabitants = require("classes.inhabitants")

---------------------------------------------------------------------------------------------------
-- << reproduction constants >>

Tirislib.Testing.add_test_case(
    "The meeting coefficient gives the reference meeting rate in the reference environment",
    "inhabitants",
    function()
        local C = InhabitantsConstants
        local rate = C.meeting_coefficient * C.reference_social_value ^ C.meeting_exponent

        Assert.is_number_close(rate, C.reference_meeting_rate, 1e-12)
    end
)

Tirislib.Testing.add_test_case(
    "The conception rate reaches the birth rate for naturally conceived eggs in the reference environment",
    "inhabitants",
    function()
        local C = InhabitantsConstants
        local genders = C.egg_data[C.egg_fertile].genders
        local ga = genders[Gender.ga]
        local eligible_share = ga * math.min(genders[Gender.fale] / ga, genders[Gender.pachin] / ga, 1)

        local meetings_per_cycle = C.reference_meeting_rate * C.ga_reproduction_cycle
        local chance_per_cycle = 1 - (1 - C.conception_rate) ^ meetings_per_cycle
        local births_per_tick = eligible_share * chance_per_cycle / C.ga_reproduction_cycle

        Assert.is_number_close(births_per_tick / C.birth_rate, 1, 1e-9)
    end
)

---------------------------------------------------------------------------------------------------
-- << maintenance >>

local saved_maintenance

local function save_maintenance_state()
    saved_maintenance = {
        enabled = storage.maintenance_enabled,
        active = storage.active_machine_count,
        points = storage.caste_points[Type.clockwork],
        starting = storage.starting_clockwork_points
    }
end

local function restore_maintenance_state()
    storage.maintenance_enabled = saved_maintenance.enabled
    storage.active_machine_count = saved_maintenance.active
    storage.caste_points[Type.clockwork] = saved_maintenance.points
    storage.starting_clockwork_points = saved_maintenance.starting
end

Tirislib.Testing.add_test_case(
    "Maintenance points include the startup points and decide whether maintenance is sufficient",
    "inhabitants",
    function()
        storage.maintenance_enabled = true
        storage.caste_points[Type.clockwork] = 7.5
        storage.starting_clockwork_points = 10

        Assert.equals(Inhabitants.get_maintenance_points(), 17.5)
        Assert.equals(Inhabitants.get_maintenance_points(2), 12)

        storage.active_machine_count = 17
        Assert.is_true(Inhabitants.has_sufficient_maintenance(), "17 machines, 17.5 points")
        Assert.greater_than(Inhabitants.get_clockwork_bonus(), -1, "no breakdown penalty when sufficient")

        storage.active_machine_count = 18
        Assert.is_false(Inhabitants.has_sufficient_maintenance(), "18 machines, 17.5 points")
        Assert.less_than(Inhabitants.get_clockwork_bonus(), 0, "breakdown penalty when insufficient")

        storage.maintenance_enabled = false
        Assert.is_true(Inhabitants.has_sufficient_maintenance(), "always sufficient when disabled")
    end,
    save_maintenance_state,
    restore_maintenance_state
)
