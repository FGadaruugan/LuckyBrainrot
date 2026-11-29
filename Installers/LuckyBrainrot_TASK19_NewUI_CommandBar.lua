-- LUCKY BRAINROT TASK 19: NEW UI
-- Run once in Roblox Studio Edit Mode > View > Command Bar.
-- Reuses existing MainUI controls when present; preserves all gameplay panels/scripts and DataStore.

local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local StarterPlayerScripts = StarterPlayer:WaitForChild("StarterPlayerScripts")
local ServerScriptService = game:GetService("ServerScriptService")

local function ensureScreenGui(name, displayOrder)
    local gui = StarterGui:FindFirstChild(name)
    if gui then
        assert(gui:IsA("ScreenGui"), "StarterGui." .. name .. " must be a ScreenGui")
    else
        gui = Instance.new("ScreenGui")
        gui.Name = name
        gui.Parent = StarterGui
    end

    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = displayOrder
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    return gui
end

local function findOrCreate(parent, name, className)
    local object = parent:FindFirstChild(name)
    if object then
        assert(object:IsA(className),
            object:GetFullName() .. " must be a " .. className)
    else
        object = Instance.new(className)
        object.Name = name
        object.Parent = parent
    end
    return object
end

local function findDescendant(parent, name)
    return parent and parent:FindFirstChild(name, true) or nil
end

local function styleCorners(parent, radius, strokeColor)
    local corner = parent:FindFirstChild("Task19Corner")
    if not corner then
        corner = Instance.new("UICorner")
        corner.Name = "Task19Corner"
        corner.Parent = parent
    end
    corner.CornerRadius = UDim.new(0, radius)

    local stroke = parent:FindFirstChild("Task19Stroke")
    if not stroke then
        stroke = Instance.new("UIStroke")
        stroke.Name = "Task19Stroke"
        stroke.Parent = parent
    end
    stroke.Color = strokeColor
    stroke.Thickness = 1.5
    stroke.Transparency = 0.12
end

local mainGui = ensureScreenGui("LuckyBrainrot_MainUI", 70)
local hudRoot = findOrCreate(mainGui, "HUDRoot", "Frame")
hudRoot.Size = UDim2.fromScale(1, 1)
hudRoot.Position = UDim2.fromScale(0, 0)
hudRoot.BackgroundTransparency = 1
hudRoot.BorderSizePixel = 0
hudRoot.ClipsDescendants = false
hudRoot.Visible = true
hudRoot.ZIndex = 10

local statsPanel = findOrCreate(hudRoot, "StatsPanel", "Frame")
statsPanel.BackgroundColor3 = Color3.fromRGB(20, 34, 49)
statsPanel.BackgroundTransparency = 0.04
statsPanel.BorderSizePixel = 0
statsPanel.ClipsDescendants = true
statsPanel.Visible = true
styleCorners(statsPanel, 12, Color3.fromRGB(80, 198, 145))

local content = findOrCreate(statsPanel, "Task19Content", "Frame")
content.Size = UDim2.fromScale(1, 1)
content.Position = UDim2.fromScale(0, 0)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ZIndex = 11

-- Hide only the previous visual children inside StatsPanel.
-- Existing scripts/values remain in place; TASK 19 draws the new live stats cards.
for _, child in ipairs(statsPanel:GetChildren()) do
    if child ~= content and child:IsA("GuiObject") then
        child.Visible = false
    end
end

