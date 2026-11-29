-- LUCKY BRAINROT MONEY SERVICE
-- Pays each player from Brainrots placed in their own Garden.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))

local root = workspace:WaitForChild("LuckyBrainrot")
local gardens = root:WaitForChild("Gardens")

local function getOwnedGarden(player)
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

local function getPlayerMoney(player)
    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")

    if money and (money:IsA("NumberValue") or money:IsA("IntValue")) then
        return money
    end

    return nil
end

local function calculateIncome(player)
    local garden = getOwnedGarden(player)
    if not garden then
        return 0
    end

    local total = 0

    for _, slot in ipairs(garden:GetChildren()) do
        if slot:IsA("BasePart")
            and slot.Name:match("^Slot%d+$")
            and slot:GetAttribute("Occupied") == true then

            local rate = tonumber(slot:GetAttribute("MoneyPerSecond")) or 0

            if rate > 0 then
                total += rate
            end
        end
    end

    return total
end

local function awardIncome(player, dt)
    -- Wait until saved data has finished loading so the first load
    -- cannot overwrite money earned during the loading period.
    if player:GetAttribute("DataLoaded") ~= true
        or player:GetAttribute("DataLoadFailed") == true then
        return
    end

    local money = getPlayerMoney(player)
    if not money then
        return
    end

    local income = calculateIncome(player)
    if income <= 0 then
        return
    end

    EconomyConfig.AddMoney(money, income * dt)
end

task.spawn(function()
    while true do
        local dt = task.wait(1)

        for _, player in ipairs(Players:GetPlayers()) do
            awardIncome(player, dt)
        end
    end
end)

print("[LUCKY BRAINROT] MONEY SERVICE STARTED")