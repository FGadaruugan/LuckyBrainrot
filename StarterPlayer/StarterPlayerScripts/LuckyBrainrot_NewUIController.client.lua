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
        Text = "GARDEN",
        Icon = "🌱",
        Color = C.Green
    },
    {
        Button = "BookButton",
        Gui = "LuckyBrainrot_CollectionGui",
        Toggle = "CollectionToggle",
        Text = "BOOK",
        Icon = "📖",
        Color = C.Purple
    },
    {
        Button = "BagButton",
        Gui = "LuckyBrainrot_InventoryGui",
        Toggle = "InventoryToggle",
        Text = "BAG",
        Icon = "🎒",
        Color = C.Blue
    },
    {
        Button = "DailyButton",
        Gui = "LuckyBrainrot_DailyRewardsGui",
        Toggle = "DailyRewardsToggle",
        Text = "DAILY",
        Icon = "🎁",
        Color = C.Orange
    }
}

local bindings = {}

local function bindExistingToggle(spec)
    local toggleGui = findGui(spec.Gui)
    local toggle = findDescendant(toggleGui, spec.Toggle)
    local button = hudRoot:FindFirstChild(spec.Button)

    if not button or not button:IsA("GuiButton") then
        return false
    end
    if not toggle or not toggle:IsA("GuiButton") then
        return false
    end

    bindings[spec.Button] = toggle
    toggle.Visible = false

    if not button:GetAttribute("Task19ActionBound") then
        button.Activated:Connect(function()
            local target = bindings[spec.Button]
            if target and target.Parent then
                target:Activate()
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

local function applyButtonIconPlate(button, glyph, buttonHeight)
    if not button or not button:IsA("GuiButton") then return end

    local plate = button:FindFirstChild("IconPlate", true)
    if plate and not plate:IsA("GuiObject") then
        plate.Name = "IconPlate_Legacy"
        plate = nil
    end
    if not plate then
        plate = Instance.new("Frame")
        plate.Name = "IconPlate"
        plate.Parent = button
    elseif plate.Parent ~= button then
        -- Keep IconPlate as a direct child so its position is relative to the button.
        plate.Parent = button
    end

    local iconSize = math.max(20, buttonHeight - 10)
    plate.AnchorPoint = Vector2.new(0, 0.5)
    plate.Position = UDim2.new(0, 5, 0.5, 0)
    plate.Size = UDim2.fromOffset(iconSize, iconSize)
    plate.BackgroundColor3 = button.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.22)
    plate.BackgroundTransparency = 0.08
    plate.BorderSizePixel = 0
    plate.ClipsDescendants = true
    plate.Visible = true
    plate.ZIndex = button.ZIndex + 1

    local corner = plate:FindFirstChild("Task19IconCorner")
    if not corner then
        corner = Instance.new("UICorner")
        corner.Name = "Task19IconCorner"
        corner.Parent = plate
    end
    corner.CornerRadius = UDim.new(0, 7)

    local glyphLabel = plate:FindFirstChild("Task19Glyph")
    if not glyphLabel then
        glyphLabel = Instance.new("TextLabel")
        glyphLabel.Name = "Task19Glyph"
        glyphLabel.Parent = plate
    end
    glyphLabel.BackgroundTransparency = 1
    glyphLabel.BorderSizePixel = 0
    glyphLabel.AnchorPoint = Vector2.new(0.5, 0.5)
    glyphLabel.Position = UDim2.fromScale(0.5, 0.5)
    glyphLabel.Size = UDim2.fromScale(1, 1)
    glyphLabel.Text = glyph
    glyphLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    glyphLabel.TextSize = math.max(13, math.floor(iconSize * 0.64))
    glyphLabel.Font = Enum.Font.GothamBlack
    glyphLabel.TextXAlignment = Enum.TextXAlignment.Center
    glyphLabel.TextYAlignment = Enum.TextYAlignment.Center
    glyphLabel.ZIndex = plate.ZIndex + 1

    local padding = button:FindFirstChild("Task19IconPadding")
    if not padding then
        padding = Instance.new("UIPadding")
        padding.Name = "Task19IconPadding"
        padding.Parent = button
    end
    padding.PaddingLeft = UDim.new(0, iconSize + 12)
    padding.PaddingRight = UDim.new(0, 6)

    if button:IsA("TextButton") then
        button.TextXAlignment = Enum.TextXAlignment.Left
    end
