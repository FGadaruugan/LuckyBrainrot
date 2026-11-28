-- LUCKY BRAINROT TASK 15 HOTFIX
-- Run in Roblox Studio Edit mode Command Bar (not during Play).
-- Repairs clean profile loading and validates Brainrot IDs during Garden Restore.

local ServerScriptService = game:GetService("ServerScriptService")

local playerDataSource = [==[
-- LUCKY BRAINROT DATA SAVE V2
-- Reliable loading, retrying saves, dirty tracking and staggered autosaves.
-- Keeps the existing LuckyBrainrot_PlayerData_v1 DataStore for compatibility.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Store = DataStoreService:GetDataStore("LuckyBrainrot_PlayerData_v1")

local loaded = {}
local saving = {}
local dirty = {}
local lastSavedSignature = {}
local trackingConnections = {}

-- One active Player object per user and one shared final-save job.
-- PlayerRemoving and BindToClose must join the SAME job, not start duplicates.
local activeSessions = {}
local finalSaveStates = {}

local MAX_RETRIES = 4
local AUTOSAVE_INTERVAL = 45
local AUTOSAVE_STAGGER = 1
local SAVE_WAIT_TIMEOUT = 30
local rng = Random.new()

local UpgradeLuck = {1, 2, 5, 10}

local Meta = {
    NoobiniPizzanini = {
        Name = "Noobini Pizzanini",
        Rarity = "Common",
        Odds = 2,
        Money = 1,
        Emoji = "🍕"
    },
    LiriliLarila = {
        Name = "Lirili Larila",
        Rarity = "Uncommon",
        Odds = 4,
        Money = 3,
        Emoji = "🐘"
    },
    BrrBrrPatapim = {
        Name = "Brr Brr Patapim",
        Rarity = "Rare",
        Odds = 8,
        Money = 8,
        Emoji = "🌳"
    },
    TralaleroTralala = {
        Name = "Tralalero Tralala",
        Rarity = "Epic",
        Odds = 16,
        Money = 20,
        Emoji = "🦈"
    },
    BombardiroCrocodilo = {
        Name = "Bombardiro Crocodilo",
        Rarity = "Legendary",
        Odds = 32,
        Money = 60,
        Emoji = "🐊"
    },
    CappuccinoAssassino = {
        Name = "Cappuccino Assassino",
        Rarity = "Mythic",
        Odds = 64,
        Money = 200,
        Emoji = "☕"
    },
    TungTungTungSahur = {
        Name = "Tung Tung Tung Sahur",
        Rarity = "Secret",
        Odds = 128,
        Money = 750,
        Emoji = "🥁"
    },
    TrippiTroppi = {
        Name = "Trippi Troppi",
        Rarity = "Celestial",
        Odds = 256,
        Money = 2500,
        Emoji = "🦐"
    }
}

local OrderedIds = {
    "NoobiniPizzanini",
    "LiriliLarila",
    "BrrBrrPatapim",
    "TralaleroTralala",
    "BombardiroCrocodilo",
    "CappuccinoAssassino",
    "TungTungTungSahur",
    "TrippiTroppi"
}

local function disconnectTracking(userId)
    local connections = trackingConnections[userId]
    if not connections then
        return
    end

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end

    trackingConnections[userId] = nil
end

local function markDirty(player)
    if loaded[player.UserId] then
        dirty[player.UserId] = true
    end
end

local function connectInventoryItem(player, item, connections)
    if not item:IsA("IntValue") then
        return
    end

    table.insert(
        connections,
        item:GetPropertyChangedSignal("Value"):Connect(function()
            markDirty(player)
        end)
    )
end

local function setupTracking(player, money, inventory)
    local userId = player.UserId
    disconnectTracking(userId)

    local connections = {}
    trackingConnections[userId] = connections

    table.insert(
        connections,
        money:GetPropertyChangedSignal("Value"):Connect(function()
            markDirty(player)
        end)
    )

    table.insert(
        connections,
        player:GetAttributeChangedSignal("RollUpgradeLevel"):Connect(function()
            markDirty(player)
        end)
    )

    for _, id in ipairs(OrderedIds) do
        table.insert(
            connections,
            player:GetAttributeChangedSignal("Collection_" .. id):Connect(function()
                markDirty(player)
            end)
        )
    end

    table.insert(
        connections,
        inventory.ChildAdded:Connect(function(item)
            connectInventoryItem(player, item, connections)
            markDirty(player)
        end)
    )

    table.insert(
        connections,
        inventory.ChildRemoved:Connect(function()
            markDirty(player)
        end)
    )

    for _, item in ipairs(inventory:GetChildren()) do
        connectInventoryItem(player, item, connections)
    end
end

local function getObjects(player)
    local stats = player:WaitForChild("leaderstats", 20)
    if not stats then
        return nil
    end

    local money = stats:WaitForChild("Money", 20)
    if not money then
        return nil
    end

    local inventory = player:WaitForChild("BrainrotInventory", 20)
    if not inventory then
        return nil
    end

    if not (money:IsA("IntValue") or money:IsA("NumberValue")) then
        return nil
    end

    if not inventory:IsA("Folder") then
        return nil
    end

    return money, inventory
end

local function applyData(player, data)
    local money, inventory = getObjects(player)
    if not money then
        return false
    end

    -- BrainrotInventory is a snapshot, not a merge target.
    -- Remove pre-load/stale values so a new profile cannot inherit a free item
    -- and an existing profile can only load Brainrots present in its save.
    for _, child in ipairs(inventory:GetChildren()) do
        child:Destroy()
    end

    money.Value = 0
    player:SetAttribute("RollUpgradeLevel", 0)
    player:SetAttribute("RollLuckMultiplier", UpgradeLuck[1])

    for _, id in ipairs(OrderedIds) do
        player:SetAttribute("Collection_" .. id, false)
    end

    if data == nil then
        player:SetAttribute("DataWasNew", true)
        player:SetAttribute("DataProfileState", "NEW")
        print("[DATA] NEW PROFILE: empty Money and Brainrot inventory:", player.Name)
        return true
    end

    if type(data) ~= "table" then
        return false
    end

    player:SetAttribute("DataWasNew", false)
    player:SetAttribute("DataProfileState", "EXISTING")

    money.Value = math.max(0, tonumber(data.Money) or 0)

    local level = math.clamp(
        math.floor(tonumber(data.RollUpgradeLevel) or 0),
        0,
        3
    )

    player:SetAttribute("RollUpgradeLevel", level)
    player:SetAttribute("RollLuckMultiplier", UpgradeLuck[level + 1])

    local savedBrainrots =
        type(data.Brainrots) == "table" and data.Brainrots or {}

    -- Rebuild the Inventory using only valid catalog IDs and saved counts.
    -- Unknown names, malformed values, and stale IntValues are ignored.
    local loadedTypes = 0
    local loadedTotal = 0

    for _, id in ipairs(OrderedIds) do
        local meta = Meta[id]
        local amount = math.clamp(
            math.floor(tonumber(savedBrainrots[id]) or 0),
            0,
            1000000000
        )

        if amount > 0 then
            local item = Instance.new("IntValue")
            item.Name = id
            item.Value = amount
            item:SetAttribute("DisplayName", meta.Name)
            item:SetAttribute("Rarity", meta.Rarity)
            item:SetAttribute("Odds", meta.Odds)
            item:SetAttribute("MoneyPerSecond", meta.Money)
            item:SetAttribute("Emoji", meta.Emoji)
            item.Parent = inventory

            loadedTypes += 1
            loadedTotal += amount
            print("[DATA] INVENTORY SNAPSHOT:", player.Name, id, "x" .. tostring(amount))
        end
    end

    -- Keep permanent discoveries even when the player has sold all copies.
    local discovered = data.DiscoveredBrainrots
    for _, id in ipairs(OrderedIds) do
        local unlocked = false

        if type(discovered) == "table" then
            unlocked = discovered[id] == true
        end

        -- Migration and self-healing: anything in saved inventory is discovered.
        local savedCount = math.floor(tonumber(savedBrainrots[id]) or 0)
        if savedCount > 0 then
            unlocked = true
        end

        player:SetAttribute("Collection_" .. id, unlocked)
    end

    print(
        "[DATA] PROFILE SNAPSHOT COMPLETE:",
        player.Name,
        tostring(loadedTotal) .. " Brainrots across " .. tostring(loadedTypes) .. " types"
    )

    return true
end

local function waitForBudget(requestType, deadline)
    local waitUntil = os.clock() + 2.5

    if deadline then
        waitUntil = math.min(waitUntil, deadline)
    end

    while os.clock() < waitUntil do
        local ok, budget = pcall(function()
            return DataStoreService:GetRequestBudgetForRequestType(requestType)
        end)

        if not ok or type(budget) ~= "number" or budget >= 1 then
            return true
        end

        task.wait(0.2)
    end

    -- During normal autosaves, let Roblox queue the request after a short
    -- budget check. During shutdown, respect the hard final-save deadline.
    return deadline == nil or os.clock() < deadline
end

local function retryDelay(attempt)
    local exponential = math.min(2 ^ (attempt - 1), 8)
    return exponential + rng:NextNumber(0.1, 0.4)
end

local function loadWithRetries(key, player)
    local lastError

    for attempt = 1, MAX_RETRIES do
        waitForBudget(Enum.DataStoreRequestType.GetAsync)

        local success, result = pcall(function()
            return Store:GetAsync(key)
        end)

        if success then
            return true, result
        end

        lastError = result
        warn(
            string.format(
                "[DATA] LOAD RETRY %d/%d for %s: %s",
                attempt,
                MAX_RETRIES,
                player.Name,
                tostring(result)
            )
        )

        if attempt < MAX_RETRIES then
            task.wait(retryDelay(attempt))
        end
    end

    return false, lastError
end

local function collectBrainrots(player)
    local counts = {}

    local inventory = player:FindFirstChild("BrainrotInventory")

    if inventory then
        for _, item in ipairs(inventory:GetChildren()) do
            if item:IsA("IntValue")
                and Meta[item.Name]
                and item.Value > 0 then

                counts[item.Name] = (counts[item.Name] or 0) + item.Value
            end
        end
    end

    -- Include Brainrots deployed in the player's own Garden.
    local root = workspace:FindFirstChild("LuckyBrainrot")
    local gardens = root and root:FindFirstChild("Gardens")

    if gardens then
        for _, garden in ipairs(gardens:GetChildren()) do
            if garden:GetAttribute("OwnerUserId") == player.UserId then
                for _, slot in ipairs(garden:GetChildren()) do
                    if slot.Name:match("^Slot%d+$")
                        and slot:GetAttribute("Occupied") == true then

                        local id = slot:GetAttribute("BrainrotId")

                        if type(id) == "string" and Meta[id] then
                            counts[id] = (counts[id] or 0) + 1
                        end
                    end
                end
            end
        end
    end

    return counts
end

local function collectDiscoveredBrainrots(player, ownedCounts)
    local discovered = {}

    for _, id in ipairs(OrderedIds) do
        local unlocked =
            player:GetAttribute("Collection_" .. id) == true
            or (tonumber(ownedCounts[id]) or 0) > 0

        if unlocked then
            discovered[id] = true

            if player:GetAttribute("Collection_" .. id) ~= true then
                player:SetAttribute("Collection_" .. id, true)
            end
        end
    end

    return discovered
end

local function buildPayload(player, money)
    local level = math.clamp(
        math.floor(tonumber(player:GetAttribute("RollUpgradeLevel")) or 0),
        0,
        3
    )

    local ownedCounts = collectBrainrots(player)
    local discoveredBrainrots =
        collectDiscoveredBrainrots(player, ownedCounts)

    return {
        Version = 2,
        Money = math.max(0, tonumber(money.Value) or 0),
        RollUpgradeLevel = level,
        Brainrots = ownedCounts,
        DiscoveredBrainrots = discoveredBrainrots,
        UpdatedAt = os.time()
    }
end

local function makeSignature(payload)
    local parts = {
        string.format("Money=%.2f", tonumber(payload.Money) or 0),
        "Level=" .. tostring(payload.RollUpgradeLevel or 0)
    }

    for _, id in ipairs(OrderedIds) do
        local count = tonumber(payload.Brainrots[id]) or 0
        local discovered = payload.DiscoveredBrainrots[id] == true and "1" or "0"

        table.insert(
            parts,
            id .. ":" .. tostring(count) .. ":" .. discovered
        )
    end

    return table.concat(parts, "|")
end

local function savePlayer(player, force, deadline)
    local userId = player.UserId

    if not loaded[userId] then
        warn("[DATA] Save skipped; player data is not loaded:", player.Name)
        return false
    end

    -- Serialize saves for this player instead of running overlapping writes.
    local waitDeadline = os.clock() + SAVE_WAIT_TIMEOUT
    if deadline then
        waitDeadline = math.min(waitDeadline, deadline)
    end

    while saving[userId] do
        if os.clock() >= waitDeadline then
            warn("[DATA] SAVE WAIT TIMEOUT:", player.Name)
            return false
        end

        task.wait(0.1)
    end

    if not loaded[userId] then
        return false
    end

    saving[userId] = true

    local money = getObjects(player)

    if not money then
        saving[userId] = nil
        warn("[DATA] SAVE ABORTED; player objects missing:", player.Name)
        return false
    end

    local key = "Player_" .. userId
    local success = false
    local savedSignature = nil

    -- Rebuild the latest snapshot before every retry so changes made during
    -- a previous failed request are included in the next attempt.
    for attempt = 1, MAX_RETRIES do
        if deadline and os.clock() >= deadline then
            break
        end

        if attempt > 1 then
            local delayTime = retryDelay(attempt - 1)

            if deadline then
                delayTime = math.min(delayTime, math.max(0, deadline - os.clock()))
            end

            if delayTime <= 0 then
                break
            end

            task.wait(delayTime)
        end

        if deadline and os.clock() >= deadline then
            break
        end

        local payload = buildPayload(player, money)
        local signature = makeSignature(payload)

        if not force and signature == lastSavedSignature[userId] then
            dirty[userId] = false
            saving[userId] = nil
            return true
        end

        local budgetReady = waitForBudget(
            Enum.DataStoreRequestType.UpdateAsync,
            deadline
        )

        if not budgetReady then
            break
        end

        local requestOk, result = pcall(function()
            return Store:UpdateAsync(key, function(oldData)
                local merged = {}

                if type(oldData) == "table" then
                    for field, value in pairs(oldData) do
                        merged[field] = value
                    end
                end

                for field, value in pairs(payload) do
                    merged[field] = value
                end

                return merged
            end)
        end)

        if requestOk then
            lastSavedSignature[userId] = signature

            -- If Money or Inventory changed while UpdateAsync was yielding,
            -- immediately take another fresh snapshot before leaving.
            local currentPayload = buildPayload(player, money)
            local currentSignature = makeSignature(currentPayload)

            if currentSignature == signature then
                success = true
                savedSignature = signature
                dirty[userId] = false
                break
            else
                dirty[userId] = true
                warn(
                    "[DATA] State changed during save; writing latest snapshot:",
                    player.Name
                )

                if attempt == MAX_RETRIES then
                    -- The latest snapshot is still queued for the next
                    -- autosave; do not report the completed write as failed.
                    success = true
                    savedSignature = signature
                end
            end
        else
            warn(
                string.format(
                    "[DATA] SAVE RETRY %d/%d for %s: %s",
                    attempt,
                    MAX_RETRIES,
                    player.Name,
                    tostring(result)
                )
            )
        end
    end

    if success then
        lastSavedSignature[userId] = savedSignature

        -- A change may have happened while UpdateAsync was yielding.
        local currentPayload = buildPayload(player, money)
        dirty[userId] =
            makeSignature(currentPayload) ~= savedSignature

        print(
            "[DATA] SAVED:",
            player.Name,
            dirty[userId] and "(new changes queued)" or "(clean)"
        )
    else
        dirty[userId] = true
        warn("[DATA] SAVE FAILED AFTER RETRIES:", player.Name)
    end

    saving[userId] = nil
    return success
end

local function cleanupPlayer(player)
    local userId = player.UserId

    disconnectTracking(userId)
    loaded[userId] = nil
    dirty[userId] = nil
    lastSavedSignature[userId] = nil
    saving[userId] = nil

    if activeSessions[userId] == player then
        activeSessions[userId] = nil
    end
end

local FINAL_SAVE_COUNT = 2
local FINAL_SAVE_WINDOW = 27
local SHUTDOWN_SAVE_WINDOW = 26

local function finalSavePlayer(player, source, sharedDeadline)
    local userId = player.UserId
    local existing = finalSaveStates[userId]

    -- PlayerRemoving and BindToClose can overlap. The second caller waits
    -- for the first caller's two writes instead of starting two more.
    if existing then
        local waitUntil = sharedDeadline or existing.deadline

        while not existing.done and os.clock() < waitUntil do
            task.wait(0.05)
        end

        if not existing.done then
            warn("[DATA] FINAL SAVE WAIT DEADLINE:", player.Name, source)
            return false, existing.successCount or 0
        end

        return existing.success, existing.successCount
    end

    local deadline = sharedDeadline or (os.clock() + FINAL_SAVE_WINDOW)
    local state = {
        done = false,
        success = false,
        successCount = 0,
        deadline = deadline
    }

    -- Set the state before the first yield so concurrent callbacks coalesce.
    finalSaveStates[userId] = state

    print("[DATA] FINAL SAVE START:", player.Name, source)

    -- GardenService returns deployed Brainrots during PlayerRemoving.
    -- This small handoff also allows BindToClose and PlayerRemoving to settle.
    task.wait(0.35)

    if not loaded[userId] then
        warn("[DATA] FINAL SAVE SKIPPED; DATA NOT LOADED:", player.Name)
    else
        for checkpoint = 1, FINAL_SAVE_COUNT do
            if os.clock() >= deadline then
                warn(
                    "[DATA] FINAL SAVE DEADLINE BEFORE CHECKPOINT",
                    checkpoint,
                    player.Name
                )
                break
            end

            print(
                string.format(
                    "[DATA] FINAL SAVE %d/%d START:",
                    checkpoint,
                    FINAL_SAVE_COUNT
                ),
                player.Name
            )

            -- force=true guarantees two separate UpdateAsync writes even if
            -- the data signature is unchanged between the checkpoints.
            local ok = savePlayer(player, true, deadline)

            if ok then
                state.successCount += 1
                print(
                    string.format(
                        "[DATA] FINAL SAVE %d/%d SUCCESS:",
                        checkpoint,
                        FINAL_SAVE_COUNT
                    ),
                    player.Name
                )
            else
                warn(
                    string.format(
                        "[DATA] FINAL SAVE %d/%d FAILED:",
                        checkpoint,
                        FINAL_SAVE_COUNT
                    ),
                    player.Name
                )
            end
        end
    end

    -- If data changed during the second write, save the newest snapshot
    -- before releasing the player's in-memory data.
    local catchUpAttempts = 0
    while loaded[userId]
        and dirty[userId] == true
        and catchUpAttempts < 2
        and os.clock() < deadline do

        catchUpAttempts += 1

        print(
            "[DATA] FINAL SAVE CATCH-UP",
            catchUpAttempts,
            player.Name
        )

        local catchUpOk = savePlayer(player, true, deadline)

        if catchUpOk and dirty[userId] ~= true then
            print("[DATA] FINAL SAVE CATCH-UP SUCCESS:", player.Name)
            break
        end

        if not catchUpOk then
            warn("[DATA] FINAL SAVE CATCH-UP FAILED:", player.Name)
            break
        end
    end

    state.success =
        state.successCount == FINAL_SAVE_COUNT
        and dirty[userId] ~= true
    state.done = true

    if state.success then
        print(
            "[DATA] FINAL SAVE COMPLETE:",
            player.Name,
            tostring(state.successCount) .. "/" .. tostring(FINAL_SAVE_COUNT)
        )
    else
        warn(
            "[DATA] FINAL SAVE INCOMPLETE:",
            player.Name,
            tostring(state.successCount) .. "/" .. tostring(FINAL_SAVE_COUNT)
        )
    end

    cleanupPlayer(player)
    return state.success, state.successCount
end

local function loadPlayer(player)
    local userId = player.UserId
    activeSessions[userId] = player

    player:SetAttribute("DataLoaded", false)
    player:SetAttribute("DataLoadFailed", false)

    local money, inventory = getObjects(player)

    if not money then
        warn("[DATA] Player objects not ready:", player.Name)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        return
    end

    setupTracking(player, money, inventory)

    local key = "Player_" .. userId
    local success, data = loadWithRetries(key, player)

    if player.Parent ~= Players then
        disconnectTracking(userId)
        return
    end

    if not success then
        warn("[DATA] LOAD FAILED AFTER RETRIES for", player.Name, data)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        disconnectTracking(userId)
        return
    end

    if data ~= nil and type(data) ~= "table" then
        warn("[DATA] Invalid saved data for", player.Name)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        disconnectTracking(userId)
        return
    end

    local applied = applyData(player, data)

    if not applied then
        warn("[DATA] APPLY FAILED:", player.Name)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        disconnectTracking(userId)
        return
    end

    loaded[userId] = true
    dirty[userId] = false

    local currentMoney = getObjects(player)
    local initialPayload = buildPayload(player, currentMoney)
    lastSavedSignature[userId] = makeSignature(initialPayload)
    dirty[userId] = false

    player:SetAttribute("DataLoaded", true)
    player:SetAttribute("DataLoadFailed", false)

    print("[DATA] LOADED:", player.Name, "(retry-enabled)")
end

-- PLAYER JOIN
local function startPlayerSession(player)
    local userId = player.UserId
    local previousFinalSave = finalSaveStates[userId]

    -- If the same user reconnects to this server while their previous final
    -- save is still running, finish that save before loading a new snapshot.
    if previousFinalSave and not previousFinalSave.done then
        local waitUntil = os.clock() + FINAL_SAVE_WINDOW

        while not previousFinalSave.done and os.clock() < waitUntil do
            task.wait(0.05)
        end

        if not previousFinalSave.done then
            warn("[DATA] Rejoin blocked; previous final save is still running:", player.Name)
            player:Kick("Your previous data save is still finishing. Please rejoin.")
            return
        end
    end

    -- A completed save belongs to the previous Player instance. Clear it
    -- before registering a fresh session for the same UserId.
    finalSaveStates[userId] = nil
    activeSessions[userId] = player
    task.spawn(loadPlayer, player)
end

Players.PlayerAdded:Connect(startPlayerSession)

-- PLAYER LEAVE
Players.PlayerRemoving:Connect(function(player)
    finalSavePlayer(player, "PlayerRemoving")
end)

-- Existing players (useful when this script is restarted in Studio).
for _, player in ipairs(Players:GetPlayers()) do
    startPlayerSession(player)
end

-- STAGGERED AUTOSAVE: only changed player data is written.
task.spawn(function()
    while true do
        task.wait(AUTOSAVE_INTERVAL)

        local playerList = Players:GetPlayers()

        for _, player in ipairs(playerList) do
            if loaded[player.UserId]
                and dirty[player.UserId]
                and not finalSaveStates[player.UserId] then

                task.spawn(savePlayer, player, false)
            end

            task.wait(AUTOSAVE_STAGGER)
        end
    end
end)

-- SERVER SHUTDOWN SAVE.
-- All players use the same final-save routine as PlayerRemoving.
-- Different users save in parallel; each user's two writes are sequential.
game:BindToClose(function()
    local deadline = os.clock() + SHUTDOWN_SAVE_WINDOW
    local playersToSave = {}

    -- Include players whose PlayerRemoving callback already started and
    -- players still connected when shutdown begins.
    for userId, player in pairs(activeSessions) do
        playersToSave[userId] = player
    end

    for _, player in ipairs(Players:GetPlayers()) do
        playersToSave[player.UserId] = player
    end

    local pending = 0

    for userId, player in pairs(playersToSave) do
        if loaded[userId] or finalSaveStates[userId] then
            pending += 1

            task.spawn(function()
                finalSavePlayer(player, "BindToClose", deadline)
                pending -= 1
            end)
        end
    end

    local started = os.clock()

    while pending > 0 and os.clock() - started < SHUTDOWN_SAVE_WINDOW do
        task.wait(0.05)
    end

    if pending > 0 then
        warn(
            "[DATA] Shutdown final-save deadline reached. Pending players:",
            pending
        )
    else
        print("[DATA] SHUTDOWN FINAL SAVES FINISHED")
    end
end)

print("[LUCKY BRAINROT] PLAYER DATA SERVICE V2 STARTED")
]==]

