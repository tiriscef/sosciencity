-- Hidden tall entities are drawn very faint in vanilla (alpha 0.2). The tint is a global utility constant
-- that affects every tall entity, so it's only changed when the player picked another value in the settings.
local VANILLA_OPACITY = 0.2

local opacity = settings.startup["sosciencity-tall-entity-opacity"].value
if math.abs(opacity - VANILLA_OPACITY) < 0.001 then
    return
end

-- same yellowish hue as vanilla's {0.2, 0.2, 0.1, 0.2}, the tint uses premultiplied alpha
data.raw["utility-constants"]["default"].tall_entity_tint = {opacity, opacity, opacity / 2, opacity}
