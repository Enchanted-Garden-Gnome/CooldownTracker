--[[
    Cooldown Tracker - shows the time left on your perks and mods that have a cooldown
    (auras, strikes, storms, Reload Arc, ...). Settings are in config.lua.
--]]
local config = require("config")
local game = require("game")
local clock = require("clock").new()
local bar = require("bar").new(config)

local function log(text) print("[CooldownTracker] " .. text .. "\n") end

local DRAW_MS = 50          -- how often the countdown is redrawn
local SLOW_EVERY = 5        -- inventory, menus and map changes are checked every 5th time

local items = {}            -- the player's cooldown items
local visible = {}          -- the ones with an icon on screen
local signature = nil       -- which icons the bar was built with
local playerKey = nil
local active, menuOpen = false, false
local turn = 0

local function tick()
    local ps = game.player()
    if not ps then active = false bar:discard() return end

    if ps:GetAddress() ~= playerKey then
        playerKey = ps:GetAddress()
        clock:reset()
        turn = 0
    end
    if turn % SLOW_EVERY == 0 then
        active = game.onIsland()
        menuOpen = game.menuOpen()
        items = active and game.cooldownItems(ps) or {}
    end
    turn = turn + 1
    if not active then bar:discard() return end

    if #items > 0 then clock:update(game.time(ps), game.counts(ps)) end

    visible = items
    if not config.ShowReady then
        visible = {}
        for _, item in ipairs(items) do
            if clock:remaining(item.key) then visible[#visible + 1] = item end
        end
    end
    local keys = {}
    for i, item in ipairs(visible) do keys[i] = item.key end
    local wanted = table.concat(keys, ",")
    if wanted ~= signature or (#visible > 0 and not bar:alive()) then
        bar:build(game.controller(), visible)
        signature = wanted
    end
    for _, item in ipairs(visible) do bar:set(item, clock:remaining(item.key)) end
    bar:show(not menuOpen)
end

-- Everything runs on the game thread: UE4SS's LoopAsync shares Lua with the game thread without a
-- lock and crashes the game. Starts once a player exists, to keep the game's start-up light.
local started, lastError = false, nil
RegisterHook("/Script/Engine.PlayerController:ClientRestart", function()
    if started then return end
    started = true
    log("running")
    LoopInGameThreadWithDelay(DRAW_MS, function()
        local ok, err = pcall(tick)
        err = not ok and tostring(err) or nil
        if err and err ~= lastError then log("error: " .. err) end
        lastError = err
    end)
end)

log(require("version") .. " loaded")
