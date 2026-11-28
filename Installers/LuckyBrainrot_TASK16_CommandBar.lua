-- LUCKY BRAINROT TASK 16 INSTALLER
-- Run in Roblox Studio Edit mode Command Bar (not during Play).

local ServerScriptService = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")

local playerDataSource = [==[
-- LUCKY BRAINROT DATA SAVE V2
-- Reliable loading, retrying saves, dirty tracking and staggered autosaves.
-- Keeps the existing LuckyBrainrot_PlayerData_v1 DataStore for compatibility.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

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
local finalGardenSnapshots = {}

local MAX_RETRIES = 4
local AUTOSAVE_INTERVAL = 30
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

    table.insert(
        connections,
        player:GetAttributeChangedSignal("SavedGardenSlots"):Connect(function()
            markDirty(player)
        end)
    )

    for _, attributeName in ipairs({
        "DailyRewardLastClaimDay",
        "DailyRewardStreak",
        "DailyRewardTotalClaims"
    }) do
        table.insert(
            connections,
            player:GetAttributeChangedSignal(attributeName):Connect(function()
                markDirty(player)
            end)
        )
    end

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
        player:SetAttribute("SavedGardenSlots", "[]")
        player:SetAttribute("GardenRestoreComplete", false)
        player:SetAttribute("DailyRewardLastClaimDay", 0)
        player:SetAttribute("DailyRewardStreak", 0)
        player:SetAttribute("DailyRewardTotalClaims", 0)
        print("[DATA] NEW PROFILE: empty Money and Brainrot inventory:", player.Name)
        return true
    end

    if type(data) ~= "table" then
        return false
    end

    player:SetAttribute("DataWasNew", false)
    player:SetAttribute("DataProfileState", "EXISTING")
    player:SetAttribute("GardenRestoreComplete", false)

    local dailyData = type(data.DailyRewards) == "table" and data.DailyRewards or {}
    player:SetAttribute("DailyRewardLastClaimDay",
        math.max(0, math.floor(tonumber(dailyData.LastClaimDay) or 0)))
    player:SetAttribute("DailyRewardStreak",
        math.clamp(math.floor(tonumber(dailyData.Streak) or 0), 0, 7))
    player:SetAttribute("DailyRewardTotalClaims",
        math.max(0, math.floor(tonumber(dailyData.TotalClaims) or 0)))

    if type(data.GardenSlots) == "string" then
        player:SetAttribute("SavedGardenSlots", data.GardenSlots)
    else
        -- Legacy saves have no slot map; GardenRestore will do a balanced migration.
        player:SetAttribute("SavedGardenSlots", nil)
    end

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

local function buildGardenSlotsSnapshot(player)
    -- Only read the live Garden after restore has completed. During initial
    -- load the assigned Garden is still empty and must not erase saved slots.
    if player:GetAttribute("GardenRestoreComplete") == true then
        local root = workspace:FindFirstChild("LuckyBrainrot")
        local gardens = root and root:FindFirstChild("Gardens")

        if gardens then
            for _, garden in ipairs(gardens:GetChildren()) do
                if garden:GetAttribute("OwnerUserId") == player.UserId then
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

                    local layout = {}
                    for index, slot in ipairs(slots) do
                        local id = slot:GetAttribute("BrainrotId")
                        if slot:GetAttribute("Occupied") == true
                            and type(id) == "string"
                            and Meta[id] then
                            layout[index] = id
                        else
                            layout[index] = ""
                        end
                    end

                    local ok, encoded = pcall(function()
                        return HttpService:JSONEncode(layout)
                    end)

                    if ok then
                        if player:GetAttribute("SavedGardenSlots") ~= encoded then
                            player:SetAttribute("SavedGardenSlots", encoded)
                        end
                        return encoded
                    end
                end
            end
        end
    end

    local stored = player:GetAttribute("SavedGardenSlots")
    return type(stored) == "string" and stored or ""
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
        GardenSlots = finalGardenSnapshots[player.UserId] or buildGardenSlotsSnapshot(player),
        DailyRewards = {
            LastClaimDay = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardLastClaimDay")) or 0)),
            Streak = math.clamp(math.floor(tonumber(player:GetAttribute("DailyRewardStreak")) or 0), 0, 7),
            TotalClaims = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 0))
        },
        UpdatedAt = os.time()
    }
