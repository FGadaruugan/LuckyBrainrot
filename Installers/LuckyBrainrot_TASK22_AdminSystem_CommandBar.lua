-- LUCKY BRAINROT TASK 22: ADMIN SYSTEM INSTALLER
-- Run in Roblox Studio Edit Mode > View > Command Bar.
-- Creates/updates only the Admin system; does not replace gameplay or player data scripts.

local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function ensure(parent, name, className)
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

local function corner(parent, radius)
    local item = parent:FindFirstChild("Task22Corner") or Instance.new("UICorner")
    item.Name = "Task22Corner"
    item.CornerRadius = UDim.new(0, radius)
    item.Parent = parent
end

local function stroke(parent, color)
    local item = parent:FindFirstChild("Task22Stroke") or Instance.new("UIStroke")
    item.Name = "Task22Stroke"
    item.Color = color
    item.Thickness = 1.5
    item.Transparency = 0.12
    item.Parent = parent
end

local function styleButton(button, color)
    button.BackgroundColor3 = color
    button.BorderSizePixel = 0
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.AutoButtonColor = true
    corner(button, 8)
end

local function makeLabel(parent, name, text, size, order)
    local label = ensure(parent, name, "TextLabel")
    label.LayoutOrder = order
    label.Size = UDim2.new(1, -12, 0, size)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(230, 239, 250)
    label.TextSize = 12
    label.Font = Enum.Font.GothamBold
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextWrapped = true
    label.Parent = parent
    return label
end

local function makeInput(parent, name, placeholder, order, height)
    local box = ensure(parent, name, "TextBox")
    box.LayoutOrder = order
    box.Size = UDim2.new(1, -12, 0, height or 38)
    box.BackgroundColor3 = Color3.fromRGB(34, 49, 69)
    box.BorderSizePixel = 0
    box.TextColor3 = Color3.fromRGB(245, 248, 255)
    box.PlaceholderColor3 = Color3.fromRGB(160, 177, 198)
    box.PlaceholderText = placeholder
    box.Text = ""
    box.ClearTextOnFocus = false
    box.TextSize = 14
    box.Font = Enum.Font.Gotham
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.Parent = parent
    corner(box, 8)
    return box
end

local function makeButton(parent, name, text, color, order)
    local button = ensure(parent, name, "TextButton")
    button.LayoutOrder = order
    button.Size = UDim2.new(1, -12, 0, 38)
    button.Text = text
    styleButton(button, color)
    button.Parent = parent
    return button
end

local mainGui = StarterGui:FindFirstChild("LuckyBrainrot_MainUI")
assert(mainGui and mainGui:IsA("ScreenGui"), "Missing StarterGui.LuckyBrainrot_MainUI. Install TASK 19 first.")
local hudRoot = mainGui:FindFirstChild("HUDRoot")
assert(hudRoot and hudRoot:IsA("Frame"), "Missing LuckyBrainrot_MainUI.HUDRoot")

local adminButton = ensure(hudRoot, "AdminButton", "TextButton")
adminButton.AnchorPoint = Vector2.new(0, 0)
adminButton.Position = UDim2.new(0, 16, 0, 14)
adminButton.Size = UDim2.fromOffset(112, 38)
adminButton.Text = "🛡 ADMIN"
adminButton.Visible = false
adminButton.ZIndex = 45
styleButton(adminButton, Color3.fromRGB(42, 125, 112))
stroke(adminButton, Color3.fromRGB(120, 230, 190))

local adminGui = StarterGui:FindFirstChild("LuckyBrainrot_AdminGui")
if not adminGui then
    adminGui = Instance.new("ScreenGui")
    adminGui.Name = "LuckyBrainrot_AdminGui"
    adminGui.Parent = StarterGui
end
adminGui.ResetOnSpawn = false
adminGui.IgnoreGuiInset = true
adminGui.DisplayOrder = 100
adminGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local overlay = ensure(adminGui, "Overlay", "Frame")
overlay.Size = UDim2.fromScale(1, 1)
overlay.Position = UDim2.fromScale(0, 0)
overlay.BackgroundColor3 = Color3.fromRGB(4, 11, 20)
overlay.BackgroundTransparency = 0.28
overlay.BorderSizePixel = 0
overlay.Visible = false
overlay.ZIndex = 1

