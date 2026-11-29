local Players = game:GetService("Players")

local player = Players.LocalPlayer
local screenGui = script.Parent

local openRequest = screenGui:FindFirstChild("Task19OpenRequest")
if not openRequest then
    openRequest = Instance.new("BindableEvent")
    openRequest.Name = "Task19OpenRequest"
    openRequest.Parent = screenGui
end

local oldPanel = screenGui:FindFirstChild("GardenOverviewPanel")
if oldPanel then
    oldPanel:Destroy()
end

local oldToggle = screenGui:FindFirstChild("GardenOverviewToggle")
if oldToggle then
    oldToggle:Destroy()
end

local function addCorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = parent
    return corner
end

local function addStroke(parent, color, thickness, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0
    stroke.Parent = parent
    return stroke
end

local function makeLabel(parent, name, text, position, size, textSize, color, font)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color or Color3.fromRGB(240, 244, 250)
    label.TextSize = textSize or 14
    label.Font = font or Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextWrapped = true
    label.Parent = parent
    return label
end

local toggle = Instance.new("TextButton")
toggle.Name = "GardenOverviewToggle"
toggle.AnchorPoint = Vector2.new(1, 0)
toggle.Position = UDim2.new(1, -18, 0, 96)
toggle.Size = UDim2.fromOffset(148, 42)
toggle.BackgroundColor3 = Color3.fromRGB(38, 132, 103)
toggle.BorderSizePixel = 0
toggle.Text = "MY GARDEN"
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.TextSize = 14
toggle.Font = Enum.Font.GothamBold
toggle.AutoButtonColor = true
toggle.ZIndex = 20
toggle.Parent = screenGui
addCorner(toggle, 10)
addStroke(toggle, Color3.fromRGB(105, 235, 180), 1.5, 0.15)

local panel = Instance.new("Frame")
panel.Name = "GardenOverviewPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.82, 0.72)
panel.BackgroundColor3 = Color3.fromRGB(25, 36, 53)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 30
panel.Parent = screenGui
addCorner(panel, 16)
addStroke(panel, Color3.fromRGB(78, 183, 145), 2, 0.1)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(300, 350)
sizeConstraint.MaxSize = Vector2.new(640, 560)
sizeConstraint.Parent = panel

local title = makeLabel(
    panel,
    "Title",
    "MY GARDEN",
    UDim2.fromOffset(20, 12),
    UDim2.new(1, -90, 0, 32),
    21,
    Color3.fromRGB(255, 255, 255),
    Enum.Font.GothamBlack
)
title.ZIndex = 31

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -14, 0, 12)
closeButton.Size = UDim2.fromOffset(34, 32)
closeButton.BackgroundColor3 = Color3.fromRGB(65, 78, 98)
closeButton.BorderSizePixel = 0
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 15
closeButton.Font = Enum.Font.GothamBold
closeButton.ZIndex = 32
closeButton.Parent = panel
addCorner(closeButton, 8)

local summary = makeLabel(
    panel,
    "Summary",
    "Loading your Garden...",
    UDim2.fromOffset(20, 50),
    UDim2.new(1, -40, 0, 28),
    13,
    Color3.fromRGB(133, 235, 185),
    Enum.Font.GothamBold
)
summary.ZIndex = 31

local slotList = Instance.new("ScrollingFrame")
slotList.Name = "SlotList"
slotList.Position = UDim2.fromOffset(14, 88)
slotList.Size = UDim2.new(1, -28, 1, -104)
slotList.BackgroundColor3 = Color3.fromRGB(18, 27, 42)
slotList.BackgroundTransparency = 0.15
slotList.BorderSizePixel = 0
slotList.ScrollBarThickness = 6
slotList.ScrollingDirection = Enum.ScrollingDirection.Y
slotList.AutomaticCanvasSize = Enum.AutomaticSize.Y
slotList.CanvasSize = UDim2.new(0, 0, 0, 0)
slotList.ZIndex = 31
slotList.Parent = panel
addCorner(slotList, 10)