end

local function makeSignature(payload)
    local parts = {
        string.format("Money=%.2f", tonumber(payload.Money) or 0),
        "Level=" .. tostring(payload.RollUpgradeLevel or 0),
        "GardenSlots=" .. tostring(payload.GardenSlots or ""),
        "DailyLast=" .. tostring(payload.DailyRewards.LastClaimDay),
        "DailyStreak=" .. tostring(payload.DailyRewards.Streak),
        "DailyClaims=" .. tostring(payload.DailyRewards.TotalClaims)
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

local function getGardenLayoutStats(encoded)
    if type(encoded) ~= "string" or encoded == "" then
        return 0, 0
    end

    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(encoded)
    end)

    if not ok or type(decoded) ~= "table" then
        return 0, 0
    end

    local occupied = 0
    local total = #decoded

    for index = 1, total do
        local id = decoded[index]
        if type(id) == "string" and Meta[id] then
            occupied += 1
        end
    end

    return occupied, total
end

local function captureFinalGardenSnapshot(player)
    -- Capture while the assigned Garden is still available. If GardenService
    -- already released it, use the layout GardenService captured beforehand.
    local encoded = buildGardenSlotsSnapshot(player)

    if type(encoded) ~= "string" or encoded == "" then
        local stored = player:GetAttribute("SavedGardenSlots")
        if type(stored) == "string" and stored ~= "" then
            encoded = stored
        else
            encoded = "[]"
        end
    end

    local occupied, total = getGardenLayoutStats(encoded)
    finalGardenSnapshots[player.UserId] = encoded

    print(
        "[DATA] FINAL GARDEN SNAPSHOT:",
        player.Name,
        tostring(occupied) .. "/" .. tostring(total),
        encoded
    )

    return occupied, total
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

        if force and finalGardenSnapshots[userId] then
            local occupied, total = getGardenLayoutStats(payload.GardenSlots)
            local totalBrainrots = 0
            for _, count in pairs(payload.Brainrots) do
                totalBrainrots += math.max(0, tonumber(count) or 0)
            end
            print(
                "[DATA] FINAL SAVE PAYLOAD:",
                player.Name,
                "Money=" .. tostring(payload.Money),
                "Brainrots=" .. tostring(totalBrainrots),
                "Garden=" .. tostring(occupied) .. "/" .. tostring(total)
            )
        end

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
    finalGardenSnapshots[userId] = nil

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

    -- Set the state and freeze the Garden layout before the first yield.
    -- This works regardless of whether GardenService or PlayerDataService
    -- receives PlayerRemoving first.
    finalSaveStates[userId] = state
    local gardenOccupied, gardenTotal = captureFinalGardenSnapshot(player)

    print("[DATA] FINAL SAVE START:", player.Name, source)
    print(
        "[DATA] FINAL SAVE WILL WRITE GARDEN:",
        player.Name,
        tostring(gardenOccupied) .. "/" .. tostring(gardenTotal),
        "twice"
    )

    -- No artificial delay: the Garden snapshot is already frozen above.
    -- PlayerRemoving/BindToClose start the two writes immediately.
    print("[DATA] FINAL SAVE EXECUTING WITHOUT EXTRA WAIT:", player.Name)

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

