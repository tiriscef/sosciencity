--- Enum table for how sick inhabitants got healthy again
--- @enum RecoveryCause
local RecoveryCause = {}

--- Debug tools and test setups. Not reported.
RecoveryCause.debug = 0
RecoveryCause.natural = 1
RecoveryCause.treatment = 2

return RecoveryCause
