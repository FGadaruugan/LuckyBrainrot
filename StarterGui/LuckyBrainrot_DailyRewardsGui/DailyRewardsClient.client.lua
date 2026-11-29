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
