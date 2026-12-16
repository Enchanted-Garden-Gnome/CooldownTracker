-- Settings. Change a value, save, and restart the game.
return {
    -- Where the icons go: "BottomLeft", "BottomRight", "TopLeft" or "TopRight".
    Corner = "BottomLeft",

    -- Distance from the left/right and top/bottom screen edges, in pixels on a 1080p screen.
    -- nil = a spot that keeps clear of the game's own HUD in that corner.
    MarginX = nil,
    MarginY = nil,

    IconSize = 56,       -- in pixels on a 1080p screen
    IconsPerRow = 6,

    -- The game uses the same picture for every weapon mod (a bullet) and for every perk (a claw),
    -- so without the names you can't tell them apart.
    ShowNames = true,

    -- true: always show your cooldown items, so you can see when they're ready.
    -- false: only show an item while it's on cooldown.
    ShowReady = false,
}
