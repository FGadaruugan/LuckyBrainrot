-- LUCKY BRAINROT TASK 13 INSTALLER
-- Run in Roblox Studio Command Bar while NOT in Play mode.
-- Updates existing source objects and safely creates the Collection GUI.

local ServerScriptService = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")

local function upsertSource(parent, name, className, source)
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

    object.Source = source
    object.Disabled = false
    return object
end

-- Extend the existing DataStore payload without changing the DataStore name.
upsertSource(
    ServerScriptService,
    "LuckyBrainrot_PlayerDataService",
    "Script",
    [==[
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
]==]
)

-- Mark every successful roll as a permanent Collection discovery.
upsertSource(
    ServerScriptService,
    "LuckyBrainrot_RollService",
    "Script",
    [==[
-- LUCKY BRAINROT ROLL SERVER

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local remotes = RS:WaitForChild("LuckyBrainrotRemotes")
local RollRemote = remotes:WaitForChild("RollBrainrot")
local UpgradeRemote = remotes:WaitForChild("UpgradeRoll")
local DataRemote = remotes:WaitForChild("GetRollData")

local rng = Random.new()
local lastRoll = {}
local ROLL_COOLDOWN = 5

local function isPlayerDataReady(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return false, "YOUR DATA IS STILL LOADING. PLEASE WAIT."
    end

    if player:GetAttribute("DataLoadFailed") == true then
        return false, "DATA LOAD FAILED. REJOIN TO PROTECT YOUR SAVE."
    end

    return true
end

local Brainrots = {
    {
        Id = "NoobiniPizzanini",
        Name = "Noobini Pizzanini",
        Emoji = "🍕",
        Rarity = "Common",
        Odds = 2,
        MoneyPerSecond = 1
    },
    {
        Id = "LiriliLarila",
        Name = "Lirili Larila",
        Emoji = "🐘",
        Rarity = "Uncommon",
        Odds = 4,
        MoneyPerSecond = 3
    },
    {
        Id = "BrrBrrPatapim",
        Name = "Brr Brr Patapim",
        Emoji = "🌳",
        Rarity = "Rare",
        Odds = 8,
        MoneyPerSecond = 8
    },
    {
        Id = "TralaleroTralala",
        Name = "Tralalero Tralala",
        Emoji = "🦈",
        Rarity = "Epic",
        Odds = 16,
        MoneyPerSecond = 20
    },
    {
        Id = "BombardiroCrocodilo",
        Name = "Bombardiro Crocodilo",
        Emoji = "🐊",
        Rarity = "Legendary",
        Odds = 32,
        MoneyPerSecond = 60
    },
    {
        Id = "CappuccinoAssassino",
        Name = "Cappuccino Assassino",
        Emoji = "☕",
        Rarity = "Mythic",
        Odds = 64,
        MoneyPerSecond = 200
    },
    {
        Id = "TungTungTungSahur",
        Name = "Tung Tung Tung Sahur",
        Emoji = "🥁",
        Rarity = "Secret",
        Odds = 128,
        MoneyPerSecond = 750
    },
    {
        Id = "TrippiTroppi",
        Name = "Trippi Troppi",
        Emoji = "🦐",
        Rarity = "Celestial",
        Odds = 256,
        MoneyPerSecond = 2500
    }
}

local UpgradeCosts = {5000, 100000, 2000000}
local LuckLevels = {1, 2, 5, 10}

-- PLAYER DATA
local function setupPlayer(player)
    local leaderstats = player:FindFirstChild("leaderstats")

    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end

    local money = leaderstats:FindFirstChild("Money")

    if money and not (money:IsA("IntValue") or money:IsA("NumberValue")) then
        money:Destroy()
        money = nil
    end

    if not money then
        money = Instance.new("NumberValue")
        money.Name = "Money"
        money.Value = 0
        money.Parent = leaderstats
    end

    local inventory = player:FindFirstChild("BrainrotInventory")

    if not inventory then
        inventory = Instance.new("Folder")
        inventory.Name = "BrainrotInventory"
        inventory.Parent = player
    end

    if player:GetAttribute("RollUpgradeLevel") == nil then
        player:SetAttribute("RollUpgradeLevel", 0)
    end

    local level = math.clamp(
        player:GetAttribute("RollUpgradeLevel"), 0, 3
    )

    player:SetAttribute("RollUpgradeLevel", level)
    player:SetAttribute("RollLuckMultiplier", LuckLevels[level + 1])
end

local function getMoney(player)
    local stats = player:FindFirstChild("leaderstats")
    return stats and stats:FindFirstChild("Money")
end

local function getInventory(player)
    local inventory = player:FindFirstChild("BrainrotInventory")

    if not inventory then
        inventory = Instance.new("Folder")
        inventory.Name = "BrainrotInventory"
        inventory.Parent = player
    end

    return inventory
end

local function getPlayerData(player)
    local level = player:GetAttribute("RollUpgradeLevel") or 0
    level = math.clamp(level, 0, 3)

    local money = getMoney(player)
    local inventory = getInventory(player)

    local items = {}

    for _, brainrot in ipairs(Brainrots) do
        local value = inventory:FindFirstChild(brainrot.Id)

        if value and value:IsA("IntValue") and value.Value > 0 then
            table.insert(items, {
                Name = brainrot.Name,
                Emoji = brainrot.Emoji,
                Count = value.Value,
                Rarity = brainrot.Rarity,
                MoneyPerSecond = brainrot.MoneyPerSecond
            })
        end
    end

    return {
        Money = money and money.Value or 0,
        UpgradeLevel = level,
        Luck = LuckLevels[level + 1],
        NextUpgradeCost = UpgradeCosts[level + 1],
        IsMax = level >= 3,
        Inventory = items
    }
end

-- WEIGHTED RNG
-- Luck increases the relative weight of higher rarities.
local function chooseBrainrot(luck)
    local weights = {}
    local totalWeight = 0

    for index, brainrot in ipairs(Brainrots) do
        local tier = index - 1

        local weight =
            (1 / brainrot.Odds)
            * (luck ^ (tier * 0.14))

        weights[index] = weight
        totalWeight += weight
    end

    local roll = rng:NextNumber(0, totalWeight)

    for index, weight in ipairs(weights) do
        roll -= weight

        if roll <= 0 then
            return Brainrots[index]
        end
    end

    return Brainrots[1]
end

-- GET DATA
DataRemote.OnServerInvoke = function(player)
    local ready, reason = isPlayerDataReady(player)

    if not ready then
        return {
            Ready = false,
            Message = reason
        }
    end

    local data = getPlayerData(player)
    data.Ready = true
    return data
end

-- ROLL
RollRemote.OnServerInvoke = function(player)
    local ready, reason = isPlayerDataReady(player)

    if not ready then
        return {
            Success = false,
            Message = reason
        }
    end

    setupPlayer(player)

    local now = os.clock()

    if lastRoll[player.UserId]
        and now - lastRoll[player.UserId] < ROLL_COOLDOWN then

        local remaining = ROLL_COOLDOWN - (now - lastRoll[player.UserId])

        return {
            Success = false,
            Message = string.format("PLEASE WAIT %.1f SECONDS.", remaining)
        }
    end

    lastRoll[player.UserId] = now

    local level = player:GetAttribute("RollUpgradeLevel") or 0
    local luck = LuckLevels[level + 1]

    local brainrot = chooseBrainrot(luck)
    local inventory = getInventory(player)

    local item = inventory:FindFirstChild(brainrot.Id)

    if not item then
        item = Instance.new("IntValue")
        item.Name = brainrot.Id
        item.Value = 0

        item:SetAttribute("DisplayName", brainrot.Name)
        item:SetAttribute("Rarity", brainrot.Rarity)
        item:SetAttribute("Odds", brainrot.Odds)
        item:SetAttribute("MoneyPerSecond", brainrot.MoneyPerSecond)
        item:SetAttribute("Emoji", brainrot.Emoji)

        item.Parent = inventory
    end

    -- Permanently unlock this Brainrot in the Collection Book.
    player:SetAttribute("Collection_" .. brainrot.Id, true)

    item.Value += 1

    print(
        "[LUCKY ROLL]",
        player.Name,
        brainrot.Name,
        "1 in",
        brainrot.Odds
    )

    return {
        Success = true,
        Brainrot = {
            Name = brainrot.Name,
            Emoji = brainrot.Emoji,
            Rarity = brainrot.Rarity,
            Odds = brainrot.Odds,
            MoneyPerSecond = brainrot.MoneyPerSecond
        },
        Data = getPlayerData(player)
    }
end

-- UPGRADE
UpgradeRemote.OnServerInvoke = function(player)
    local ready, reason = isPlayerDataReady(player)

    if not ready then
        return {
            Success = false,
            Message = reason
        }
    end

    setupPlayer(player)

    local level = player:GetAttribute("RollUpgradeLevel") or 0

    if level >= 3 then
        return {
            Success = false,
            Message = "ROLL IS MAX LEVEL!",
            Data = getPlayerData(player)
        }
    end

    local cost = UpgradeCosts[level + 1]
    local money = getMoney(player)

    if not money or money.Value < cost then
        return {
            Success = false,
            Message = "NOT ENOUGH MONEY!",
            Data = getPlayerData(player)
        }
    end

    money.Value -= cost

    level += 1

    player:SetAttribute("RollUpgradeLevel", level)
    player:SetAttribute("RollLuckMultiplier", LuckLevels[level + 1])

    print(
        "[LUCKY UPGRADE]",
        player.Name,
        "Level:",
        level,
        "Luck:",
        LuckLevels[level + 1]
    )

    return {
        Success = true,
        Message = "LUCK UPGRADED!",
        Data = getPlayerData(player)
    }
end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)
    lastRoll[player.UserId] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(setupPlayer, player)
end

print("[LUCKY BRAINROT] ROLL SERVICE STARTED")

]==]
)

