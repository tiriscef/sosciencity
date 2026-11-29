local Assert = Tirislib.Testing.Assert

---------------------------------------------------------------------------------------------------
-- << convert_to_icons_table >>

Tirislib.Testing.add_test_case(
    "BasePrototype:convert_to_icons_table converts icon to icons array",
    "lib.base-prototype",
    function()
        local proto = {icon = "path/icon.png", icon_size = 64}
        Tirislib.BasePrototype.convert_to_icons_table(proto)

        Assert.is_nil(proto.icon)
        Assert.is_nil(proto.icon_size)
        Assert.equals(#proto.icons, 1)
        Assert.equals(proto.icons[1].icon, "path/icon.png")
        Assert.equals(proto.icons[1].icon_size, 64)
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:convert_to_icons_table preserves existing icons table",
    "lib.base-prototype",
    function()
        local existing = {{icon = "a.png", icon_size = 32}}
        local proto = {icons = existing}
        Tirislib.BasePrototype.convert_to_icons_table(proto)

        Assert.equals(proto.icons, existing)
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:convert_to_icons_table preserves draw_background and floating",
    "lib.base-prototype",
    function()
        local proto = {icon = "path/icon.png", icon_size = 64, icon_draw_background = true, icon_floating = true}
        Tirislib.BasePrototype.convert_to_icons_table(proto)

        Assert.equals(proto.icons[1].draw_background, true)
        Assert.equals(proto.icons[1].floating, true)
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:convert_to_icons_table handles no icon",
    "lib.base-prototype",
    function()
        local proto = {}
        Tirislib.BasePrototype.convert_to_icons_table(proto)

        Assert.equals(#proto.icons, 0)
    end
)

---------------------------------------------------------------------------------------------------
-- << add_icon_layer >>

Tirislib.Testing.add_test_case(
    "BasePrototype:add_icon_layer adds a layer with defaults",
    "lib.base-prototype",
    function()
        local proto = {icon = "base.png", icon_size = 64}
        Tirislib.BasePrototype.add_icon_layer(proto, "overlay.png")

        Assert.equals(#proto.icons, 2)
        local layer = proto.icons[2]
        Assert.equals(layer.icon, "overlay.png")
        Assert.equals(layer.icon_size, 64)
        Assert.equals(layer.scale, 0.3)
        Assert.is_nil(layer.shift)
        Assert.is_nil(layer.tint)
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:add_icon_layer resolves named shifts",
    "lib.base-prototype",
    function()
        local proto = {icons = {{icon = "base.png", icon_size = 64}}}
        Tirislib.BasePrototype.add_icon_layer(proto, "overlay.png", "topright")

        Assert.equals(proto.icons[2].shift, {8, -8})
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:add_icon_layer accepts custom icon_size",
    "lib.base-prototype",
    function()
        local proto = {icons = {{icon = "base.png", icon_size = 64}}}
        Tirislib.BasePrototype.add_icon_layer(proto, "overlay.png", nil, nil, nil, 128)

        Assert.equals(proto.icons[2].icon_size, 128)
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:add_icon_layer returns self for chaining",
    "lib.base-prototype",
    function()
        local proto = {icons = {{icon = "base.png", icon_size = 64}}}
        local ret = Tirislib.BasePrototype.add_icon_layer(proto, "a.png")

        Assert.equals(ret, proto)
    end
)

---------------------------------------------------------------------------------------------------
-- << add_custom_tooltip >>

Tirislib.Testing.add_test_case(
    "BasePrototype:add_custom_tooltip adds tooltip fields",
    "lib.base-prototype",
    function()
        local proto = {}
        Tirislib.BasePrototype.add_custom_tooltip(proto, {type = "test", value = "hello"})

        Assert.equals(#proto.custom_tooltip_fields, 1)
        Assert.equals(proto.custom_tooltip_fields[1].type, "test")
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:add_custom_tooltip appends to existing fields",
    "lib.base-prototype",
    function()
        local proto = {custom_tooltip_fields = {{type = "first"}}}
        Tirislib.BasePrototype.add_custom_tooltip(proto, {type = "second"})

        Assert.equals(#proto.custom_tooltip_fields, 2)
    end
)

Tirislib.Testing.add_test_case(
    "BasePrototype:add_custom_tooltip returns self for chaining",
    "lib.base-prototype",
    function()
        local proto = {}
        local ret = Tirislib.BasePrototype.add_custom_tooltip(proto, {type = "x"})

        Assert.equals(ret, proto)
    end
)

---------------------------------------------------------------------------------------------------
-- << append/prepend localised name and description >>

local created_locale_prototypes = {}

local creators = {
    technology = Tirislib.Technology.create,
    item = Tirislib.Item.create
}

local function create_locale_prototype(proto)
    created_locale_prototypes[#created_locale_prototypes + 1] = proto
    return (creators[proto.type] or Tirislib.Prototype.create)(proto)
end

local function create_locale_tech(name, fields)
    local proto = {
        type = "technology",
        name = name,
        unit = {count = 10, time = 30, ingredients = {{"automation-science-pack", 1}}},
        effects = {}
    }
    for k, v in pairs(fields or {}) do
        proto[k] = v
    end
    return create_locale_prototype(proto)
end

local function locale_setup()
    created_locale_prototypes = {}
end

local function locale_teardown()
    for _, proto in pairs(created_locale_prototypes) do
        data.raw[proto.type][proto.name] = nil
    end
    created_locale_prototypes = {}
end

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_description puts the default description and the separator in a fallback",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-append-default")

        tech:append_localised_description("\n", {"extra"})

        Assert.equals(
            tech.localised_description,
            {"", {"?", {"", {"technology-description.test-tech-append-default"}, "\n"}, ""}, {"extra"}}
        )
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_description appends the separator and elements to an explicit description",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-append-explicit", {localised_description = {"custom"}})

        tech:append_localised_description("\n", {"extra"})

        Assert.equals(tech.localised_description, {"", {"custom"}, "\n", {"extra"}})
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_description keeps the separators of later appends outside the fallback",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-append-twice")

        tech:append_localised_description("\n", {"first"})
        tech:append_localised_description("\n\n", {"second"})

        Assert.equals(
            tech.localised_description,
            {"", {"?", {"", {"technology-description.test-tech-append-twice"}, "\n"}, ""}, {"first"}, "\n\n", {"second"}}
        )
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:prepend_localised_description puts the separator and the default description in a fallback",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-prepend-default")

        tech:prepend_localised_description("\n", {"before"})

        Assert.equals(
            tech.localised_description,
            {"", {"before"}, {"?", {"", "\n", {"technology-description.test-tech-prepend-default"}}, ""}}
        )
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:prepend_localised_description puts the separator before an explicit description",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-prepend-explicit", {localised_description = {"custom"}})

        tech:prepend_localised_description("\n", {"before"}, {"also-before"})

        Assert.equals(tech.localised_description, {"", {"before"}, {"also-before"}, "\n", {"custom"}})
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_description stays within the parameter limit",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-append-many")

        for i = 1, 30 do
            tech:append_localised_description("\n", {"line-" .. i})
        end

        Assert.less_than(#tech.localised_description, 22)

        -- shortening moves the elements into "" subtables, the fallback as a whole
        local function find_fallback(locale)
            if locale[1] == "?" then
                return locale
            end
            for _, element in pairs(locale) do
                local found = type(element) == "table" and find_fallback(element)
                if found then
                    return found
                end
            end
        end
        Assert.equals(
            find_fallback(tech.localised_description),
            {"?", {"", {"technology-description.test-tech-append-many"}, "\n"}, ""},
            "the fallback stays intact"
        )
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_name and prepend_localised_name change the name",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-name")

        tech:append_localised_name(" II")
        tech:prepend_localised_name("Super ")

        Assert.equals(tech.localised_name, {"", "Super ", {"technology-name.test-tech-name"}, " II"})
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_description returns the prototype",
    "lib.base-prototype",
    function()
        local tech = create_locale_tech("test-tech-append-chain")

        Assert.equals(tech:append_localised_description("\n", {"extra"}), tech)
    end,
    locale_setup,
    locale_teardown
)

Tirislib.Testing.add_test_case(
    "BasePrototype:append_localised_description on an item doesn't change the description of its entity",
    "lib.base-prototype",
    function()
        local entity_description = {"custom-entity-description"}
        create_locale_prototype {
            type = "simple-entity",
            name = "test-locale-entity",
            localised_description = entity_description
        }
        local item = create_locale_prototype {
            type = "item",
            name = "test-locale-item",
            icon = "__base__/graphics/icons/iron-plate.png",
            stack_size = 50,
            place_result = "test-locale-entity"
        }

        item:append_localised_description("\n", {"extra"})

        Assert.equals(item.localised_description, {"", {"?", {"", {"custom-entity-description"}, "\n"}, ""}, {"extra"}})
        Assert.equals(data.raw["simple-entity"]["test-locale-entity"].localised_description, {"custom-entity-description"})
    end,
    locale_setup,
    locale_teardown
)
