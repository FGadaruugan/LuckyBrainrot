-- LUCKY BRAINROT TASK 12: SELL SERVICE
-- All prices and inventory checks are server-authoritative.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")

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

local SellValues = {
    NoobiniPizzanini = 5,
    LiriliLarila = 15,
    BrrBrrPatapim = 40,
    TralaleroTralala = 100,
    BombardiroCrocodilo = 300,
    CappuccinoAssassino = 1000,
    TungTungTungSahur = 3750,
    TrippiTroppi = 12500
}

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

    if not item or not item:IsA("IntValue") or item.Value <= 0 then
        return {
            Success = false,
            Message = "YOU DO NOT HAVE THIS BRAINROT."
        }
    end

    local amount = sellMode == "All" and item.Value or 1
    amount = math.clamp(math.floor(amount), 1, item.Value)

    local unitPrice = SellValues[brainrotId]
    local total = unitPrice * amount

    -- No yielding occurs between checking the count and applying the sale.
    lastSell[player.UserId] = now
    item.Value -= amount
    money.Value += total

    print(
        "[LUCKY SELL]",
        player.Name,
        brainrotId,
        "x" .. amount,
        "+$" .. total
    )

    return {
        Success = true,
        Amount = amount,
        UnitPrice = unitPrice,
        Total = total,
        Remaining = item.Value,
        Balance = money.Value
    }
end

Players.PlayerRemoving:Connect(function(player)
    lastSell[player.UserId] = nil
end)

print("[LUCKY BRAINROT] SELL SERVICE TASK 12 READY")