--[[
    The row of icons. Each has a dark shade that shrinks upwards as the item recharges, and the
    seconds left on top. Never takes mouse or keyboard input.

    UE4SS quirks (same as in Crab Trials): font and layout structs are written field by field
    before the first draw, and text gets its color from a Border around it.
--]]
local layout = require("layout")
local game = require("game")

local HIT_TEST_INVISIBLE, COLLAPSED = 3, 1
local FILL, CENTER, TOP = 0, 2, 1          -- slot alignment
local JUSTIFY_CENTER = 1
local CLEAR = { R = 0, G = 0, B = 0, A = 0 }
local WHITE = { R = 1, G = 1, B = 1, A = 1 }
local BACK = { R = 0.01, G = 0.012, B = 0.018, A = 0.45 }
local SHADE = { R = 0.01, G = 0.012, B = 0.018, A = 0.75 }

local counter = 0
local function new(class, outer)
    counter = counter + 1
    return StaticConstructObject(StaticFindObject("/Script/UMG." .. class), outer,
        FName("CooldownTracker_" .. class .. "_" .. counter))
end

local function margin(left, top, right, bottom)
    return { Left = left, Top = top or left, Right = right or left, Bottom = bottom or top or left }
end

local function border(tree, color, padding)
    local box = new("Border", tree)
    box:SetBrushColor(color)
    box:SetPadding(margin(padding or 0))
    return box
end

local function addTo(overlay, widget, hAlign, vAlign)
    local slot = overlay:AddChildToOverlay(widget)
    slot:SetHorizontalAlignment(hAlign)
    slot:SetVerticalAlignment(vAlign)
end

-- Returns the text block and the border around it that gives it its color.
local function label(tree, font, size, color, shadow)
    local text = new("TextBlock", tree)
    if font then text.Font.FontObject = font end
    text.Font.Size = size
    text:SetJustification(JUSTIFY_CENTER)
    text:SetShadowOffset({ X = shadow, Y = shadow })
    text:SetShadowColorAndOpacity({ R = 0, G = 0, B = 0, A = 0.9 })
    local frame = border(tree, CLEAR)
    frame:SetContentColorAndOpacity(color)
    frame:SetContent(text)
    return text, frame
end

local function cell(tree, item, config, font)
    local size = config.IconSize
    local overlay = new("Overlay", tree)

    local image = new("Image", tree)
    if item.icon and item.icon:IsValid() then image:SetBrushFromTexture(item.icon, false) end
    local back = border(tree, BACK, 4)
    back:SetContent(image)
    addTo(overlay, back, FILL, FILL)

    local shade = new("SizeBox", tree)
    shade:SetHeightOverride(0)
    shade:SetContent(border(tree, SHADE))
    addTo(overlay, shade, FILL, TOP)

    local text, frame = label(tree, font, math.floor(size * 0.42), WHITE, 2)
    addTo(overlay, frame, CENTER, CENTER)

    local box = new("SizeBox", tree)
    box:SetWidthOverride(size)
    box:SetHeightOverride(size)
    box:SetContent(overlay)

    local width, height = layout.cell(config)
    local column = new("VerticalBox", tree)
    column:AddChildToVerticalBox(box):SetHorizontalAlignment(CENTER)
    if config.ShowNames then
        local name, nameFrame = label(tree, font, 8, layout.color(item.name), 1)
        name:SetText(FText(layout.caption(item.name)))
        column:AddChildToVerticalBox(nameFrame):SetHorizontalAlignment(CENTER)
    end
    local whole = new("SizeBox", tree)
    whole:SetWidthOverride(width)
    whole:SetHeightOverride(height)
    whole:SetContent(column)
    return { box = whole, shade = shade, text = text, height = 0, label = "" }
end

local Bar = {}
Bar.__index = Bar

local bar = {}

function bar.new(config) return setmetatable({ config = config, root = nil, cells = {}, shown = false }, Bar) end

function Bar:alive() return self.root ~= nil and self.root:IsValid() and self.root:IsInViewport() end

function Bar:build(owner, items)
    self:discard()
    if #items == 0 then return end
    local font = game.counterFont()
    local root = new("UserWidget", owner)
    local tree = new("WidgetTree", root)
    root.WidgetTree = tree
    local canvas = new("CanvasPanel", tree)
    tree.RootWidget = canvas

    local place = layout.place(self.config, #items)
    local column, row = new("VerticalBox", tree), nil
    for i, item in ipairs(items) do
        if (i - 1) % place.perRow == 0 then
            row = new("HorizontalBox", tree)
            column:AddChildToVerticalBox(row):SetPadding(margin(0, 0, 0, layout.GAP))
        end
        local c = cell(tree, item, self.config, font)
        row:AddChildToHorizontalBox(c.box):SetPadding(margin(0, 0, layout.GAP, 0))
        self.cells[item.key] = c
    end

    local data = canvas:AddChildToCanvas(column).LayoutData
    data.Anchors.Minimum.X, data.Anchors.Minimum.Y = place.anchorX, place.anchorY
    data.Anchors.Maximum.X, data.Anchors.Maximum.Y = place.anchorX, place.anchorY
    data.Alignment.X, data.Alignment.Y = place.anchorX, place.anchorY
    data.Offsets.Left, data.Offsets.Top = place.x, place.y
    data.Offsets.Right, data.Offsets.Bottom = place.width, place.height

    root:SetVisibility(HIT_TEST_INVISIBLE)
    root:AddToViewport(0)
    self.root, self.shown = root, true
end

-- remaining: seconds until ready, nil = ready. Only touches the widgets when something changed.
function Bar:set(item, remaining)
    local c = self.cells[item.key]
    if not c then return end
    local fraction, label = layout.face(remaining, item.cooldown)
    local height = math.floor(fraction * self.config.IconSize + 0.5)
    if height ~= c.height then
        c.height = height
        c.shade:SetHeightOverride(height)
    end
    if label ~= c.label then
        c.label = label
        c.text:SetText(FText(label))
    end
end

function Bar:show(visible)
    if visible == self.shown or not self:alive() then return end
    self.shown = visible
    self.root:SetVisibility(visible and HIT_TEST_INVISIBLE or COLLAPSED)
end

-- Off the screen for good; done before every map change.
function Bar:discard()
    if self.root and self.root:IsValid() then self.root:RemoveFromParent() end
    self.root, self.cells, self.shown = nil, {}, false
end

return bar
