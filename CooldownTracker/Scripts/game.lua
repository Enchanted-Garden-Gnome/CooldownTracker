-- Reads the game's objects: the local player, their cooldown items and the running cooldowns.
local game = {}

local function valid(object) return object ~= nil and object:IsValid() end

local controller = nil
function game.controller()
    if valid(controller) then return controller end
    controller = nil
    for _, pc in ipairs(FindAllOf("CrabPC") or {}) do
        if pc:IsValid() and pc:IsLocalController() then controller = pc break end
    end
    return controller
end

-- The local player's state (inventory and cooldowns) while they have a crab, or nil.
function game.player()
    local pc = game.controller()
    if not pc or not valid(pc.Pawn) or not valid(pc.PlayerState) then return nil end
    return pc.PlayerState
end

-- ECrabMatchState: WaitingToStart (also the lobby), StartedIsland, ClearedIsland. In the others
-- the map is about to change or the run is over.
local ON_ISLAND = { [1] = true, [3] = true, [4] = true }

local state = nil
function game.onIsland()
    if not valid(state) then state = FindFirstOf("CrabGS") end
    return valid(state) and ON_ISLAND[tonumber(state.MatchState)] or false
end

-- Is the pause menu, inventory or another full-screen menu open?
function game.menuOpen()
    local pc = game.controller()
    return pc ~= nil and valid(pc.ActiveFocusMenuUI)
end

-- Game time: stands still while paused, like the cooldowns themselves.
function game.time(ps) return ps:GetGameTimeSinceCreation() end

local INVENTORY = {
    { "WeaponMods", "WeaponModDA" }, { "AbilityMods", "AbilityModDA" }, { "MeleeMods", "MeleeModDA" },
    { "Perks", "PerkDA" }, { "Relics", "RelicDA" },
}

-- Everything the player carries that has a cooldown: { { key, name, cooldown, icon }, ... }
function game.cooldownItems(ps)
    local items = {}
    for _, kind in ipairs(INVENTORY) do
        local list = ps[kind[1]]
        for i = 1, #list do
            local item = list[i][kind[2]]
            if valid(item) and item.Cooldown > 0 then
                items[#items + 1] = {
                    key = item:GetAddress(), name = item.Name:ToString(), cooldown = item.Cooldown, icon = item.Icon,
                }
            end
        end
    end
    return items
end

-- Running cooldowns: item key -> whole seconds left, as the game counts them.
function game.counts(ps)
    local counts = {}
    local list = ps.InventoryCooldowns
    for i = 1, #list do
        local entry = list[i]
        if valid(entry.InventoryDA) then counts[entry.InventoryDA:GetAddress()] = entry.CurrentCooldown end
    end
    return counts
end

-- The font of the game's own melee cooldown number, or nil.
function game.counterFont()
    local hud = FindFirstOf("CrabGameplayUI")
    local text = valid(hud) and hud.MeleeCooldownText
    local font = text and valid(text) and text.Font.FontObject
    return font and valid(font) and font or nil
end

return game