local restoreSource = [==[
-- LUCKY BRAINROT TASK 15: GARDEN RESTORE
-- Restores saved Brainrots from inventory into the player's newly assigned Garden.
-- Existing save format is preserved: inventory + deployed slots are saved as one total.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local root = workspace:WaitForChild("LuckyBrainrot")
local gardens = root:WaitForChild("Gardens")
local ModelFactory = require(
    ServerScriptService:WaitForChild("LuckyBrainrot_ModelFactory")
)

local Brainrots = {
    NoobiniPizzanini = {
        Name = "Noobini Pizzanini", Rarity = "Common",
        Odds = 2, Money = 1, Emoji = "🍕",
        Color = Color3.fromRGB(255, 190, 90)
    },
    LiriliLarila = {
        Name = "Lirili Larila", Rarity = "Uncommon",
        Odds = 4, Money = 3, Emoji = "🐘",
        Color = Color3.fromRGB(110, 200, 255)
    },
    BrrBrrPatapim = {
        Name = "Brr Brr Patapim", Rarity = "Rare",
        Odds = 8, Money = 8, Emoji = "🌳",
        Color = Color3.fromRGB(90, 190, 110)
    },
    TralaleroTralala = {
        Name = "Tralalero Tralala", Rarity = "Epic",
        Odds = 16, Money = 20, Emoji = "🦈",
        Color = Color3.fromRGB(90, 135, 255)
    },
    BombardiroCrocodilo = {
        Name = "Bombardiro Crocodilo", Rarity = "Legendary",
        Odds = 32, Money = 60, Emoji = "🐊",
        Color = Color3.fromRGB(225, 110, 90)
    },
    CappuccinoAssassino = {
        Name = "Cappuccino Assassino", Rarity = "Mythic",
        Odds = 64, Money = 200, Emoji = "☕",
        Color = Color3.fromRGB(190, 135, 100)
    },
    TungTungTungSahur = {
        Name = "Tung Tung Tung Sahur", Rarity = "Secret",
        Odds = 128, Money = 750, Emoji = "🥁",
        Color = Color3.fromRGB(200, 100, 240)
    },
    TrippiTroppi = {
        Name = "Trippi Troppi", Rarity = "Celestial",
        Odds = 256, Money = 2500, Emoji = "🦐",
        Color = Color3.fromRGB(255, 210, 75)
    }
}

local OrderedIds = {
    "NoobiniPizzanini",
    "LiriliLarila",
    "BrrBrrPatapim",
    "TralaleroTralala",
    "BombardiroCrocodilo",
    "CappuccinoAssassino",
    "TungTungTungSahur",
    "TrippiTroppi"
}

local restoring = {}

local function getGarden(player)
    local gardenName = player:GetAttribute("GardenName")
    if type(gardenName) ~= "string" then
        return nil
    end

    local garden = gardens:FindFirstChild(gardenName)
    if garden and garden:GetAttribute("OwnerUserId") == player.UserId then
        return garden
    end

    return nil
end

local function getSlots(garden)
    local slots = {}

    for _, child in ipairs(garden:GetChildren()) do
        if child:IsA("BasePart") and child.Name:match("^Slot%d+$") then
            table.insert(slots, child)
        end
    end

    table.sort(slots, function(a, b)
        local aNumber = tonumber(a.Name:match("%d+")) or 0
        local bNumber = tonumber(b.Name:match("%d+")) or 0
        return aNumber < bNumber
    end)

    return slots
end

local function updatePrompt(slot, data)
    local prompt = slot:FindFirstChild("PlacePrompt")
    if not prompt then
        return
    end

    prompt.ActionText = "Collect Brainrot"
    prompt.ObjectText = data.Name
end

local function restorePlayer(player)
    local userId = player.UserId
    if restoring[userId] then
        return
    end
    restoring[userId] = true

    local function finish()
        restoring[userId] = nil
    end

    -- Wait for DataStore loading before touching saved inventory.
    local dataDeadline = os.clock() + 45
    while player.Parent == Players
        and player:GetAttribute("DataLoaded") ~= true
        and os.clock() < dataDeadline do
        task.wait(0.1)
    end

    if player.Parent ~= Players
        or player:GetAttribute("DataLoaded") ~= true then
        warn("[GARDEN RESTORE] Data did not finish loading:", player.Name)
        finish()
        return
    end

    if player:GetAttribute("DataLoadFailed") == true then
        warn("[GARDEN RESTORE] Skipped because data load failed:", player.Name)
        finish()
        return
    end

    if player:GetAttribute("DataWasNew") == true then
        print("[GARDEN RESTORE] Skipped: new profile has no saved Garden Brainrots:", player.Name)
        finish()
        return
    end

    -- GardenService assigns the Garden independently; wait for its ownership.
    local gardenDeadline = os.clock() + 20
    local garden

    repeat
        garden = getGarden(player)
        if garden then
            break
        end
        task.wait(0.1)
    until player.Parent ~= Players or os.clock() >= gardenDeadline

    if player.Parent ~= Players or not garden then
        warn("[GARDEN RESTORE] Owned Garden not ready:", player.Name)
        finish()
        return
    end

    local inventory = player:FindFirstChild("BrainrotInventory")
    if not inventory or not inventory:IsA("Folder") then
        warn("[GARDEN RESTORE] Inventory missing:", player.Name)
        finish()
        return
    end

    local slots = getSlots(garden)
    local emptySlots = {}

    for _, slot in ipairs(slots) do
        if slot:GetAttribute("Occupied") ~= true then
            table.insert(emptySlots, slot)
        end
    end

    local restored = 0
    local slotIndex = 1

    for _, id in ipairs(OrderedIds) do
        if slotIndex > #emptySlots then
            break
        end

        local data = Brainrots[id]
        local item = inventory:FindFirstChild(id)

        if data and item and item:IsA("IntValue") and item.Value > 0 then
            print("[GARDEN RESTORE] SOURCE:", id, "x" .. tostring(item.Value))
            while item.Value > 0 and slotIndex <= #emptySlots do
                if player.Parent ~= Players or getGarden(player) ~= garden then
                    warn("[GARDEN RESTORE] Ownership changed during restore:", player.Name)
                    finish()
                    return
                end

                local slot = emptySlots[slotIndex]
                slotIndex += 1

                -- Populate metadata first; Occupied is set only after model creation.
                slot:SetAttribute("BrainrotId", id)
                slot:SetAttribute("BrainrotName", data.Name)
                slot:SetAttribute("MoneyPerSecond", data.Money)
                slot:SetAttribute("Rarity", data.Rarity)

                local ok, model = pcall(function()
                    return ModelFactory.Create(slot, {
                        Id = id,
                        Name = data.Name,
                        Money = data.Money,
                        Rarity = data.Rarity,
                        Odds = data.Odds,
                        Emoji = data.Emoji,
                        Color = data.Color
                    })
                end)

                if not ok or not model or model:GetAttribute("BrainrotId") ~= id then
                    if model and model.Parent then
                        model:Destroy()
                    end
                    slot:SetAttribute("BrainrotId", "")
                    slot:SetAttribute("BrainrotName", "")
                    slot:SetAttribute("MoneyPerSecond", 0)
                    slot:SetAttribute("Rarity", "")
                    warn("[GARDEN RESTORE] Model creation failed:", id, model)
                    break
                end

                slot:SetAttribute("Occupied", true)
                item.Value -= 1
                updatePrompt(slot, data)
                restored += 1
                print("[GARDEN RESTORE] VERIFIED:", id, "->", slot.Name)
            end
        end
    end

    print(string.format(
        "[GARDEN RESTORE] %s restored %d/%d Brainrots",
        player.Name,
        restored,
        #slots
    ))

    if restored > 0 then
        print("[GARDEN RESTORE] Garden:", garden.Name)
    end

    finish()
end

local function onPlayer(player)
    task.spawn(restorePlayer, player)
end

Players.PlayerAdded:Connect(onPlayer)

Players.PlayerRemoving:Connect(function(player)
    restoring[player.UserId] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
    onPlayer(player)
end

print("[LUCKY BRAINROT] GARDEN RESTORE TASK 15 READY")
]==]

local modelFactorySource = [==[
local Factory = {}

local function makePart(model, name, size, position, color, shape, material, rotation)
    local p

    if shape == "Wedge" then
        p = Instance.new("WedgePart")
    else
        p = Instance.new("Part")
        if shape == "Ball" then
            p.Shape = Enum.PartType.Ball
        elseif shape == "Cylinder" then
            p.Shape = Enum.PartType.Cylinder
        end
    end

    p.Name = name
    p.Size = size
    p.CFrame = CFrame.new(position) *
        (rotation or CFrame.new())

    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.Parent = model

    return p
end

local function billboard(rootPart, data)
    local gui = Instance.new("BillboardGui")
    gui.Name = "BrainrotInfo"
    gui.Size = UDim2.fromOffset(230, 65)
    gui.StudsOffset = Vector3.new(0, 4.5, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 100
    gui.Adornee = rootPart
    gui.Parent = rootPart

    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Text = data.Name .. "\n$" ..
        tostring(data.Money) .. "/s"

    text.TextColor3 = Color3.new(1, 1, 1)
    text.TextStrokeTransparency = 0.15
    text.TextScaled = true
    text.Font = Enum.Font.GothamBlack
    text.Parent = gui
end

local function face(model, center, eyeColor)
    for i = 1, 2 do
        local x = i == 1 and -0.65 or 0.65

        makePart(
            model,
            "Eye" .. i,
            Vector3.new(0.48, 0.65, 0.3),
            center + Vector3.new(x, 0.4, -1.7),
            eyeColor or Color3.fromRGB(25, 25, 35),
            "Ball"
        )
    end

    makePart(
        model,
        "Smile",
        Vector3.new(0.75, 0.13, 0.15),
        center + Vector3.new(0, -0.5, -1.85),
        Color3.fromRGB(45, 25, 30)
    )
end

function Factory.Create(slot, data)
    local model = Instance.new("Model")
    model.Name = "PlacedBrainrot"

    local center = slot.Position + Vector3.new(0, 3.25, 0)
    local body
    local id = data.Id or ""

    if type(id) ~= "string" or id == "" then
        model:Destroy()
        warn("[MODEL FACTORY] Refused to create Brainrot without a valid ID")
        return nil
    end

    local gold = Color3.fromRGB(255, 205, 75)
    local white = Color3.fromRGB(245, 245, 245)
    local dark = Color3.fromRGB(45, 45, 55)

    -- 1. NOOBINI PIZZANINI
    if id == "NoobiniPizzanini" then
        body = makePart(
            model, "PizzaBody",
            Vector3.new(4.5, 4, 2),
            center,
            Color3.fromRGB(255, 190, 65),
            "Wedge"
        )

        makePart(model, "Crust",
            Vector3.new(4.5, 0.7, 2.1),
            center + Vector3.new(0, -1.5, 0),
            Color3.fromRGB(150, 85, 40))

        for i = 1, 5 do
            local x = ((i - 1) % 3 - 1) * 0.9
            local y = 0.1 - math.floor((i - 1) / 3) * 0.7

            makePart(model, "Pepperoni" .. i,
                Vector3.new(0.55, 0.2, 0.55),
                center + Vector3.new(x, y, -1.05),
                Color3.fromRGB(205, 50, 55),
                "Ball"
            )
        end

        face(model, center, dark)

    -- 2. LIRILI LARILA
    elseif id == "LiriliLarila" then
        body = makePart(
            model, "ElephantBody",
            Vector3.new(4.5, 4, 3.5),
            center + Vector3.new(0, -0.2, 0),
            Color3.fromRGB(100, 190, 220),
            "Ball"
        )

        makePart(model, "ElephantHead",
            Vector3.new(3.2, 3.2, 3),
            center + Vector3.new(0, 1.1, -0.5),
            Color3.fromRGB(115, 205, 235), "Ball")

        makePart(model, "LeftEar",
            Vector3.new(2.1, 2.8, 0.8),
            center + Vector3.new(-2, 1.1, -0.2),
            Color3.fromRGB(95, 170, 210), "Ball")

        makePart(model, "RightEar",
            Vector3.new(2.1, 2.8, 0.8),
            center + Vector3.new(2, 1.1, -0.2),
            Color3.fromRGB(95, 170, 210), "Ball")

        makePart(model, "Trunk",
            Vector3.new(1, 2.6, 1),
            center + Vector3.new(0, -0.6, -1.8),
            Color3.fromRGB(80, 155, 200), "Cylinder",
            Enum.Material.SmoothPlastic,
            CFrame.Angles(math.rad(90), 0, 0))

        face(model, center + Vector3.new(0, 0.8, -0.35))

    -- 3. BRR BRR PATAPIM
    elseif id == "BrrBrrPatapim" then
        body = makePart(
            model, "TreeTrunk",
            Vector3.new(2.4, 5, 2.4),
            center + Vector3.new(0, -0.8, 0),
            Color3.fromRGB(125, 80, 45),
            "Cylinder"
        )

        makePart(model, "TreeHead",
            Vector3.new(4.5, 3.5, 4),
            center + Vector3.new(0, 1.7, 0),
            Color3.fromRGB(65, 170, 85),
            "Ball"
        )

        for i = 1, 3 do
            local x = (i - 2) * 1.1

            makePart(model, "Leaf" .. i,
                Vector3.new(1.8, 2, 1.8),
                center + Vector3.new(x, 3.1, 0.2),
                Color3.fromRGB(90, 205, 85), "Ball")
        end

        makePart(model, "LeftArm",
            Vector3.new(1, 3, 1),
            center + Vector3.new(-2.1, -0.6, 0),
            Color3.fromRGB(115, 75, 40), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(35)))

        makePart(model, "RightArm",
            Vector3.new(1, 3, 1),
            center + Vector3.new(2.1, -0.6, 0),
            Color3.fromRGB(115, 75, 40), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(-35)))

        face(model, center + Vector3.new(0, 1.4, 0))

    -- 4. TRALALERO TRALALA
    elseif id == "TralaleroTralala" then
        body = makePart(
            model, "SharkBody",
            Vector3.new(3.5, 2.7, 5.5),
            center,
            Color3.fromRGB(70, 130, 215),
            "Ball"
        )

        makePart(model, "SharkBelly",
            Vector3.new(2.7, 1.3, 4.5),
            center + Vector3.new(0, -0.9, 0),
            Color3.fromRGB(220, 225, 235), "Ball")

        makePart(model, "DorsalFin",
            Vector3.new(2, 2.2, 1.7),
            center + Vector3.new(0, 1.9, 0.5),
            Color3.fromRGB(45, 95, 180), "Wedge")

        makePart(model, "Tail",
            Vector3.new(2.8, 2.8, 1.5),
            center + Vector3.new(0, 0, 3),
            Color3.fromRGB(60, 115, 200), "Wedge")

        makePart(model, "LeftFin",
            Vector3.new(2, 0.8, 2.4),
            center + Vector3.new(-2.3, -0.4, 0.5),
            Color3.fromRGB(65, 120, 205), "Wedge")

        makePart(model, "RightFin",
            Vector3.new(2, 0.8, 2.4),
            center + Vector3.new(2.3, -0.4, 0.5),
            Color3.fromRGB(65, 120, 205), "Wedge")

        face(model, center + Vector3.new(0, 0, -0.7))

    -- 5. BOMBARDIRO CROCODILO
    elseif id == "BombardiroCrocodilo" then
        body = makePart(
            model, "CrocBody",
            Vector3.new(4.2, 2.5, 5.5),
            center + Vector3.new(0, -0.5, 0),
            Color3.fromRGB(75, 160, 90), "Ball"
        )

        makePart(model, "CrocSnout",
            Vector3.new(3, 1.3, 2.5),
            center + Vector3.new(0, -0.2, -3),
            Color3.fromRGB(110, 190, 100), "Ball")

        for i = 1, 5 do
            makePart(model, "BackSpike" .. i,
                Vector3.new(0.8, 1.2, 0.8),
                center + Vector3.new(0, 1.2, (i - 3) * 0.8),
                Color3.fromRGB(55, 120, 65), "Wedge")
        end

        for i = 1, 4 do
            local x = i % 2 == 0 and 1.8 or -1.8
            local z = i <= 2 and -1.5 or 1.5

            makePart(model, "Leg" .. i,
                Vector3.new(1, 1.8, 1),
                center + Vector3.new(x, -1.4, z),
                Color3.fromRGB(70, 145, 80), "Ball")
        end

        face(model, center + Vector3.new(0, 0, -1))

    -- 6. CAPPUCCINO ASSASSINO
    elseif id == "CappuccinoAssassino" then
        body = makePart(
            model, "CupBody",
            Vector3.new(3.8, 4, 3.8),
            center + Vector3.new(0, -0.2, 0),
            Color3.fromRGB(190, 120, 75),
            "Cylinder"
        )

        makePart(model, "Saucer",
            Vector3.new(5.2, 0.35, 5.2),
            center + Vector3.new(0, -2.2, 0),
            white, "Cylinder")

        makePart(model, "CoffeeFoam",
            Vector3.new(3.3, 0.5, 3.3),
            center + Vector3.new(0, 1.85, 0),
            Color3.fromRGB(245, 220, 185), "Cylinder")

        makePart(model, "CupSleeve",
            Vector3.new(3.9, 1, 3.9),
            center + Vector3.new(0, -0.4, 0),
            Color3.fromRGB(135, 75, 50), "Cylinder")

        makePart(model, "Handle",
            Vector3.new(1.1, 1.7, 0.5),
            center + Vector3.new(2.2, 0.2, 0),
            gold, "Ball")

        face(model, center + Vector3.new(0, -0.1, 0))

    -- 7. TUNG TUNG TUNG SAHUR
    elseif id == "TungTungTungSahur" then
        body = makePart(
            model, "DrumBody",
            Vector3.new(3.8, 4.7, 3.8),
            center + Vector3.new(0, 0, 0),
            Color3.fromRGB(175, 105, 55),
            "Cylinder"
        )

        makePart(model, "DrumTop",
            Vector3.new(3.9, 0.25, 3.9),
            center + Vector3.new(0, 2.4, 0),
            Color3.fromRGB(230, 200, 145), "Cylinder")

        makePart(model, "LeftStick",
            Vector3.new(0.35, 4.5, 0.35),
            center + Vector3.new(-2, 1.8, -0.2),
            Color3.fromRGB(115, 65, 35), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(30)))

        makePart(model, "RightStick",
            Vector3.new(0.35, 4.5, 0.35),
            center + Vector3.new(2, 1.8, -0.2),
            Color3.fromRGB(115, 65, 35), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(-30)))

        face(model, center + Vector3.new(0, 0, -1.1))

    -- 8. TRIPPI TROPPI
    elseif id == "TrippiTroppi" then
        body = makePart(
            model, "ShrimpHead",
            Vector3.new(3.5, 3.2, 3.2),
            center + Vector3.new(0, 0.2, -1.6),
            Color3.fromRGB(245, 125, 145),
            "Ball"
        )

        for i = 1, 4 do
            local z = (i - 2) * 0.9 + 1.2
            local width = 3 - (i * 0.25)

            makePart(model, "ShrimpSegment" .. i,
                Vector3.new(width, 2.3, 1.5),
                center + Vector3.new(0, 0.1, z),
                Color3.fromRGB(235 - i * 12, 105, 140),
                "Ball"
            )
        end

        makePart(model, "ShrimpTail",
            Vector3.new(2.2, 1.8, 1.2),
            center + Vector3.new(0, 0.3, 4),
            Color3.fromRGB(220, 85, 130), "Wedge")

        makePart(model, "Antenna1",
            Vector3.new(0.25, 3, 0.25),
            center + Vector3.new(-0.8, 2.7, -1.8),
            Color3.fromRGB(180, 65, 105), "Cylinder")

        makePart(model, "Antenna2",
            Vector3.new(0.25, 3, 0.25),
            center + Vector3.new(0.8, 2.7, -1.8),
            Color3.fromRGB(180, 65, 105), "Cylinder")

        face(model, center + Vector3.new(0, 0.2, -1.6))

    else
        body = makePart(
            model, "DefaultBody",
            Vector3.new(4, 4, 4),
            center,
            data.Color or gold,
            "Ball"
        )

        face(model, center)
    end

    if not body then
        model:Destroy()
        return
    end

    body.Name = "MainBody"
    model.PrimaryPart = body

    -- Subtle colored display platform
    makePart(
        model,
        "DisplayAura",
        Vector3.new(6.5, 0.18, 6.5),
        slot.Position + Vector3.new(0, 0.65, 0),
        data.Color or gold,
        "Cylinder",
        Enum.Material.Neon
    ).Transparency = 0.55

    billboard(body, data)

    model:SetAttribute("BrainrotId", id)
    model:SetAttribute("BrainrotDisplayName", data.Name)
    model.Parent = slot
    return model
