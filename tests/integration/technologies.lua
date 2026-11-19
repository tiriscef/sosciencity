local Unlocks = require("constants.unlocks")

local Technologies = require("classes.technologies")
local Assert = Tirislib.Testing.Assert

---------------------------------------------------------------------------------------------------
-- << cheat mode >>

Tirislib.Testing.add_test_case(
    "Turning on cheat mode researches the gated technologies",
    "integration|integration.technologies",
    function()
        local technologies = game.forces.player.technologies

        -- remember the state to restore it afterwards, the force is shared by all tests
        local original = {}
        for name in pairs(Unlocks.gated_technologies) do
            local tech = technologies[name]
            original[name] = {enabled = tech.enabled, researched = tech.researched, gated = storage.gated_technologies[name]}
            tech.researched = false
            tech.enabled = false
            storage.gated_technologies[name] = false
        end

        Technologies.on_cheat_mode_enabled()

        for name in pairs(Unlocks.gated_technologies) do
            Assert.is_true(technologies[name].researched, name .. " should be researched")
            Assert.is_true(storage.gated_technologies[name], name .. " should count as enabled")
        end

        for name, state in pairs(original) do
            local tech = technologies[name]
            tech.researched = state.researched
            tech.enabled = state.enabled
            storage.gated_technologies[name] = state.gated
        end
    end
)
