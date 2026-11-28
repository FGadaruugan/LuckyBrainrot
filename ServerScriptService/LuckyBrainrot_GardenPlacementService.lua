local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local root = workspace:WaitForChild("LuckyBrainrot")
local gardens = root:WaitForChild("Gardens")

local remotes = RS:WaitForChild("LuckyBrainrotRemotes")
local SelectRemote = remotes:WaitForChild("SelectBrainrot")
local MessageRemote = remotes:WaitForChild("PlacementMessage")

local selectedByUser = {}

local Catalog = {
    NoobiniPizzanini = {
        Name = "Noobini Pizzanini",
        Money = 1,
        Color = Color3.fromRGB(255, 190, 90)
    },

    LiriliLarila = {
        Name = "Lirili Larila",
        Money = 3,
        Color = Color3.fromRGB(110, 200, 255)
    },

    BrrBrrPatapim = {
        Name = "Brr Brr Patapim",
        Money = 8,
        Color = Color3.fromRGB(90, 190, 110)
    },

    TralaleroTralala = {
        Name = "Tralalero Tralala",
        Money = 20,
        Color = Color3.fromRGB(90, 135, 255)
    },

    BombardiroCrocodilo = {
        Name = "Bombardiro Crocodilo",
        Money = 60,
        Color = Color3.fromRGB(225, 110, 90)
    },

    CappuccinoAssassino = {
        Name = "Cappuccino Assassino",
        Money = 200,
        Color = Color3.fromRGB(190, 135, 100)
    },

    TungTungTungSahur = {
        Name = "Tung Tung Tung Sahur",
        Money = 750,
        Color = Color3.fromRGB(200, 100, 240)
    },

    TrippiTroppi = {
        Name = "Trippi Troppi",
        Money = 2500,
        Color = Color3.fromRGB(255, 210, 75)
    }
}

local function message(player, text)
    MessageRemote:FireClient(player, text)
end

local function getMoney(player)
    local stats = player:FindFirstChild("leaderstats")
    if not stats then
        stats = Instance.new("Folder")
        stats.Name = "leaderstats"
        stats.Parent = player
    end

    local money = stats:FindFirstChild("Money")

    if money and not money:IsA("NumberValue") then
        local oldValue = money.Value
        money:Destroy()

        money = Instance.new("NumberValue")
        money.Name = "Money"
        money.Value = oldValue
        money.Parent = stats
    end

    if not money then
        money = Instance.new("NumberValue")
        money.Name = "Money"
        money.Value = 0
        money.Parent = stats
    end

    return money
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

local function getOwnedGarden(player)
    local gardenName = player:GetAttribute("GardenName")
    if type(gardenName) ~= "string" then
        return nil
    end

    local garden = gardens:FindFirstChild(gardenName)

    if garden
        and garden:GetAttribute("OwnerUserId") == player.UserId then
        return garden
    end

    return nil
end

-- CREATE TEMPORARY 3D BRAINROT MODEL
local function createBrainrotModel(slot, data)
    local Factory = require(
        game:GetService("ServerScriptService")
            :WaitForChild("LuckyBrainrot_ModelFactory")
    )

    local id = slot:GetAttribute("BrainrotId")
    data.Id = id

    return Factory.Create(slot, data)
end

local function updatePrompt(slot)
    local prompt = slot:FindFirstChild("PlacePrompt")
    if not prompt then return end

    if slot:GetAttribute("Occupied") == true then
        prompt.ActionText = "Collect Brainrot"
        prompt.ObjectText =
            slot:GetAttribute("BrainrotName") or "Brainrot"
    else
        prompt.ActionText = "Place Brainrot"
        prompt.ObjectText = "Empty Slot"
    end
end

