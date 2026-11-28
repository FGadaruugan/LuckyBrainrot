local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Store = DataStoreService:GetDataStore(
    "LuckyBrainrot_PlayerData_v1"
)

local loaded = {}
local saving = {}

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

local function getObjects(player)
    local stats = player:WaitForChild("leaderstats", 20)
    if not stats then return nil end

    local money = stats:WaitForChild("Money", 20)
    if not money then return nil end

    local inventory = player:WaitForChild("BrainrotInventory", 20)
    if not inventory then return nil end

    return money, inventory
end

local function applyData(player, data)
    local money, inventory = getObjects(player)
    if not money then
        return false
    end

    if type(data) == "table" then
        money.Value = math.max(0, tonumber(data.Money) or 0)

        local level = math.clamp(
            math.floor(tonumber(data.RollUpgradeLevel) or 0),
            0, 3
        )

        player:SetAttribute("RollUpgradeLevel", level)
        player:SetAttribute("RollLuckMultiplier", UpgradeLuck[level + 1])

        -- Restore permanent Collection unlocks.
        -- Backward compatibility: old saves did not contain this field,
        -- so every previously owned Brainrot is unlocked automatically.
        local discovered = data.DiscoveredBrainrots
        if type(discovered) == "table" then
            for id, isUnlocked in pairs(discovered) do
                if Meta[id] and isUnlocked == true then
                    player:SetAttribute("Collection_" .. id, true)
                end
            end
        elseif type(data.Brainrots) == "table" then
            for id, count in pairs(data.Brainrots) do
                if Meta[id] and (tonumber(count) or 0) > 0 then
                    player:SetAttribute("Collection_" .. id, true)
                end
            end
        end

        -- Restore inventory
        if type(data.Brainrots) == "table" then
            for id, count in pairs(data.Brainrots) do
                local meta = Meta[id]
                local amount = math.clamp(
                    math.floor(tonumber(count) or 0),
                    0,
                    1000000000
                )

                if meta and amount > 0 then
                    local item = inventory:FindFirstChild(id)

                    if not item then
                        item = Instance.new("IntValue")
                        item.Name = id
                        item.Parent = inventory
                    end

                    if item:IsA("IntValue") then
                        item.Value = amount
                        item:SetAttribute("DisplayName", meta.Name)
                        item:SetAttribute("Rarity", meta.Rarity)
                        item:SetAttribute("Odds", meta.Odds)
                        item:SetAttribute("MoneyPerSecond", meta.Money)
                        item:SetAttribute("Emoji", meta.Emoji)
                    end
                end
            end
        end
    end

    return true
end

local function loadPlayer(player)
    player:SetAttribute("DataLoaded", false)
    player:SetAttribute("DataLoadFailed", false)

    -- Let the existing game services create their folders first
    local money, inventory = getObjects(player)

    if not money then
        warn("[DATA] Player objects not ready:", player.Name)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        return
    end

    local key = "Player_" .. player.UserId

    local success, data = pcall(function()
        return Store:GetAsync(key)
    end)

    if not success then
        warn("[DATA] LOAD FAILED for", player.Name, data)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        return
    end

    if data ~= nil and type(data) ~= "table" then
        warn("[DATA] Invalid saved data for", player.Name)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        return
    end

    local applied = applyData(player, data)

    if not applied then
        warn("[DATA] APPLY FAILED:", player.Name)
        player:SetAttribute("DataLoadFailed", true)
        player:SetAttribute("DataLoaded", true)
        return
    end

    loaded[player.UserId] = true
    player:SetAttribute("DataLoaded", true)
    player:SetAttribute("DataLoadFailed", false)

    print("[DATA] Loaded:", player.Name)
end

local function collectBrainrots(player)
    local counts = {}

    -- Inventory Brainrots
    local inventory = player:FindFirstChild("BrainrotInventory")

    if inventory then
        for _, item in ipairs(inventory:GetChildren()) do
            if item:IsA("IntValue")
                and Meta[item.Name]
                and item.Value > 0 then

                counts[item.Name] = (counts[item.Name] or 0)
                    + item.Value
            end
        end
    end

    -- Also count Brainrots currently placed in the player's Garden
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

    for id in pairs(Meta) do
        local alreadyUnlocked =
            player:GetAttribute("Collection_" .. id) == true
        local currentlyOwned =
            (tonumber(ownedCounts[id]) or 0) > 0

        if alreadyUnlocked or currentlyOwned then
            discovered[id] = true
            player:SetAttribute("Collection_" .. id, true)
        end
    end

    return discovered
end

local function savePlayer(player)
    local userId = player.UserId

    if not loaded[userId] then
        warn("[DATA] Skipped save because data was not loaded:", player.Name)
        return false
    end

    -- Wait for an existing autosave/leave save instead of silently
    -- skipping this save request.
    local waitDeadline = os.clock() + 20

    while saving[userId] do
        if os.clock() >= waitDeadline then
            warn("[DATA] SAVE WAIT TIMEOUT:", player.Name)
            return false
        end

        task.wait(0.1)
    end

    -- The player may have failed loading or been cleaned up while waiting.
    if not loaded[userId] then
        warn("[DATA] Save cancelled; data is not loaded:", player.Name)
        return false
    end

    saving[userId] = true

    local money, inventory = getObjects(player)

    if not money then
        saving[userId] = nil
        return false
    end

    local level = math.clamp(
        math.floor(tonumber(player:GetAttribute("RollUpgradeLevel")) or 0),
        0, 3
    )

    local ownedCounts = collectBrainrots(player)
    local discoveredBrainrots =
        collectDiscoveredBrainrots(player, ownedCounts)

    local payload = {
        Version = 2,
        Money = math.max(0, money.Value),
        RollUpgradeLevel = level,
        Brainrots = ownedCounts,
        DiscoveredBrainrots = discoveredBrainrots,
        UpdatedAt = os.time()
    }

    local key = "Player_" .. userId

    local success, err = pcall(function()
        Store:UpdateAsync(key, function(oldData)
            return payload
        end)
    end)

    saving[userId] = nil

    if success then
        print("[DATA] Saved:", player.Name)
        return true
    else
        warn("[DATA] SAVE FAILED:", player.Name, err)
        return false
    end
end

-- PLAYER JOIN
Players.PlayerAdded:Connect(function(player)
    task.spawn(loadPlayer, player)
end)

-- PLAYER LEAVE
Players.PlayerRemoving:Connect(function(player)
    -- Garden service returns deployed Brainrots to Inventory first.
    task.wait(0.3)

    savePlayer(player)

    loaded[player.UserId] = nil
end)

-- Existing players
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(loadPlayer, player)
end

-- AUTO SAVE EVERY 60 SECONDS
task.spawn(function()
    while true do
        task.wait(60)

        for _, player in ipairs(Players:GetPlayers()) do
            if loaded[player.UserId] then
                task.spawn(savePlayer, player)
            end
        end
    end
end)

-- SERVER SHUTDOWN SAVE
game:BindToClose(function()
    local pending = 0

    for _, player in ipairs(Players:GetPlayers()) do
        if loaded[player.UserId] then
            pending += 1

            task.spawn(function()
                savePlayer(player)
                pending -= 1
            end)
        end
    end

    local start = os.clock()

    while pending > 0 and os.clock() - start < 25 do
        task.wait(0.1)
    end
end)

print("[LUCKY BRAINROT] PLAYER DATA SERVICE STARTED")