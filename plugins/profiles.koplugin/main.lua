-- The legacy preset-based Profiles feature is retired in Papa_KoReader.
-- The MultiUser plugin now owns the single "Profiles" menu entry.
-- Keep this plugin stub so existing installations and plugin references remain
-- harmless; do not register its old dispatcher actions or auto-execution hooks.

local WidgetContainer = require("ui/widget/container/widgetcontainer")

local Profiles = WidgetContainer:extend{
    name = "profiles",
}

function Profiles:init()
    -- Intentionally disabled: legacy settings remain on disk but are inert.
end

function Profiles:addToMainMenu(menu_items)
    -- MultiUser registers the replacement menu item under the same ID.
end

return Profiles
