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
local connections = {}

toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
end)

local function clearButtons()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
end

local function selectItem(id, name)
    selectedId = id
    selectedName = name

    selectedLabel.Text = "Selected: " .. name
    SelectRemote:FireServer(id)
end

local function rebuild()
    clearButtons()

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
        return (a:GetAttribute("DisplayName") or a.Name)
            < (b:GetAttribute("DisplayName") or b.Name)
    end)

    if selectedId then
        local selectedItem = inventory:FindFirstChild(selectedId)

        if not selectedItem or selectedItem.Value <= 0 then
            selectedId = nil
            selectedName = nil
            selectedLabel.Text = "Selected: None"
        end
    end

    for index, item in ipairs(items) do
        local displayName =
            item:GetAttribute("DisplayName") or item.Name

        local income =
            item:GetAttribute("MoneyPerSecond") or 0

        local button = Instance.new("TextButton")
        button.Name = item.Name .. "_Button"
        button.Size = UDim2.new(1, -4, 0, 52)
        button.LayoutOrder = index
        button.BorderSizePixel = 0

        button.BackgroundColor3 =
            selectedId == item.Name
            and Color3.fromRGB(45, 130, 100)
            or Color3.fromRGB(60, 76, 102)

        button.Text =
            displayName ..
            "  x" .. item.Value ..
            "\n$" .. income .. "/s each"

        button.TextColor3 = Color3.new(1, 1, 1)
        button.TextSize = 13
        button.Font = Enum.Font.GothamBold
        button.TextWrapped = true
        button.Parent = list

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = button

        button.Activated:Connect(function()
            selectItem(item.Name, displayName)
            rebuild()
        end)
    end

    if #items == 0 then
        local empty = Instance.new("TextLabel")
        empty.Name = "EmptyLabel"
        empty.Size = UDim2.new(1, -8, 0, 70)
        empty.BackgroundTransparency = 1
        empty.Text = "No Brainrot yet.\nRoll to find Brainrot!"
        empty.TextColor3 = Color3.fromRGB(190, 200, 215)
        empty.TextSize = 14
        empty.Font = Enum.Font.GothamBold
        empty.Parent = list
    end
end

local function connectInventory(folder)
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    table.clear(connections)

    inventory = folder

    table.insert(connections, inventory.ChildAdded:Connect(function(item)
        if item:IsA("IntValue") then
            table.insert(connections,
                item:GetPropertyChangedSignal("Value"):Connect(rebuild)
            )
        end
        rebuild()
    end))

    table.insert(connections, inventory.ChildRemoved:Connect(rebuild))

    for _, item in ipairs(inventory:GetChildren()) do
        if item:IsA("IntValue") then
            table.insert(connections,
                item:GetPropertyChangedSignal("Value"):Connect(rebuild)
            )
        end
    end

    rebuild()
end

MessageRemote.OnClientEvent:Connect(function(text)
    selectedLabel.Text = tostring(text)

    task.delay(2.5, function()
        if selectedId and selectedName then
            selectedLabel.Text = "Selected: " .. selectedName
        elseif not panel.Visible then
            selectedLabel.Text = "Selected: None"
        end
    end)
end)

local existing = player:FindFirstChild("BrainrotInventory")

if existing then
    connectInventory(existing)
else
    player.ChildAdded:Connect(function(child)
        if child.Name == "BrainrotInventory" then
            connectInventory(child)
        end
    end)
end

print("[LUCKY BRAINROT] INVENTORY CLIENT READY")