local dailyRewardServiceSource = [==[
-- LUCKY BRAINROT TASK 16: DAILY REWARDS SERVICE
-- Server-authoritative 7-day reward cycle. State is saved in existing player profile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:FindFirstChild("LuckyBrainrotRemotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "LuckyBrainrotRemotes"
    remotes.Parent = ReplicatedStorage
end

local function getRemote(name)
    local remote = remotes:FindFirstChild(name)
    if remote and not remote:IsA("RemoteFunction") then
        remote:Destroy()
        remote = nil
    end
    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = name
        remote.Parent = remotes
    end
    return remote
end

local GetDailyRewards = getRemote("GetDailyRewards")
local ClaimDailyReward = getRemote("ClaimDailyReward")

local Brainrots = {
    NoobiniPizzanini = {Name = "Noobini Pizzanini", Rarity = "Common", Odds = 2, Money = 1, Emoji = "🍕"},
    LiriliLarila = {Name = "Lirili Larila", Rarity = "Uncommon", Odds = 4, Money = 3, Emoji = "🐘"},
    BrrBrrPatapim = {Name = "Brr Brr Patapim", Rarity = "Rare", Odds = 8, Money = 8, Emoji = "🌳"},
    TralaleroTralala = {Name = "Tralalero Tralala", Rarity = "Epic", Odds = 16, Money = 20, Emoji = "🦈"}
}

local Rewards = {
    {Kind = "Money", Amount = 250, Title = "$250", Description = "Starter cash", Emoji = "💵"},
    {Kind = "Brainrot", Id = "NoobiniPizzanini", Amount = 2, Title = "Noobini x2", Description = "2 Common Brainrots", Emoji = "🍕"},
    {Kind = "Money", Amount = 750, Title = "$750", Description = "Bonus cash", Emoji = "💰"},
    {Kind = "Brainrot", Id = "LiriliLarila", Amount = 1, Title = "Lirili Larila", Description = "1 Uncommon Brainrot", Emoji = "🐘"},
    {Kind = "Money", Amount = 1500, Title = "$1,500", Description = "Big cash reward", Emoji = "💎"},
    {Kind = "Brainrot", Id = "BrrBrrPatapim", Amount = 1, Title = "Brr Brr Patapim", Description = "1 Rare Brainrot", Emoji = "🌳"},
    {Kind = "Brainrot", Id = "TralaleroTralala", Amount = 1, BonusMoney = 3000, Title = "Tralalero + $3,000", Description = "Epic final reward", Emoji = "🦈"}
}

local claiming = {}
local lastRequest = {}
local REQUEST_COOLDOWN = 0.25

local function todayUtc()
    return math.floor(os.time() / 86400)
end

local function nextStreak(lastDay, oldStreak, today)
    if lastDay == today - 1 then
        return (oldStreak % 7) + 1
    end
    return 1
end

local function makeStatus(player, message, success)
    local today = todayUtc()
    local lastDay = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardLastClaimDay")) or 0))
    local storedStreak = math.clamp(math.floor(tonumber(player:GetAttribute("DailyRewardStreak")) or 0), 0, 7)
    local total = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 0))
    local claimed = lastDay >= today and lastDay > 0
    local activeStreak = (claimed or lastDay == today - 1) and storedStreak or 0
    local rewardDay = claimed and math.max(1, storedStreak) or nextStreak(lastDay, storedStreak, today)

    local cards = {}
    for day, reward in ipairs(Rewards) do
        local completed = activeStreak < 7 and day <= activeStreak
            or (claimed and day <= activeStreak)
        table.insert(cards, {
            Day = day,
            Title = reward.Title,
            Description = reward.Description,
            Emoji = reward.Emoji,
            Completed = completed,
            IsNext = day == rewardDay,
            ClaimedToday = claimed and day == storedStreak
        })
    end

    return {
        Ready = true,
        Success = success == true,
        Message = message or "",
        ClaimedToday = claimed,
        CanClaim = not claimed,
        Streak = activeStreak,
        NextRewardDay = rewardDay,
        TotalClaims = total,
        Rewards = cards
    }
end

local function getObjects(player)
    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")
    local inventory = player:FindFirstChild("BrainrotInventory")

    if not money or not (money:IsA("IntValue") or money:IsA("NumberValue")) then
        return nil, nil
    end
    if not inventory or not inventory:IsA("Folder") then
        return nil, nil
    end
    return money, inventory
end

local function giveBrainrot(player, inventory, id, amount)
    local meta = Brainrots[id]
    if not meta then return false end

    local item = inventory:FindFirstChild(id)
    if item and not item:IsA("IntValue") then
        item:Destroy()
        item = nil
    end
    if not item then
        item = Instance.new("IntValue")
        item.Name = id
        item.Value = 0
        item.Parent = inventory
    end

    item.Value += amount
    item:SetAttribute("DisplayName", meta.Name)
    item:SetAttribute("Rarity", meta.Rarity)
    item:SetAttribute("Odds", meta.Odds)
    item:SetAttribute("MoneyPerSecond", meta.Money)
    item:SetAttribute("Emoji", meta.Emoji)
    player:SetAttribute("Collection_" .. id, true)
    return true
end

GetDailyRewards.OnServerInvoke = function(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return {Ready = false, Success = false, Message = "Loading player data..."}
    end
    if player:GetAttribute("DataLoadFailed") == true then
        return {Ready = false, Success = false, Message = "Data load failed. Rejoin to protect your save."}
    end
    return makeStatus(player, "Daily rewards loaded.", true)
end

ClaimDailyReward.OnServerInvoke = function(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return {Success = false, Message = "Your data is still loading."}
    end
    if player:GetAttribute("DataLoadFailed") == true then
        return {Success = false, Message = "Data load failed. Claiming is disabled."}
    end

    local now = os.clock()
    local previous = lastRequest[player.UserId]
    if claiming[player.UserId] or (previous and now - previous < REQUEST_COOLDOWN) then
        return {Success = false, Message = "Please wait a moment."}
    end

    claiming[player.UserId] = true
    lastRequest[player.UserId] = now
    local function finish(result)
        claiming[player.UserId] = nil
        return result
    end

    local today = todayUtc()
    local lastDay = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardLastClaimDay")) or 0))
    local oldStreak = math.clamp(math.floor(tonumber(player:GetAttribute("DailyRewardStreak")) or 0), 0, 7)
    if lastDay >= today and lastDay > 0 then
        return finish(makeStatus(player, "You already claimed today's reward.", false))
    end

    local day = nextStreak(lastDay, oldStreak, today)
    local reward = Rewards[day]
    local money, inventory = getObjects(player)
    if not reward or not money then
        return finish({Success = false, Message = "Player data is not ready."})
    end

    -- No yielding between eligibility validation and applying the reward.
    player:SetAttribute("DailyRewardLastClaimDay", today)
    player:SetAttribute("DailyRewardStreak", day)
    player:SetAttribute("DailyRewardTotalClaims",
        math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 0)) + 1
    )

    if reward.Kind == "Money" then
        money.Value += reward.Amount
    elseif reward.Kind == "Brainrot" then
        if not giveBrainrot(player, inventory, reward.Id, reward.Amount) then
            player:SetAttribute("DailyRewardLastClaimDay", lastDay)
            player:SetAttribute("DailyRewardStreak", oldStreak)
            player:SetAttribute("DailyRewardTotalClaims",
                math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 1)) - 1
            )
            return finish({Success = false, Message = "Brainrot reward could not be granted."})
        end
    end
    if reward.BonusMoney then
        money.Value += reward.BonusMoney
    end

    print("[LUCKY DAILY]", player.Name, "DAY " .. tostring(day), reward.Title,
        "Total claims:", player:GetAttribute("DailyRewardTotalClaims"))
    return finish(makeStatus(player, "Claimed Day " .. tostring(day) .. ": " .. reward.Title, true))
