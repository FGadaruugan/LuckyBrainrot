-- LUCKY BRAINROT TASK 17: MOBILE UI OPTIMIZATION
-- Run in Roblox Studio Edit mode Command Bar (not during Play).

local StarterPlayer = game:GetService("StarterPlayer")
local StarterGui = game:GetService("StarterGui")

local inventoryClientSource = [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = RS:WaitForChild("LuckyBrainrotRemotes")

local SelectRemote = remotes:WaitForChild("SelectBrainrot")
local MessageRemote = remotes:WaitForChild("PlacementMessage")
local SellRemote = remotes:WaitForChild("SellBrainrot")

local gui = script.Parent
local toggle = gui:WaitForChild("InventoryToggle")
local panel = gui:WaitForChild("InventoryPanel")
local list = panel:WaitForChild("ItemList")
local selectedLabel = panel:WaitForChild("SelectedLabel")

local selectedId = nil
local selectedName = nil
local inventory = nil
local folderConnections = {}
local itemConnections = {}
local messageVersion = 0
local sellBusy = {}
local confirmingAll = {}
local rebuildInventory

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

local DefaultMeta = {
    NoobiniPizzanini = {Emoji = "🍕", Rarity = "Common", Odds = 2},
    LiriliLarila = {Emoji = "🐘", Rarity = "Uncommon", Odds = 4},
    BrrBrrPatapim = {Emoji = "🌳", Rarity = "Rare", Odds = 8},
    TralaleroTralala = {Emoji = "🦈", Rarity = "Epic", Odds = 16},
    BombardiroCrocodilo = {Emoji = "🐊", Rarity = "Legendary", Odds = 32},
    CappuccinoAssassino = {Emoji = "☕", Rarity = "Mythic", Odds = 64},
    TungTungTungSahur = {Emoji = "🥁", Rarity = "Secret", Odds = 128},
    TrippiTroppi = {Emoji = "🦐", Rarity = "Celestial", Odds = 256}
}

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

local function isCompactLayout()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    return UserInputService.TouchEnabled or viewport.X <= 620
end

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

local function setSelectedText(text, color)
    messageVersion += 1
    selectedLabel.Text = text
    if color then
        selectedLabel.TextColor3 = color
    end
end

local function restoreSelectionLabel()
    if selectedId and selectedName then
        local selectedItem = inventory and inventory:FindFirstChild(selectedId)
        local count = selectedItem and selectedItem:IsA("IntValue")
            and selectedItem.Value or 0

        selectedLabel.Text = "Selected: " .. selectedName .. "  x" .. count
        selectedLabel.TextColor3 = Color3.fromRGB(120, 235, 165)
    else
        selectedLabel.Text = "Selected: None"
        selectedLabel.TextColor3 = Color3.fromRGB(220, 225, 235)
    end
end

local function showStatus(text, color)
    setSelectedText(text, color)
    local version = messageVersion

    task.delay(2.5, function()
        if messageVersion == version and selectedLabel.Parent then
            restoreSelectionLabel()
        end
    end)
end

local function clearGeneratedItems()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject")
            and (
                child.Name:match("^ItemCard_")
                or child.Name:match("^ItemRow_")
                or child.Name == "EmptyLabel"
            ) then
            child:Destroy()
        end
    end
end

local function clearConnections()
    for _, connection in ipairs(folderConnections) do
        connection:Disconnect()
    end
    table.clear(folderConnections)

    for item, itemList in pairs(itemConnections) do
        for _, connection in ipairs(itemList) do
            connection:Disconnect()
        end
        itemConnections[item] = nil
    end
end

local function connectItem(item)
    if not item:IsA("IntValue") or itemConnections[item] then
        return
    end

    local itemList = {}
    itemConnections[item] = itemList

    table.insert(itemList, item:GetPropertyChangedSignal("Value"):Connect(function()
        if selectedId == item.Name and item.Value <= 0 then
            selectedId = nil
            selectedName = nil
            setSelectedText("Selected: None", Color3.fromRGB(220, 225, 235))
        end

        task.defer(function()
            if inventory then
                rebuildInventory()
            end
        end)
    end))

    for _, attributeName in ipairs({
        "DisplayName", "Rarity", "Odds", "MoneyPerSecond", "Emoji"
    }) do
        table.insert(itemList, item:GetAttributeChangedSignal(attributeName):Connect(function()
            task.defer(function()
                if inventory then
                    rebuildInventory()
                end
            end)
        end))
    end
end

local function selectItem(id, name)
    selectedId = id
    selectedName = name

    setSelectedText("Selected: " .. name, Color3.fromRGB(120, 235, 165))
    SelectRemote:FireServer(id)
end

local function sellItem(id, mode)
    if sellBusy[id] then
        return
    end

    sellBusy[id] = true

    local ok, response = pcall(function()
        return SellRemote:InvokeServer(id, mode)
    end)

    sellBusy[id] = nil

    if not ok or type(response) ~= "table" then
        showStatus("SELL FAILED - SERVER ERROR", Color3.fromRGB(255, 110, 110))
        return
    end

    if response.Success then
        showStatus(
            "SOLD x" .. tostring(response.Amount)
                .. "  +" .. formatMoney(response.Total),
            Color3.fromRGB(105, 245, 155)
        )
    else
        showStatus(
            tostring(response.Message or "SELL FAILED"),
            Color3.fromRGB(255, 145, 110)
        )
    end
end

function rebuildInventory()
    clearGeneratedItems()

    if not inventory then
        selectedLabel.Text = "Inventory loading..."
        return
    end

    local items = {}

    for _, item in ipairs(inventory:GetChildren()) do
        if item:IsA("IntValue") and item.Value > 0 then
            table.insert(items, item)
        end
    end

    table.sort(items, function(a, b)
        local aName = a:GetAttribute("DisplayName") or a.Name
        local bName = b:GetAttribute("DisplayName") or b.Name
        return aName < bName
    end)

    if selectedId then
        local selectedItem = inventory:FindFirstChild(selectedId)

        if not selectedItem or not selectedItem:IsA("IntValue")
            or selectedItem.Value <= 0 then
            selectedId = nil
            selectedName = nil
            setSelectedText("Selected: None")
        end
    end

    for index, item in ipairs(items) do
        local meta = DefaultMeta[item.Name] or {}
        local displayName = item:GetAttribute("DisplayName") or item.Name
        local rarity = item:GetAttribute("Rarity") or meta.Rarity or "Common"
        local odds = item:GetAttribute("Odds") or meta.Odds or "?"
        local emoji = item:GetAttribute("Emoji") or meta.Emoji or "🧩"
        local income = tonumber(item:GetAttribute("MoneyPerSecond")) or 0
        local unitSellPrice = SellValues[item.Name] or math.max(1, math.floor(income * 5))
        local isSelected = selectedId == item.Name
        local rarityColor = RarityColors[rarity] or RarityColors.Common

        local row = Instance.new("Frame")
        row.Name = "ItemRow_" .. item.Name
        local compact = isCompactLayout()
        row.Size = UDim2.new(1, -8, 0, compact and 124 or 110)
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.LayoutOrder = index
        row.Parent = list

        local button = Instance.new("TextButton")
        button.Name = "ItemCard_" .. item.Name
        button.Size = UDim2.new(1, 0, 0, compact and 72 or 70)
        button.Position = UDim2.new(0, 0, 0, 0)
        button.BorderSizePixel = 0
        button.AutoButtonColor = true
        button.BackgroundColor3 = isSelected
            and Color3.fromRGB(42, 112, 88)
            or Color3.fromRGB(43, 59, 82)
        button.Text = string.format(
            "%s  %s  x%d\n%s  •  1 in %s\n%s/s each  •  %s/s total",
            emoji,
            displayName,
            item.Value,
            string.upper(rarity),
            tostring(odds),
            formatMoney(income),
            formatMoney(income * item.Value)
        )
        button.TextColor3 = Color3.fromRGB(245, 248, 255)
        button.TextSize = compact and 11 or 13
        button.Font = Enum.Font.GothamBold
        button.TextWrapped = true
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.TextYAlignment = Enum.TextYAlignment.Center
        button.Parent = row

        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, compact and 9 or 12)
        padding.PaddingRight = UDim.new(0, 8)
        padding.Parent = button

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 9)
        corner.Parent = button

        local stroke = Instance.new("UIStroke")
        stroke.Color = isSelected and Color3.fromRGB(110, 245, 170) or rarityColor
        stroke.Transparency = isSelected and 0.05 or 0.35
        stroke.Thickness = isSelected and 2 or 1
        stroke.Parent = button

        button.Activated:Connect(function()
            selectItem(item.Name, displayName)
            rebuildInventory()
        end)

        local sellOne = Instance.new("TextButton")
        sellOne.Name = "SellOneButton"
        sellOne.Position = UDim2.new(0, 0, 0, compact and 78 or 76)
        sellOne.Size = UDim2.new(0.49, -3, 0, compact and 40 or 29)
        sellOne.BackgroundColor3 = Color3.fromRGB(38, 145, 100)
        sellOne.BorderSizePixel = 0
        sellOne.Text = compact and "SELL 1" or ("SELL 1  " .. formatMoney(unitSellPrice))
        sellOne.TextColor3 = Color3.fromRGB(255, 255, 255)
        sellOne.TextSize = compact and 12 or 11
        sellOne.Font = Enum.Font.GothamBold
        sellOne.Parent = row

        local sellOneCorner = Instance.new("UICorner")
        sellOneCorner.CornerRadius = UDim.new(0, 7)
        sellOneCorner.Parent = sellOne

        sellOne.Activated:Connect(function()
            sellItem(item.Name, "One")
        end)

        local sellAll = Instance.new("TextButton")
        sellAll.Name = "SellAllButton"
        sellAll.Position = UDim2.new(0.51, 3, 0, compact and 78 or 76)
        sellAll.Size = UDim2.new(0.49, -3, 0, compact and 40 or 29)
        sellAll.BackgroundColor3 = Color3.fromRGB(190, 95, 65)
        sellAll.BorderSizePixel = 0
        sellAll.Text = compact and "SELL ALL" or ("SELL ALL  " .. formatMoney(unitSellPrice * item.Value))
        sellAll.TextColor3 = Color3.fromRGB(255, 255, 255)
        sellAll.TextSize = 11
        sellAll.Font = Enum.Font.GothamBold
        sellAll.Parent = row

        local sellAllCorner = Instance.new("UICorner")
        sellAllCorner.CornerRadius = UDim.new(0, 7)
        sellAllCorner.Parent = sellAll

        sellAll.Activated:Connect(function()
            if confirmingAll[item.Name] then
                confirmingAll[item.Name] = nil
                sellItem(item.Name, "All")
                return
            end

            confirmingAll[item.Name] = true
            sellAll.Text = "CONFIRM ALL?"
            sellAll.BackgroundColor3 = Color3.fromRGB(210, 65, 65)

            task.delay(3, function()
                if confirmingAll[item.Name] and sellAll.Parent then
                    confirmingAll[item.Name] = nil
                    sellAll.Text = compact and "SELL ALL" or ("SELL ALL  " .. formatMoney(unitSellPrice * item.Value))
                    sellAll.BackgroundColor3 = Color3.fromRGB(190, 95, 65)
                end
            end)
        end)
    end

    if #items == 0 then
        local empty = Instance.new("TextLabel")
        empty.Name = "EmptyLabel"
        empty.Size = UDim2.new(1, -8, 0, 76)
        empty.BackgroundTransparency = 1
        empty.Text = "No Brainrot yet.\nRoll to find your first Brainrot!"
        empty.TextColor3 = Color3.fromRGB(190, 200, 215)
        empty.TextSize = 14
        empty.Font = Enum.Font.GothamBold
        empty.TextWrapped = true
        empty.Parent = list
    end

    if selectedId and selectedName then
        local selectedItem = inventory:FindFirstChild(selectedId)
        local count = selectedItem and selectedItem:IsA("IntValue")
            and selectedItem.Value or 0
        selectedLabel.Text = "Selected: " .. selectedName .. "  x" .. count
    elseif selectedLabel.Text == "" or selectedLabel.Text:match("^Selected:") then
        selectedLabel.Text = "Selected: None"
        selectedLabel.TextColor3 = Color3.fromRGB(220, 225, 235)
    end