-- Server-authoritative Collection query.
upsertSource(
    ServerScriptService,
    "LuckyBrainrot_CollectionService",
    "Script",
    [==[
-- LUCKY BRAINROT TASK 13: COLLECTION SERVICE
-- Provides permanent unlock state and currently owned counts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")

local CollectionRemote = remotes:FindFirstChild("GetCollectionData")
if not CollectionRemote then
    CollectionRemote = Instance.new("RemoteFunction")
    CollectionRemote.Name = "GetCollectionData"
    CollectionRemote.Parent = remotes
end

assert(
    CollectionRemote:IsA("RemoteFunction"),
    "LuckyBrainrotRemotes.GetCollectionData must be a RemoteFunction"
)

local Brainrots = {
    {
        Id = "NoobiniPizzanini",
        Name = "Noobini Pizzanini",
        Emoji = "🍕",
        Rarity = "Common",
        Odds = 2,
        MoneyPerSecond = 1
    },
    {
        Id = "LiriliLarila",
        Name = "Lirili Larila",
        Emoji = "🐘",
        Rarity = "Uncommon",
        Odds = 4,
        MoneyPerSecond = 3
    },
    {
        Id = "BrrBrrPatapim",
        Name = "Brr Brr Patapim",
        Emoji = "🌳",
        Rarity = "Rare",
        Odds = 8,
        MoneyPerSecond = 8
    },
    {
        Id = "TralaleroTralala",
        Name = "Tralalero Tralala",
        Emoji = "🦈",
        Rarity = "Epic",
        Odds = 16,
        MoneyPerSecond = 20
    },
    {
        Id = "BombardiroCrocodilo",
        Name = "Bombardiro Crocodilo",
        Emoji = "🐊",
        Rarity = "Legendary",
        Odds = 32,
        MoneyPerSecond = 60
    },
    {
        Id = "CappuccinoAssassino",
        Name = "Cappuccino Assassino",
        Emoji = "☕",
        Rarity = "Mythic",
        Odds = 64,
        MoneyPerSecond = 200
    },
    {
        Id = "TungTungTungSahur",
        Name = "Tung Tung Tung Sahur",
        Emoji = "🥁",
        Rarity = "Secret",
        Odds = 128,
        MoneyPerSecond = 750
    },
    {
        Id = "TrippiTroppi",
        Name = "Trippi Troppi",
        Emoji = "🦐",
        Rarity = "Celestial",
        Odds = 256,
        MoneyPerSecond = 2500
    }
}

local lastRequest = {}
local REQUEST_COOLDOWN = 0.35

local function countOwned(player, id)
    local total = 0

    local inventory = player:FindFirstChild("BrainrotInventory")
    local item = inventory and inventory:FindFirstChild(id)

    if item and item:IsA("IntValue") then
        total += math.max(0, item.Value)
    end

    local root = workspace:FindFirstChild("LuckyBrainrot")
    local gardens = root and root:FindFirstChild("Gardens")

    if gardens then
        for _, garden in ipairs(gardens:GetChildren()) do
            if garden:GetAttribute("OwnerUserId") == player.UserId then
                for _, slot in ipairs(garden:GetChildren()) do
                    if slot.Name:match("^Slot%d+$")
                        and slot:GetAttribute("Occupied") == true
                        and slot:GetAttribute("BrainrotId") == id then
                        total += 1
                    end
                end
            end
        end
    end

    return total
end

CollectionRemote.OnServerInvoke = function(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return {
            Ready = false,
            Message = "YOUR DATA IS STILL LOADING."
        }
    end

    if player:GetAttribute("DataLoadFailed") == true then
        return {
            Ready = false,
            Message = "DATA LOAD FAILED. PLEASE REJOIN."
        }
    end

    local now = os.clock()
    local previous = lastRequest[player.UserId]

    if previous and now - previous < REQUEST_COOLDOWN then
        return {
            Ready = false,
            Message = "PLEASE WAIT A MOMENT."
        }
    end

    lastRequest[player.UserId] = now

    local items = {}
    local unlockedCount = 0
    local bestRarity = "NONE"

    for _, brainrot in ipairs(Brainrots) do
        local owned = countOwned(player, brainrot.Id)

        -- Older saves and currently owned Brainrots are safely backfilled.
        if owned > 0 then
            player:SetAttribute("Collection_" .. brainrot.Id, true)
        end

        local unlocked =
            player:GetAttribute("Collection_" .. brainrot.Id) == true

        if unlocked then
            unlockedCount += 1
            bestRarity = brainrot.Rarity
        end

        table.insert(items, {
            Id = brainrot.Id,
            Name = brainrot.Name,
            Emoji = brainrot.Emoji,
            Rarity = brainrot.Rarity,
            Odds = brainrot.Odds,
            MoneyPerSecond = brainrot.MoneyPerSecond,
            Unlocked = unlocked,
            Owned = owned
        })
    end

    return {
        Ready = true,
        Items = items,
        Unlocked = unlockedCount,
        Total = #Brainrots,
        BestRarity = bestRarity
    }
end

Players.PlayerRemoving:Connect(function(player)
    lastRequest[player.UserId] = nil
end)

print("[LUCKY BRAINROT] COLLECTION SERVICE TASK 13 READY")
]==]
)

-- Create or update the Collection GUI without duplicating it.
local collectionGui = StarterGui:FindFirstChild("LuckyBrainrot_CollectionGui")

if not collectionGui then
    collectionGui = Instance.new("ScreenGui")
    collectionGui.Name = "LuckyBrainrot_CollectionGui"
    collectionGui.Parent = StarterGui
end

assert(
    collectionGui:IsA("ScreenGui"),
    "StarterGui.LuckyBrainrot_CollectionGui must be a ScreenGui"
)

collectionGui.ResetOnSpawn = false
collectionGui.IgnoreGuiInset = true
collectionGui.DisplayOrder = 45

upsertSource(
    collectionGui,
    "CollectionClient",
    "LocalScript",
    [==[
-- LUCKY BRAINROT TASK 13: COLLECTION BOOK UI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local CollectionRemote = remotes:WaitForChild("GetCollectionData")

local gui = script.Parent
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 45

local rarityColors = {
    Common = Color3.fromRGB(170, 180, 195),
    Uncommon = Color3.fromRGB(95, 205, 130),
    Rare = Color3.fromRGB(85, 165, 255),
    Epic = Color3.fromRGB(175, 105, 255),
    Legendary = Color3.fromRGB(255, 180, 70),
    Mythic = Color3.fromRGB(255, 95, 145),
    Secret = Color3.fromRGB(225, 90, 240),
    Celestial = Color3.fromRGB(255, 220, 90)
}

local function formatMoney(value)
    value = tonumber(value) or 0
    if value >= 1e9 then
        return string.format("$%.2fB", value / 1e9)
    elseif value >= 1e6 then
        return string.format("$%.2fM", value / 1e6)
    elseif value >= 1e3 then
        return string.format("$%.2fK", value / 1e3)
    end
    return "$" .. string.format("%.0f", value)
end

local function make(className, parent, properties)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function addCorner(parent, radius)
    make("UICorner", parent, {
        CornerRadius = UDim.new(0, radius or 10)
    })
end

local toggle = make("TextButton", gui, {
    Name = "CollectionToggle",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -18, 0, 205),
    Size = UDim2.fromOffset(148, 42),
    BackgroundColor3 = Color3.fromRGB(48, 95, 155),
    BorderSizePixel = 0,
    Text = "📖 COLLECTION",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
    ZIndex = 20
})
addCorner(toggle, 10)
make("UIStroke", toggle, {
    Color = Color3.fromRGB(125, 185, 255),
    Thickness = 1.5,
    Transparency = 0.1
})

local panel = make("Frame", gui, {
    Name = "CollectionPanel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.52),
    Size = UDim2.new(0.84, 0, 0.78, 0),
    BackgroundColor3 = Color3.fromRGB(24, 34, 50),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 10
})
addCorner(panel, 16)
make("UISizeConstraint", panel, {
    MinSize = Vector2.new(300, 320),
    MaxSize = Vector2.new(690, 560)
})
make("UIStroke", panel, {
    Color = Color3.fromRGB(90, 135, 195),
    Thickness = 2,
    Transparency = 0.12
})

local header = make("Frame", panel, {
    Name = "Header",
    Position = UDim2.fromOffset(12, 10),
    Size = UDim2.new(1, -24, 0, 82),
    BackgroundColor3 = Color3.fromRGB(34, 49, 70),
    BorderSizePixel = 0,
    ZIndex = 11
})
addCorner(header, 11)

make("TextLabel", header, {
    Name = "Title",
    Position = UDim2.fromOffset(14, 7),
    Size = UDim2.new(1, -70, 0, 27),
    BackgroundTransparency = 1,
    Text = "BRAINROT COLLECTION",
    TextColor3 = Color3.fromRGB(245, 248, 255),
    TextSize = 19,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12
})

local progress = make("TextLabel", header, {
    Name = "Progress",
    Position = UDim2.fromOffset(14, 39),
    Size = UDim2.new(0.55, -14, 0, 25),
    BackgroundTransparency = 1,
    Text = "COLLECTED: --/8",
    TextColor3 = Color3.fromRGB(120, 225, 165),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12
})

local best = make("TextLabel", header, {
    Name = "BestRarity",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -48, 0, 41),
    Size = UDim2.new(0.42, 0, 0, 22),
    BackgroundTransparency = 1,
    Text = "BEST: NONE",
    TextColor3 = Color3.fromRGB(220, 225, 240),
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 12
})

local close = make("TextButton", header, {
    Name = "Close",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -7, 0, 7),
    Size = UDim2.fromOffset(32, 30),
    BackgroundColor3 = Color3.fromRGB(175, 75, 75),
    BorderSizePixel = 0,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 14,
    Font = Enum.Font.GothamBlack,
    ZIndex = 13
})
addCorner(close, 8)

local status = make("TextLabel", panel, {
    Name = "Status",
    Position = UDim2.new(0, 14, 0, 100),
    Size = UDim2.new(1, -28, 0, 22),
    BackgroundTransparency = 1,
    Text = "Loading collection...",
    TextColor3 = Color3.fromRGB(190, 205, 225),
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 11
})

local list = make("ScrollingFrame", panel, {
    Name = "CollectionList",
    Position = UDim2.new(0, 12, 0, 128),
    Size = UDim2.new(1, -24, 1, -140),
    BackgroundColor3 = Color3.fromRGB(18, 27, 41),
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 11
})
addCorner(list, 10)
make("UIPadding", list, {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8)
})

