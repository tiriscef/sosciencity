-- Hotkey and shortcut bar button for the City View.
-- control.lua handles both by toggling the City View.

Tirislib.Prototype.create {
    type = "custom-input",
    name = "sosciencity-toggle-city-view",
    key_sequence = "ALT + I",
    action = "lua"
}

Tirislib.Prototype.create {
    type = "shortcut",
    name = "sosciencity-city-view",
    action = "lua",
    associated_control_input = "sosciencity-toggle-city-view",
    -- shows whether the City View is open, CityView.open and CityView.close keep it up to date
    toggleable = true,
    icon = "__sosciencity-graphics__/graphics/utility/shortcut-city-view-x56.png",
    icon_size = 56,
    small_icon = "__sosciencity-graphics__/graphics/utility/shortcut-city-view-x24.png",
    small_icon_size = 24,
    order = "sosciencity-a"
}
