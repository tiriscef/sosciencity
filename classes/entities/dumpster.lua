local EK = require("enums.entry-key")
local Type = require("enums.type")

local DevMode = require("classes.dev-mode")
local Inventories = require("classes.inventories")
local Register = require("classes.register")

local get_chest_inventory = Inventories.get_chest_inventory

--- The trash site (Type.dumpster). Houses in range dispose their garbage into it, see Consumption.
local Dumpster = {}

--- Returns whether the trash site empties itself on every update (debug option).
--- @param entry Entry
--- @return boolean
function Dumpster.is_debug_emptying(entry)
    return entry[EK.debug_emptying] == true
end

--- Sets whether the trash site empties itself on every update (debug option), so it never fills up.
--- Only takes effect while dev mode is on.
--- @param entry Entry
--- @param emptying boolean
function Dumpster.set_debug_emptying(entry, emptying)
    entry[EK.debug_emptying] = emptying or nil
end

local function update_dumpster(entry)
    if entry[EK.debug_emptying] and DevMode.is_active() then
        get_chest_inventory(entry).clear()
    end
end

Register.set_entity_updater(Type.dumpster, update_dumpster)

return Dumpster