local layout = findOrCreate(content, "Task19Layout", "UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 5)

local function createStatCard(name, title, order)
    local card = findOrCreate(content, name, "Frame")
    card.LayoutOrder = order
    card.Size = UDim2.new(1/3, -6, 1, -10)
    card.BackgroundColor3 = Color3.fromRGB(37, 57, 78)
    card.BackgroundTransparency = 0
    card.BorderSizePixel = 0
    card.ZIndex = 12
    styleCorners(card, 8, Color3.fromRGB(76, 111, 146))

    local titleLabel = findOrCreate(card, "Title", "TextLabel")
    titleLabel.BackgroundTransparency = 1
    titleLabel.Position = UDim2.new(0, 3, 0, 4)
    titleLabel.Size = UDim2.new(1, -6, 0, 14)
    titleLabel.Text = title
    titleLabel.TextColor3 = Color3.fromRGB(181, 199, 220)
    titleLabel.TextSize = 9
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextXAlignment = Enum.TextXAlignment.Center
    titleLabel.ZIndex = 13

    local value = findOrCreate(card, name:gsub("Card", "Value"), "TextLabel")
    value.BackgroundTransparency = 1
    value.Position = UDim2.new(0, 2, 0, 18)
    value.Size = UDim2.new(1, -4, 1, -20)
    value.Text = "--"
    value.TextColor3 = Color3.fromRGB(245, 249, 255)
    value.TextSize = 14
    value.Font = Enum.Font.GothamBlack
    value.TextXAlignment = Enum.TextXAlignment.Center
    value.TextYAlignment = Enum.TextYAlignment.Center
    value.TextTruncate = Enum.TextTruncate.AtEnd
    value.ZIndex = 13
    return value
end

createStatCard("MoneyCard", "MONEY", 1)
createStatCard("IncomeCard", "INCOME", 2)
createStatCard("SlotsCard", "SLOTS", 3)

-- Some existing projects already have a LuckLabel with a different GuiObject class.
-- Preserve that object; use it as the visual container and add a TextLabel inside when needed.
local luckRoot = hudRoot:FindFirstChild("LuckLabel")
if luckRoot then
    assert(luckRoot:IsA("GuiObject"),
        luckRoot:GetFullName() .. " must be a GuiObject")
else
    luckRoot = Instance.new("TextLabel")
    luckRoot.Name = "LuckLabel"
    luckRoot.Parent = hudRoot
end

local luckLabel
if luckRoot:IsA("TextLabel") or luckRoot:IsA("TextButton") then
    luckLabel = luckRoot
else
    luckLabel = luckRoot:FindFirstChild("Task19Text")
    if luckLabel then
        assert(luckLabel:IsA("TextLabel"),
            luckLabel:GetFullName() .. " must be a TextLabel")
    else
        luckLabel = Instance.new("TextLabel")
        luckLabel.Name = "Task19Text"
        luckLabel.Parent = luckRoot
    end
    luckLabel.BackgroundTransparency = 1
    luckLabel.Position = UDim2.fromScale(0, 0)
    luckLabel.Size = UDim2.fromScale(1, 1)
    luckLabel.ZIndex = luckRoot.ZIndex + 1
end

luckRoot.BackgroundColor3 = Color3.fromRGB(32, 51, 71)
luckRoot.BackgroundTransparency = 0
luckRoot.BorderSizePixel = 0
luckLabel.Text = "🍀  LUCK  1x"
luckLabel.TextColor3 = Color3.fromRGB(245, 249, 255)
luckLabel.Font = Enum.Font.GothamBlack
luckLabel.TextSize = 14
luckLabel.TextXAlignment = Enum.TextXAlignment.Center
luckLabel.ZIndex = math.max(luckRoot.ZIndex, 20)
styleCorners(luckRoot, 10, Color3.fromRGB(113, 193, 145))

local function ensureActionButton(name, text, color, strokeColor)
    local button = findDescendant(mainGui, name)
    if button then
        assert(button:IsA("TextButton"),
            button:GetFullName() .. " must be a TextButton")
        button.Parent = hudRoot
    else
        button = Instance.new("TextButton")
        button.Name = name
        button.Parent = hudRoot
    end

    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextSize = 13
    button.Font = Enum.Font.GothamBold
    button.AutoButtonColor = true
    button.ZIndex = 20
    styleCorners(button, 10, strokeColor)
    return button
end

ensureActionButton("GardenButton", "🌱  GARDEN",
    Color3.fromRGB(40, 164, 112), Color3.fromRGB(112, 237, 179))
ensureActionButton("BookButton", "📖  BOOK",
    Color3.fromRGB(126, 88, 190), Color3.fromRGB(190, 157, 240))
ensureActionButton("BagButton", "🎒  BAG",
    Color3.fromRGB(62, 116, 190), Color3.fromRGB(136, 185, 245))
ensureActionButton("DailyButton", "🎁  DAILY",
    Color3.fromRGB(194, 124, 47), Color3.fromRGB(255, 207, 126))
ensureActionButton("UpgradeButton", "⚡  UPGRADE",
    Color3.fromRGB(126, 88, 190), Color3.fromRGB(190, 157, 240))

local upgradeGui = StarterGui:FindFirstChild("LuckyBrainrot_UpgradeGui")
assert(upgradeGui, "Missing StarterGui.LuckyBrainrot_UpgradeGui")
local upgradePanel = findDescendant(upgradeGui, "UpgradePanel")
assert(upgradePanel and upgradePanel:IsA("GuiObject"),
    "Missing existing LuckyBrainrot_UpgradeGui.UpgradePanel")

local closeButton = findOrCreate(upgradePanel, "Task19CloseButton", "TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -10, 0, 10)
closeButton.Size = UDim2.fromOffset(34, 32)
closeButton.BackgroundColor3 = Color3.fromRGB(175, 75, 75)
closeButton.BorderSizePixel = 0
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 14
closeButton.Font = Enum.Font.GothamBlack
closeButton.ZIndex = 100
styleCorners(closeButton, 8, Color3.fromRGB(245, 151, 151))

-- Stop old positioning scripts from competing with the TASK 19 layout.
local obsoleteLocalScriptNames = {
    LuckyBrainrot_MobileUIController = true,
    GardenHUDClient = true
}
local legacyControllerNames = {
    LuckyBrainrot_MainUIClient = true,
    LuckyBrainrot_ResponsiveUIController = true,
    LuckyBrainrot_HUDContainerOnlyFix = true,
    LuckyBrainrot_HUDContainer_BottomPosition = true
}
local removedLegacyScripts = 0
local disabledControllers = 0
for _, object in ipairs(game:GetDescendants()) do
    if object:IsA("LocalScript") and obsoleteLocalScriptNames[object.Name] then
        print("[TASK 19] Removed obsolete LocalScript:", object:GetFullName())
        object:Destroy()
        removedLegacyScripts += 1
    elseif object:IsA("LocalScript") and legacyControllerNames[object.Name] then
        object.Disabled = true
        disabledControllers += 1
        print("[TASK 19] Disabled unverified legacy controller:", object:GetFullName())
    end
end

-- Existing GUIs are preserved; they are only made persistent between respawns.
for _, guiName in ipairs({
    "LuckyBrainrot_GardenHUD",
    "LuckyBrainrot_InventoryGui",
    "LuckyBrainrot_CollectionGui",
    "LuckyBrainrot_DailyRewardsGui",
    "LuckyBrainrot_UpgradeGui",
    "LuckyBrainrot_RollGui"
}) do
    local gui = StarterGui:FindFirstChild(guiName)
    if gui and gui:IsA("ScreenGui") then
        gui.ResetOnSpawn = false
    end
end


-- TASK 19: BindableEvent requests route HUD buttons into the existing panel refresh handlers.
local gardenOverviewSource = [==[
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
]==]
local collectionClientSource = [==[
-- LUCKY BRAINROT TASK 13: COLLECTION BOOK UI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local CollectionRemote = remotes:WaitForChild("GetCollectionData")

local gui = script.Parent
local openRequest = gui:FindFirstChild("Task19OpenRequest")
if not openRequest then
    openRequest = Instance.new("BindableEvent")
    openRequest.Name = "Task19OpenRequest"
    openRequest.Parent = gui
end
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

local function toggleCollectionPanel()
    panel.Visible = not panel.Visible
    if panel.Visible then
        refresh()
    end
end

toggle.Activated:Connect(toggleCollectionPanel)
openRequest.Event:Connect(toggleCollectionPanel)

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
local dailyRewardsClientSource = [==[
-- LUCKY BRAINROT TASK 16: DAILY REWARDS UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local gui = script.Parent
local openRequest = gui:FindFirstChild("Task19OpenRequest")
if not openRequest then
    openRequest = Instance.new("BindableEvent")
    openRequest.Name = "Task19OpenRequest"
    openRequest.Parent = gui
end
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local GetDailyRewards = remotes:WaitForChild("GetDailyRewards")
local ClaimDailyReward = remotes:WaitForChild("ClaimDailyReward")

gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 46

local C = {
    Panel = Color3.fromRGB(24, 35, 52),
    Header = Color3.fromRGB(36, 53, 75),
    Card = Color3.fromRGB(34, 49, 70),
    Done = Color3.fromRGB(31, 83, 66),
    Next = Color3.fromRGB(104, 76, 35),
    Text = Color3.fromRGB(245, 248, 255),
    Muted = Color3.fromRGB(185, 199, 218),
    Green = Color3.fromRGB(73, 190, 128),
    Orange = Color3.fromRGB(235, 157, 66),
    Red = Color3.fromRGB(184, 75, 75)
}

local function make(className, parent, props)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local function round(parent, radius)
    make("UICorner", parent, {CornerRadius = UDim.new(0, radius or 10)})
end
local function outline(parent, color, thickness)
    make("UIStroke", parent, {Color = color, Thickness = thickness or 1, Transparency = 0.18})
end

for _, name in ipairs({"DailyRewardsToggle", "DailyRewardsPanel"}) do
    local old = gui:FindFirstChild(name)
    if old then old:Destroy() end
end

local toggle = make("TextButton", gui, {
    Name = "DailyRewardsToggle",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -18, 0, 260),
    Size = UDim2.fromOffset(148, 42),
    BackgroundColor3 = Color3.fromRGB(190, 117, 42),
    BorderSizePixel = 0,
    Text = "🎁 DAILY REWARDS",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
    ZIndex = 30
})
round(toggle, 10)
outline(toggle, Color3.fromRGB(255, 205, 115), 1.5)

local panel = make("Frame", gui, {
    Name = "DailyRewardsPanel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(0.84, 0.82),
    BackgroundColor3 = C.Panel,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 40
})
round(panel, 16)
outline(panel, Color3.fromRGB(205, 145, 75), 2)
make("UISizeConstraint", panel, {MinSize = Vector2.new(320, 430), MaxSize = Vector2.new(700, 650)})

local header = make("Frame", panel, {
    Position = UDim2.fromOffset(12, 12),
    Size = UDim2.new(1, -24, 0, 72),
    BackgroundColor3 = C.Header,
    BorderSizePixel = 0,
    ZIndex = 41
})
round(header, 11)
make("TextLabel", header, {
    Position = UDim2.fromOffset(14, 8),
    Size = UDim2.new(1, -65, 0, 29),
    BackgroundTransparency = 1,
    Text = "DAILY REWARDS",
    TextColor3 = C.Text,
    TextSize = 21,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 42
})
make("TextLabel", header, {
    Position = UDim2.fromOffset(14, 39),
    Size = UDim2.new(1, -65, 0, 22),
    BackgroundTransparency = 1,
    Text = "COME BACK EVERY DAY FOR REWARDS",
    TextColor3 = C.Muted,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 42
})

local close = make("TextButton", header, {
    Name = "Close",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -7, 0, 8),
    Size = UDim2.fromOffset(34, 32),
    BackgroundColor3 = C.Red,
    BorderSizePixel = 0,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    Font = Enum.Font.GothamBlack,
    ZIndex = 43
})
round(close, 8)

local streak = make("TextLabel", panel, {
    Name = "Streak",
    Position = UDim2.new(0, 16, 0, 92),
    Size = UDim2.new(1, -32, 0, 24),
    BackgroundTransparency = 1,
    Text = "STREAK: 0/7  •  TOTAL CLAIMS: 0",
    TextColor3 = Color3.fromRGB(135, 230, 175),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 41
})
local status = make("TextLabel", panel, {
    Name = "Status",
    Position = UDim2.new(0, 16, 0, 116),
    Size = UDim2.new(1, -32, 0, 22),
    BackgroundTransparency = 1,
    Text = "Loading daily rewards...",
    TextColor3 = C.Muted,
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 41
})

local list = make("ScrollingFrame", panel, {
    Name = "RewardList",
    Position = UDim2.new(0, 12, 0, 145),
    Size = UDim2.new(1, -24, 1, -225),
    BackgroundColor3 = Color3.fromRGB(17, 26, 40),
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    ZIndex = 41
})
round(list, 10)
make("UIPadding", list, {
    PaddingTop = UDim.new(0, 9),
    PaddingBottom = UDim.new(0, 9),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9)
})
make("UIGridLayout", list, {
    CellSize = UDim2.new(0.5, -6, 0, 82),
    CellPadding = UDim2.fromOffset(8, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
    FillDirectionMaxCells = 2
})

local claim = make("TextButton", panel, {
    Name = "ClaimButton",
    Position = UDim2.new(0, 14, 1, -64),
    Size = UDim2.new(1, -28, 0, 48),
    BackgroundColor3 = C.Green,
    BorderSizePixel = 0,
    Text = "CLAIM REWARD",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 16,
    Font = Enum.Font.GothamBlack,
    AutoButtonColor = true,
    ZIndex = 42
})
round(claim, 10)
outline(claim, Color3.fromRGB(145, 255, 190), 1.5)

local busy = false
local current = nil

local function renderCards(result)
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    for _, reward in ipairs(result.Rewards or {}) do
        local done = reward.Completed == true
        local nextUp = reward.IsNext == true
        local card = make("Frame", list, {
            Name = "Day" .. tostring(reward.Day),
            BackgroundColor3 = done and C.Done or (nextUp and C.Next or C.Card),
            BorderSizePixel = 0,
            LayoutOrder = reward.Day,
            ZIndex = 42
        })
        round(card, 9)
        outline(card, done and C.Green or (nextUp and C.Orange or Color3.fromRGB(83, 106, 135)), nextUp and 1.8 or 1)
        make("TextLabel", card, {
            Position = UDim2.fromOffset(8, 6),
            Size = UDim2.fromOffset(35, 27),
            BackgroundTransparency = 1,
            Text = reward.Emoji or "🎁",
            TextSize = 22,
            Font = Enum.Font.GothamBold,
            ZIndex = 43
        })
        make("TextLabel", card, {
            Position = UDim2.fromOffset(45, 7),
            Size = UDim2.new(1, -53, 0, 19),
            BackgroundTransparency = 1,
            Text = "DAY " .. tostring(reward.Day) .. (done and "  ✓" or (nextUp and "  • NEXT" or "")),
            TextColor3 = done and Color3.fromRGB(145, 245, 185) or (nextUp and Color3.fromRGB(255, 210, 125) or C.Muted),
            TextSize = 11,
            Font = Enum.Font.GothamBlack,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 43
        })
        make("TextLabel", card, {
            Position = UDim2.fromOffset(45, 27),
            Size = UDim2.new(1, -52, 0, 23),
            BackgroundTransparency = 1,
            Text = tostring(reward.Title or "Reward"),
            TextColor3 = C.Text,
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 43
        })
        make("TextLabel", card, {
            Position = UDim2.fromOffset(45, 51),
            Size = UDim2.new(1, -52, 0, 19),
            BackgroundTransparency = 1,
            Text = tostring(reward.Description or ""),
            TextColor3 = C.Muted,
            TextSize = 10,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 43
        })
    end
end

local function render(result)
    current = result
    streak.Text = string.format("STREAK: %d/7  •  TOTAL CLAIMS: %d",
        tonumber(result.Streak) or 0, tonumber(result.TotalClaims) or 0)

    if result.ClaimedToday then
        status.Text = "TODAY'S REWARD CLAIMED. COME BACK TOMORROW!"
        status.TextColor3 = C.Green
        claim.Text = "ALREADY CLAIMED TODAY"
        claim.BackgroundColor3 = Color3.fromRGB(75, 94, 112)
        claim.Active = false
        claim.AutoButtonColor = false
    elseif result.CanClaim then
        status.Text = "YOUR DAY " .. tostring(result.NextRewardDay) .. " REWARD IS READY!"
        status.TextColor3 = C.Orange
        claim.Text = "CLAIM DAY " .. tostring(result.NextRewardDay)
        claim.BackgroundColor3 = C.Green
        claim.Active = true
        claim.AutoButtonColor = true
    else
        status.Text = tostring(result.Message or "Unavailable.")
        status.TextColor3 = C.Muted
        claim.Text = "UNAVAILABLE"
        claim.Active = false
        claim.AutoButtonColor = false
    end
    renderCards(result)
end

local function refresh()
    current = nil
    status.Text = "Loading daily rewards..."
    local ok, result = pcall(function() return GetDailyRewards:InvokeServer() end)
    if not ok or type(result) ~= "table" then
        status.Text = "Could not load rewards. Try again."
        status.TextColor3 = Color3.fromRGB(255, 135, 125)
        claim.Active = false
        return
    end
    if result.Ready ~= true then
        status.Text = tostring(result.Message or "Data is loading...")
        status.TextColor3 = C.Muted
        claim.Active = false
        claim.Text = "PLEASE WAIT"
        return
    end
    render(result)
end

local function toggleDailyPanel()
    panel.Visible = not panel.Visible
    if panel.Visible then refresh() end
end

toggle.Activated:Connect(toggleDailyPanel)
openRequest.Event:Connect(toggleDailyPanel)
close.Activated:Connect(function() panel.Visible = false end)

claim.Activated:Connect(function()
    if busy or not current or not current.CanClaim then return end
    busy = true
    claim.Active = false
    claim.Text = "CLAIMING..."
    local ok, result = pcall(function() return ClaimDailyReward:InvokeServer() end)
    if ok and type(result) == "table" then
        status.Text = tostring(result.Message or "Reward updated.")
        status.TextColor3 = result.Success and C.Green or Color3.fromRGB(255, 155, 130)
    else
        status.Text = "SERVER ERROR. PLEASE TRY AGAIN."
        status.TextColor3 = Color3.fromRGB(255, 130, 120)
    end
    refresh()
    busy = false
end)

player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
    if panel.Visible then refresh() end
end)

print("[LUCKY BRAINROT] DAILY REWARDS UI TASK 16 READY")
]==]

local function task19UpdateLocalScript(guiName, scriptName, source)
    local parentGui = StarterGui:FindFirstChild(guiName)
    assert(parentGui and parentGui:IsA("ScreenGui"), "Missing StarterGui." .. guiName)
    local localScript = parentGui:FindFirstChild(scriptName)
    assert(localScript and localScript:IsA("LocalScript"), "Missing " .. guiName .. "." .. scriptName)
    localScript.Source = source
    localScript.Disabled = false

    local request = parentGui:FindFirstChild("Task19OpenRequest")
    if not request then
        request = Instance.new("BindableEvent")
        request.Name = "Task19OpenRequest"
        request.Parent = parentGui
    end
    assert(request:IsA("BindableEvent"), guiName .. ".Task19OpenRequest must be a BindableEvent")
end

task19UpdateLocalScript("LuckyBrainrot_GardenHUD", "GardenOverviewClient", gardenOverviewSource)
task19UpdateLocalScript("LuckyBrainrot_CollectionGui", "CollectionClient", collectionClientSource)
task19UpdateLocalScript("LuckyBrainrot_DailyRewardsGui", "DailyRewardsClient", dailyRewardsClientSource)

-- TASK 19: New BagMain -> SellMain UI. Existing inventory and sale logic are preserved.
local inventoryGui = StarterGui:FindFirstChild("LuckyBrainrot_InventoryGui")
assert(inventoryGui and inventoryGui:IsA("ScreenGui"), "Missing StarterGui.LuckyBrainrot_InventoryGui")
inventoryGui.ResetOnSpawn = false
inventoryGui.DisplayOrder = 85
inventoryGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- These old inventory controls are no longer used by BagMain/SellMain.
local legacyInventoryPanel = findDescendant(inventoryGui, "InventoryPanel")
if legacyInventoryPanel and legacyInventoryPanel:IsA("GuiObject") then
    legacyInventoryPanel:Destroy()
    print("[TASK 19] Removed duplicate InventoryPanel")
end
local legacyInventoryToggle = findDescendant(inventoryGui, "InventoryToggle")
if legacyInventoryToggle and legacyInventoryToggle:IsA("GuiButton") then
    legacyInventoryToggle:Destroy()
    print("[TASK 19] Removed duplicate InventoryToggle")
end

local function task19Ensure(parent, name, className)
    local object = parent:FindFirstChild(name)
    if object then
        assert(object:IsA(className), object:GetFullName() .. " must be a " .. className)
    else
        object = Instance.new(className)
        object.Name = name
        object.Parent = parent
    end
    return object
end

local function task19StylePanel(panel, strokeColor)
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.new(0.72, 0, 0.78, 0)
    panel.BackgroundColor3 = Color3.fromRGB(18, 30, 47)
    panel.BackgroundTransparency = 0
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.ZIndex = 50
    panel.ClipsDescendants = true
    local corner = task19Ensure(panel, "Task19PanelCorner", "UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    local stroke = task19Ensure(panel, "Task19PanelStroke", "UIStroke")
    stroke.Color = strokeColor
    stroke.Thickness = 2
    stroke.Transparency = 0.12
end

local function task19Label(parent, name, text, position, size, textSize, color, font)
    local label = task19Ensure(parent, name, "TextLabel")
    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Text = text
    label.TextColor3 = color
    label.TextSize = textSize
    label.Font = font or Enum.Font.Gotham
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.ZIndex = 53
    return label
end

local function task19Button(parent, name, text, position, size, color)
    local button = task19Ensure(parent, name, "TextButton")
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.new(1, 1, 1)
    button.TextSize = 13
    button.Font = Enum.Font.GothamBold
    button.AutoButtonColor = true
    button.ZIndex = 55
    local corner = task19Ensure(button, "Task19ButtonCorner", "UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    return button
end

local bagMain = task19Ensure(inventoryGui, "BagMain", "Frame")
task19StylePanel(bagMain, Color3.fromRGB(83, 166, 228))
task19Label(bagMain, "Title", "MY BAG", UDim2.fromOffset(22, 14), UDim2.new(1, -110, 0, 34), 23,
    Color3.fromRGB(245, 249, 255), Enum.Font.GothamBlack)
task19Label(bagMain, "Subtitle", "YOUR BRAINROTS", UDim2.fromOffset(24, 48), UDim2.new(1, -48, 0, 20), 10,
    Color3.fromRGB(156, 185, 214), Enum.Font.GothamBold)
local bagList = task19Ensure(bagMain, "ItemList", "ScrollingFrame")
bagList.Position = UDim2.new(0, 18, 0, 78)
bagList.Size = UDim2.new(1, -36, 1, -160)
bagList.BackgroundColor3 = Color3.fromRGB(24, 40, 60)
bagList.BackgroundTransparency = 0.15
bagList.BorderSizePixel = 0
bagList.ScrollBarThickness = 5
bagList.AutomaticCanvasSize = Enum.AutomaticSize.Y
bagList.CanvasSize = UDim2.new(0, 0, 0, 0)
bagList.ClipsDescendants = true
bagList.ZIndex = 52
local bagListCorner = task19Ensure(bagList, "Task19ListCorner", "UICorner")
bagListCorner.CornerRadius = UDim.new(0, 10)
local bagLayout = task19Ensure(bagList, "UIListLayout", "UIListLayout")
bagLayout.SortOrder = Enum.SortOrder.LayoutOrder
bagLayout.Padding = UDim.new(0, 7)
local bagPadding = task19Ensure(bagList, "Task19ListPadding", "UIPadding")
bagPadding.PaddingTop = UDim.new(0, 6)
bagPadding.PaddingLeft = UDim.new(0, 4)
bagPadding.PaddingRight = UDim.new(0, 4)

task19Label(bagMain, "SelectedLabel", "SELECT A BRAINROT TO PLACE",
    UDim2.new(0, 20, 1, -70), UDim2.new(1, -200, 0, 44), 11,
    Color3.fromRGB(184, 199, 219), Enum.Font.GothamSemibold)
task19Button(bagMain, "SellButton", "SELL  →",
    UDim2.new(1, -154, 1, -66), UDim2.fromOffset(104, 42), Color3.fromRGB(37, 151, 100))
task19Button(bagMain, "CloseButton", "✕",
    UDim2.new(1, -48, 0, 14), UDim2.fromOffset(34, 34), Color3.fromRGB(166, 69, 76))

local sellMain = task19Ensure(inventoryGui, "SellMain", "Frame")
task19StylePanel(sellMain, Color3.fromRGB(221, 151, 77))
task19Label(sellMain, "Title", "SELL BRAINROTS", UDim2.fromOffset(22, 14), UDim2.new(1, -110, 0, 34), 21,
    Color3.fromRGB(245, 249, 255), Enum.Font.GothamBlack)
task19Label(sellMain, "Subtitle", "CHOOSE WHAT TO SELL", UDim2.fromOffset(24, 48), UDim2.new(1, -48, 0, 20), 10,
    Color3.fromRGB(205, 177, 145), Enum.Font.GothamBold)
local sellList = task19Ensure(sellMain, "SellList", "ScrollingFrame")
sellList.Position = UDim2.new(0, 18, 0, 78)
sellList.Size = UDim2.new(1, -36, 1, -150)
sellList.BackgroundColor3 = Color3.fromRGB(35, 42, 55)
sellList.BackgroundTransparency = 0.12
sellList.BorderSizePixel = 0
sellList.ScrollBarThickness = 5
sellList.AutomaticCanvasSize = Enum.AutomaticSize.Y
sellList.CanvasSize = UDim2.new(0, 0, 0, 0)
sellList.ClipsDescendants = true
sellList.ZIndex = 52
local sellListCorner = task19Ensure(sellList, "Task19ListCorner", "UICorner")
sellListCorner.CornerRadius = UDim.new(0, 10)
local sellLayout = task19Ensure(sellList, "UIListLayout", "UIListLayout")
sellLayout.SortOrder = Enum.SortOrder.LayoutOrder
sellLayout.Padding = UDim.new(0, 7)
local sellPadding = task19Ensure(sellList, "Task19ListPadding", "UIPadding")
sellPadding.PaddingTop = UDim.new(0, 6)
sellPadding.PaddingLeft = UDim.new(0, 4)
sellPadding.PaddingRight = UDim.new(0, 4)

task19Label(sellMain, "StatusLabel", "SELECT A BRAINROT TO SELL",
    UDim2.new(0, 20, 1, -62), UDim2.new(1, -180, 0, 42), 11,
    Color3.fromRGB(190, 208, 230), Enum.Font.GothamSemibold)
task19Button(sellMain, "BackButton", "← BACK",
    UDim2.new(1, -154, 1, -64), UDim2.fromOffset(104, 42), Color3.fromRGB(69, 112, 165))
task19Button(sellMain, "CloseButton", "✕",
    UDim2.new(1, -48, 0, 14), UDim2.fromOffset(34, 34), Color3.fromRGB(166, 69, 76))

local inventoryClient = inventoryGui:FindFirstChild("InventoryClient")
assert(inventoryClient and inventoryClient:IsA("LocalScript"),
    "Missing LuckyBrainrot_InventoryGui.InventoryClient LocalScript")
local inventoryControllerSource = [==[
-- LUCKY BRAINROT TASK 19: NEW BAG + SELL UI
-- Uses the existing inventory values and SellBrainrot RemoteFunction.
-- No DataStore or server-side sale logic is replaced.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local SelectRemote = remotes:WaitForChild("SelectBrainrot")
local MessageRemote = remotes:WaitForChild("PlacementMessage")
local SellRemote = remotes:WaitForChild("SellBrainrot")

local gui = script.Parent
local bagMain = gui:WaitForChild("BagMain")
local sellMain = gui:WaitForChild("SellMain")
local bagList = bagMain:WaitForChild("ItemList")
local selectedLabel = bagMain:WaitForChild("SelectedLabel")
local bagSubtitle = bagMain:WaitForChild("Subtitle")
local sellList = sellMain:WaitForChild("SellList")
local sellStatus = sellMain:WaitForChild("StatusLabel")

local selectedId, selectedName, inventory, rebuildInventory
local bagGridLayout
local folderConnections, itemConnections = {}, {}
local sellBusy, confirmingAll = {}, {}

local RarityColors = {
    Common = Color3.fromRGB(170,180,195), Uncommon = Color3.fromRGB(95,205,130),
    Rare = Color3.fromRGB(85,165,255), Epic = Color3.fromRGB(175,105,255),
    Legendary = Color3.fromRGB(255,180,70), Mythic = Color3.fromRGB(255,95,145),
    Secret = Color3.fromRGB(225,90,240), Celestial = Color3.fromRGB(255,220,90)
}
local DefaultMeta = {
    NoobiniPizzanini = {Emoji="🍕",Rarity="Common",Odds=2},
    LiriliLarila = {Emoji="🐘",Rarity="Uncommon",Odds=4},
    BrrBrrPatapim = {Emoji="🌳",Rarity="Rare",Odds=8},
    TralaleroTralala = {Emoji="🦈",Rarity="Epic",Odds=16},
    BombardiroCrocodilo = {Emoji="🐊",Rarity="Legendary",Odds=32},
    CappuccinoAssassino = {Emoji="☕",Rarity="Mythic",Odds=64},
    TungTungTungSahur = {Emoji="🥁",Rarity="Secret",Odds=128},
    TrippiTroppi = {Emoji="🦐",Rarity="Celestial",Odds=256}
}
local SellValues = EconomyConfig.SellValues

local function viewport()
    local camera = Workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1280,720)
end
local function compact()
    local v = viewport()
    return UserInputService.TouchEnabled or v.X < 700
end
local function moneyText(value)
    value = tonumber(value) or 0
    if value >= 1e12 then return string.format("$%.2fT",value/1e12) end
    if value >= 1e9 then return string.format("$%.2fB",value/1e9) end
    if value >= 1e6 then return string.format("$%.2fM",value/1e6) end
    if value >= 1e3 then return string.format("$%.1fK",value/1e3) end
    return "$"..string.format("%.0f",value)
end
local function corner(object,radius)
    local c=object:FindFirstChild("Task19RuntimeCorner")
    if not c then c=Instance.new("UICorner"); c.Name="Task19RuntimeCorner"; c.Parent=object end
    c.CornerRadius=UDim.new(0,radius)
end
local function stroke(object,color,thickness)
    local s=object:FindFirstChild("Task19RuntimeStroke")
    if not s then s=Instance.new("UIStroke"); s.Name="Task19RuntimeStroke"; s.Parent=object end
    s.Color=color; s.Thickness=thickness or 1; s.Transparency=0.18
end
local function label(parent,name,text,pos,size,textSize,color,font)
    local x=Instance.new("TextLabel")
    x.Name=name; x.Position=pos; x.Size=size; x.BackgroundTransparency=1
    x.BorderSizePixel=0; x.Text=text; x.TextColor3=color or Color3.fromRGB(240,246,255)
    x.TextSize=textSize or 14; x.Font=font or Enum.Font.Gotham
    x.TextWrapped=true; x.TextXAlignment=Enum.TextXAlignment.Left
    x.TextYAlignment=Enum.TextYAlignment.Center; x.Parent=parent
    return x
end
local function button(parent,name,text,pos,size,color)
    local x=Instance.new("TextButton")
    x.Name=name; x.Position=pos; x.Size=size; x.BackgroundColor3=color
    x.BorderSizePixel=0; x.AutoButtonColor=true; x.Text=text
    x.TextColor3=Color3.new(1,1,1); x.TextSize=compact() and 10 or 11
    x.Font=Enum.Font.GothamBold; x.Parent=parent; corner(x,8)
    return x
end
local function clearRows(list,prefix)
    for _,child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") and child.Name:sub(1,#prefix)==prefix then child:Destroy() end
    end
end
local function empty(list,name,text)
    local x=Instance.new("TextLabel")
    x.Name=name; x.Size=UDim2.new(1,-8,0,78); x.BackgroundTransparency=1
    x.Text=text; x.TextColor3=Color3.fromRGB(174,191,211)
    x.TextSize=compact() and 12 or 14; x.Font=Enum.Font.GothamSemibold
    x.TextWrapped=true; x.Parent=list
end
local function itemsNow()
    local items={}
    if inventory then
        for _,item in ipairs(inventory:GetChildren()) do
            if item:IsA("IntValue") and item.Value>0 then table.insert(items,item) end
        end
    end
    table.sort(items,function(a,b)
        return (a:GetAttribute("DisplayName") or a.Name)<(b:GetAttribute("DisplayName") or b.Name)
    end)
    return items
end
local function metadata(item)
    local d=DefaultMeta[item.Name] or {}
    local name=item:GetAttribute("DisplayName") or item.Name
    local rarity=item:GetAttribute("Rarity") or d.Rarity or "Common"
    local odds=item:GetAttribute("Odds") or d.Odds or "?"
    local emoji=item:GetAttribute("Emoji") or d.Emoji or "🧩"
    local income=math.max(0,tonumber(item:GetAttribute("MoneyPerSecond")) or 0)
    local price=SellValues[item.Name] or math.max(1,math.floor(income*(EconomyConfig.SellMultiplier or 1)))
    return name,rarity,odds,emoji,income,price
end
local function updateSelection()
    if selectedId and selectedName then
        local item=inventory and inventory:FindFirstChild(selectedId)
        local n=item and item:IsA("IntValue") and item.Value or 0
        selectedLabel.Text="SELECTED  •  "..selectedName.."  x"..n
        selectedLabel.TextColor3=Color3.fromRGB(122,237,174)
    else
        selectedLabel.Text="SELECT A BRAINROT TO PLACE"
        selectedLabel.TextColor3=Color3.fromRGB(184,199,219)
    end
end
local function setStatus(text,color)
    sellStatus.Text=tostring(text)
    sellStatus.TextColor3=color or Color3.fromRGB(220,231,245)
end
local function sellItem(id,mode)
    if sellBusy[id] then return end
    sellBusy[id]=true
    local ok,response=pcall(function() return SellRemote:InvokeServer(id,mode) end)
    sellBusy[id]=nil
    if not ok or type(response)~="table" then
        setStatus("SELL FAILED — SERVER ERROR",Color3.fromRGB(255,115,115)); return
    end
    if response.Success then
        setStatus("SOLD x"..tostring(response.Amount).."   +"..moneyText(response.Total),Color3.fromRGB(112,244,164))
        if rebuildInventory then rebuildInventory() end
    else
        setStatus(tostring(response.Message or "SELL FAILED"),Color3.fromRGB(255,151,116))
    end
end
local function selectItem(item)
    selectedId=item.Name; selectedName=item:GetAttribute("DisplayName") or item.Name
    updateSelection(); SelectRemote:FireServer(item.Name)
    if rebuildInventory then rebuildInventory() end
end

local function renderBag(items)
    clearRows(bagList,"BagTile_")
    clearRows(bagList,"BagRow_")

    local copies=0
    for _,item in ipairs(items) do copies+=item.Value end
    bagSubtitle.Text=string.format("%d TYPES  •  %d BRAINROTS OWNED",#items,copies)

    if #items==0 then
        local blank=Instance.new("TextLabel")
        local cell=bagGridLayout and bagGridLayout.CellSize.X.Offset or 48
        blank.Name="BagTile_Empty"
        blank.Size=UDim2.fromOffset(cell,cell)
        blank.BackgroundColor3=Color3.fromRGB(29,43,62)
        blank.BorderSizePixel=0
        blank.Text="EMPTY"
        blank.TextColor3=Color3.fromRGB(174,191,211)
        blank.TextSize=math.clamp(math.floor(cell*0.17),7,10)
        blank.Font=Enum.Font.GothamBold
        blank.Parent=bagList
        corner(blank,9)
        return
    end

    local cellSize = bagGridLayout and bagGridLayout.CellSize.X.Offset or 48
    local iconSize = math.max(14, math.min(44, math.floor(cellSize * 0.50)))
    local smallText = math.clamp(math.floor(cellSize * 0.16), 7, 11)

    for i,item in ipairs(items) do
        local name,rarity,odds,emoji,income=metadata(item)
        local selected=selectedId==item.Name
        local rarityColor=RarityColors[rarity] or RarityColors.Common

        local tile=Instance.new("TextButton")
        tile.Name="BagTile_"..item.Name
        tile.LayoutOrder=i
        tile.Size=UDim2.fromOffset(cellSize,cellSize)
        tile.BackgroundColor3=selected and Color3.fromRGB(37,100,79) or Color3.fromRGB(35,52,73)
        tile.BorderSizePixel=0
        tile.AutoButtonColor=true
        tile.Text=""
        tile.Parent=bagList
        corner(tile,9)
        stroke(tile,selected and Color3.fromRGB(104,237,159) or rarityColor,selected and 2 or 1)

        local plate=Instance.new("Frame")
        plate.Name="ItemIconPlate"
        plate.AnchorPoint=Vector2.new(0.5,0)
        plate.Position=UDim2.new(0.5,0,0,3)
        plate.Size=UDim2.fromOffset(iconSize,iconSize)
        plate.BackgroundColor3=Color3.fromRGB(50,70,95)
        plate.BorderSizePixel=0
        plate.Parent=tile
        corner(plate,7)

        local icon=label(plate,"Icon",emoji,UDim2.fromScale(0,0),UDim2.fromScale(1,1),
            math.max(12,math.floor(iconSize*0.68)),Color3.new(1,1,1),Enum.Font.GothamBlack)
        icon.TextXAlignment=Enum.TextXAlignment.Center
        icon.TextYAlignment=Enum.TextYAlignment.Center

        local titleY=iconSize+4
        local titleHeight=math.max(9,cellSize-titleY-3)
        local title=label(tile,"ItemName",name,
            UDim2.new(0,2,0,titleY),UDim2.new(1,-4,0,titleHeight),
            smallText,Color3.fromRGB(246,249,255),Enum.Font.GothamBold)
        title.TextXAlignment=Enum.TextXAlignment.Center
        title.TextTruncate=Enum.TextTruncate.AtEnd

        local count=label(tile,"ItemCount","x"..tostring(item.Value),
            UDim2.new(1,-25,0,1),
            UDim2.fromOffset(23,13),
            math.max(7,smallText-1),Color3.fromRGB(255,255,255),
            Enum.Font.GothamBlack)
        count.BackgroundColor3=Color3.fromRGB(22,31,45)
        count.BackgroundTransparency=0.12
        count.TextXAlignment=Enum.TextXAlignment.Center
        corner(count,5)
        count.TextXAlignment=Enum.TextXAlignment.Center
        count.TextTruncate=Enum.TextTruncate.AtEnd

        tile.Activated:Connect(function()
            selectItem(item)
        end)
    end
end

local function renderSell(items)
    clearRows(sellList,"SellRow_")
    if #items==0 then empty(sellList,"SellRow_Empty","NOTHING TO SELL\nFind Brainrots from the ROLL button first."); return end
    local isSmall=compact()
    for i,item in ipairs(items) do
        local name,rarity,odds,emoji,income,price=metadata(item)
        local rarityColor=RarityColors[rarity] or RarityColors.Common
        local row=Instance.new("Frame")
        row.Name="SellRow_"..item.Name; row.LayoutOrder=i
        row.Size=UDim2.new(1,-8,0,isSmall and 116 or 120)
        row.BackgroundColor3=Color3.fromRGB(35,52,73); row.BorderSizePixel=0
        row.Parent=sellList; corner(row,10); stroke(row,rarityColor,1)

        local plate=Instance.new("Frame")
        plate.Name="ItemIconPlate"; plate.Position=UDim2.fromOffset(9,9)
        plate.Size=UDim2.fromOffset(isSmall and 42 or 48,isSmall and 42 or 48)
        plate.BackgroundColor3=Color3.fromRGB(50,70,95); plate.BorderSizePixel=0
        plate.Parent=row; corner(plate,9)
        local icon=label(plate,"Icon",emoji,UDim2.fromScale(0,0),UDim2.fromScale(1,1),
            isSmall and 21 or 24,Color3.new(1,1,1),Enum.Font.GothamBlack)
        icon.TextXAlignment=Enum.TextXAlignment.Center

        local left=isSmall and 60 or 68
        local width=isSmall and -72 or -84
        local title=label(row,"ItemName",name.."  x"..item.Value,
            UDim2.fromOffset(left,7),UDim2.new(1,width,0,22),isSmall and 11 or 13,
            Color3.fromRGB(246,249,255),Enum.Font.GothamBold)
        title.TextTruncate=Enum.TextTruncate.AtEnd
        local detail=label(row,"SellPrice",string.upper(rarity).."  •  "..moneyText(price).." EACH",
            UDim2.fromOffset(left,30),UDim2.new(1,width,0,20),isSmall and 9 or 10,
            rarityColor,Enum.Font.GothamSemibold)
        detail.TextTruncate=Enum.TextTruncate.AtEnd

        local one=button(row,"SellOneButton","SELL 1  •  "..moneyText(price),
            UDim2.new(0,9,1,-48),UDim2.new(0.5,-12,0,38),Color3.fromRGB(39,148,101))
        one.Activated:Connect(function() sellItem(item.Name,"One") end)

        local all=button(row,"SellAllButton",confirmingAll[item.Name] and "CONFIRM ALL?" or "SELL ALL  x"..item.Value,
            UDim2.new(0.5,3,1,-48),UDim2.new(0.5,-12,0,38),
            confirmingAll[item.Name] and Color3.fromRGB(190,65,65) or Color3.fromRGB(184,99,54))
        all.Activated:Connect(function()
            if confirmingAll[item.Name] then
                confirmingAll[item.Name]=nil; sellItem(item.Name,"All"); return
            end
            confirmingAll[item.Name]=true
            all.Text="CONFIRM ALL?"; all.BackgroundColor3=Color3.fromRGB(190,65,65)
            task.delay(3,function()
                if confirmingAll[item.Name] and all.Parent then
                    confirmingAll[item.Name]=nil
                    all.Text="SELL ALL  x"..tostring(item.Value)
                    all.BackgroundColor3=Color3.fromRGB(184,99,54)
                end
            end)
        end)
    end
end

rebuildInventory=function()
    local items=itemsNow()
    if selectedId then
        local selected=inventory and inventory:FindFirstChild(selectedId)
        if not selected or not selected:IsA("IntValue") or selected.Value<=0 then
            selectedId=nil; selectedName=nil
        end
    end
    updateSelection(); renderBag(items); renderSell(items)
end

local function openBag()
    bagMain.Visible=true; sellMain.Visible=false
    if rebuildInventory then rebuildInventory() end
end
local function openSell()
    bagMain.Visible=false; sellMain.Visible=true
    setStatus("SELECT A BRAINROT TO SELL",Color3.fromRGB(190,208,230))
    if rebuildInventory then rebuildInventory() end
end
local function closePanels()
    bagMain.Visible=false; sellMain.Visible=false
end

bagMain:WaitForChild("SellButton").Activated:Connect(openSell)
bagMain:WaitForChild("CloseButton").Activated:Connect(closePanels)
sellMain:WaitForChild("BackButton").Activated:Connect(openBag)
sellMain:WaitForChild("CloseButton").Activated:Connect(closePanels)
MessageRemote.OnClientEvent:Connect(function(text)
    setStatus(tostring(text),Color3.fromRGB(255,220,135))
end)

local function clearConnections()
    for _,connection in ipairs(folderConnections) do connection:Disconnect() end
    table.clear(folderConnections)
    for item,connections in pairs(itemConnections) do
        for _,connection in ipairs(connections) do connection:Disconnect() end
        itemConnections[item]=nil
    end
end
local function connectItem(item)
    if not item:IsA("IntValue") or itemConnections[item] then return end
    local connections={}; itemConnections[item]=connections
    table.insert(connections,item:GetPropertyChangedSignal("Value"):Connect(function()
        if rebuildInventory then rebuildInventory() end
    end))
    for _,attribute in ipairs({"DisplayName","Rarity","Odds","MoneyPerSecond","Emoji"}) do
        table.insert(connections,item:GetAttributeChangedSignal(attribute):Connect(function()
            if rebuildInventory then rebuildInventory() end
        end))
    end
end
local function connectInventory(folder)
    clearConnections(); inventory=folder
    table.insert(folderConnections,inventory.ChildAdded:Connect(function(item)
        connectItem(item); if rebuildInventory then rebuildInventory() end
    end))
    table.insert(folderConnections,inventory.ChildRemoved:Connect(function(item)
        local connections=itemConnections[item]
        if connections then
            for _,connection in ipairs(connections) do connection:Disconnect() end
            itemConnections[item]=nil
        end
        if rebuildInventory then rebuildInventory() end
    end))
    for _,item in ipairs(inventory:GetChildren()) do connectItem(item) end
    if rebuildInventory then rebuildInventory() end
end

local existing=player:FindFirstChild("BrainrotInventory")
if existing and existing:IsA("Folder") then
    connectInventory(existing)
else
    table.insert(folderConnections,player.ChildAdded:Connect(function(child)
        if child.Name=="BrainrotInventory" and child:IsA("Folder") then connectInventory(child) end
    end))
end

for _,list in ipairs({bagList,sellList}) do
    if list:IsA("ScrollingFrame") then
        list.AutomaticCanvasSize=Enum.AutomaticSize.Y
        list.CanvasSize=UDim2.new(0,0,0,0)
        list.ScrollBarThickness=5
        list.ClipsDescendants=true

        if list==bagList then
            -- Replace the old vertical Bag list layout with a fixed six-column grid.
            local oldListLayout=list:FindFirstChildOfClass("UIListLayout")
            if oldListLayout then oldListLayout:Destroy() end

            bagGridLayout=list:FindFirstChildOfClass("UIGridLayout")
            if not bagGridLayout then
                bagGridLayout=Instance.new("UIGridLayout")
                bagGridLayout.Name="BagSixColumnGrid"
                bagGridLayout.Parent=list
            end
            bagGridLayout.FillDirection=Enum.FillDirection.Horizontal
            bagGridLayout.FillDirectionMaxCells=6
            bagGridLayout.SortOrder=Enum.SortOrder.LayoutOrder
            bagGridLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
            bagGridLayout.VerticalAlignment=Enum.VerticalAlignment.Top
            bagGridLayout.CellPadding=UDim2.fromOffset(4,4)
        else
            local layout=list:FindFirstChildOfClass("UIListLayout")
            if not layout then
                layout=Instance.new("UIListLayout")
                layout.SortOrder=Enum.SortOrder.LayoutOrder
                layout.Padding=UDim.new(0,7)
                layout.Parent=list
            end
        end
    end
end

local function updateBagGridCellSize()
    if not bagGridLayout or not bagList then return end
    local width=bagList.AbsoluteSize.X
    if width<=0 then return end

    local gap=4
    local usable=math.max(180,width-8-(gap*5))
    local cell=math.floor(usable/6)
    cell=math.clamp(cell,34,104)
    bagGridLayout.CellSize=UDim2.fromOffset(cell,cell)
end

local function applyResponsive()
    local v=viewport()
    local w,h
    if UserInputService.TouchEnabled or v.X<700 then
        -- Keep the two mobile windows noticeably smaller than full screen.
        w,h=0.88,0.72
    else
        w,h=math.min(0.72,600/math.max(v.X,1)),math.min(0.78,560/math.max(v.Y,1))
    end
    for _,frame in ipairs({bagMain,sellMain}) do
        frame.AnchorPoint=Vector2.new(0.5,0.5)
        frame.Position=UDim2.fromScale(0.5,0.5)
        frame.Size=UDim2.new(w,0,h,0)
    end
    task.defer(function()
        updateBagGridCellSize()
        -- Re-render after the grid has its real responsive cell size.
        if rebuildInventory then rebuildInventory() end
    end)
end
applyResponsive()
bagList:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    task.defer(function()
        updateBagGridCellSize()
        if rebuildInventory then rebuildInventory() end
    end)
end)
if Workspace.CurrentCamera then
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        applyResponsive()
    end)
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(applyResponsive)

print("[LUCKY BRAINROT] NEW BAG + SELL UI READY")
]==]
inventoryClient.Source = inventoryControllerSource
inventoryClient.Disabled = false
bagMain.Visible = false
sellMain.Visible = false

local gardenGui = StarterGui:FindFirstChild("LuckyBrainrot_GardenHUD")
local oldHud = findDescendant(gardenGui, "HUDContainer")
if oldHud and oldHud:IsA("GuiObject") then
    oldHud:Destroy()
    print("[TASK 19] Removed duplicate old HUDContainer; StatsPanel is the active HUD")
end

local controllerSource = [==[
-- LUCKY BRAINROT TASK 19: MAIN GAME NEW HUD
-- Reuses existing gameplay toggles and panels. No gameplay or DataStore logic is replaced.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("LuckyBrainrot_MainUI", 30)
if not mainGui then
    warn("[TASK 19] LuckyBrainrot_MainUI was not found in PlayerGui.")
    return
end

local hudRoot = mainGui:WaitForChild("HUDRoot", 15)
if not hudRoot then
    warn("[TASK 19] HUDRoot was not found.")
    return
end

local statsPanel = hudRoot:WaitForChild("StatsPanel", 10)
local luckRoot = hudRoot:WaitForChild("LuckLabel", 10)
local luckLabel = luckRoot
if luckRoot and not (luckRoot:IsA("TextLabel") or luckRoot:IsA("TextButton")) then
    luckLabel = luckRoot:FindFirstChild("Task19Text")
end
local rollGui = playerGui:WaitForChild("LuckyBrainrot_RollGui", 20)
local rollContainer = rollGui and rollGui:WaitForChild("RollContainer", 10)

local C = {
    Panel = Color3.fromRGB(20, 34, 49),
    Card = Color3.fromRGB(35, 54, 75),
    Text = Color3.fromRGB(245, 249, 255),
    Muted = Color3.fromRGB(178, 195, 215),
    Green = Color3.fromRGB(40, 164, 112),
    Blue = Color3.fromRGB(62, 116, 190),
    Purple = Color3.fromRGB(126, 88, 190),
    Orange = Color3.fromRGB(194, 124, 47),
    Stroke = Color3.fromRGB(110, 206, 170)
}

local function formatMoney(value)
    value = tonumber(value) or 0
    if value >= 1e12 then
        return string.format("$%.2fT", value / 1e12)
    elseif value >= 1e9 then
        return string.format("$%.2fB", value / 1e9)
    elseif value >= 1e6 then
        return string.format("$%.2fM", value / 1e6)
    elseif value >= 1e3 then
        return string.format("$%.1fK", value / 1e3)
    end
    return "$" .. string.format("%.0f", value)
end

local function findGui(guiName)
    return playerGui:FindFirstChild(guiName)
end

local function findDescendant(parent, name)
    return parent and parent:FindFirstChild(name, true) or nil
end

local function getViewport()
    local camera = Workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

local function findMyGarden()
    local root = Workspace:FindFirstChild("LuckyBrainrot")
    local gardens = root and root:FindFirstChild("Gardens")
    local gardenName = player:GetAttribute("GardenName")

    if not gardens or type(gardenName) ~= "string" then
        return nil
    end

    local garden = gardens:FindFirstChild(gardenName)
    if garden and garden:GetAttribute("OwnerUserId") == player.UserId then
        return garden
    end
    return nil
end

local function updateStats()
    if not statsPanel or not statsPanel.Parent then return end

    local moneyText = findDescendant(statsPanel, "MoneyValue")
    local incomeText = findDescendant(statsPanel, "IncomeValue")
    local slotsText = findDescendant(statsPanel, "SlotsValue")

    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")
    if moneyText and moneyText:IsA("TextLabel") then
        moneyText.Text = formatMoney(money and money.Value or 0)
    end

    local garden = findMyGarden()
    local income = 0
    local occupied = 0
    local totalSlots = 0

    if garden then
        for _, slot in ipairs(garden:GetChildren()) do
            if slot:IsA("BasePart") and slot.Name:match("^Slot%d+$") then
                totalSlots += 1
                if slot:GetAttribute("Occupied") == true then
                    occupied += 1
                    income += math.max(0, tonumber(slot:GetAttribute("MoneyPerSecond")) or 0)
                end
            end
        end
    end

    if incomeText and incomeText:IsA("TextLabel") then
        incomeText.Text = "+" .. formatMoney(income) .. "/s"
    end
    if slotsText and slotsText:IsA("TextLabel") then
        slotsText.Text = tostring(occupied) .. "/" .. tostring(totalSlots > 0 and totalSlots or 8)
        slotsText.TextColor3 = (totalSlots > 0 and occupied >= totalSlots)
            and Color3.fromRGB(255, 205, 105) or C.Text
    end
end

local function updateLuck()
    if not luckLabel or not luckLabel.Parent then return end
    local luck = tonumber(player:GetAttribute("RollLuckMultiplier")) or 1
    luckLabel.Text = "🍀  LUCK  " .. tostring(luck) .. "x"
end

local buttonSpecs = {
    {
        Button = "GardenButton",
        Gui = "LuckyBrainrot_GardenHUD",
        Toggle = "GardenOverviewToggle",
        OpenEvent = "Task19OpenRequest",
        Text = "🌱  GARDEN",
        Color = C.Green
    },
    {
        Button = "BookButton",
        Gui = "LuckyBrainrot_CollectionGui",
        Toggle = "CollectionToggle",
        OpenEvent = "Task19OpenRequest",
        Text = "📖  BOOK",
        Color = C.Purple
    },
    {
        Button = "BagButton",
        Gui = "LuckyBrainrot_InventoryGui",
        Text = "🎒  BAG",
        Color = C.Blue
    },
    {
        Button = "DailyButton",
        Gui = "LuckyBrainrot_DailyRewardsGui",
        Toggle = "DailyRewardsToggle",
        OpenEvent = "Task19OpenRequest",
        Text = "🎁  DAILY",
        Color = C.Orange
    }
}

local bindings = {}

local function bindExistingToggle(spec)
    local toggleGui = findGui(spec.Gui)
    local button = hudRoot:FindFirstChild(spec.Button)

    if not button or not button:IsA("GuiButton") then
        return false
    end

    -- BAG uses only BagMain -> SellMain. The old InventoryToggle is retired.
    if spec.Button == "BagButton" then
        local bagMain = findDescendant(toggleGui, "BagMain")
        local sellMain = findDescendant(toggleGui, "SellMain")
        if not bagMain or not bagMain:IsA("GuiObject")
            or not sellMain or not sellMain:IsA("GuiObject") then
            return false
        end

        bindings[spec.Button] = {
            BagMain = bagMain,
            SellMain = sellMain
        }

        if not button:GetAttribute("Task19ActionBound") then
            button.Activated:Connect(function()
                local target = bindings[spec.Button]
                if not target or not target.BagMain.Parent or not target.SellMain.Parent then
                    return
                end

                if target.BagMain.Visible or target.SellMain.Visible then
                    target.BagMain.Visible = false
                    target.SellMain.Visible = false
                else
                    target.BagMain.Visible = true
                    target.SellMain.Visible = false
                end
            end)
            button:SetAttribute("Task19ActionBound", true)
        end

        return true
    end

    -- Garden / Book / Daily panel scripts own their refresh logic.
    -- Request them through a BindableEvent instead of calling TextButton:Activate().
    local requestName = spec.OpenEvent
    if type(requestName) ~= "string" then
        return false
    end

    local request = toggleGui:FindFirstChild(requestName)
    if not request then
        request = Instance.new("BindableEvent")
        request.Name = requestName
        request.Parent = toggleGui
    end
    if not request:IsA("BindableEvent") then
        return false
    end

    local legacyToggle = findDescendant(toggleGui, spec.Toggle)
    if legacyToggle and legacyToggle:IsA("GuiButton") then
        legacyToggle.Visible = false
    end

    bindings[spec.Button] = request
    if not button:GetAttribute("Task19ActionBound") then
        button.Activated:Connect(function()
            local target = bindings[spec.Button]
            if target and target.Parent then
                target:Fire()
            end
        end)
        button:SetAttribute("Task19ActionBound", true)
    end

    return true
end

local upgradeGui = findGui("LuckyBrainrot_UpgradeGui")
local upgradePanel = findDescendant(upgradeGui, "UpgradePanel")
local upgradeButton = hudRoot:FindFirstChild("UpgradeButton")

if upgradeButton and upgradeButton:IsA("GuiButton") and upgradePanel then
    if not upgradeButton:GetAttribute("Task19ActionBound") then
        upgradeButton.Activated:Connect(function()
            upgradePanel.Visible = not upgradePanel.Visible
        end)
        upgradeButton:SetAttribute("Task19ActionBound", true)
    end
end

local upgradeClose = upgradePanel and upgradePanel:FindFirstChild("Task19CloseButton")
if upgradeClose and upgradeClose:IsA("GuiButton") then
    upgradeClose.Activated:Connect(function()
        upgradePanel.Visible = false
    end)
end

-- Reposition existing IconPlate objects only. Never create or redesign buttons here.
local function fixExistingIconPlates(buttonHeight)
    local actionButtons = {}
    for _, spec in ipairs(buttonSpecs) do
        local button = hudRoot:FindFirstChild(spec.Button)
        if button and button:IsA("GuiButton") then
            table.insert(actionButtons, button)
        end
    end
    if upgradeButton and upgradeButton:IsA("GuiButton") then
        table.insert(actionButtons, upgradeButton)
    end

    local usedPlates = {}

    local function belongsToAnotherButton(candidate, targetButton)
        for _, otherButton in ipairs(actionButtons) do
            if otherButton ~= targetButton and candidate:IsDescendantOf(otherButton) then
                return true
            end
        end
        return false
    end

    local function nearestLoosePlate(button)
        local bestPlate = nil
        local bestDistance = math.huge
        local buttonCenter = button.AbsolutePosition + button.AbsoluteSize / 2

        for _, candidate in ipairs(hudRoot:GetDescendants()) do
            if candidate.Name == "IconPlate"
                and candidate:IsA("GuiObject")
                and not usedPlates[candidate]
                and not candidate:IsDescendantOf(button)
                and not belongsToAnotherButton(candidate, button) then

                local candidateCenter = candidate.AbsolutePosition + candidate.AbsoluteSize / 2
                local distance = (candidateCenter - buttonCenter).Magnitude
                if distance < bestDistance then
                    bestDistance = distance
                    bestPlate = candidate
                end
            end
        end

        return bestPlate
    end

    local fixedCount = 0
    for _, button in ipairs(actionButtons) do
        local plate = button:FindFirstChild("IconPlate", true)
        if not (plate and plate:IsA("GuiObject")) then
            plate = nearestLoosePlate(button)
        end

        if plate and plate:IsA("GuiObject") then
            usedPlates[plate] = true

            if plate.Parent ~= button then
                -- Preserve child appearance; make its position relative to its own button.
                plate.Parent = button
            end

            local iconSize = math.max(18, math.min(buttonHeight - 10, 36))
            plate.AnchorPoint = Vector2.new(0, 0.5)
            plate.Position = UDim2.new(0, 5, 0.5, 0)
            plate.Size = UDim2.fromOffset(iconSize, iconSize)
            plate.Visible = true
            plate.ZIndex = button.ZIndex + 1

            for _, child in ipairs(plate:GetDescendants()) do
                if child:IsA("GuiObject") then
                    child.ZIndex = math.max(child.ZIndex, plate.ZIndex + 1)
                end
            end

            fixedCount += 1
        end
    end

    if fixedCount > 0 then
        print("[TASK 19] Existing IconPlates repositioned inside buttons:", fixedCount .. "/" .. #actionButtons)
    else
        warn("[TASK 19] No existing IconPlate objects found under HUDRoot; no new plates were created.")
    end
end

local function applyLayout()
    local view = getViewport()
    local touch = UserInputService.TouchEnabled
    local phone = view.X < 700
    local tablet = touch and not phone or (not touch and view.X < 1000)

    local buttonWidth, buttonHeight, xMargin, textSize
    local statsWidth, statsHeight, statsBottom
    local statsTitleSize, statsValueSize
    local luckWidth, luckHeight, luckTop
    local rollWidth, rollHeight, rollBottom
    local rollCenterX = 0.5

    if phone then
        buttonWidth, buttonHeight, xMargin, textSize = 104, 42, 9, 11
        statsWidth, statsHeight, statsBottom = 118, 44, 8
        statsTitleSize, statsValueSize = 7, 9
        luckWidth, luckHeight, luckTop = 116, 34, 10
        rollWidth, rollHeight, rollBottom = 150, 60, 8
    elseif tablet then
        buttonWidth, buttonHeight, xMargin, textSize = 132, 48, 16, 12
        statsWidth, statsHeight, statsBottom = 190, 52, 12
        statsTitleSize, statsValueSize = 8, 11
        luckWidth, luckHeight, luckTop = 140, 40, 14
        rollWidth, rollHeight, rollBottom = 220, 78, 12
    else
        buttonWidth, buttonHeight, xMargin, textSize = 154, 50, 18, 13
        statsWidth, statsHeight, statsBottom = 350, 76, 18
        statsTitleSize, statsValueSize = 8, 12
        luckWidth, luckHeight, luckTop = 164, 44, 16
        rollWidth, rollHeight, rollBottom = 270, 90, 16
    end

    for _, spec in ipairs(buttonSpecs) do
        local button = hudRoot:FindFirstChild(spec.Button)
        if button and button:IsA("TextButton") then
            button.Size = UDim2.fromOffset(buttonWidth, buttonHeight)
            button.Text = spec.Text
            button.TextSize = textSize
            button.Font = Enum.Font.GothamBold
            button.TextColor3 = C.Text
            button.BackgroundColor3 = spec.Color
            button.BackgroundTransparency = 0
            button.BorderSizePixel = 0
            button.AutoButtonColor = true
            button.ZIndex = 20

            if spec.Button == "GardenButton" then
                button.AnchorPoint = Vector2.new(0, 0.5)
                button.Position = UDim2.new(0, xMargin, 0.42, 0)
            elseif spec.Button == "BookButton" then
                button.AnchorPoint = Vector2.new(0, 0.5)
                button.Position = UDim2.new(0, xMargin, 0.54, 0)
            elseif spec.Button == "BagButton" then
                button.AnchorPoint = Vector2.new(1, 0.5)
                button.Position = UDim2.new(1, -xMargin, 0.42, 0)
            elseif spec.Button == "DailyButton" then
                button.AnchorPoint = Vector2.new(1, 0.5)
                button.Position = UDim2.new(1, -xMargin, 0.54, 0)
            end
        end
    end

    if upgradeButton and upgradeButton:IsA("TextButton") then
        upgradeButton.AnchorPoint = Vector2.new(1, 0.5)
        upgradeButton.Position = UDim2.new(1, -xMargin, 0.67, 0)
        upgradeButton.Size = UDim2.fromOffset(buttonWidth, buttonHeight)
        upgradeButton.Text = "⚡  UPGRADE"
        upgradeButton.TextSize = textSize
        upgradeButton.Font = Enum.Font.GothamBold
        upgradeButton.TextColor3 = C.Text
        upgradeButton.BackgroundColor3 = C.Purple
        upgradeButton.BackgroundTransparency = 0
        upgradeButton.BorderSizePixel = 0
        upgradeButton.ZIndex = 20
    end

    -- Fix only the existing IconPlate objects after button positions and sizes are applied.
    fixExistingIconPlates(buttonHeight)

    if statsPanel then
        statsPanel.AnchorPoint = Vector2.new(0, 1)
        statsPanel.Position = UDim2.new(0, xMargin, 1, -statsBottom)
        statsPanel.Size = UDim2.fromOffset(statsWidth, statsHeight)
        statsPanel.ZIndex = 10

        local statCards = {
            {"MoneyCard", "MoneyValue"},
            {"IncomeCard", "IncomeValue"},
            {"SlotsCard", "SlotsValue"}
        }
        for _, info in ipairs(statCards) do
            local card = statsPanel:FindFirstChild(info[1])
            if card then
                local title = card:FindFirstChild("Title")
                local value = card:FindFirstChild(info[2])
                if title and title:IsA("TextLabel") then
                    title.TextSize = statsTitleSize
                end
                if value and value:IsA("TextLabel") then
                    value.TextSize = statsValueSize
                end
            end
        end
    end

    if luckRoot then
        luckRoot.AnchorPoint = Vector2.new(1, 0)
        luckRoot.Position = UDim2.new(1, -xMargin, 0, luckTop)
        luckRoot.Size = UDim2.fromOffset(luckWidth, luckHeight)
        luckRoot.ZIndex = 20
    end
    if luckLabel then
        luckLabel.Size = UDim2.fromScale(1, 1)
        luckLabel.TextSize = textSize + 2
        luckLabel.ZIndex = 21
    end

    if rollContainer then
        rollContainer.AnchorPoint = Vector2.new(0.5, 1)
        rollContainer.Position = UDim2.new(rollCenterX, 0, 1, -rollBottom)
        rollContainer.Size = UDim2.fromOffset(rollWidth, rollHeight)
    end
end

local panelGuiNames = {
    "LuckyBrainrot_GardenHUD",
    "LuckyBrainrot_InventoryGui",
    "LuckyBrainrot_CollectionGui",
    "LuckyBrainrot_DailyRewardsGui",
    "LuckyBrainrot_UpgradeGui"
}

local panelNames = {
    "GardenOverviewPanel",
    "BagMain",
    "SellMain",
    "CollectionPanel",
    "DailyRewardsPanel",
    "UpgradePanel"
}

local function anyPanelOpen()
    for _, guiName in ipairs(panelGuiNames) do
        local screenGui = findGui(guiName)
        if screenGui then
            for _, panelName in ipairs(panelNames) do
                local panel = findDescendant(screenGui, panelName)
                if panel and panel:IsA("GuiObject") and panel.Visible then
                    return true
                end
            end
        end
    end
    return false
end

local function applyModalVisibility()
    local open = anyPanelOpen()
    if hudRoot then
        hudRoot.Visible = not open
    end
    if rollGui then
        rollGui.Enabled = not open
    end
end

-- Wait for the existing GUI LocalScripts to create their toggles.
for _, spec in ipairs(buttonSpecs) do
    local deadline = os.clock() + 25
    local connected = false

    repeat
        connected = bindExistingToggle(spec)
        if not connected then
            task.wait(0.25)
        end
    until connected or os.clock() >= deadline

    if not connected then
        warn("[TASK 19] Existing toggle not found:", spec.Gui, spec.Toggle)
    end
end

-- Keep all working panels, but make their original GUI containers persistent.
for _, guiName in ipairs(panelGuiNames) do
    local screenGui = findGui(guiName)
    if screenGui then
        screenGui.ResetOnSpawn = false
    end
end

local oldGardenGui = findGui("LuckyBrainrot_GardenHUD")
local oldHudContainer = findDescendant(oldGardenGui, "HUDContainer")
if oldHudContainer and oldHudContainer:IsA("GuiObject") then
    oldHudContainer.Visible = false
end

-- Apply responsive layout and update the live stats.
applyLayout()
updateStats()
updateLuck()
applyModalVisibility()


if Workspace.CurrentCamera then
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    local camera = Workspace.CurrentCamera
    if camera then
        camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
    end
    task.defer(applyLayout)
end)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(applyLayout)

player:GetAttributeChangedSignal("GardenName"):Connect(updateStats)
player:GetAttributeChangedSignal("RollLuckMultiplier"):Connect(updateLuck)
player:GetAttributeChangedSignal("RollUpgradeLevel"):Connect(updateLuck)

local stats = player:FindFirstChild("leaderstats")
local money = stats and stats:FindFirstChild("Money")
if money then
    money:GetPropertyChangedSignal("Value"):Connect(updateStats)
end

task.spawn(function()
    while playerGui.Parent do
        updateStats()
        updateLuck()
        applyModalVisibility()
        task.wait(0.25)
    end
end)

print("[LUCKY BRAINROT] TASK 19 NEW UI READY")
]==]

local controller = StarterPlayerScripts:FindFirstChild("LuckyBrainrot_NewUIController")
if controller then
    assert(controller:IsA("LocalScript"),
        "StarterPlayerScripts.LuckyBrainrot_NewUIController must be a LocalScript")
else
    controller = Instance.new("LocalScript")
    controller.Name = "LuckyBrainrot_NewUIController"
    controller.Parent = StarterPlayerScripts
end

controller.Source = controllerSource
controller.Disabled = false

print("========================================")
print("[LUCKY BRAINROT] TASK 19 NEW UI INSTALLED")
print("Main UI: LuckyBrainrot_MainUI / HUDRoot")
print("Reused: Garden, Book, Daily, Upgrade and Roll gameplay systems")
print("Panel actions: Garden/Book/Daily use BindableEvent requests; no GuiButton:Activate()")
print("Legacy TASK 17 MainUIClient is kept disabled to prevent a duplicate HUD controller.")
print("Bag flow: BagButton -> BagMain -> SELL -> SellMain")
print("Bag selection and Sell 1 / Sell All use existing remotes")
print("Added: responsive StatsPanel, LuckLabel, BagMain and SellMain")
print("Obsolete LocalScripts removed:", removedLegacyScripts)
print("Unverified legacy layout controllers kept disabled:", disabledControllers)
print("Preserved: Garden Overview, Collection, Daily Rewards, Upgrade, Roll, gameplay services and DataStore")
print("Next: Stop -> Play, test each of the five buttons and Roll.")
