local Assert = Tirislib.Testing.Assert

--- Since Factorio 2.0 a planet only places the entities its map gen settings list. An entity with an autoplace
--- definition that no planet lists never spawns.

local function is_placed_by_a_planet(name)
    for _, planet in pairs(data.raw["planet"]) do
        local autoplace_settings = planet.map_gen_settings and planet.map_gen_settings.autoplace_settings
        local entity_settings = autoplace_settings and autoplace_settings.entity and autoplace_settings.entity.settings
        if entity_settings and entity_settings[name] then
            return true
        end
    end
    return false
end

Tirislib.Testing.add_test_case(
    "Every autoplaced entity is listed by a planet",
    "content.autoplace",
    function()
        local unplaced = {}
        for _, entity in Tirislib.Entity.iterate() do
            if Tirislib.Prototype.get_owner(entity) == "sosciencity" and entity.autoplace
                and not is_placed_by_a_planet(entity.name) then
                unplaced[#unplaced + 1] = entity.name
            end
        end
        table.sort(unplaced)
        Assert.is_table_empty(unplaced, "no planet places: " .. table.concat(unplaced, ", "))
    end
)