end

Players.PlayerRemoving:Connect(function(player)
    claiming[player.UserId] = nil
    lastRequest[player.UserId] = nil
end)

print("[LUCKY BRAINROT] DAILY REWARDS TASK 16 READY")
]==]

local dailyRewardsClientSource = [==[
-- LUCKY BRAINROT TASK 16: DAILY REWARDS UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local gui = script.Parent
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local GetDailyRewards = remotes:WaitForChild("GetDailyRewards")
local ClaimDailyReward = remotes:WaitForChild("ClaimDailyReward")

gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 46

local C = {
    Panel = Color3.fromRGB(24, 35, 52),
    Header = Color3.fromRGB(36, 53, 75),
    Card = Color3.fromRGB(34, 49, 70),
    Done = Color3.fromRGB(31, 83, 66),
    Next = Color3.fromRGB(104, 76, 35),
    Text = Color3.fromRGB(245, 248, 255),
    Muted = Color3.fromRGB(185, 199, 218),
    Green = Color3.fromRGB(73, 190, 128),
    Orange = Color3.fromRGB(235, 157, 66),
    Red = Color3.fromRGB(184, 75, 75)
}

local function make(className, parent, props)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local function round(parent, radius)
    make("UICorner", parent, {CornerRadius = UDim.new(0, radius or 10)})
end
local function outline(parent, color, thickness)
    make("UIStroke", parent, {Color = color, Thickness = thickness or 1, Transparency = 0.18})
end

for _, name in ipairs({"DailyRewardsToggle", "DailyRewardsPanel"}) do
    local old = gui:FindFirstChild(name)
    if old then old:Destroy() end
end

local toggle = make("TextButton", gui, {
    Name = "DailyRewardsToggle",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -18, 0, 260),
    Size = UDim2.fromOffset(148, 42),
    BackgroundColor3 = Color3.fromRGB(190, 117, 42),
    BorderSizePixel = 0,
    Text = "🎁 DAILY REWARDS",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
    ZIndex = 30
})
round(toggle, 10)
outline(toggle, Color3.fromRGB(255, 205, 115), 1.5)

local panel = make("Frame", gui, {
    Name = "DailyRewardsPanel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(0.84, 0.82),
    BackgroundColor3 = C.Panel,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 40
})
round(panel, 16)
outline(panel, Color3.fromRGB(205, 145, 75), 2)
make("UISizeConstraint", panel, {MinSize = Vector2.new(320, 430), MaxSize = Vector2.new(700, 650)})

local header = make("Frame", panel, {
    Position = UDim2.fromOffset(12, 12),
    Size = UDim2.new(1, -24, 0, 72),
    BackgroundColor3 = C.Header,
    BorderSizePixel = 0,
    ZIndex = 41
})
round(header, 11)
make("TextLabel", header, {
    Position = UDim2.fromOffset(14, 8),
    Size = UDim2.new(1, -65, 0, 29),
    BackgroundTransparency = 1,
    Text = "DAILY REWARDS",
    TextColor3 = C.Text,
    TextSize = 21,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 42
})
make("TextLabel", header, {
    Position = UDim2.fromOffset(14, 39),
    Size = UDim2.new(1, -65, 0, 22),
    BackgroundTransparency = 1,
    Text = "COME BACK EVERY DAY FOR REWARDS",
    TextColor3 = C.Muted,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 42
})

local close = make("TextButton", header, {
    Name = "Close",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -7, 0, 8),
    Size = UDim2.fromOffset(34, 32),
    BackgroundColor3 = C.Red,
    BorderSizePixel = 0,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    Font = Enum.Font.GothamBlack,
    ZIndex = 43
})
round(close, 8)