end

local function connectInventory(folder)
    clearConnections()
    inventory = folder

    table.insert(folderConnections, inventory.ChildAdded:Connect(function(item)
        connectItem(item)
        rebuildInventory()
    end))

    table.insert(folderConnections, inventory.ChildRemoved:Connect(function(item)
        local itemList = itemConnections[item]
        if itemList then
            for _, connection in ipairs(itemList) do
                connection:Disconnect()
            end
            itemConnections[item] = nil
        end
        rebuildInventory()
    end))

    for _, item in ipairs(inventory:GetChildren()) do
        connectItem(item)
    end

    rebuildInventory()
end

toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
end)

MessageRemote.OnClientEvent:Connect(function(text)
    showStatus(
        tostring(text),
        Color3.fromRGB(255, 220, 135)
    )
end)

local existing = player:FindFirstChild("BrainrotInventory")

if existing then
    connectInventory(existing)
else
    table.insert(folderConnections, player.ChildAdded:Connect(function(child)
        if child.Name == "BrainrotInventory" and child:IsA("Folder") then
            connectInventory(child)
        end
    end))
end

if list:IsA("ScrollingFrame") then
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.ScrollBarThickness = 6
end

local layout = list:FindFirstChildOfClass("UIListLayout")
if not layout then
    layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 7)
    layout.Parent = list
