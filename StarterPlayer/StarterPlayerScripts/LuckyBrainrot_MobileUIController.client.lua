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
