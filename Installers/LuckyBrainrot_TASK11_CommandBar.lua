-- LUCKY BRAINROT TASK 11 INSTALLER
-- Run in Roblox Studio Command Bar while NOT in Play mode.
-- This updates existing Script/LocalScript objects. It does not duplicate them.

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

-- ServerScriptService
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

    local payload = {
        Version = 1,
        Money = math.max(0, money.Value),
        RollUpgradeLevel = level,
        Brainrots = collectBrainrots(player),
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

upsertSource(
    ServerScriptService,
    "LuckyBrainrot_MoneyService",
    "Script",
    [==[
-- LUCKY BRAINROT MONEY SERVICE
-- Pays each player from Brainrots placed in their own Garden.

local Players = game:GetService("Players")

local root = workspace:WaitForChild("LuckyBrainrot")
local gardens = root:WaitForChild("Gardens")

local function getOwnedGarden(player)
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

local function getPlayerMoney(player)
    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")

    if money and (money:IsA("NumberValue") or money:IsA("IntValue")) then
        return money
    end

    return nil
end

local function calculateIncome(player)
    local garden = getOwnedGarden(player)
    if not garden then
        return 0
    end

    local total = 0

    for _, slot in ipairs(garden:GetChildren()) do
        if slot:IsA("BasePart")
            and slot.Name:match("^Slot%d+$")
            and slot:GetAttribute("Occupied") == true then

            local rate = tonumber(slot:GetAttribute("MoneyPerSecond")) or 0

            if rate > 0 then
                total += rate
            end
        end
    end

    return total
end

local function awardIncome(player, dt)
    -- Wait until saved data has finished loading so the first load
    -- cannot overwrite money earned during the loading period.
    if player:GetAttribute("DataLoaded") ~= true
        or player:GetAttribute("DataLoadFailed") == true then
        return
    end

    local money = getPlayerMoney(player)
    if not money then
        return
    end

    local income = calculateIncome(player)
    if income <= 0 then
        return
    end

    money.Value = math.floor(
        (money.Value + income * dt) * 100 + 0.5
    ) / 100
end

task.spawn(function()
    while true do
        local dt = task.wait(1)

        for _, player in ipairs(Players:GetPlayers()) do
            awardIncome(player, dt)
        end
    end
end)

print("[LUCKY BRAINROT] MONEY SERVICE STARTED")
]==]
)

upsertSource(
    ServerScriptService,
    "LuckyBrainrot_GardenService",
    "Script",
    [==[
local Players = game:GetService("Players")

local gardens = workspace:WaitForChild("LuckyBrainrot")
    :WaitForChild("Gardens")

local assignments = {}

-- Ensure every garden can be assigned even if its owner attribute
-- was not manually initialized in Studio.
for _, garden in ipairs(gardens:GetChildren()) do
    if garden:GetAttribute("OwnerUserId") == nil then
        garden:SetAttribute("OwnerUserId", 0)
    end

    if garden:GetAttribute("OwnerName") == nil then
        garden:SetAttribute("OwnerName", "")
    end
end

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

local function updateSign(garden, text)
    local sign = garden:FindFirstChild("OwnerSign")
    if not sign then return end

    local gui = sign:FindFirstChildOfClass("SurfaceGui")
    local label = gui and gui:FindFirstChild("TextLabel")

    if label then
        label.Text = "GARDEN " ..
            garden.Name:gsub("Garden", "") ..
            "\n" .. text
    end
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

local function returnPlacedBrainrots(player, garden)
    local inventory = getInventory(player)

    for _, slot in ipairs(garden:GetChildren()) do
        if slot.Name:match("^Slot%d+$")
            and slot:GetAttribute("Occupied") == true then

            local id = slot:GetAttribute("BrainrotId")
            local meta = Meta[id]

            if meta then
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

                if item:IsA("IntValue") then
                    item.Value += 1
                    item:SetAttribute("DisplayName", meta.Name)
                    item:SetAttribute("Rarity", meta.Rarity)
                    item:SetAttribute("Odds", meta.Odds)
                    item:SetAttribute("MoneyPerSecond", meta.Money)
                    item:SetAttribute("Emoji", meta.Emoji)
                end
            end

            local model = slot:FindFirstChild("PlacedBrainrot")
            if model then
                model:Destroy()
            end

            slot:SetAttribute("Occupied", false)
            slot:SetAttribute("BrainrotId", "")
            slot:SetAttribute("BrainrotName", "")
            slot:SetAttribute("MoneyPerSecond", 0)
            slot:SetAttribute("Rarity", "")

            local prompt = slot:FindFirstChild("PlacePrompt")

            if prompt then
                prompt.ActionText = "Place Brainrot"
                prompt.ObjectText = "Empty Slot"
            end
        end
    end
end

local function assignGarden(player)
    if assignments[player.UserId] then return true end

    for _, garden in ipairs(gardens:GetChildren()) do
        if garden:GetAttribute("OwnerUserId") == 0 then

            garden:SetAttribute("OwnerUserId", player.UserId)
            garden:SetAttribute("OwnerName", player.DisplayName)

            assignments[player.UserId] = garden.Name
            player:SetAttribute("GardenName", garden.Name)

            updateSign(garden, player.DisplayName)

            local spawn = garden:FindFirstChild("Spawn")

            if spawn and spawn:IsA("SpawnLocation") then
                player.RespawnLocation = spawn
            end

            print("[GARDEN] " .. player.Name ..
                " owns " .. garden.Name)

            return true
        end
    end

    return false
end

local function teleport(player, character)
    local name = assignments[player.UserId]
    local garden = name and gardens:FindFirstChild(name)
    local spawn = garden and garden:FindFirstChild("Spawn")

    if not spawn then return end

    local hrp = character:WaitForChild("HumanoidRootPart", 10)

    if hrp then
        character:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
    end
end

local function releaseGarden(player)
    local name = assignments[player.UserId]
    if not name then return end

    local garden = gardens:FindFirstChild(name)

    if garden and garden:GetAttribute("OwnerUserId") == player.UserId then
        -- Return deployed Brainrots before clearing the Garden
        returnPlacedBrainrots(player, garden)

        garden:SetAttribute("OwnerUserId", 0)
        garden:SetAttribute("OwnerName", "")

        updateSign(garden, "AVAILABLE")

        print("[GARDEN] Released " .. name)
    end

    assignments[player.UserId] = nil
    player:SetAttribute("GardenName", nil)
end

local function setupPlayer(player)
    if not assignGarden(player) then
        player:Kick("All 4 Gardens are occupied.")
        return
    end

    player.CharacterAdded:Connect(function(character)
        teleport(player, character)
    end)

    if player.Character then
        task.spawn(teleport, player, player.Character)
    end
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(releaseGarden)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(setupPlayer, player)
end

print("[LUCKY BRAINROT] GARDEN OWNER SERVICE UPDATED")
]==]
)

-- StarterGui
local upgradeGui = StarterGui:FindFirstChild("LuckyBrainrot_UpgradeGui")
assert(
    upgradeGui and upgradeGui:IsA("ScreenGui"),
    "Missing ScreenGui: StarterGui.LuckyBrainrot_UpgradeGui"
)

upsertSource(
    upgradeGui,
    "UpgradeClient",
    "LocalScript",
    [==[
local RS = game:GetService("ReplicatedStorage")

local remotes = RS:WaitForChild("LuckyBrainrotRemotes")
local UpgradeRemote = remotes:WaitForChild("UpgradeRoll")
local DataRemote = remotes:WaitForChild("GetRollData")

local panel = script.Parent:WaitForChild("UpgradePanel")
local luckText = panel:WaitForChild("LuckText")
local priceText = panel:WaitForChild("PriceText")
local button = panel:WaitForChild("UpgradeButton")
local status = panel:WaitForChild("StatusText")

local busy = false
local statusVersion = 0

local function formatMoney(value)
    value = tonumber(value) or 0

    if value >= 1000000 then
        return string.format("$%.2fM", value / 1000000)
    elseif value >= 1000 then
        return string.format("$%.1fK", value / 1000)
    end

    return "$" .. math.floor(value)
end

local function showStatus(message, color)
    statusVersion += 1
    local version = statusVersion

    status.Text = tostring(message)
    status.TextColor3 = color or Color3.new(1, 1, 1)

    task.delay(2.5, function()
        if statusVersion == version then
            status.Text = ""
        end
    end)
end

local function render(data)
    if not data or data.Ready == false then
        button.Active = false
        button.AutoButtonColor = false
        button.Text = "LOADING"
        priceText.Text = "PLEASE WAIT"
        luckText.Text = "LUCK: --"
        return
    end

    luckText.Text = "LUCK: " .. tostring(data.Luck or 1) .. "x"

    if data.IsMax then
        priceText.Text = "MAX LEVEL"
        button.Text = "MAX"
        button.Active = false
        button.AutoButtonColor = false
        button.BackgroundColor3 = Color3.fromRGB(90, 100, 110)
    else
        priceText.Text = "NEXT: " ..
            formatMoney(data.NextUpgradeCost)

        button.Text = "UPGRADE"
        button.Active = true
        button.AutoButtonColor = true
        button.BackgroundColor3 = Color3.fromRGB(225, 145, 45)
    end
end

local function refresh()
    local ok, data = pcall(function()
        return DataRemote:InvokeServer()
    end)

    if not ok or not data then
        button.Active = false
        button.AutoButtonColor = false
        button.Text = "ERROR"
        showStatus("DATA ERROR", Color3.fromRGB(255, 100, 100))
        return
    end

    if data.Ready == false then
        button.Active = false
        button.AutoButtonColor = false
        button.Text = "LOADING"
        priceText.Text = "PLEASE WAIT"
        luckText.Text = "LUCK: --"

        local failed = tostring(data.Message or ""):find("LOAD FAILED", 1, true) ~= nil
        if failed then
            button.Text = "UNAVAILABLE"
            showStatus(data.Message, Color3.fromRGB(255, 100, 100))
            return
        end

        showStatus(data.Message or "LOADING DATA...", Color3.fromRGB(255, 220, 135))
        task.delay(1, refresh)
        return
    end

    render(data)
end

button.Activated:Connect(function()
    if busy or not button.Active then return end

    busy = true
    button.Text = "..."

    local ok, response = pcall(function()
        return UpgradeRemote:InvokeServer()
    end)

    if ok and response then
        render(response.Data)

        if response.Success then
            showStatus("LUCK UPGRADED!", Color3.fromRGB(100, 255, 145))
        else
            showStatus(
                response.Message or "UPGRADE FAILED",
                Color3.fromRGB(255, 115, 115)
            )
        end
    else
        showStatus("SERVER ERROR", Color3.fromRGB(255, 115, 115))
        refresh()
    end

    if not (ok and response and response.Data) then
        refresh()
    end

    busy = false
end)

refresh()

print("[LUCKY BRAINROT] UPGRADE UI READY")
]==]
)

print("[LUCKY BRAINROT] TASK 11 INSTALLED")
print("Updated: PlayerDataService")
print("Updated: RollService")
print("Updated: MoneyService")
print("Updated: GardenService")
print("Updated: UpgradeClient")