local streak = make("TextLabel", panel, {
    Name = "Streak",
    Position = UDim2.new(0, 16, 0, 92),
    Size = UDim2.new(1, -32, 0, 24),
    BackgroundTransparency = 1,
    Text = "STREAK: 0/7  •  TOTAL CLAIMS: 0",
    TextColor3 = Color3.fromRGB(135, 230, 175),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 41
})
local status = make("TextLabel", panel, {
    Name = "Status",
    Position = UDim2.new(0, 16, 0, 116),
    Size = UDim2.new(1, -32, 0, 22),
    BackgroundTransparency = 1,
    Text = "Loading daily rewards...",
    TextColor3 = C.Muted,
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 41
})

local list = make("ScrollingFrame", panel, {
    Name = "RewardList",
    Position = UDim2.new(0, 12, 0, 145),
    Size = UDim2.new(1, -24, 1, -225),
    BackgroundColor3 = Color3.fromRGB(17, 26, 40),
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    ZIndex = 41
})
round(list, 10)
make("UIPadding", list, {
    PaddingTop = UDim.new(0, 9),
    PaddingBottom = UDim.new(0, 9),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9)
})
make("UIGridLayout", list, {
    CellSize = UDim2.new(0.5, -6, 0, 82),
    CellPadding = UDim2.fromOffset(8, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
    FillDirectionMaxCells = 2
})

local claim = make("TextButton", panel, {
    Name = "ClaimButton",
    Position = UDim2.new(0, 14, 1, -64),
    Size = UDim2.new(1, -28, 0, 48),
    BackgroundColor3 = C.Green,
    BorderSizePixel = 0,
    Text = "CLAIM REWARD",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 16,
    Font = Enum.Font.GothamBlack,
    AutoButtonColor = true,
    ZIndex = 42
})
round(claim, 10)
outline(claim, Color3.fromRGB(145, 255, 190), 1.5)

local busy = false
local current = nil

local function renderCards(result)
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    for _, reward in ipairs(result.Rewards or {}) do
        local done = reward.Completed == true
        local nextUp = reward.IsNext == true
        local card = make("Frame", list, {
            Name = "Day" .. tostring(reward.Day),
            BackgroundColor3 = done and C.Done or (nextUp and C.Next or C.Card),
            BorderSizePixel = 0,
            LayoutOrder = reward.Day,
            ZIndex = 42
        })
        round(card, 9)
        outline(card, done and C.Green or (nextUp and C.Orange or Color3.fromRGB(83, 106, 135)), nextUp and 1.8 or 1)
        make("TextLabel", card, {
            Position = UDim2.fromOffset(8, 6),
            Size = UDim2.fromOffset(35, 27),
            BackgroundTransparency = 1,
            Text = reward.Emoji or "🎁",
            TextSize = 22,
            Font = Enum.Font.GothamBold,
            ZIndex = 43
        })
        make("TextLabel", card, {
            Position = UDim2.fromOffset(45, 7),
            Size = UDim2.new(1, -53, 0, 19),
            BackgroundTransparency = 1,
            Text = "DAY " .. tostring(reward.Day) .. (done and "  ✓" or (nextUp and "  • NEXT" or "")),
            TextColor3 = done and Color3.fromRGB(145, 245, 185) or (nextUp and Color3.fromRGB(255, 210, 125) or C.Muted),
            TextSize = 11,
            Font = Enum.Font.GothamBlack,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 43
        })
        make("TextLabel", card, {
            Position = UDim2.fromOffset(45, 27),
            Size = UDim2.new(1, -52, 0, 23),
            BackgroundTransparency = 1,
            Text = tostring(reward.Title or "Reward"),
            TextColor3 = C.Text,
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 43
        })
        make("TextLabel", card, {
            Position = UDim2.fromOffset(45, 51),
            Size = UDim2.new(1, -52, 0, 19),
            BackgroundTransparency = 1,
            Text = tostring(reward.Description or ""),
            TextColor3 = C.Muted,
            TextSize = 10,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 43
        })
    end
end

local function render(result)
    current = result
    streak.Text = string.format("STREAK: %d/7  •  TOTAL CLAIMS: %d",
        tonumber(result.Streak) or 0, tonumber(result.TotalClaims) or 0)

    if result.ClaimedToday then
        status.Text = "TODAY'S REWARD CLAIMED. COME BACK TOMORROW!"
        status.TextColor3 = C.Green
        claim.Text = "ALREADY CLAIMED TODAY"
        claim.BackgroundColor3 = Color3.fromRGB(75, 94, 112)
        claim.Active = false
        claim.AutoButtonColor = false
    elseif result.CanClaim then
        status.Text = "YOUR DAY " .. tostring(result.NextRewardDay) .. " REWARD IS READY!"
        status.TextColor3 = C.Orange
        claim.Text = "CLAIM DAY " .. tostring(result.NextRewardDay)
        claim.BackgroundColor3 = C.Green
        claim.Active = true
        claim.AutoButtonColor = true
    else
        status.Text = tostring(result.Message or "Unavailable.")
        status.TextColor3 = C.Muted
        claim.Text = "UNAVAILABLE"
        claim.Active = false
        claim.AutoButtonColor = false
    end
    renderCards(result)
end

local function refresh()
    current = nil
    status.Text = "Loading daily rewards..."
    local ok, result = pcall(function() return GetDailyRewards:InvokeServer() end)
    if not ok or type(result) ~= "table" then
        status.Text = "Could not load rewards. Try again."
        status.TextColor3 = Color3.fromRGB(255, 135, 125)
        claim.Active = false
        return
    end
    if result.Ready ~= true then
        status.Text = tostring(result.Message or "Data is loading...")
        status.TextColor3 = C.Muted
        claim.Active = false
        claim.Text = "PLEASE WAIT"
        return
    end
    render(result)
end

toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
    if panel.Visible then refresh() end
end)
close.Activated:Connect(function() panel.Visible = false end)