local grid = make("UIGridLayout", list, {
    SortOrder = Enum.SortOrder.LayoutOrder,
    CellPadding = UDim2.fromOffset(8, 8),
    CellSize = UDim2.new(0.5, -6, 0, 116)
})

local function clearCards()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("Frame") and child.Name:match("^CollectionCard_") then
            child:Destroy()
        end
    end
end

local function makeCard(item, index)
    local unlocked = item.Unlocked == true
    local rarityColor = rarityColors[item.Rarity] or rarityColors.Common

    local card = make("Frame", list, {
        Name = "CollectionCard_" .. tostring(item.Id),
        LayoutOrder = index,
        BackgroundColor3 = unlocked
            and Color3.fromRGB(38, 58, 77)
            or Color3.fromRGB(34, 39, 49),
        BorderSizePixel = 0,
        ZIndex = 12
    })
    addCorner(card, 10)

    make("UIStroke", card, {
        Color = unlocked and rarityColor or Color3.fromRGB(85, 95, 110),
        Thickness = unlocked and 1.5 or 1,
        Transparency = unlocked and 0.18 or 0.55
    })

    local icon = make("TextLabel", card, {
        Name = "Icon",
        Position = UDim2.fromOffset(9, 7),
        Size = UDim2.fromOffset(38, 38),
        BackgroundColor3 = unlocked
            and Color3.fromRGB(55, 75, 95)
            or Color3.fromRGB(49, 52, 60),
        BorderSizePixel = 0,
        Text = unlocked and tostring(item.Emoji) or "🔒",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 22,
        Font = Enum.Font.GothamBold,
        ZIndex = 13
    })
    addCorner(icon, 8)

    make("TextLabel", card, {
        Name = "Name",
        Position = UDim2.fromOffset(54, 7),
        Size = UDim2.new(1, -62, 0, 36),
        BackgroundTransparency = 1,
        Text = unlocked and tostring(item.Name) or "???",
        TextColor3 = unlocked and Color3.fromRGB(245, 248, 255)
            or Color3.fromRGB(145, 153, 165),
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13
    })

    local rarityText = unlocked and string.upper(tostring(item.Rarity)) or "NOT DISCOVERED"
    make("TextLabel", card, {
        Name = "Rarity",
        Position = UDim2.new(0, 10, 0, 50),
        Size = UDim2.new(1, -20, 0, 18),
        BackgroundTransparency = 1,
        Text = rarityText,
        TextColor3 = unlocked and rarityColor or Color3.fromRGB(145, 153, 165),
        TextSize = 10,
        Font = Enum.Font.GothamBlack,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13
    })

    local details
    if unlocked then
        details = string.format(
            "1 in %s  •  %s/s  •  Owned: %d",
            tostring(item.Odds),
            formatMoney(item.MoneyPerSecond),
            tonumber(item.Owned) or 0
        )
    else
        details = "Roll to discover this Brainrot"
    end

    make("TextLabel", card, {
        Name = "Details",
        Position = UDim2.new(0, 10, 0, 72),
        Size = UDim2.new(1, -20, 0, 34),
        BackgroundTransparency = 1,
        Text = details,
        TextColor3 = Color3.fromRGB(205, 215, 230),
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13
    })
