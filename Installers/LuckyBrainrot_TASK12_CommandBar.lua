-- LUCKY BRAINROT TASK 12 INSTALLER
-- Run in Roblox Studio Command Bar while NOT in Play mode.
-- Updates existing objects and adds the SellService without duplicates.

local ServerScriptService = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")

local function upsertSource(parent, name, className, source)
    local object = parent:FindFirstChild(name)

    if object then
        assert(
            object:IsA(className),
            object:GetFullName() .. " must be a " .. className
        )
    else
        object = Instance.new(className)
        object.Name = name
        object.Parent = parent
    end

    object.Source = source
    object.Disabled = false
    return object
end

upsertSource(
    ServerScriptService,
    "LuckyBrainrot_SellService",
    "Script",
    [==[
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
]==]
)

local inventoryGui = StarterGui:FindFirstChild("LuckyBrainrot_InventoryGui")
assert(
    inventoryGui and inventoryGui:IsA("ScreenGui"),
    "Missing ScreenGui: StarterGui.LuckyBrainrot_InventoryGui"
)

upsertSource(
    inventoryGui,
    "InventoryClient",
    "LocalScript",
    [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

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
        row.Size = UDim2.new(1, -8, 0, 110)
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.LayoutOrder = index
        row.Parent = list

        local button = Instance.new("TextButton")
        button.Name = "ItemCard_" .. item.Name
        button.Size = UDim2.new(1, 0, 0, 70)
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
        button.TextSize = 13
        button.Font = Enum.Font.GothamBold
        button.TextWrapped = true
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.TextYAlignment = Enum.TextYAlignment.Center
        button.Parent = row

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

        local sellOne = Instance.new("TextButton")
        sellOne.Name = "SellOneButton"
        sellOne.Position = UDim2.new(0, 0, 0, 76)
        sellOne.Size = UDim2.new(0.49, -3, 0, 29)
        sellOne.BackgroundColor3 = Color3.fromRGB(38, 145, 100)
        sellOne.BorderSizePixel = 0
        sellOne.Text = "SELL 1  " .. formatMoney(unitSellPrice)
        sellOne.TextColor3 = Color3.fromRGB(255, 255, 255)
        sellOne.TextSize = 11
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
        sellAll.Position = UDim2.new(0.51, 3, 0, 76)
        sellAll.Size = UDim2.new(0.49, -3, 0, 29)
        sellAll.BackgroundColor3 = Color3.fromRGB(190, 95, 65)
        sellAll.BorderSizePixel = 0
        sellAll.Text = "SELL ALL  " .. formatMoney(unitSellPrice * item.Value)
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
                    sellAll.Text = "SELL ALL  " .. formatMoney(unitSellPrice * item.Value)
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

print("[LUCKY BRAINROT] INVENTORY CLIENT TASK 12 READY")
]==]
)

print("[LUCKY BRAINROT] TASK 12 INSTALLED")
print("Added/Updated: SellService")
print("Updated: InventoryClient")
print("Added at runtime: LuckyBrainrotRemotes.SellBrainrot")
