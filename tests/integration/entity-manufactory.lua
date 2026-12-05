local EK = require("enums.entry-key")
local Dim = require("enums.performance-dimension")
local PE = require("enums.performance-effect")
local PK = require("enums.performance-key")
local Type = require("enums.type")
local RecipeExperience = require("constants.recipe-experience")

local Helpers = require("tests.integration.helpers")
local Entity = require("classes.entity")
local Assert = Tirislib.Testing.Assert

local find_effect = Helpers.find_effect

local test_surface

local function setup_surface()
    test_surface = Helpers.create_test_surface()
    storage.technologies["upbringing"] = 1
end

local function clean_up()
    game.forces["player"].mining_drill_productivity_bonus = 0
    game.forces["player"].recipes["anatomical-study"].enabled = false
    game.forces["player"].get_item_production_statistics("nauvis").set_input_count("medical-report", 0)
    Helpers.clean_up()
end

---------------------------------------------------------------------------------------------------
-- << creation >>

Tirislib.Testing.add_test_case(
    "Manufactory creation initializes performance to 1",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {0, 0})

        Assert.equals(manufactory[EK.performance], 1)
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << update: activity >>

Tirislib.Testing.add_test_case(
    "Manufactory with no workers is inactive after update",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        Assert.is_false(manufactory[EK.active], "manufactory should be inactive with no workforce")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Manufactory with workers is active after update",
    "integration|integration.manufactory",
    function()
        Helpers.create_inhabited_house(test_surface, {0, 0}, Type.ember, 20)
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {5, 0})

        Helpers.update_entry(manufactory)

        Assert.is_true(manufactory[EK.active], "manufactory should be active with workforce")
        Assert.greater_than(manufactory[EK.performance], 0)
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << performance report >>

Tirislib.Testing.add_test_case(
    "Manufactory report includes workforce and worker_happiness effects",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        local report = Entity.build_performance_report(manufactory)
        Assert.not_nil(find_effect(report, PE.workforce), "workforce effect should be in report")
        Assert.not_nil(find_effect(report, PE.worker_happiness), "worker_happiness effect should be in report")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Non-mining manufactory report has no mining_productivity effect",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        local report = Entity.build_performance_report(manufactory)
        Assert.is_nil(find_effect(report, PE.mining_productivity), "non-mining manufactory should not report mining_productivity")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Mining manufactory report includes mining_productivity effect",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-mining-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        local report = Entity.build_performance_report(manufactory)
        Assert.not_nil(find_effect(report, PE.mining_productivity), "mining manufactory should report mining_productivity")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Mining productivity value reflects force.mining_drill_productivity_bonus",
    "integration|integration.manufactory",
    function()
        game.forces["player"].mining_drill_productivity_bonus = 0.5
        local manufactory = Helpers.create_and_register(test_surface, "test-mining-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        local report = Entity.build_performance_report(manufactory)
        local effect = find_effect(report, PE.mining_productivity)
        Assert.not_nil(effect, "mining_productivity effect should be present")
        Assert.equals(effect[PK.value], 50, "mining_productivity value should be floor(0.5 * 100) = 50")
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << custom status >>

Tirislib.Testing.add_test_case(
    "A manufactory without workers names the missing workers",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        Assert.equals(manufactory[EK.entity].custom_status.label[1], "sosciencity-custom-status.no-workers")
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "A manufactory with workers has no custom status",
    "integration|integration.manufactory",
    function()
        Helpers.create_inhabited_house(test_surface, {0, 0}, Type.ember, 20)
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {5, 0})

        Helpers.update_entry(manufactory)

        Assert.is_true(manufactory[EK.active])
        Assert.is_nil(manufactory[EK.entity].custom_status)
    end,
    setup_surface,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << recipe experience >>

--- An orchid manufactory with workers that runs the anatomical study, which profits from medical reports.
local function create_anatomical_study_manufactory()
    Helpers.create_inhabited_house(test_surface, {0, 0}, Type.orchid, 20)
    game.forces["player"].recipes["anatomical-study"].enabled = true
    local manufactory = Helpers.create_and_register(test_surface, "test-orchid-manufactory", {5, 0})
    manufactory[EK.entity].set_recipe("anatomical-study")
    return manufactory
end

Tirislib.Testing.add_test_case(
    "Produced items count as experience in the production statistics' input column",
    "integration|integration.manufactory",
    function()
        local statistics = game.forces["player"].get_item_production_statistics("nauvis")
        local input_before = statistics.get_input_count("medical-report")
        local output_before = statistics.get_output_count("medical-report")

        statistics.on_flow("medical-report", 7)

        -- the statistics take new flows in on the next tick
        Tirislib.Testing.let_one_tick_pass(function()
            Assert.equals(statistics.get_input_count("medical-report") - input_before, 7, "production should be the input column")
            Assert.equals(statistics.get_output_count("medical-report") - output_before, 0, "production shouldn't touch the output column")
        end)
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "A manufactory running an experience recipe reports the experience bonus",
    "integration|integration.manufactory",
    function()
        game.forces["player"].get_item_production_statistics("nauvis").set_input_count("medical-report", 1000)
        local expected = math.floor(RecipeExperience.values["anatomical-study"].bonus(1000))
        local manufactory = create_anatomical_study_manufactory()

        Helpers.update_entry(manufactory)

        local report = Entity.build_performance_report(manufactory)
        local effect = find_effect(report, PE.experience)
        Assert.not_nil(effect, "experience effect should be in the report")
        Assert.greater_than(expected, 0, "1000 reports should give a bonus")
        Assert.equals(effect[PK.value], expected)
        Assert.equals(report[PK.results][Dim.productivity], expected)
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "A manufactory running an experience recipe gets the experience bonus as productivity",
    "integration|integration.manufactory",
    function()
        game.forces["player"].get_item_production_statistics("nauvis").set_input_count("medical-report", 1000)
        local expected = math.floor(RecipeExperience.values["anatomical-study"].bonus(1000))
        local manufactory = create_anatomical_study_manufactory()

        Helpers.update_entry(manufactory)

        Assert.is_true(manufactory[EK.active], "the manufactory should work")
        Assert.is_number_close(manufactory[EK.entity].local_effect.productivity, expected / 100, 0.0001)
    end,
    setup_surface,
    clean_up
)

Tirislib.Testing.add_test_case(
    "A manufactory without an experience recipe has no experience effect",
    "integration|integration.manufactory",
    function()
        local manufactory = Helpers.create_and_register(test_surface, "test-ember-manufactory", {0, 0})

        Helpers.update_entry(manufactory)

        local report = Entity.build_performance_report(manufactory)
        Assert.is_nil(find_effect(report, PE.experience))
    end,
    setup_surface,
    clean_up
)