local function prepareSlot(slot)
    if not slot:IsA("BasePart") then return end
    if not slot.Name:match("^Slot%d+$") then return end

    if slot:GetAttribute("Occupied") == nil then
        slot:SetAttribute("Occupied", false)
    end

    local prompt = slot:FindFirstChild("PlacePrompt")

    if not prompt then
        prompt = Instance.new("ProximityPrompt")
        prompt.Name = "PlacePrompt"
        prompt.KeyboardKeyCode = Enum.KeyCode.E
        prompt.HoldDuration = 0.25
        prompt.MaxActivationDistance = 12
        prompt.RequiresLineOfSight = false
        prompt.Parent = slot
    end

    updatePrompt(slot)

    -- Connect once when creating a new prompt
    if prompt:GetAttribute("Connected") then return end
    prompt:SetAttribute("Connected", true)

    prompt.Triggered:Connect(function(player)
        local garden = getOwnedGarden(player)

        if not garden or slot.Parent ~= garden then
            message(player, "You cannot use another player's Garden!")
            return
        end

        -- COLLECT EXISTING BRAINROT
        if slot:GetAttribute("Occupied") == true then
            local brainrotId = slot:GetAttribute("BrainrotId")
            local data = Catalog[brainrotId]

            if not data then
                message(player, "Brainrot data error.")
                return
            end

            local inventory = getInventory(player)
            local item = inventory:FindFirstChild(brainrotId)

            if not item then
                item = Instance.new("IntValue")
                item.Name = brainrotId
                item.Value = 0
                item.Parent = inventory
            end

            item.Value += 1

            local placed = slot:FindFirstChild("PlacedBrainrot")
            if placed then placed:Destroy() end

            slot:SetAttribute("Occupied", false)
            slot:SetAttribute("BrainrotId", "")
            slot:SetAttribute("BrainrotName", "")
            slot:SetAttribute("MoneyPerSecond", 0)

            updatePrompt(slot)
            message(player, "Collected: " .. data.Name)
            return
        end

        -- PLACE SELECTED BRAINROT
        local brainrotId = selectedByUser[player.UserId]

        if not brainrotId then
            message(player, "Select a Brainrot from Inventory first!")
            return
        end

        local data = Catalog[brainrotId]
        if not data then return end

        local inventory = getInventory(player)
        local item = inventory:FindFirstChild(brainrotId)

        if not item or not item:IsA("IntValue") or item.Value <= 0 then
            selectedByUser[player.UserId] = nil
            message(player, "You don't have this Brainrot!")
            return
        end

        -- Recheck ownership immediately before placement
        if slot.Parent ~= garden
            or garden:GetAttribute("OwnerUserId") ~= player.UserId then
            message(player, "Garden ownership check failed.")
            return
        end

        item.Value -= 1

        slot:SetAttribute("Occupied", true)
        slot:SetAttribute("BrainrotId", brainrotId)
        slot:SetAttribute("BrainrotName", data.Name)
        slot:SetAttribute("MoneyPerSecond", data.Money)

        createBrainrotModel(slot, data)
        updatePrompt(slot)

        if item.Value <= 0 then
            selectedByUser[player.UserId] = nil
        end

        message(
            player,
            "Placed " .. data.Name .. " | +$" .. data.Money .. "/s"
        )
    end)
end

-- CREATE PROMPTS FOR ALL 32 SLOTS
for _, garden in ipairs(gardens:GetChildren()) do
    for _, slot in ipairs(garden:GetChildren()) do
        prepareSlot(slot)
    end
end

-- INVENTORY SELECTION
SelectRemote.OnServerEvent:Connect(function(player, brainrotId)
    if type(brainrotId) ~= "string" then return end
    if not Catalog[brainrotId] then return end

    local garden = getOwnedGarden(player)
    if not garden then
        message(player, "Your Garden is not ready.")
        return
    end

    local inventory = getInventory(player)
    local item = inventory:FindFirstChild(brainrotId)

    if not item or not item:IsA("IntValue") or item.Value <= 0 then
        message(player, "Brainrot not available!")
        return
    end

    selectedByUser[player.UserId] = brainrotId
    message(player, "Selected: " .. Catalog[brainrotId].Name)
end)

-- MONEY PER SECOND
local function calculateIncome(player)
    local garden = getOwnedGarden(player)
    if not garden then return 0 end

    local total = 0

    for _, slot in ipairs(garden:GetChildren()) do
        if slot.Name:match("^Slot%d+$")
            and slot:GetAttribute("Occupied") == true then

            total += tonumber(
                slot:GetAttribute("MoneyPerSecond")
            ) or 0
        end
    end

    return total
end

-- PLAYER SETUP
local function setupPlayer(player)
    getMoney(player)
    getInventory(player)
end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)
    selectedByUser[player.UserId] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

-- SERVER INCOME LOOP
task.spawn(function()
    while true do
        local dt = task.wait(1)

        for _, player in ipairs(Players:GetPlayers()) do
            local money = getMoney(player)
            local income = calculateIncome(player)

            if income > 0 then
                money.Value = math.floor(
                    (money.Value + income * dt) * 100 + 0.5
                ) / 100
            end
        end
    end
end)

print("[LUCKY BRAINROT] GARDEN PLACEMENT + MONEY/S STARTED")