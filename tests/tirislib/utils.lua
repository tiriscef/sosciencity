-- [pure] Needs no game: requires only enums, constants, domain and tirislib (hooks/check_architecture.py).
require("tirislib.init")

local Assert = Tirislib.Testing.Assert
local Utils = Tirislib.Utils

---------------------------------------------------------------------------------------------------
-- << clamp >>

Tirislib.Testing.add_test_case(
    "clamp returns the value when inside the interval",
    "lib.utils",
    function()
        Assert.equals(Utils.clamp(5, 0, 10), 5)
        Assert.equals(Utils.clamp(0, 0, 10), 0)
        Assert.equals(Utils.clamp(10, 0, 10), 10)
    end
)

Tirislib.Testing.add_test_case(
    "clamp clamps to the interval bounds",
    "lib.utils",
    function()
        Assert.equals(Utils.clamp(-1, 0, 10), 0)
        Assert.equals(Utils.clamp(11, 0, 10), 10)
        Assert.equals(Utils.clamp(-100, -5, 5), -5)
    end
)

---------------------------------------------------------------------------------------------------
-- << map_range >>

Tirislib.Testing.add_test_case(
    "map_range maps proportionally between intervals",
    "lib.utils",
    function()
        Assert.equals(Utils.map_range(0, 0, 10, 0, 100), 0)
        Assert.equals(Utils.map_range(5, 0, 10, 0, 100), 50)
        Assert.equals(Utils.map_range(10, 0, 10, 0, 100), 100)
        Assert.equals(Utils.map_range(0.5, 0, 1, 100, 200), 150)
    end
)

Tirislib.Testing.add_test_case(
    "map_range clamps values outside the from interval",
    "lib.utils",
    function()
        Assert.equals(Utils.map_range(-5, 0, 10, 0, 100), 0)
        Assert.equals(Utils.map_range(15, 0, 10, 0, 100), 100)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "map_range(%s, %s, %s, %s, %s) == %s",
    "lib.utils",
    {
        {15, 10, 20, 0, 100, 50, name = "from interval not starting at 0"},
        {12, 10, 20, 100, 0, 80, name = "descending to interval"},
        {12, 20, 10, 0, 100, 80, name = "descending from interval"},
        {25, 20, 10, 0, 100, 0, name = "descending from interval clamps"},
        {-15, -20, -10, 5, 7, 6, name = "negative intervals"},
    },
    function(val, from_min, from_max, to_min, to_max, expected)
        Assert.is_number_close(Utils.map_range(val, from_min, from_max, to_min, to_max), expected, 1e-9)
    end
)