end

return Factory]==]

local function upsertSource(parent, name, className, code)
    local object = parent:FindFirstChild(name)

    if object then
        assert(
            object:IsA(className),
            object:GetFullName() .. " must be a " .. className
        )
    else
        object = Instance.new(className)
        object.Name = name
        object.Parent = parent
    end

    object.Source = code

    -- ModuleScripts do not have a Disabled property.
    if object:IsA("Script") or object:IsA("LocalScript") then
        object.Disabled = false
    end

    return object
end

assert(
    ServerScriptService:FindFirstChild("LuckyBrainrot_GardenService"),
    "Missing existing LuckyBrainrot_GardenService"
)
assert(
    ServerScriptService:FindFirstChild("LuckyBrainrot_RollService"),
    "Missing existing LuckyBrainrot_RollService"
)

upsertSource(ServerScriptService, "LuckyBrainrot_PlayerDataService", "Script", playerDataSource)
upsertSource(ServerScriptService, "LuckyBrainrot_ModelFactory", "ModuleScript", modelFactorySource)
upsertSource(ServerScriptService, "LuckyBrainrot_GardenRestoreService", "Script", restoreSource)

print("[LUCKY BRAINROT] TASK 15 HOTFIX INSTALLED")
print("Updated: PlayerDataService - clean snapshot load, no stale/free Brainrots")
print("Updated: ModelFactory - strict BrainrotId + model identity attributes")
print("Updated: GardenRestoreService - skips new profiles and verifies every restored ID")
print("Preserved: LuckyBrainrot_PlayerData_v1 DataStore and all saved player data")
