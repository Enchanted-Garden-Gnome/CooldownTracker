local layout = require("layout")
local config = { Corner = "BottomLeft", IconSize = 50, IconsPerRow = 4 }

local p = layout.place(config, 6)
assert(p.anchorX == 0 and p.anchorY == 1 and p.x > 0 and p.y < 0, "bottom left, inside the screen")
assert(p.width == 4 * 56 and p.height == 2 * 56, "two rows")
config.Corner, config.MarginX = "TopRight", 10
p = layout.place(config, 1)
assert(p.x == -10 and p.y > 0 and p.width == 56, "top right with own margin")
config.Corner = "nonsense"
assert(layout.place(config, 1).anchorY == 1, "unknown corner falls back to bottom left")

config.ShowNames = true
p = layout.place(config, 2)
assert(p.width == 2 * 78 and p.height == 84, "names need more room")
assert(layout.caption("Fire Aura") == "FIRE\nAURA")
assert(layout.color("Ice Storm") ~= layout.color("Sonic Boom"), "elements have their own color")

local shade, text = layout.face(nil, 5)
assert(shade == 0 and text == "", "ready")
shade, text = layout.face(2.5, 5)
assert(shade == 0.5 and text == "3", "half way")
assert(select(2, layout.face(0, 5)) == "1", "never shows 0 while on cooldown")
assert(layout.face(9, 5) == 1, "never more than full")