end

local busy = false
local function refresh()
    if busy then return end
    busy = true
    status.Text = "Loading collection..."

    local ok, response = pcall(function()
        return CollectionRemote:InvokeServer()
    end)

    busy = false

    if not ok or type(response) ~= "table" then
        status.Text = "Could not load collection. Try again."
        status.TextColor3 = Color3.fromRGB(255, 135, 125)
        return
    end

    if response.Ready ~= true then
        status.Text = tostring(response.Message or "Collection is not ready.")
        status.TextColor3 = Color3.fromRGB(255, 205, 125)
        return
    end

    clearCards()
    local items = response.Items or {}

    for index, item in ipairs(items) do
        makeCard(item, index)
    end

    progress.Text = string.format(
        "COLLECTED: %d/%d",
        tonumber(response.Unlocked) or 0,
        tonumber(response.Total) or 8
    )
    best.Text = "BEST: " .. string.upper(tostring(response.BestRarity or "NONE"))
    status.Text = "Discover all 8 Brainrots!"
    status.TextColor3 = Color3.fromRGB(190, 205, 225)
end

toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
    if panel.Visible then
        refresh()
    end
end)

player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
    if panel.Visible and player:GetAttribute("DataLoaded") == true then
        task.delay(0.2, refresh)
    end
end)

close.Activated:Connect(function()
    panel.Visible = false
end)

for _, id in ipairs({
    "NoobiniPizzanini",
    "LiriliLarila",
    "BrrBrrPatapim",
    "TralaleroTralala",
    "BombardiroCrocodilo",
    "CappuccinoAssassino",
    "TungTungTungSahur",
    "TrippiTroppi"
}) do
    player:GetAttributeChangedSignal("Collection_" .. id):Connect(function()
        if panel.Visible then
            task.delay(0.5, refresh)
        end
    end)
end

task.defer(refresh)

print("[LUCKY BRAINROT] COLLECTION BOOK UI TASK 13 READY")
]==]
)

print("[LUCKY BRAINROT] TASK 13 INSTALLED")
print("Updated: PlayerDataService (Collection unlock save)")
print("Updated: RollService (unlock on roll)")
print("Added: CollectionService")
print("Added/Updated: Collection Book GUI")
