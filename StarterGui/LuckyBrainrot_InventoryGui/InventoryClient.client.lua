local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = RS:WaitForChild("LuckyBrainrotRemotes")

local SelectRemote = remotes:WaitForChild("SelectBrainrot")
local MessageRemote = remotes:WaitForChild("PlacementMessage")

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

local function clearGeneratedItems()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject")
            and (child.Name:match("^ItemCard_") or child.Name == "EmptyLabel") then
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
            setSelectedText("Selected: None")
        end
        task.defer(function()
            if inventory then
                -- Rebuild is assigned below before events can fire.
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

        if not selectedItem or not selectedItem:IsA("IntValue") or selectedItem.Value <= 0 then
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
        local isSelected = selectedId == item.Name
        local rarityColor = RarityColors[rarity] or RarityColors.Common

        local button = Instance.new("TextButton")
        button.Name = "ItemCard_" .. item.Name
        button.Size = UDim2.new(1, -8, 0, 76)
        button.LayoutOrder = index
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
        button.TextSize = 13
        button.Font = Enum.Font.GothamBold
        button.TextWrapped = true
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.TextYAlignment = Enum.TextYAlignment.Center
        button.Parent = list

        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 12)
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
        local count = selectedItem and selectedItem.Value or 0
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
    messageVersion += 1
    local version = messageVersion

    selectedLabel.Text = tostring(text)
    selectedLabel.TextColor3 = Color3.fromRGB(255, 220, 135)

    task.delay(2.5, function()
        if messageVersion == version and selectedLabel.Parent then
            if selectedId and selectedName then
                local selectedItem = inventory and inventory:FindFirstChild(selectedId)
                local count = selectedItem and selectedItem.Value or 0
                selectedLabel.Text = "Selected: " .. selectedName .. "  x" .. count
                selectedLabel.TextColor3 = Color3.fromRGB(120, 235, 165)
            else
                selectedLabel.Text = "Selected: None"
                selectedLabel.TextColor3 = Color3.fromRGB(220, 225, 235)
            end
        end
    end)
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

print("[LUCKY BRAINROT] INVENTORY CLIENT TASK 10 READY")