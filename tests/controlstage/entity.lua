local Entity = require("classes.entity")

local Assert = Tirislib.Testing.Assert

---------------------------------------------------------------------------------------------------
-- << get_speed_from_performance >>

Tirislib.Testing.add_test_case(
    "get_speed_from_performance: full performance 1.0 gives no bonus",
    "entity|entity.math",
    function()
        Assert.equals(Entity.get_speed_from_performance(1.0), 0)
    end
)

Tirislib.Testing.add_test_case(
    "get_speed_from_performance: the minimum active performance stays above the engine's floor",
    "entity|entity.math",
    function()
        Assert.greater_than(Entity.get_speed_from_performance(Entity.MINIMUM_PERFORMANCE), -100)
    end
)

Tirislib.Testing.add_test_case(
    "get_speed_from_performance: maps linearly across the range",
    "entity|entity.math",
    function()
        Assert.equals(Entity.get_speed_from_performance(0.0), -100)
        Assert.equals(Entity.get_speed_from_performance(0.5), -50)
        Assert.equals(Entity.get_speed_from_performance(1.5), 50)
    end
)

---------------------------------------------------------------------------------------------------
-- << multiply_percentages >>

Tirislib.Testing.add_test_case(
    "multiply_percentages: no arguments returns 0",
    "entity|entity.math",
    function()
        Assert.equals(Entity.multiply_percentages(), 0)
    end
)

Tirislib.Testing.add_test_case(
    "multiply_percentages: zero bonus returns 0",
    "entity|entity.math",
    function()
        Assert.equals(Entity.multiply_percentages(0), 0)
        Assert.equals(Entity.multiply_percentages(0, 0), 0)
    end
)

Tirislib.Testing.add_test_case(
    "multiply_percentages: single 100% bonus returns 100",
    "entity|entity.math",
    function()
        Assert.equals(Entity.multiply_percentages(100), 100)
    end
)

Tirislib.Testing.add_test_case(
    "multiply_percentages: two 100% bonuses combine to 300 not 200",
    "entity|entity.math",
    function()
        Assert.equals(Entity.multiply_percentages(100, 100), 300)
    end
)

Tirislib.Testing.add_test_case(
    "multiply_percentages: combines multiplicatively not additively",
    "entity|entity.math",
    function()
        -- additive 10+10 = 20; multiplicative 1.1*1.1 = 1.21 -> 21
        Assert.equals(Entity.multiply_percentages(10, 10), 21)
    end
)

---------------------------------------------------------------------------------------------------
-- << get_bottleneck_status >>

-- the statuses are stand-ins: the function only passes them through
Tirislib.Testing.add_parameterized_test_case(
    "get_bottleneck_status(%s, %s, %s) names %s",
    "entity|entity.status",
    {
        {0.5, nil, nil, "a", name = "a single factor"},
        {0.8, 0.1, nil, "b", name = "the second factor is weaker"},
        {0.1, 0.8, nil, "a", name = "the first factor is weaker"},
        {0.6, 0.4, 0.2, "c", name = "the third factor is the weakest"},
        {0.6, 0.2, 0.4, "b", name = "the middle factor is the weakest of three"},
        {0, 0, nil, "a", name = "a tie goes to the earlier factor"},
        {0.5, 0, 0, "b", name = "a tie of the later factors goes to the earlier one"}
    },
    function(value1, value2, value3, expected)
        Assert.equals(Entity.get_bottleneck_status(value1, "a", value2, "b", value3, "c"), expected)
    end
)