end

local camera = workspace.CurrentCamera
if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        task.defer(function()
            if inventory then
                rebuildInventory()
            end
        end)
    end)
end

print("[LUCKY BRAINROT] INVENTORY CLIENT TASK 12 MOBILE READY")]==]

local mobileControllerSource = [==[
-- LUCKY BRAINROT TASK 17: RESPONSIVE MOBILE UI CONTROLLER
-- Responsive touch layout for existing GUIs; desktop values are restored.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local originals = setmetatable({}, {__mode = "k"})
local scheduled = false

local function viewportSize()
    local camera = Workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

local function isCompact()
    local view = viewportSize()
    return UserInputService.TouchEnabled or view.X <= 620
end

local function remember(object, property)
    local record = originals[object]
    if not record then
        record = {}
        originals[object] = record
    end
    if record[property] == nil then
        record[property] = object[property]
    end
    return record[property]
end

local function setResponsive(object, property, value)
    remember(object, property)
    object[property] = value
end

local function restore(object, property)
    local record = originals[object]
    if record and record[property] ~= nil then
        object[property] = record[property]
    end
end

local function findGui(guiName)
    return playerGui:FindFirstChild(guiName)
end

local function findDescendant(parent, name)
    return parent and parent:FindFirstChild(name, true) or nil
end

local function setToggle(guiName, toggleName, shortText, index, compact, width)
    local screenGui = findGui(guiName)
    local button = findDescendant(screenGui, toggleName)
    if not button or not button:IsA("GuiButton") then return end

    if compact then
        setResponsive(button, "AnchorPoint", Vector2.new(0.5, 1))
        setResponsive(button, "Position", UDim2.new((index - 0.5) / 4, 0, 1, -46))
        setResponsive(button, "Size", UDim2.fromOffset(width, 42))
        setResponsive(button, "Text", shortText)
        setResponsive(button, "TextSize", 10)
        setResponsive(button, "ZIndex", 100)
        if screenGui and screenGui:IsA("ScreenGui") then
            setResponsive(screenGui, "DisplayOrder", 80 + index)
        end
    else
        restore(button, "AnchorPoint")
        restore(button, "Position")
        restore(button, "Size")
        restore(button, "Text")
        restore(button, "TextSize")
        restore(button, "ZIndex")
        if screenGui and screenGui:IsA("ScreenGui") then
            restore(screenGui, "DisplayOrder")
        end
    end
end

local panelConfigs = {
    {Gui = "LuckyBrainrot_InventoryGui", Panel = "InventoryPanel",
        Width = 0.94, Height = 0.82, Y = 0.45,
        List = "ItemList", CellHeight = 124},
    {Gui = "LuckyBrainrot_GardenHUD", Panel = "GardenOverviewPanel",
        Width = 0.94, Height = 0.82, Y = 0.45,
        List = "SlotList", CellHeight = 76},
    {Gui = "LuckyBrainrot_CollectionGui", Panel = "CollectionPanel",
        Width = 0.94, Height = 0.84, Y = 0.45,
        List = "CollectionList", CellHeight = 120},
    {Gui = "LuckyBrainrot_DailyRewardsGui", Panel = "DailyRewardsPanel",
        Width = 0.94, Height = 0.84, Y = 0.45,
        List = "RewardList", CellHeight = 82},
}

local function configurePanel(config, compact, view)
    local screenGui = findGui(config.Gui)
    local panel = findDescendant(screenGui, config.Panel)
    if not panel or not panel:IsA("GuiObject") then return end

    if compact then
        setResponsive(panel, "AnchorPoint", Vector2.new(0.5, 0.5))
        setResponsive(panel, "Position", UDim2.new(0.5, 0, config.Y, 0))
        setResponsive(panel, "Size", UDim2.new(config.Width, 0, config.Height, 0))
    else
        restore(panel, "AnchorPoint")
        restore(panel, "Position")
        restore(panel, "Size")
    end

    local constraint = panel:FindFirstChildOfClass("UISizeConstraint")
    if constraint then
        if compact then
            setResponsive(constraint, "MinSize", Vector2.new(280, 320))
            setResponsive(constraint, "MaxSize", Vector2.new(760, 760))
        else
            restore(constraint, "MinSize")
            restore(constraint, "MaxSize")
        end
    end

    local close = findDescendant(panel, "CloseButton")
        or findDescendant(panel, "Close")
    if close and close:IsA("GuiButton") then
        if compact then
            setResponsive(close, "Size", UDim2.fromOffset(42, 40))
        else
            restore(close, "Size")
        end
    end

    local claim = findDescendant(panel, "ClaimButton")
    if claim and claim:IsA("GuiButton") then
        if compact then
            setResponsive(claim, "Size", UDim2.new(1, -28, 0, 52))
        else
            restore(claim, "Size")
        end
    end

    if config.List then
        local list = findDescendant(panel, config.List)
        if list and list:IsA("ScrollingFrame") then
            if compact then
                setResponsive(list, "ScrollBarThickness", 4)
                setResponsive(list, "ScrollingDirection", Enum.ScrollingDirection.Y)
                setResponsive(list, "AutomaticCanvasSize", Enum.AutomaticSize.Y)
                setResponsive(list, "CanvasSize", UDim2.new(0, 0, 0, 0))
            else
                restore(list, "ScrollBarThickness")
                restore(list, "ScrollingDirection")
                restore(list, "AutomaticCanvasSize")
                restore(list, "CanvasSize")
            end

            local grid = list:FindFirstChildOfClass("UIGridLayout")
            if grid then
                if compact then
                    local columns = view.X >= 620 and 2 or 1
                    setResponsive(grid, "FillDirectionMaxCells", columns)
                    if columns == 1 then
                        setResponsive(grid, "CellSize",
                            UDim2.new(1, -12, 0, config.CellHeight or 90))
                    else
                        setResponsive(grid, "CellSize",
                            UDim2.new(0.5, -6, 0, config.CellHeight or 90))
                    end
                    setResponsive(grid, "CellPadding", UDim2.fromOffset(8, 8))
                else
                    restore(grid, "FillDirectionMaxCells")
                    restore(grid, "CellSize")
                    restore(grid, "CellPadding")
                end
            end
        end
    end
end

local function ensureScale(parent, name)
    local scale = parent:FindFirstChild(name)
    if not scale then
        scale = Instance.new("UIScale")
        scale.Name = name
        scale.Scale = 1
        scale.Parent = parent
    end
    return scale
end

local function configureScaledContainer(guiName, containerName, scaleValue, compact, moveAboveDock)
    local screenGui = findGui(guiName)
    local container = findDescendant(screenGui, containerName)
    if not container or not container:IsA("GuiObject") then return end

    local scale = ensureScale(container, "LuckyBrainrotMobileScale")
    if compact then
        setResponsive(scale, "Scale", scaleValue)
        if moveAboveDock then
            setResponsive(container, "AnchorPoint", Vector2.new(0.5, 1))
            setResponsive(container, "Position", UDim2.new(0.5, 0, 1, -112))
        end
    else
        restore(scale, "Scale")
        if moveAboveDock then
            restore(container, "AnchorPoint")
            restore(container, "Position")
        end
    end
end

local function configureUpgradePanel(compact, view)
    local screenGui = findGui("LuckyBrainrot_UpgradeGui")
    local panel = findDescendant(screenGui, "UpgradePanel")
    if not panel or not panel:IsA("GuiObject") then return end

    local scale = ensureScale(panel, "LuckyBrainrotMobileScale")
    if compact then
        -- Keep the upgrade button small and dock it to the right above the bottom controls.
        local scaleValue = view.X <= 390 and 0.62 or 0.68
        setResponsive(scale, "Scale", scaleValue)
        setResponsive(panel, "AnchorPoint", Vector2.new(1, 0.5))
        setResponsive(panel, "Position", UDim2.new(1, -12, 0.62, 0))
    else
        restore(scale, "Scale")
        restore(panel, "AnchorPoint")
        restore(panel, "Position")
    end
end

local function applyAll()
    scheduled = false
    local view = viewportSize()
    local compact = isCompact()

    if compact then
        local width = math.clamp((view.X - 48) / 4, 64, 96)
        setToggle("LuckyBrainrot_GardenHUD", "GardenOverviewToggle", "GARDEN", 1, true, width)
        setToggle("LuckyBrainrot_InventoryGui", "InventoryToggle", "BAG", 2, true, width)
        setToggle("LuckyBrainrot_CollectionGui", "CollectionToggle", "BOOK", 3, true, width)
        setToggle("LuckyBrainrot_DailyRewardsGui", "DailyRewardsToggle", "DAILY", 4, true, width)
    else
        setToggle("LuckyBrainrot_GardenHUD", "GardenOverviewToggle", "GARDEN", 1, false, 0)
        setToggle("LuckyBrainrot_InventoryGui", "InventoryToggle", "BAG", 2, false, 0)
        setToggle("LuckyBrainrot_CollectionGui", "CollectionToggle", "BOOK", 3, false, 0)
        setToggle("LuckyBrainrot_DailyRewardsGui", "DailyRewardsToggle", "DAILY", 4, false, 0)
    end

    for _, config in ipairs(panelConfigs) do
        configurePanel(config, compact, view)
    end

    if compact then
        -- Mobile HUD is deliberately more compact than the desktop layout.
        local hudScale = view.X <= 390 and 0.66 or 0.74
        local rollScale = view.X <= 390 and 0.70 or 0.78
        configureScaledContainer("LuckyBrainrot_GardenHUD", "HUDContainer", hudScale, true, false)
        configureScaledContainer("LuckyBrainrot_RollGui", "RollContainer", rollScale, true, true)
    else
        configureScaledContainer("LuckyBrainrot_GardenHUD", "HUDContainer", 1, false, false)
        configureScaledContainer("LuckyBrainrot_RollGui", "RollContainer", 1, false, true)
    end

    -- Upgrade is a small HUD control on phones, not a full-screen popup.
    configureUpgradePanel(compact, view)
end

local function scheduleApply()
    if scheduled then return end
    scheduled = true
    task.delay(0.12, applyAll)
end

playerGui.DescendantAdded:Connect(function(object)
    if object.Name == "InventoryToggle"
        or object.Name == "GardenOverviewToggle"
        or object.Name == "CollectionToggle"
        or object.Name == "DailyRewardsToggle"
        or object.Name == "InventoryPanel"
        or object.Name == "GardenOverviewPanel"
        or object.Name == "CollectionPanel"
        or object.Name == "DailyRewardsPanel"
        or object.Name == "UpgradePanel"
        or object:IsA("UIGridLayout") then
        scheduleApply()
    end
end)

local function connectCamera(camera)
    if camera then
        camera:GetPropertyChangedSignal("ViewportSize"):Connect(scheduleApply)
    end
    scheduleApply()
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    connectCamera(Workspace.CurrentCamera)
end)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(scheduleApply)

connectCamera(Workspace.CurrentCamera)
task.delay(0.4, applyAll)
task.delay(1.4, applyAll)

print("[LUCKY BRAINROT] TASK 17 MOBILE UI CONTROLLER READY")

]==]