claim.Activated:Connect(function()
    if busy or not current or not current.CanClaim then return end
    busy = true
    claim.Active = false
    claim.Text = "CLAIMING..."
    local ok, result = pcall(function() return ClaimDailyReward:InvokeServer() end)
    if ok and type(result) == "table" then
        status.Text = tostring(result.Message or "Reward updated.")
        status.TextColor3 = result.Success and C.Green or Color3.fromRGB(255, 155, 130)
    else
        status.Text = "SERVER ERROR. PLEASE TRY AGAIN."
        status.TextColor3 = Color3.fromRGB(255, 130, 120)
    end
    refresh()
    busy = false
end)

player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
    if panel.Visible then refresh() end
end)

print("[LUCKY BRAINROT] DAILY REWARDS UI TASK 16 READY")
]==]

local function upsertSource(parent, name, className, code)
    local object = parent:FindFirstChild(name)
    if object then
        assert(object:IsA(className), object:GetFullName() .. " must be a " .. className)
    else
        object = Instance.new(className)
        object.Name = name
        object.Parent = parent
    end

    object.Source = code
    if object:IsA("Script") or object:IsA("LocalScript") then
        object.Disabled = false
    end
    return object
end

local function upsertGui(parent, name)
    local gui = parent:FindFirstChild(name)
    if gui then
        assert(gui:IsA("ScreenGui"), gui:GetFullName() .. " must be a ScreenGui")
    else
        gui = Instance.new("ScreenGui")
        gui.Name = name
        gui.Parent = parent
    end

    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 46
    return gui
