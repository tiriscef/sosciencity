-- Control-stage checks of the progression (tech tree, bootstrap loops, caste gating) on the progression graph
-- (classes/progression-graph.lua). They see the final prototypes, after every mod's data stage.
require("tests.progression.unlock-order")
require("tests.progression.bootstrap")
require("tests.progression.caste-gating")