local listPadding = Instance.new("UIPadding")
listPadding.PaddingTop = UDim.new(0, 10)
listPadding.PaddingBottom = UDim.new(0, 10)
listPadding.PaddingLeft = UDim.new(0, 10)
listPadding.PaddingRight = UDim.new(0, 10)
listPadding.Parent = slotList

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -7, 0, 82)
grid.CellPadding = UDim2.fromOffset(8, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.FillDirectionMaxCells = 2
grid.Parent = slotList

local RarityColors = {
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

local function findMyGarden()
    local root = workspace:FindFirstChild("LuckyBrainrot")
    local gardens = root and root:FindFirstChild("Gardens")

    if not gardens then
        return nil
    end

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

local currentGarden = nil
local slotCards = {}
local lastSignature = ""

local function getSlots(garden)
    local slots = {}

    if not garden then
        return slots
    end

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

local function createSlotCard(slot, index)
    local card = Instance.new("Frame")
    card.Name = "SlotCard_" .. slot.Name
    card.LayoutOrder = index
    card.BackgroundColor3 = Color3.fromRGB(43, 57, 78)
    card.BorderSizePixel = 0
    card.ZIndex = 32
    card.Parent = slotList
    addCorner(card, 9)

    local stroke = addStroke(card, Color3.fromRGB(105, 125, 150), 1.2, 0.3)

    local slotTitle = makeLabel(
        card,
        "SlotTitle",
        "SLOT " .. string.format("%02d", index),
        UDim2.fromOffset(10, 4),
        UDim2.new(1, -20, 0, 18),
        10,
        Color3.fromRGB(175, 190, 210),
        Enum.Font.GothamBold
    )
    slotTitle.ZIndex = 33

    local brainrotName = makeLabel(
        card,
        "BrainrotName",
        "EMPTY SLOT",
        UDim2.fromOffset(10, 23),
        UDim2.new(1, -20, 0, 26),
        13,
        Color3.fromRGB(240, 244, 250),
        Enum.Font.GothamBold
    )
    brainrotName.ZIndex = 33

    local income = makeLabel(
        card,
        "Income",
        "Ready to place",
        UDim2.fromOffset(10, 51),
        UDim2.new(1, -20, 0, 20),
        11,
        Color3.fromRGB(155, 220, 185),
        Enum.Font.Gotham
    )
    income.ZIndex = 33

    return {
        Root = card,
        Name = brainrotName,
        Income = income,
        Stroke = stroke
    }
end

local function rebuildSlotCards(garden)
    for _, child in ipairs(slotList:GetChildren()) do
        if child:IsA("Frame") and child.Name:match("^SlotCard_") then
            child:Destroy()
        end
    end

    table.clear(slotCards)

    local slots = getSlots(garden)
    for index, slot in ipairs(slots) do
        slotCards[slot] = createSlotCard(slot, index)
    end

    currentGarden = garden
    local names = {}
    for _, slot in ipairs(slots) do
        table.insert(names, slot.Name)
    end
    lastSignature = table.concat(names, "|")
end

local function updateGarden()
    local garden = findMyGarden()
    local slots = getSlots(garden)

    local names = {}
    for _, slot in ipairs(slots) do
        table.insert(names, slot.Name)
    end
    local signature = table.concat(names, "|")

    if garden ~= currentGarden or signature ~= lastSignature then
        rebuildSlotCards(garden)
    end

    if not garden then
        summary.Text = "Garden not assigned yet"
        summary.TextColor3 = Color3.fromRGB(255, 185, 115)
        return
    end

    local occupied = 0
    local totalIncome = 0

    for _, slot in ipairs(slots) do
        local card = slotCards[slot]
        local isOccupied = slot:GetAttribute("Occupied") == true

        if isOccupied then
            occupied += 1

            local name = slot:GetAttribute("BrainrotName") or "Brainrot"
            local rate = tonumber(slot:GetAttribute("MoneyPerSecond")) or 0
            local rarity = slot:GetAttribute("Rarity") or "Common"

            totalIncome += rate

            if card then
                card.Name.Text = name
                card.Name.TextColor3 = Color3.fromRGB(255, 255, 255)
                card.Income.Text = "+" .. formatMoney(rate) .. "/s"
                card.Income.TextColor3 = Color3.fromRGB(145, 245, 180)
                card.Root.BackgroundColor3 = Color3.fromRGB(38, 70, 65)
                card.Stroke.Color = RarityColors[rarity] or Color3.fromRGB(100, 210, 160)
                card.Stroke.Transparency = 0.1
            end
        else
            if card then
                card.Name.Text = "EMPTY SLOT"
                card.Name.TextColor3 = Color3.fromRGB(200, 210, 225)
                card.Income.Text = "Ready to place"
                card.Income.TextColor3 = Color3.fromRGB(160, 175, 195)
                card.Root.BackgroundColor3 = Color3.fromRGB(43, 57, 78)
                card.Stroke.Color = Color3.fromRGB(105, 125, 150)
                card.Stroke.Transparency = 0.3
            end
        end
    end

    summary.Text = string.format(
        "%d / %d SLOTS OCCUPIED    •    +%s /s",
        occupied,
        #slots,
        formatMoney(totalIncome)
    )
    summary.TextColor3 = Color3.fromRGB(133, 235, 185)
end

local function toggleGardenPanel()
    panel.Visible = not panel.Visible
    if panel.Visible then
        updateGarden()
    end
end

toggle.Activated:Connect(toggleGardenPanel)
openRequest.Event:Connect(toggleGardenPanel)

closeButton.Activated:Connect(function()
    panel.Visible = false
end)

player:GetAttributeChangedSignal("GardenName"):Connect(updateGarden)

task.spawn(function()
    while screenGui.Parent do
        updateGarden()
        task.wait(0.5)
    end
end)

print("[LUCKY BRAINROT] GARDEN OVERVIEW UI READY")