end

local function applyLayout()
    local view = getViewport()
    local touch = UserInputService.TouchEnabled
    -- Detect phones in both portrait and landscape; width alone misses landscape phones.
    local phone = (touch and math.min(view.X, view.Y) < 700) or view.X < 700
    local tablet = touch and not phone or (not touch and view.X < 1000)

    local buttonWidth, buttonHeight, xMargin, textSize
    local statsWidth, statsHeight, statsBottom
    local statsTitleSize, statsValueSize
    local luckWidth, luckHeight, luckTop
    local rollWidth, rollHeight, rollBottom
    local rollCenterX = 0.5

    if phone then
        buttonWidth, buttonHeight, xMargin, textSize = 86, 34, 7, 9
        statsWidth, statsHeight, statsBottom = 126, 46, 8
        statsTitleSize, statsValueSize = 7, 9
        luckWidth, luckHeight, luckTop = 108, 30, 8
        rollWidth, rollHeight, rollBottom = 150, 60, 8
        rollCenterX = 0.52

        if math.min(view.X, view.Y) < 360 then
            buttonWidth, buttonHeight, xMargin, textSize = 80, 32, 6, 8
            statsWidth, statsHeight, statsBottom = 114, 42, 7
            statsTitleSize, statsValueSize = 6, 8
            luckWidth, luckHeight, luckTop = 100, 28, 7
            rollWidth, rollHeight, rollBottom = 128, 54, 7
            rollCenterX = 0.57
        end
    elseif tablet then
        buttonWidth, buttonHeight, xMargin, textSize = 112, 40, 12, 10
        statsWidth, statsHeight, statsBottom = 204, 56, 12
        statsTitleSize, statsValueSize = 8, 11
        luckWidth, luckHeight, luckTop = 132, 36, 12
        rollWidth, rollHeight, rollBottom = 200, 68, 10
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
            button.AutomaticSize = Enum.AutomaticSize.None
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
            applyButtonIconPlate(button, spec.Icon, buttonHeight)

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
        upgradeButton.AutomaticSize = Enum.AutomaticSize.None
        upgradeButton.Size = UDim2.fromOffset(buttonWidth, buttonHeight)
        upgradeButton.Text = "UPGRADE"
        upgradeButton.TextSize = textSize
        upgradeButton.Font = Enum.Font.GothamBold
        upgradeButton.TextColor3 = C.Text
        upgradeButton.BackgroundColor3 = C.Purple
        upgradeButton.BackgroundTransparency = 0
        upgradeButton.BorderSizePixel = 0
        upgradeButton.ZIndex = 20
        applyButtonIconPlate(upgradeButton, "⚡", buttonHeight)
    end

    if statsPanel then
        statsPanel.AutomaticSize = Enum.AutomaticSize.None
        for _, constraint in ipairs(statsPanel:GetChildren()) do
            if constraint:IsA("UISizeConstraint") then
                constraint.MinSize = Vector2.new(0, 0)
                constraint.MaxSize = Vector2.new(2000, 2000)
            elseif constraint:IsA("UIAspectRatioConstraint") then
                constraint.Enabled = false
            end
        end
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
    "InventoryPanel",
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
task.defer(function()
    task.wait(1)
    if statsPanel then
        local count = 0
        for _, spec in ipairs(buttonSpecs) do
            local button = hudRoot:FindFirstChild(spec.Button)
            if button and button:FindFirstChild("IconPlate") then count += 1 end
        end
        if upgradeButton and upgradeButton:FindFirstChild("IconPlate") then count += 1 end
        print("[TASK 19] Mobile UI layout applied | StatsPanel:", statsPanel.AbsoluteSize, "| IconPlates:", count .. "/5")
    end
end)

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