local function upsertSource(parent, name, className, code)
    local object = parent:FindFirstChild(name)
    if object then
        assert(object:IsA(className), object:GetFullName() .. " must be a " .. className)
    else
        object = Instance.new(className)
        object.Name = name
        object.Parent = parent
    end

    object.Source = code
    if object:IsA("Script") or object:IsA("LocalScript") then
        object.Disabled = false
    end
    return object
end

local inventoryGui = StarterGui:FindFirstChild("LuckyBrainrot_InventoryGui")
assert(inventoryGui and inventoryGui:IsA("ScreenGui"),
    "Missing StarterGui.LuckyBrainrot_InventoryGui")
local inventoryClient = inventoryGui:FindFirstChild("InventoryClient")
assert(inventoryClient and inventoryClient:IsA("LocalScript"),
    "Missing existing InventoryClient LocalScript")

local starterScripts = StarterPlayer:FindFirstChildOfClass("StarterPlayerScripts")
assert(starterScripts, "StarterPlayerScripts service container is missing")

assert(StarterGui:FindFirstChild("LuckyBrainrot_GardenHUD"), "Missing Garden HUD")
assert(StarterGui:FindFirstChild("LuckyBrainrot_CollectionGui"), "Missing Collection GUI")
assert(StarterGui:FindFirstChild("LuckyBrainrot_DailyRewardsGui"), "Missing Daily Rewards GUI")
assert(StarterGui:FindFirstChild("LuckyBrainrot_RollGui"), "Missing Roll GUI")
assert(StarterGui:FindFirstChild("LuckyBrainrot_UpgradeGui"), "Missing Upgrade GUI")

upsertSource(inventoryGui, "InventoryClient", "LocalScript", inventoryClientSource)
upsertSource(
    starterScripts,
    "LuckyBrainrot_MobileUIController",
    "LocalScript",
    mobileControllerSource
)

print("[LUCKY BRAINROT] TASK 17 INSTALLED")
print("Updated: Inventory mobile cards and larger Sell buttons")
print("Added: Responsive controller for existing screens")
print("Mobile: bottom action bar - Garden / Bag / Book / Daily")
print("Mobile: adaptive panels, scrolling and responsive card columns")
print("Mobile: HUD and Roll size/position")
print("Desktop: original GUI positions restored")
print("Preserved: existing GUI names, gameplay services and DataStore")
