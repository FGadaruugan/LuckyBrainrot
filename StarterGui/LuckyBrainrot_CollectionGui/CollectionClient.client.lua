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