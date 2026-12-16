-- Where the icons go and what each one shows. No game calls in here (tests/test_layout.lua).
local layout = {}

-- Anchor and default margins per corner; the margins keep clear of the game's HUD (the health bar,
-- the weapon and ability icons, the player list, the timer).
local CORNERS = {
    BottomLeft  = { x = 0, y = 1, marginX = 40, marginY = 152 },
    BottomRight = { x = 1, y = 1, marginX = 48, marginY = 152 },
    TopLeft     = { x = 0, y = 0, marginX = 48, marginY = 300 },
    TopRight    = { x = 1, y = 0, marginX = 48, marginY = 80 },
}

layout.GAP = 6
local NAME_WIDTH, NAME_HEIGHT = 72, 28     -- room for a two-line name under the icon

-- Width and height of one icon with its name.
function layout.cell(config)
    if not config.ShowNames then return config.IconSize, config.IconSize end
    return math.max(config.IconSize, NAME_WIDTH), config.IconSize + NAME_HEIGHT
end

-- Anchor, offset from it and size of the block of icons.
function layout.place(config, count)
    local corner = CORNERS[config.Corner] or CORNERS.BottomLeft
    local perRow = math.max(1, config.IconsPerRow)
    local columns, rows = math.min(count, perRow), math.ceil(count / perRow)
    local width, height = layout.cell(config)
    local marginX, marginY = config.MarginX or corner.marginX, config.MarginY or corner.marginY
    return {
        anchorX = corner.x, anchorY = corner.y,
        x = corner.x == 0 and marginX or -marginX,
        y = corner.y == 0 and marginY or -marginY,
        width = columns * (width + layout.GAP), height = rows * (height + layout.GAP),
        perRow = perRow,
    }
end

-- What to draw for an item: how much of the icon is shaded (0-1) and the number on it.
function layout.face(remaining, cooldown)
    if not remaining then return 0, "" end
    return math.max(0, math.min(1, remaining / cooldown)), tostring(math.max(1, math.ceil(remaining)))
end

-- The name as shown under the icon: one word per line ("Fire Aura" -> "FIRE", "AURA").
function layout.caption(name) return (name:upper():gsub("%s+", "\n")) end

-- Name colors by element (linear RGB, as the game's UI takes them).
local ELEMENTS = {
    Fire      = { R = 1.00, G = 0.25, B = 0.05, A = 1 },
    Ice       = { R = 0.15, G = 0.65, B = 1.00, A = 1 },
    Lightning = { R = 1.00, G = 0.75, B = 0.05, A = 1 },
    Poison    = { R = 0.20, G = 0.90, B = 0.10, A = 1 },
}
local WHITE = { R = 1, G = 1, B = 1, A = 1 }
function layout.color(name) return ELEMENTS[name:match("^%S+")] or WHITE end

return layout