local panel = ensure(overlay, "Panel", "Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.92, 0.82)
panel.BackgroundColor3 = Color3.fromRGB(19, 31, 47)
panel.BorderSizePixel = 0
panel.ZIndex = 2
corner(panel, 14)
stroke(panel, Color3.fromRGB(66, 166, 147))

local sizeConstraint = ensure(panel, "Task22SizeConstraint", "UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(300, 360)
sizeConstraint.MaxSize = Vector2.new(560, 680)

local title = ensure(panel, "Title", "TextLabel")
title.Position = UDim2.new(0, 16, 0, 8)
title.Size = UDim2.new(1, -70, 0, 36)
title.BackgroundTransparency = 1
title.Text = "ADMIN PANEL"
title.TextColor3 = Color3.fromRGB(245, 250, 255)
title.TextSize = 18
title.Font = Enum.Font.GothamBlack
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 3

local close = ensure(panel, "CloseButton", "TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -10, 0, 8)
close.Size = UDim2.fromOffset(34, 32)
close.Text = "X"
close.ZIndex = 4
styleButton(close, Color3.fromRGB(166, 73, 76))

local body = ensure(panel, "Body", "ScrollingFrame")
body.Position = UDim2.new(0, 12, 0, 50)
body.Size = UDim2.new(1, -24, 1, -62)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 5
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.ScrollingDirection = Enum.ScrollingDirection.Y
body.ZIndex = 3

local padding = ensure(body, "Task22Padding", "UIPadding")
padding.PaddingTop = UDim.new(0, 4)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 4)
padding.PaddingRight = UDim.new(0, 4)

local layout = ensure(body, "Task22Layout", "UIListLayout")
layout.FillDirection = Enum.FillDirection.Vertical
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 7)

makeLabel(body, "SearchHeader", "PLAYER SEARCH", 22, 1)
makeInput(body, "TargetBox", "Roblox username or UserId", 2, 40)
makeButton(body, "LookupButton", "SEARCH PLAYER DATA", Color3.fromRGB(47, 133, 113), 3)

local result = ensure(body, "ResultLabel", "TextLabel")
result.LayoutOrder = 4
result.Size = UDim2.new(1, -12, 0, 190)
result.BackgroundColor3 = Color3.fromRGB(29, 43, 61)
result.BorderSizePixel = 0
result.Text = "Search a player to view saved game information."
result.TextColor3 = Color3.fromRGB(220, 233, 245)
result.TextSize = 12
result.Font = Enum.Font.Gotham
result.TextWrapped = true
result.TextXAlignment = Enum.TextXAlignment.Left
result.TextYAlignment = Enum.TextYAlignment.Top
result.Parent = body
corner(result, 8)

makeLabel(body, "ActionHeader", "SUPER ADMIN CONTROLS", 22, 5)
makeInput(body, "ValueBox", "Value: Money / WalkSpeed / JumpPower", 6, 38)
makeButton(body, "SetMoneyButton", "SET MONEY", Color3.fromRGB(57, 115, 181), 7)
makeButton(body, "AddMoneyButton", "ADD MONEY", Color3.fromRGB(43, 145, 105), 8)
makeButton(body, "RemoveMoneyButton", "REMOVE MONEY", Color3.fromRGB(174, 111, 49), 9)
makeButton(body, "SpeedButton", "SET WALK SPEED", Color3.fromRGB(79, 111, 169), 10)
makeButton(body, "JumpButton", "SET JUMP POWER", Color3.fromRGB(102, 92, 170), 11)
makeInput(body, "ReasonBox", "Reason (for Ban / Kick)", 12, 38)
makeButton(body, "BanButton", "BAN PLAYER", Color3.fromRGB(171, 66, 71), 13)
makeButton(body, "UnbanButton", "UNBAN PLAYER", Color3.fromRGB(47, 135, 113), 14)
makeButton(body, "KickButton", "KICK PLAYER", Color3.fromRGB(170, 103, 55), 15)

local remotes = ensure(ReplicatedStorage, "LuckyBrainrotAdminRemotes", "Folder")
ensure(remotes, "AdminRequest", "RemoteFunction")

local adminService = ServerScriptService:FindFirstChild("LuckyBrainrot_AdminService")
if not adminService then
    adminService = Instance.new("Script")
    adminService.Name = "LuckyBrainrot_AdminService"
    adminService.Parent = ServerScriptService
end
adminService.Source = ADMIN_SERVER_SOURCE
adminService.Disabled = false

local playerScripts = StarterPlayer:WaitForChild("StarterPlayerScripts")
local adminClient = playerScripts:FindFirstChild("LuckyBrainrot_AdminClient")
if not adminClient then
    adminClient = Instance.new("LocalScript")
    adminClient.Name = "LuckyBrainrot_AdminClient"
    adminClient.Parent = playerScripts
end
adminClient.Source = ADMIN_CLIENT_SOURCE
adminClient.Disabled = false

print("========================================")
print("[LUCKY BRAINROT] TASK 22 ADMIN SYSTEM INSTALLED")
print("Super Admin UserId: 8464145260")
print("Small Admin: No UserIds assigned yet; lookup only after assignment.")
print("Features: player lookup, saved profile view, money, speed, jump, ban, unban, kick.")
print("Security: all role checks and actions are server-side.")
print("Existing DataStore and gameplay services were preserved.")
print("Next: Stop -> Play -> test Admin button and player lookup.")
