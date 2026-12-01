local EK = require("enums.entry-key")
local RenderingType = require("enums.rendering-type")

local Buildings = require("constants.buildings")

local Helpers = require("tests.integration.helpers")
local DaytimeVisualisation = require("classes.daytime-visualisation")
local Assert = Tirislib.Testing.Assert

local get_name = Buildings.get_daytime_visualisation_name

local test_surface

local function setup()
    test_surface = Helpers.create_test_surface()
    DaytimeVisualisation.init()
    test_surface.daytime = 0.01
end

local function clean_up()
    Helpers.clean_up()
    DaytimeVisualisation.init()
end

local function create(name)
    return Helpers.create_and_register(test_surface, name, Helpers.next_position())
end

local function update(name)
    DaytimeVisualisation.update {tick = game.tick, nth_tick = Buildings.values[name].daytime_visualisation.interval}
end

local function get_render(entry, render_type)
    return entry[EK.attached_renderings][render_type]
end

---------------------------------------------------------------------------------------------------
-- << animated, counting down, half cycle: the natural sciences faculty's pendulum >>
-- 16 variants: daytime 0.01 is variant 0, 0.07 variant 15 (counting down), 0.13 variant 14.

local FACULTY = "natural-sciences-faculty"
local HALF_CYCLE = Buildings.values[FACULTY].daytime_visualisation.half_cycle_offset

local function assert_pendulum(entry, plane, offset)
    local diffuse = get_render(entry, RenderingType.daytime_visualisation)
    local light = get_render(entry, RenderingType.daytime_visualisation_light)

    Assert.equals(diffuse.animation, get_name(FACULTY, plane, "diffuse"))
    Assert.equals(light.animation, get_name(FACULTY, plane, "lightmap"))
    Assert.equals(light.light_mode, "light")
    Assert.equals(diffuse.animation_offset, offset)
    Assert.equals(light.animation_offset, offset)
    Assert.is_nil(get_render(entry, RenderingType.daytime_visualisation_glow), "the pendulum has no glow")
end

Tirislib.Testing.add_test_case(
    "Daytime visualisation draws the variant of the daytime",
    "integration|integration.daytime-visualisation",
    function()
        assert_pendulum(create(FACULTY), 0, 0)
    end,
    setup,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Daytime visualisation over half a cycle reverses when it wraps around, and not again within the half cycle",
    "integration|integration.daytime-visualisation",
    function()
        local entry = create(FACULTY)

        test_surface.daytime = 0.07
        update(FACULTY)
        assert_pendulum(entry, 15, HALF_CYCLE)

        test_surface.daytime = 0.13
        update(FACULTY)
        assert_pendulum(entry, 14, HALF_CYCLE)
    end,
    setup,
    clean_up
)

Tirislib.Testing.add_test_case(
    "A new building shows the same variant as the existing ones on its surface",
    "integration|integration.daytime-visualisation",
    function()
        create(FACULTY)
        test_surface.daytime = 0.07
        update(FACULTY)

        assert_pendulum(create(FACULTY), 15, HALF_CYCLE)
    end,
    setup,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Removing one of several buildings keeps the state of the others",
    "integration|integration.daytime-visualisation",
    function()
        local first = create(FACULTY)
        local second = create(FACULTY)
        test_surface.daytime = 0.07
        update(FACULTY)

        Helpers.destroy_entry(first)
        test_surface.daytime = 0.13
        update(FACULTY)

        assert_pendulum(second, 14, HALF_CYCLE)
    end,
    setup,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Removing the last building drops the state, so the next one starts at the daytime",
    "integration|integration.daytime-visualisation",
    function()
        local entry = create(FACULTY)
        test_surface.daytime = 0.07
        update(FACULTY)

        Helpers.destroy_entry(entry)
        Assert.is_nil(storage.daytime_visualisations[test_surface.index], "no state left on the surface")

        test_surface.daytime = 0.13
        assert_pendulum(create(FACULTY), 14, 0)
    end,
    setup,
    clean_up
)

---------------------------------------------------------------------------------------------------
-- << still sprites, counting up >>
-- 4 variants: daytime 0.01 is variant 0, 0.3 variant 1. Only variant 0 has a lightmap.

local SPRITE_BUILDING = "test-daytime-sprite"

Tirislib.Testing.add_test_case(
    "Daytime visualisation draws sprites when it has no animation speed",
    "integration|integration.daytime-visualisation",
    function()
        test_surface.daytime = 0.3
        local entry = create(SPRITE_BUILDING)

        Assert.equals(get_render(entry, RenderingType.daytime_visualisation).sprite, get_name(SPRITE_BUILDING, 1, "diffuse"))
        Assert.is_nil(get_render(entry, RenderingType.daytime_visualisation_light), "variant 1 has no lightmap")
    end,
    setup,
    clean_up
)

Tirislib.Testing.add_test_case(
    "Daytime visualisation adds and removes maps when it swaps",
    "integration|integration.daytime-visualisation",
    function()
        test_surface.daytime = 0.3
        local entry = create(SPRITE_BUILDING)

        test_surface.daytime = 0.01
        update(SPRITE_BUILDING)
        Assert.equals(get_render(entry, RenderingType.daytime_visualisation).sprite, get_name(SPRITE_BUILDING, 0, "diffuse"))
        local light = get_render(entry, RenderingType.daytime_visualisation_light)
        Assert.equals(light.sprite, get_name(SPRITE_BUILDING, 0, "lightmap"))
        Assert.equals(light.light_mode, "light")

        test_surface.daytime = 0.3
        update(SPRITE_BUILDING)
        Assert.is_nil(get_render(entry, RenderingType.daytime_visualisation_light))
        Assert.is_false(light.valid, "the lightmap's render object is destroyed")
    end,
    setup,
    clean_up
)
