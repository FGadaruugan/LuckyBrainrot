-- LUCKY BRAINROT ROLL SERVER

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local EconomyConfig = require(RS:WaitForChild("LuckyBrainrot_EconomyConfig"))

local remotes = RS:WaitForChild("LuckyBrainrotRemotes")
local RollRemote = remotes:WaitForChild("RollBrainrot")
local UpgradeRemote = remotes:WaitForChild("UpgradeRoll")
local DataRemote = remotes:WaitForChild("GetRollData")

local rng = Random.new()
local lastRoll = {}
local ROLL_COOLDOWN = EconomyConfig.RollCooldownSeconds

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

local UpgradeCosts = EconomyConfig.UpgradeCosts
local LuckLevels = EconomyConfig.LuckLevels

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
