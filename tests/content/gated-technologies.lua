local Unlocks = require("constants.unlocks")

local Assert = Tirislib.Testing.Assert

--- Searches the locale tree for the given key.
local function contains_key(locale, key)
    if type(locale) ~= "table" then
        return false
    end
    if locale[1] == key then
        return true
    end
    for i = 2, #locale do
        if contains_key(locale[i], key) then
            return true
        end
    end
    return false
end

Tirislib.Testing.add_test_case(
    "Every gated technology is visible and describes how to unlock it",
    "content.gated-technologies",
    function()
        for name in pairs(Unlocks.gated_technologies) do
            local technology = data.raw.technology[name]
            Assert.not_nil(technology, name .. " should exist")
            Assert.is_false(technology.enabled, name .. " should start disabled")
            Assert.is_true(technology.visible_when_disabled, name .. " should be visible while disabled")
            Assert.is_true(
                contains_key(technology.localised_description, "sosciencity-util.enable-condition"),
                name .. " should describe its unlock condition"
            )
        end
    end
)
