local Inhabitants = require("classes.inhabitants")

-- inhabitants can have several diseases: their single disease id becomes a set
-- (sorts before 0.4.0.lua, which creates the people of older saves already with sets)
Inhabitants.migrate_to_disease_sets()
