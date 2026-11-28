local RS = game:GetService("ReplicatedStorage")

local remotes = RS:WaitForChild("LuckyBrainrotRemotes")
local UpgradeRemote = remotes:WaitForChild("UpgradeRoll")
local DataRemote = remotes:WaitForChild("GetRollData")

local panel = script.Parent:WaitForChild("UpgradePanel")
local luckText = panel:WaitForChild("LuckText")
local priceText = panel:WaitForChild("PriceText")
local button = panel:WaitForChild("UpgradeButton")
local status = panel:WaitForChild("StatusText")

local busy = false
local statusVersion = 0

local function formatMoney(value)
    value = tonumber(value) or 0

    if value >= 1000000 then
        return string.format("$%.2fM", value / 1000000)
    elseif value >= 1000 then
        return string.format("$%.1fK", value / 1000)
    end

    return "$" .. math.floor(value)
end

local function showStatus(message, color)
    statusVersion += 1
    local version = statusVersion

    status.Text = tostring(message)
    status.TextColor3 = color or Color3.new(1, 1, 1)

    task.delay(2.5, function()
        if statusVersion == version then
            status.Text = ""
        end
    end)
end

local function render(data)
    if not data then return end

    luckText.Text = "LUCK: " .. tostring(data.Luck or 1) .. "x"

    if data.IsMax then
        priceText.Text = "MAX LEVEL"
        button.Text = "MAX"
        button.Active = false
        button.AutoButtonColor = false
        button.BackgroundColor3 = Color3.fromRGB(90, 100, 110)
    else
        priceText.Text = "NEXT: " ..
            formatMoney(data.NextUpgradeCost)

        button.Text = "UPGRADE"
        button.Active = true
        button.AutoButtonColor = true
        button.BackgroundColor3 = Color3.fromRGB(225, 145, 45)
    end
end

local function refresh()
    local ok, data = pcall(function()
        return DataRemote:InvokeServer()
    end)

    if ok and data then
        render(data)
    else
        showStatus("DATA ERROR", Color3.fromRGB(255, 100, 100))
    end
end

button.Activated:Connect(function()
    if busy or not button.Active then return end

    busy = true
    button.Text = "..."

    local ok, response = pcall(function()
        return UpgradeRemote:InvokeServer()
    end)

    if ok and response then
        render(response.Data)

        if response.Success then
            showStatus("LUCK UPGRADED!", Color3.fromRGB(100, 255, 145))
        else
            showStatus(
                response.Message or "UPGRADE FAILED",
                Color3.fromRGB(255, 115, 115)
            )
        end
    else
        showStatus("SERVER ERROR", Color3.fromRGB(255, 115, 115))
        refresh()
    end

    if not (ok and response and response.Data) then
        refresh()
    end

    busy = false
end)

refresh()

print("[LUCKY BRAINROT] UPGRADE UI READY")