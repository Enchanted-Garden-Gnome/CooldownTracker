--[[
    Turns the game's whole-second cooldown counters into a smooth time left.

    The game keeps { item, CurrentCooldown } for every item on cooldown, and one shared timer
    lowers them all by 1 every second. An item becomes ready when its counter reaches 0. So an item
    triggered just before a tick loses its first "second" almost at once. Once one tick has been
    seen, we know when all later ones come, and can tell the real time left.

    No game calls in here (tested by tests/test_clock.lua).
--]]
local clock = {}

local Clock = {}
Clock.__index = Clock

-- A tick is noticed up to one poll late. Within this margin the earlier estimate is kept.
local LATE = 0.15

function clock.new()
    return setmetatable({ tickAt = nil, now = nil, counts = {}, endAt = {} }, Clock)
end

function Clock:reset()
    self.tickAt, self.now, self.counts, self.endAt = nil, nil, {}, {}
end

local function isTick(before, count)
    if count and count < before then return true end
    return before == 1 and count ~= 1   -- ran out (and an aura starts over at once)
end

-- now: game time in seconds (stands still while paused). counts: item key -> whole seconds left.
function Clock:update(now, counts)
    if self.now and now < self.now then self:reset() end   -- new map or player
    self.now = now

    local ticked = false
    for key, before in pairs(self.counts) do
        if isTick(before, counts[key]) then ticked = true break end
    end
    if self.tickAt then
        -- the latest expected tick, up to now
        self.tickAt = self.tickAt + math.floor(now - self.tickAt)
        if ticked and now - self.tickAt > LATE then self.tickAt = now end
    elseif ticked then
        self.tickAt = now
    end

    for key, count in pairs(counts) do
        if self.counts[key] ~= count or (ticked and self.endAt[key] == nil) then
            self.endAt[key] = (self.tickAt or now) + count
        end
    end
    for key in pairs(self.endAt) do
        if not counts[key] then self.endAt[key] = nil end
    end
    self.counts = counts
end

-- Seconds until the item is ready, or nil if it is ready now.
function Clock:remaining(key)
    local count = self.counts[key]
    if not count then return nil end
    return math.max(count - 1, math.min(count, self.endAt[key] - self.now))
end

return clock