end

assert(ServerScriptService:FindFirstChild("LuckyBrainrot_PlayerDataService"),
    "Missing existing LuckyBrainrot_PlayerDataService")
assert(ServerScriptService:FindFirstChild("LuckyBrainrot_RollService"),
    "Missing existing LuckyBrainrot_RollService")
assert(StarterGui:FindFirstChild("LuckyBrainrot_CollectionGui"),
    "Missing existing LuckyBrainrot_CollectionGui")

upsertSource(
    ServerScriptService,
    "LuckyBrainrot_PlayerDataService",
    "Script",
    playerDataSource
)

upsertSource(
    ServerScriptService,
    "LuckyBrainrot_DailyRewardService",
    "Script",
    dailyRewardServiceSource
)

local dailyGui = upsertGui(StarterGui, "LuckyBrainrot_DailyRewardsGui")
upsertSource(
    dailyGui,
    "DailyRewardsClient",
    "LocalScript",
    dailyRewardsClientSource
)

print("[LUCKY BRAINROT] TASK 16 INSTALLED")
print("Updated: PlayerDataService - DailyRewards saved in existing player profile")
print("Added: DailyRewardService - UTC daily claim + server validation")
print("Added: DailyRewards UI - seven-day reward calendar")
print("Rewards: Money + Brainrots")
print("Security: one claim per UTC day; missed-day streak resets")
print("Preserved: LuckyBrainrot_PlayerData_v1 and existing player data")
