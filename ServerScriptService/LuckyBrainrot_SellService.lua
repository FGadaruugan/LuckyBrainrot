-- LUCKY BRAINROT TASK 12: SELL SERVICE V2
-- SELL 1 sells one unplaced Inventory copy.
-- SELL ALL sells all Inventory copies AND all copies of that ID placed in the player's Garden.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))

local SellRemote = remotes:FindFirstChild("SellBrainrot")
if not SellRemote then
    SellRemote = Instance.new("RemoteFunction")
    SellRemote.Name = "SellBrainrot"
    SellRemote.Parent = remotes
end

assert(
    SellRemote:IsA("RemoteFunction"),
    "LuckyBrainrotRemotes.SellBrainrot must be a RemoteFunction"
)

local SellValues = EconomyConfig.SellValues

local lastSell = {}
local SELL_COOLDOWN = 0.2

local function getMoney(player)
    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")

    if money and (money:IsA("IntValue") or money:IsA("NumberValue")) then
        return money
    end

    return nil
end

local function getInventory(player)
    local inventory = player:FindFirstChild("BrainrotInventory")
    if inventory and inventory:IsA("Folder") then
        return inventory
    end
    return nil
end

local function getOwnedGarden(player)
    local root = workspace:FindFirstChild("LuckyBrainrot")
    local gardens = root and root:FindFirstChild("Gardens")
    local gardenName = player:GetAttribute("GardenName")
    local garden = gardens and type(gardenName) == "string"
        and gardens:FindFirstChild(gardenName) or nil

    if garden and garden:GetAttribute("OwnerUserId") == player.UserId then
        return garden
    end

    return nil
end

local function getSortedSlots(garden)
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

local function saveCurrentGardenLayout(player, garden)
    local layout = {}

    for index, slot in ipairs(getSortedSlots(garden)) do
        local id = slot:GetAttribute("BrainrotId")
        if slot:GetAttribute("Occupied") == true
            and type(id) == "string"
            and SellValues[id] then
            layout[index] = id
        else
            layout[index] = ""
        end
    end

    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(layout)
    end)

    if ok then
        player:SetAttribute("SavedGardenSlots", encoded)
    else
        warn("[LUCKY SELL] Could not update saved Garden layout:", player.Name, encoded)
    end
end

local function clearPlacedSlot(slot)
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

SellRemote.OnServerInvoke = function(player, brainrotId, sellMode)
    if player:GetAttribute("DataLoaded") ~= true then
        return {
            Success = false,
            Message = "YOUR DATA IS STILL LOADING."
        }
    end

    if player:GetAttribute("DataLoadFailed") == true then
        return {
            Success = false,
            Message = "DATA LOAD FAILED. SELLING IS DISABLED."
        }
    end

    if type(brainrotId) ~= "string" or not SellValues[brainrotId] then
        return {
            Success = false,
            Message = "INVALID BRAINROT."
        }
    end

    if sellMode ~= "One" and sellMode ~= "All" then
        return {
            Success = false,
            Message = "INVALID SELL REQUEST."
        }
    end

    local now = os.clock()
    local previous = lastSell[player.UserId]

    if previous and now - previous < SELL_COOLDOWN then
        return {
            Success = false,
            Message = "PLEASE WAIT A MOMENT."
        }
    end

    local inventory = getInventory(player)
    local money = getMoney(player)

    if not inventory or not money then
        return {
            Success = false,
            Message = "PLAYER DATA IS NOT READY."
        }
    end

    local item = inventory:FindFirstChild(brainrotId)
    local inventoryCount = item and item:IsA("IntValue")
        and math.max(0, item.Value) or 0

    local placedSlots = {}
    local garden

    if sellMode == "All" then
        garden = getOwnedGarden(player)

        if garden then
            for _, slot in ipairs(getSortedSlots(garden)) do
                if slot:GetAttribute("Occupied") == true
                    and slot:GetAttribute("BrainrotId") == brainrotId then
                    table.insert(placedSlots, slot)
                end
            end
        end
    end

    local placedCount = #placedSlots
    local amount

    if sellMode == "One" then
        if inventoryCount <= 0 then
            return {
                Success = false,
                Message = "NO UNPLACED COPY. COLLECT IT FROM YOUR GARDEN FIRST."
            }
        end
        amount = 1
    else
        amount = inventoryCount + placedCount
        if amount <= 0 then
            return {
                Success = false,
                Message = "YOU DO NOT OWN THIS BRAINROT."
            }
        end
    end

    local unitPrice = SellValues[brainrotId]
    local total = unitPrice * amount

    -- Never remove a Brainrot if the wallet cannot pay its full sale value.
    local currentMoney = EconomyConfig.ClampMoney(money.Value)
    if currentMoney + total > EconomyConfig.MaxMoney then
        return {
            Success = false,
            Message = "WALLET LIMIT REACHED. SPEND MONEY FIRST."
        }
    end

    -- All checks finish before changing money, inventory or Garden slots.
    lastSell[player.UserId] = now

    if item and item:IsA("IntValue") then
        item.Value = inventoryCount - (sellMode == "One" and 1 or inventoryCount)
    end

    for _, slot in ipairs(placedSlots) do
        clearPlacedSlot(slot)
    end

    if sellMode == "All" and garden then
        saveCurrentGardenLayout(player, garden)
    end

    local awarded = EconomyConfig.AddMoney(money, total)

    print(
        "[LUCKY SELL V2]",
        player.Name,
        brainrotId,
        "x" .. tostring(amount),
        "(Inventory " .. tostring(inventoryCount) ..
            ", Garden " .. tostring(placedCount) .. ")",
        "+$" .. tostring(awarded)
    )

    return {
        Success = true,
        Amount = amount,
        UnitPrice = unitPrice,
        Total = awarded,
        Remaining = item and item:IsA("IntValue") and item.Value or 0,
        PlacedRemoved = placedCount,
        Balance = money.Value
    }
end

Players.PlayerRemoving:Connect(function(player)
    lastSell[player.UserId] = nil
end)

print("[LUCKY BRAINROT] SELL SERVICE TASK 12 V2 READY")
