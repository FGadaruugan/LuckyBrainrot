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