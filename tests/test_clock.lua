local clock = require("clock")
local function near(got, want, what)
    assert(got and math.abs(got - want) < 0.06, what .. ": got " .. tostring(got) .. ", want " .. want)
end

-- Plays the game's rules: one shared timer ticks at x.30 every second; we poll every 0.05 s.
local function simulate(events, untilTime, onPoll)
    local c, counts, nextTick = clock.new(), {}, 0.30
    for step = 0, math.floor(untilTime / 0.05) do
        local now = step * 0.05 + 0.01
        while nextTick <= now do
            for key, n in pairs(counts) do
                if n == 1 then counts[key] = (key == "aura") and 6 or nil else counts[key] = n - 1 end
            end
            nextTick = nextTick + 1
        end
        for _, e in ipairs(events) do
            if not e.done and now >= e.at then e.done = true counts[e.key] = e.count end
        end
        local copy = {}
        for k, v in pairs(counts) do copy[k] = v end
        c:update(now, copy)
        onPoll(c, now)
    end
end

-- Once a tick has been seen, the time left is exact, also for an item triggered between ticks.
simulate({ { at = 0.5, key = "aura", count = 6 }, { at = 3.9, key = "storm", count = 3 } }, 20, function(c, now)
    if now > 1.4 and now < 6.2 then near(c:remaining("aura"), 6.30 - now, "aura at " .. now) end
    if now > 6.4 and now < 12.2 then near(c:remaining("aura"), 12.30 - now, "aura again at " .. now) end
    if now > 3.95 and now < 6.2 then near(c:remaining("storm"), 6.30 - now, "storm at " .. now) end
    if now > 6.4 then assert(c:remaining("storm") == nil, "storm is ready") end
end)

-- The rhythm is remembered while nothing is on cooldown.
simulate({ { at = 0.5, key = "a", count = 2 }, { at = 10.1, key = "b", count = 4 } }, 14, function(c, now)
    if now > 10.15 and now < 13.2 then near(c:remaining("b"), 13.30 - now, "b at " .. now) end
end)

-- Before the first tick: never more than the counter, never less than one below it.
local c = clock.new()
c:update(5, { x = 4 })
near(c:remaining("x"), 4, "first sight")
c:update(5.5, { x = 4 })
near(c:remaining("x"), 3.5, "counts down")
assert(c:remaining("y") == nil)

-- A paused game (time stands still) keeps the number still.
c:update(5.5, { x = 4 })
near(c:remaining("x"), 3.5, "paused")

-- Time going backwards (new map) starts over.
c:update(0.2, { x = 2 })
near(c:remaining("x"), 2, "new map")

-- An item that is dropped mid-cooldown isn't taken for a tick.
c = clock.new()
c:update(0, { x = 4 }) c:update(0.4, { x = 4 }) c:update(0.5, {})
assert(c.tickAt == nil, "dropping an item is not a tick")