Tirislib.Testing.add_test_case(
    "map_range returns to_min when from interval is a single point",
    "lib.utils",
    function()
        Assert.equals(Utils.map_range(5, 5, 5, 0, 100), 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << round >>

Tirislib.Testing.add_test_case(
    "round rounds whole numbers unchanged",
    "lib.utils",
    function()
        Assert.equals(Utils.round(3), 3)
        Assert.equals(Utils.round(-3), -3)
        Assert.equals(Utils.round(0), 0)
    end
)

Tirislib.Testing.add_test_case(
    "round rounds half away from zero",
    "lib.utils",
    function()
        Assert.equals(Utils.round(0.5), 1)
        Assert.equals(Utils.round(-0.5), -1)
        Assert.equals(Utils.round(2.5), 3)
        Assert.equals(Utils.round(-2.5), -3)
    end
)

Tirislib.Testing.add_test_case(
    "round rounds fractional values to nearest integer",
    "lib.utils",
    function()
        Assert.equals(Utils.round(1.4), 1)
        Assert.equals(Utils.round(1.6), 2)
        Assert.equals(Utils.round(-1.4), -1)
        Assert.equals(Utils.round(-1.6), -2)
    end
)

---------------------------------------------------------------------------------------------------
-- << round_to_step / floor_to_step / ceil_to_step >>

Tirislib.Testing.add_test_case(
    "round_to_step rounds to the nearest multiple of step",
    "lib.utils",
    function()
        Assert.equals(Utils.round_to_step(7, 5), 5)
        Assert.equals(Utils.round_to_step(8, 5), 10)
        Assert.equals(Utils.round_to_step(10, 5), 10)
        Assert.equals(Utils.round_to_step(0.3, 0.25), 0.25)
    end
)

Tirislib.Testing.add_test_case(
    "floor_to_step floors to the nearest lower multiple of step",
    "lib.utils",
    function()
        Assert.equals(Utils.floor_to_step(9, 5), 5)
        Assert.equals(Utils.floor_to_step(10, 5), 10)
        Assert.equals(Utils.floor_to_step(4, 5), 0)
    end
)

Tirislib.Testing.add_test_case(
    "ceil_to_step ceils to the nearest higher multiple of step",
    "lib.utils",
    function()
        Assert.equals(Utils.ceil_to_step(6, 5), 10)
        Assert.equals(Utils.ceil_to_step(10, 5), 10)
        Assert.equals(Utils.ceil_to_step(1, 5), 5)
    end
)

---------------------------------------------------------------------------------------------------
-- << smoothstep / smootherstep >>

Tirislib.Testing.add_parameterized_test_case(
    "smoothstep(%s) == %s",
    "lib.utils",
    {
        {0, 0},
        {1, 1},
        {0.5, 0.5},
        {0.25, 0.15625},
        {0.75, 0.84375},
    },
    function(x, expected)
        Assert.is_number_close(Utils.smoothstep(x), expected, 1e-12)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "smootherstep(%s) == %s",
    "lib.utils",
    {
        {0, 0},
        {1, 1},
        {0.5, 0.5},
        {0.25, 0.103515625},
        {0.75, 0.896484375},
    },
    function(x, expected)
        Assert.is_number_close(Utils.smootherstep(x), expected, 1e-12)
    end
)

---------------------------------------------------------------------------------------------------
-- << weighted_average >>

Tirislib.Testing.add_test_case(
    "weighted_average returns correct weighted average",
    "lib.utils",
    function()
        Assert.equals(Utils.weighted_average(0, 1, 10, 1), 5)
        Assert.equals(Utils.weighted_average(0, 1, 10, 3), 7.5)
        Assert.equals(Utils.weighted_average(5, 1, 5, 1), 5)
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "weighted_average(%s, %s, %s, %s) == %s",
    "lib.utils",
    {
        {2, 2, 8, 1, 4, name = "weights other than 1"},
        {3, 0, 10, 1, 10, name = "only weight_a is 0"},
        {3, 1, 10, 0, 3, name = "only weight_b is 0"},
        {-4, 3, 4, 1, -2, name = "negative value"},
    },
    function(a, weight_a, b, weight_b, expected)
        Assert.equals(Utils.weighted_average(a, weight_a, b, weight_b), expected)
    end
)

Tirislib.Testing.add_test_case(
    "weighted_average returns 0 when both weights are 0",
    "lib.utils",
    function()
        Assert.equals(Utils.weighted_average(100, 0, 200, 0), 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << sgn >>

Tirislib.Testing.add_test_case(
    "sgn returns the correct sign",
    "lib.utils",
    function()
        Assert.equals(Utils.sgn(5), 1)
        Assert.equals(Utils.sgn(-5), -1)
        Assert.equals(Utils.sgn(0), 0)
        Assert.equals(Utils.sgn(0.001), 1)
        Assert.equals(Utils.sgn(-0.001), -1)
    end
)

---------------------------------------------------------------------------------------------------
-- << coin_flips >>

Tirislib.Testing.add_test_case(
    "coin_flips with probability 0 always returns 0",
    "lib.utils",
    function()
        Assert.equals(Utils.coin_flips(0, 100), 0)
    end
)

Tirislib.Testing.add_test_case(
    "coin_flips with probability 1 always returns count",
    "lib.utils",
    function()
        Assert.equals(Utils.coin_flips(1, 100), 100)
        Assert.equals(Utils.coin_flips(1, 7), 7)
    end
)

Tirislib.Testing.add_test_case(
    "coin_flips extrapolates counts that aren't a multiple of actual_count exactly",
    "lib.utils",
    function()
        Assert.equals(Utils.coin_flips(1, 37, 20), 37)
        Assert.equals(Utils.coin_flips(0, 37, 20), 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << coin_flips_overcrit >>

Tirislib.Testing.add_parameterized_test_case(
    "coin_flips_overcrit(%s, %s, %s) == %s",
    "lib.utils",
    {
        {0, 10, nil, 0, name = "probability 0"},
        {1, 10, nil, 10, name = "probability 1 succeeds every flip"},
        {2, 10, nil, 20, name = "one guaranteed success per full 100% and flip"},
        {2, 50, 20, 100, name = "extrapolated count"},
        {2.5, 0, nil, 0, name = "no flips"},
        {3, 1, 5, 3, name = "single flip"},
    },
    function(probability, count, actual_count, expected)
        Assert.equals(Utils.coin_flips_overcrit(probability, count, actual_count), expected)
    end
)

Tirislib.Testing.add_test_case(
    "coin_flips_overcrit flips the remaining percentage on top of the guaranteed successes",
    "lib.utils",
    function()
        for _ = 1, 20 do
            local successes = Utils.coin_flips_overcrit(1.5, 100, 100)
            Assert.is_integer(successes)
            Assert.greater_than(successes, 99)
            Assert.less_than(successes, 201)
        end
    end
)

---------------------------------------------------------------------------------------------------
-- << random_different >>

Tirislib.Testing.add_test_case(
    "random_different never returns n",
    "lib.utils",
    function()
        for _ = 1, 30 do
            local result = Utils.random_different(1, 5, 3)
            Assert.greater_than(result, 0)
            Assert.less_than(result, 6)
            Assert.is_integer(result)
            Assert.unequal(result, 3)
        end
    end
)

Tirislib.Testing.add_test_case(
    "random_different can return every value of the interval except n",
    "lib.utils",
    function()
        local seen = {}
        for _ = 1, 400 do
            seen[Utils.random_different(1, 5, 3)] = true
        end
        Assert.equals(seen, {[1] = true, [2] = true, [4] = true, [5] = true})
    end
)

Tirislib.Testing.add_test_case(
    "random_different returns value_min when range has only one value",
    "lib.utils",
    function()
        Assert.equals(Utils.random_different(4, 4, 9), 4)
    end
)

---------------------------------------------------------------------------------------------------
-- << occurrence_probability >>

Tirislib.Testing.add_test_case(
    "occurrence_probability computes correctly",
    "lib.utils",
    function()
        Assert.equals(Utils.occurrence_probability(0, 100), 0)
        Assert.equals(Utils.occurrence_probability(1, 1), 1)
        Assert.equals(Utils.occurrence_probability(0.5, 1), 0.5)
        -- P(at least one in 2 tries with p=0.5) = 1 - 0.5^2 = 0.75
        Assert.equals(Utils.occurrence_probability(0.5, 2), 0.75)
    end
)

---------------------------------------------------------------------------------------------------
-- << greatest_common_divisor / lowest_common_multiple >>

Tirislib.Testing.add_test_case(
    "greatest_common_divisor computes correctly",
    "lib.utils",
    function()
        Assert.equals(Utils.greatest_common_divisor(12, 8), 4)
        Assert.equals(Utils.greatest_common_divisor(7, 3), 1)
        Assert.equals(Utils.greatest_common_divisor(100, 25), 25)
        Assert.equals(Utils.greatest_common_divisor(0, 5), 5)
    end
)

Tirislib.Testing.add_test_case(
    "lowest_common_multiple computes correctly",
    "lib.utils",
    function()
        Assert.equals(Utils.lowest_common_multiple(4, 6), 12)
        Assert.equals(Utils.lowest_common_multiple(7, 3), 21)
        Assert.equals(Utils.lowest_common_multiple(5, 5), 5)
        Assert.equals(Utils.lowest_common_multiple(0, 5), 0)
        Assert.equals(Utils.lowest_common_multiple(5, 0), 0)
        Assert.equals(Utils.lowest_common_multiple(1, 4), 4)
        Assert.equals(Utils.lowest_common_multiple(4, 1), 4)
    end
)

---------------------------------------------------------------------------------------------------
-- << maximum_metric_distance >>

Tirislib.Testing.add_test_case(
    "maximum_metric_distance returns the Chebyshev distance",
    "lib.utils",
    function()
        Assert.equals(Utils.maximum_metric_distance(0, 0, 3, 5), 5)
        Assert.equals(Utils.maximum_metric_distance(0, 0, 5, 3), 5)
        Assert.equals(Utils.maximum_metric_distance(1, 1, 4, 4), 3)
        Assert.equals(Utils.maximum_metric_distance(0, 0, 0, 0), 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << n_metric_distance >>

Tirislib.Testing.add_test_case(
    "n_metric_distance returns Euclidean distance for n=2",
    "lib.utils",
    function()
        Assert.equals(Utils.n_metric_distance(2, 0, 0, 3, 4), 5)
        Assert.equals(Utils.n_metric_distance(2, 0, 0, 0, 0), 0)
    end
)

Tirislib.Testing.add_test_case(
    "n_metric_distance works with negative coordinates",
    "lib.utils",
    function()
        -- same distance as (0,0) to (3,4) - the fix for negative differences
        Assert.equals(Utils.n_metric_distance(2, 0, 0, -3, -4), 5)
        Assert.equals(Utils.n_metric_distance(3, 0, 0, -1, -1), Utils.n_metric_distance(3, 0, 0, 1, 1))
    end
)

Tirislib.Testing.add_parameterized_test_case(
    "n_metric_distance(%s, %s, %s, %s, %s) == %s",
    "lib.utils",
    {
        {2, 1, 1, 4, 5, 5, name = "neither point at the origin"},
        {1, 2, -1, -1, 3, 7, name = "Manhattan distance"},
    },
    function(n, x1, y1, x2, y2, expected)
        Assert.is_number_close(Utils.n_metric_distance(n, x1, y1, x2, y2), expected, 1e-9)
    end
)

---------------------------------------------------------------------------------------------------
-- << get_range_bounding_box / get_box_size >>

Tirislib.Testing.add_test_case(
    "get_range_bounding_box spans range in every direction",
    "lib.utils",
    function()
        Assert.equals(Utils.get_range_bounding_box({x = 2, y = 3}, 1), {{1, 2}, {3, 4}})
        Assert.equals(Utils.get_range_bounding_box({x = -5, y = 0}, 2.5), {{-7.5, -2.5}, {-2.5, 2.5}})
    end
)

Tirislib.Testing.add_test_case(
    "get_box_size returns width, then height",
    "lib.utils",
    function()
        local width, height = Utils.get_box_size({left_top = {x = -1, y = -2}, right_bottom = {x = 3, y = 4}})
        Assert.equals(width, 4)
        Assert.equals(height, 6)
    end
)

---------------------------------------------------------------------------------------------------
-- << add_random_offset / add_random_float_offset >>

Tirislib.Testing.add_test_case(
    "add_random_offset moves each axis by an integer in [-offset, offset], in both directions",
    "lib.utils",
    function()
        local seen_negative, seen_positive = {}, {}
        for _ = 1, 200 do
            local position = {x = 10, y = -10}
            Utils.add_random_offset(position, 2)
            for axis, delta in pairs({x = position.x - 10, y = position.y + 10}) do
                Assert.is_integer(delta)
                Assert.greater_than(delta, -3)
                Assert.less_than(delta, 3)
                seen_negative[axis] = seen_negative[axis] or delta < 0
                seen_positive[axis] = seen_positive[axis] or delta > 0
            end
        end
        Assert.equals(seen_negative, {x = true, y = true})
        Assert.equals(seen_positive, {x = true, y = true})
    end
)

Tirislib.Testing.add_test_case(
    "add_random_float_offset moves each axis within [-offset, offset], in both directions",
    "lib.utils",
    function()
        local seen_negative, seen_positive = {}, {}
        for _ = 1, 200 do
            local position = {x = 10, y = -10}
            Utils.add_random_float_offset(position, 0.5)
            for axis, delta in pairs({x = position.x - 10, y = position.y + 10}) do
                Assert.greater_than(delta, -0.5 - 1e-9)
                Assert.less_than(delta, 0.5 + 1e-9)
                seen_negative[axis] = seen_negative[axis] or delta < -0.25
                seen_positive[axis] = seen_positive[axis] or delta > 0.25
            end
        end
        Assert.equals(seen_negative, {x = true, y = true})
        Assert.equals(seen_positive, {x = true, y = true})
    end
)

---------------------------------------------------------------------------------------------------
-- << version_is_smaller_than >>

Tirislib.Testing.add_test_case(
    "version_is_smaller_than compares equal-length versions",
    "lib.utils",
    function()
        Assert.is_true(Utils.version_is_smaller_than("1.0.0", "2.0.0"))
        Assert.is_true(Utils.version_is_smaller_than("1.0.0", "1.1.0"))
        Assert.is_true(Utils.version_is_smaller_than("1.0.0", "1.0.1"))
        Assert.is_false(Utils.version_is_smaller_than("2.0.0", "1.0.0"))
        Assert.is_false(Utils.version_is_smaller_than("1.0.0", "1.0.0"))
    end
)

Tirislib.Testing.add_test_case(
    "version_is_smaller_than handles different-length versions",
    "lib.utils",
    function()
        Assert.is_true(Utils.version_is_smaller_than("1.2", "1.2.3"))
        Assert.is_false(Utils.version_is_smaller_than("1.2.3", "1.2"))
        Assert.is_false(Utils.version_is_smaller_than("1.2.0", "1.2"))
        Assert.is_false(Utils.version_is_smaller_than("1.2", "1.2.0"))
        Assert.is_true(Utils.version_is_smaller_than("1.2", "1.2.1"))
        Assert.is_false(Utils.version_is_smaller_than("1.2.1", "1.2"))
    end
)

---------------------------------------------------------------------------------------------------
-- << update_progress >>

Tirislib.Testing.add_test_case(
    "update_progress accumulates progress and returns full counts",
    "lib.utils",
    function()
        local tbl = {progress = 0}
        Assert.equals(Utils.update_progress(tbl, "progress", 0.4), 0)
        Assert.equals(Utils.update_progress(tbl, "progress", 0.4), 0)
        Assert.equals(Utils.update_progress(tbl, "progress", 0.4), 1)
        -- remainder should be close to 0.2
        Assert.greater_than(tbl.progress, 0.19)
        Assert.less_than(tbl.progress, 0.21)
    end
)

Tirislib.Testing.add_test_case(
    "update_progress handles whole number deltas",
    "lib.utils",
    function()
        local tbl = {p = 0}
        Assert.equals(Utils.update_progress(tbl, "p", 3), 3)
        Assert.equals(tbl.p, 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << dice_rolls >>

Tirislib.Testing.add_test_case(
    "dice_rolls returns the correct number of rolls",
    "lib.utils",
    function()
        local dice = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}

        -- count > actual count, modulo == 0
        local rolls = Tirislib.Utils.dice_rolls(dice, 500, 20)
        Assert.equals(Tirislib.Tables.sum(rolls), 500)

        -- count > actual count, modulo ~= 0
        rolls = Tirislib.Utils.dice_rolls(dice, 37, 20)
        Assert.equals(Tirislib.Tables.sum(rolls), 37)

        -- count == actual count
        rolls = Tirislib.Utils.dice_rolls(dice, 20, 20)
        Assert.equals(Tirislib.Tables.sum(rolls), 20)

        -- count < actual count
        rolls = Tirislib.Utils.dice_rolls(dice, 20, 100)
        Assert.equals(Tirislib.Tables.sum(rolls), 20)

        -- count == 0
        rolls = Tirislib.Utils.dice_rolls(dice, 0)
        Assert.equals(Tirislib.Tables.sum(rolls), 0)
    end
)

Tirislib.Testing.add_test_case(
    "dice_rolls returns a table with the dice's keys",
    "lib.utils",
    function()
        local dice = {[1] = 1, ["a string"] = 1, [true] = 1, [false] = 1, [{}] = 1}
        local rolls = Tirislib.Utils.dice_rolls(dice, 10, 10)

        for key in pairs(rolls) do
            Assert.not_nil(dice[key])
        end
        for key in pairs(dice) do
            Assert.not_nil(rolls[key])
        end
    end
)

Tirislib.Testing.add_test_case(
    "dice_rolls keeps sides that were never rolled as 0, unless omit_zero_entries is set",
    "lib.utils",
    function()
        local dice = {hit = 1, miss = 0}

        Assert.equals(Utils.dice_rolls(dice, 5), {hit = 5, miss = 0})
        Assert.equals(Utils.dice_rolls(dice, 5, nil, true), {hit = 5})
        Assert.equals(Utils.dice_rolls(dice, 37, 20, true), {hit = 37})
    end
)

Tirislib.Testing.add_test_case(
    "dice_rolls lands on every side of a fair dice about equally often",
    "lib.utils",
    function()
        -- 200 rolls of a fair coin: a side outside [50, 150] is 7 standard deviations off
        local rolls = Utils.dice_rolls({heads = 1, tails = 1}, 200, 200)
        Assert.greater_than(rolls.heads, 50)
        Assert.greater_than(rolls.tails, 50)
    end
)


---------------------------------------------------------------------------------------------------
-- << mix_seeds >>

Tirislib.Testing.add_test_case(
    "mix_seeds is deterministic",
    "lib.utils",
    function()
        Assert.equals(Utils.mix_seeds(1234, 42), Utils.mix_seeds(1234, 42))
        Assert.equals(Utils.mix_seeds(7), Utils.mix_seeds(7))
    end
)

Tirislib.Testing.add_test_case(
    "mix_seeds returns an integer in [0, 2^32)",
    "lib.utils",
    function()
        for _, args in pairs({{0}, {1, 2}, {999999, 0, 7}}) do
            local result = Utils.mix_seeds(table.unpack(args))
            Assert.is_integer(result)
            Assert.is_true(result >= 0 and result < 4294967296)
        end
    end
)

-- Reference values from an independent implementation of the Murmur3 finalizer
-- (mix_seeds = fmix32 over the arguments, starting from 0x9E3779B9).
-- Property tests can't tell a mutated hash from a correct one, these can.
Tirislib.Testing.add_parameterized_test_case(
    "mix_seeds(%s) matches the Murmur3 reference",
    "lib.utils",
    {
        {{0}, 2462723854},
        {{1}, 920564995},
        {{1234, 42}, 3683909962},
        {{42, 1234}, 1577799553},
        {{7, 0, 4294967295}, 4286446571},
    },
    function(args, expected)
        Assert.equals(Utils.mix_seeds(table.unpack(args)), expected)
    end
)

Tirislib.Testing.add_test_case(
    "mix_seeds depends on argument order",
    "lib.utils",
    function()
        Assert.unequal(Utils.mix_seeds(3, 7), Utils.mix_seeds(7, 3))
    end
)

Tirislib.Testing.add_test_case(
    "mix_seeds avalanches: adjacent inputs give unrelated, collision-free outputs",
    "lib.utils",
    function()
        local seen = {}
        local collisions = 0
        for unit = 1, 100 do
            for bucket = 0, 100 do
                local seed = Utils.mix_seeds(unit, bucket)
                if seen[seed] then
                    collisions = collisions + 1
                end
                seen[seed] = true
            end
        end
        Assert.equals(collisions, 0)
    end
)
