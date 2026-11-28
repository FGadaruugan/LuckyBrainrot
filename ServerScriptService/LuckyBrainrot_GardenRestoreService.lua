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
