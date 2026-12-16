--[[
    Test mod used by tools/game_test.sh, never installed for play. Gives the player items with
    cooldowns in the lobby and on the first island of a run, triggers them, and checks the
    tracker's predicted ready times against when the game really finishes the cooldown.
    Lines it prints: PASS / FAIL, SHOT <name> (the runner takes a screenshot), DONE.
--]]
local here = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("\\", "/"):match("^(.*)/CooldownGameTest/")
package.path = package.path .. ";" .. here .. "/CooldownTracker/Scripts/?.lua"
local game, clock = require("game"), require("clock").new()

local function log(...) print("[CooldownGameTest] " .. string.format(...) .. "\n") end
local function later(ms, fn)
    ExecuteInGameThreadWithDelay(ms, function()
        local ok, err = pcall(fn)
        if not ok then log("FAIL script error: %s", tostring(err)) log("DONE") end
    end)
end

local P = "/Game/Blueprint/Pickup/"
local PERKS = { "Perk/%s/DA_Perk_FireAura", "Perk/%s/DA_Perk_IceAura", "Perk/%s/DA_Perk_LightningAura", "Perk/%s/DA_Perk_PoisonAura" }
local MODS = { "WeaponMod/%s/DA_WeaponMod_ReloadArc", "WeaponMod/%s/DA_WeaponMod_SonicBoom",
    "WeaponMod/%s/DA_WeaponMod_FireStorm", "WeaponMod/%s/DA_WeaponMod_LightningStrike", "WeaponMod/%s/DA_WeaponMod_SpikeStrike" }

local function find(pattern)
    for _, rarity in ipairs({ "Common", "Epic", "Legendary", "Greed" }) do
        local path = P .. pattern:format(rarity)
        path = path .. "." .. path:match("[^/]+$")
        local da = StaticFindObject(path)
        if not (da and da:IsValid()) then pcall(LoadAsset, path) da = StaticFindObject(path) end
        if da and da:IsValid() then return da end
    end
end

local function give(list, field, pattern)
    local ps, da = game.player(), find(pattern)
    if not da then log("FAIL no item %s", pattern) return end
    local n = #ps[list]
    for i = 1, n do if ps[list][i][field]:GetAddress() == da:GetAddress() then return end end
    local _ = ps[list][n + 1]
    ps[list][n + 1][field] = da
    ps[list][n + 1].InventoryInfo.Level = 1
end

-- What picking up an aura, or a shot triggering a storm or strike, does in the game's code: add the
-- item to the list of running cooldowns. The game takes it from there (and restarts auras itself).
local function start(pattern)
    local ps, da = game.player(), find(pattern)
    if game.counts(ps)[da:GetAddress()] then return end
    local n = #ps.InventoryCooldowns
    local _ = ps.InventoryCooldowns[n + 1]
    ps.InventoryCooldowns[n + 1].InventoryDA = da
    ps.InventoryCooldowns[n + 1].CurrentCooldown = da.Cooldown
end

local function giveAll()
    for _, p in ipairs(PERKS) do give("Perks", "PerkDA", p) end
    for _, p in ipairs(MODS) do give("WeaponMods", "WeaponModDA", p) end
    game.player():OnRep_Inventory()
    for _, p in ipairs(PERKS) do start(p) end
    local items = game.cooldownItems(game.player())
    log("items with a cooldown now: %d", #items)
    for _, item in ipairs(items) do log("  %s: %s", item.name, item.icon:GetFName():ToString()) end
    local font = game.counterFont()
    log("counter font: %s", font and font:GetFullName() or "none")
end

local function reload()
    for _, w in ipairs(FindAllOf("CrabWeapon") or {}) do
        local pawn = game.controller().Pawn
        if w:IsValid() and w:GetOwner():IsValid() and w:GetOwner():GetAddress() == pawn:GetAddress() then
            w:ServerTriggerOnReloadWeaponMods()
        end
    end
    start(MODS[3])
    later(450, function() start(MODS[4]) end)   -- between two ticks
end

-- Predicted end against real end, for every cooldown that runs out while watching.
local watching, predicted, last = false, {}, {}
local checked, worst = 0, 0
local lastRaw = nil
local function watch()
    local ps = game.player()
    if not watching or not ps then return end
    local now, counts = game.time(ps), game.counts(ps)
    clock:update(now, counts)
    local raw = {}
    for _, item in ipairs(game.cooldownItems(ps)) do raw[#raw + 1] = tostring(counts[item.key] or "-") end
    raw = table.concat(raw, " ")
    if raw ~= lastRaw then lastRaw = raw log("t=%.2f  %s", now, raw) end
    for key, before in pairs(last) do
        if before == 1 and counts[key] ~= 1 and predicted[key] then
            checked = checked + 1
            worst = math.max(worst, math.abs(now - predicted[key]))
        end
    end
    for key, n in pairs(counts) do predicted[key] = clock.tickAt and n <= 2 and now + clock:remaining(key) or predicted[key] end
    last = counts
end

local function report(where)
    log("%s %s: %d cooldowns ran out, worst error %.3f s", checked >= 5 and worst < 0.15 and "PASS" or "FAIL", where, checked, worst)
    checked, worst, predicted, last = 0, 0, {}, {}
    clock:reset()
end

local function onIsland1()
    local gs = FindFirstOf("CrabGS")
    if not (gs and gs:IsValid() and gs.CurrentIsland >= 1 and game.onIsland() and game.player()) then return later(1000, onIsland1) end
    local pawn = game.controller().Pawn
    pawn.bIsInvulnerable = true
    pawn.HC.bCanBeEliminated = false   -- no game over: that would count for challenges
    later(4000, function()
        giveAll()
        watching = true
        later(4000, reload)
        later(4700, function() log("SHOT island") end)
        later(15000, function() watching = false report("island 1") log("DONE") end)
    end)
end

local function lobby()
    if not (game.player() and game.onIsland()) then return later(1000, lobby) end
    later(5000, function()
        giveAll()
        watching = true
        later(3000, reload)
        later(3600, function() log("SHOT lobby") end)
        later(14000, function()
            watching = false
            report("lobby")
            for _, p in ipairs(FindAllOf("CrabPortal") or {}) do
                if p:IsValid() and p:GetFullName():find("NewRun", 1, true) then
                    game.controller().Pawn:ServerInteract(p)
                end
            end
            later(3000, onIsland1)
        end)
    end)
end

local lastError = nil
LoopInGameThreadWithDelay(50, function()
    local ok, err = pcall(watch)
    if not ok and tostring(err) ~= lastError then lastError = tostring(err) log("FAIL watch: %s", lastError) end
end)
later(3000, lobby)
