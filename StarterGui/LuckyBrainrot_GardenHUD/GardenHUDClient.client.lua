local Players = game:GetService("Players")

local player = Players.LocalPlayer
local gui = script.Parent
local container = gui:WaitForChild("HUDContainer")

local moneyValue = container.MoneyCard.Value
local incomeValue = container.IncomeCard.Value
local slotsValue = container.SlotsCard.Value

local moneyObject

local function formatMoney(value)
    value = tonumber(value) or 0

    if value >= 1e12 then
        return string.format("$%.2fT", value / 1e12)
    elseif value >= 1e9 then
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

    if not gardens then return nil end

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

local function getGardenStats()
    local garden = findMyGarden()

    if not garden then
        return 0, 0
    end

    local income = 0
    local occupied = 0

    for _, slot in ipairs(garden:GetChildren()) do
        if slot.Name:match("^Slot%d+$")
            and slot:GetAttribute("Occupied") == true then

            occupied += 1

            income += tonumber(
                slot:GetAttribute("MoneyPerSecond")
            ) or 0
        end
    end

    return income, occupied
end

local function updateHUD()
    if moneyObject and moneyObject.Parent then
        moneyValue.Text = formatMoney(moneyObject.Value)
    else
        moneyValue.Text = "$0"
    end

    local income, occupied = getGardenStats()

    incomeValue.Text = "+" .. formatMoney(income) .. "/s"
    slotsValue.Text = occupied .. " / 8"

    -- Slot color changes
    if occupied >= 8 then
        slotsValue.TextColor3 = Color3.fromRGB(255, 205, 90)
    else
        slotsValue.TextColor3 = Color3.new(1, 1, 1)
    end
end

local function connectMoney()
    local stats = player:WaitForChild("leaderstats", 30)
    if not stats then return end

    moneyObject = stats:WaitForChild("Money", 30)

    if moneyObject then
        moneyObject:GetPropertyChangedSignal("Value"):Connect(updateHUD)
    end

    updateHUD()
end

task.spawn(connectMoney)

player:GetAttributeChangedSignal("GardenName"):Connect(updateHUD)

-- Refresh garden income and occupied slots
while true do
    updateHUD()
    task.wait(0.5)
end