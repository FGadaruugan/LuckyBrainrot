-- LUCKY BRAINROT TASK 22: ADMIN CLIENT
-- The server decides the role and validates every action.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("LuckyBrainrot_MainUI", 30)
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotAdminRemotes", 30)
local requestRemote = remotes and remotes:WaitForChild("AdminRequest", 30)

if not mainGui or not requestRemote then
    warn("[ADMIN CLIENT] Main UI or Admin remote was not found.")
    return
end

local hudRoot = mainGui:WaitForChild("HUDRoot", 20)
local adminButton = hudRoot and hudRoot:WaitForChild("AdminButton", 20)
if not adminButton then
    warn("[ADMIN CLIENT] AdminButton was not found.")
    return
end

local function request(action, payload)
    local ok, result = pcall(function()
        return requestRemote:InvokeServer(action, payload or {})
    end)
    if not ok then
        return {Ok = false, Message = "Admin request failed. Try again."}
    end
    if type(result) ~= "table" then
        return {Ok = false, Message = "Server returned an invalid response."}
    end
    return result
end

local roleResult
for attempt = 1, 8 do
    roleResult = request("GetRole")
    if roleResult.Ok then
        break
    end
    task.wait(0.5)
end
local role = roleResult and roleResult.Ok and roleResult.Role or nil
if role ~= "Super Admin" and role ~= "Small Admin" then
    adminButton.Visible = false
    return
end

adminButton.Visible = true
adminButton.Text = role == "Super Admin" and "🛡 ADMIN" or "🔎 ADMIN"

local screenGui = playerGui:WaitForChild("LuckyBrainrot_AdminGui", 20)
if not screenGui then
    warn("[ADMIN CLIENT] Admin GUI was not found.")
    adminButton.Visible = false
    return
end

local overlay = screenGui:WaitForChild("Overlay")
local panel = overlay:WaitForChild("Panel")
local body = panel:WaitForChild("Body")
local closeButton = panel:WaitForChild("CloseButton")
local title = panel:WaitForChild("Title")
local targetBox = body:WaitForChild("TargetBox")
local lookupButton = body:WaitForChild("LookupButton")
local resultLabel = body:WaitForChild("ResultLabel")
local valueBox = body:WaitForChild("ValueBox")
local reasonBox = body:WaitForChild("ReasonBox")

local setMoneyButton = body:WaitForChild("SetMoneyButton")
local addMoneyButton = body:WaitForChild("AddMoneyButton")
local removeMoneyButton = body:WaitForChild("RemoveMoneyButton")
local speedButton = body:WaitForChild("SpeedButton")
local jumpButton = body:WaitForChild("JumpButton")
local banButton = body:WaitForChild("BanButton")
local unbanButton = body:WaitForChild("UnbanButton")
local kickButton = body:WaitForChild("KickButton")
local actionHeader = body:WaitForChild("ActionHeader")

title.Text = role == "Super Admin" and "SUPER ADMIN PANEL" or "SMALL ADMIN PANEL"

local superOnly = {
    setMoneyButton, addMoneyButton, removeMoneyButton,
    speedButton, jumpButton, banButton, unbanButton, kickButton,
    valueBox, reasonBox, actionHeader
}
for _, object in ipairs(superOnly) do
    object.Visible = role == "Super Admin"
end

local function setStatus(message, success)
    resultLabel.Text = tostring(message or "")
    resultLabel.TextColor3 = success
        and Color3.fromRGB(110, 235, 170)
        or Color3.fromRGB(255, 160, 135)
end

local function comma(value)
    local text = tostring(math.floor(tonumber(value) or 0))
    local formatted = text
    while true do
        local nextValue, count = string.gsub(formatted, "^(%-?%d+)(%d%d%d)", "%1,%2")
        formatted = nextValue
        if count == 0 then break end
    end
    return formatted
end

local function renderProfile(profile)
    local list = {}
    table.insert(list, "PLAYER: " .. tostring(profile.Username or "Unknown"))
    table.insert(list, "USER ID: " .. tostring(profile.UserId))
    table.insert(list, "STATUS: " .. (profile.Online and "ONLINE" or "OFFLINE"))
    table.insert(list, "DATA: " .. tostring(profile.DataState or "SAVED PROFILE"))
    table.insert(list, "MONEY: $" .. comma(profile.Money))
    table.insert(list, "BRAINROTS: " .. comma(profile.TotalBrainrots))
    table.insert(list, "GARDEN: " .. tostring(profile.GardenOccupied or 0) .. "/" .. tostring(profile.GardenSlots or 0))
    table.insert(list, "ROLL LEVEL: " .. tostring(profile.RollUpgradeLevel or 0))
    table.insert(list, "COLLECTION: " .. tostring(profile.CollectionUnlocked or 0) .. "/8")
    table.insert(list, "DAILY STREAK: " .. tostring(profile.DailyRewardStreak or 0))

    if type(profile.Brainrots) == "table" then
        for id, count in pairs(profile.Brainrots) do
            table.insert(list, "  • " .. tostring(id) .. " x" .. tostring(count))
        end
    end
    setStatus(table.concat(list, "\n"), true)
end

local function getTarget()
    return targetBox.Text
end

local function runLookup()
    local query = getTarget()
    if query == "" then
        setStatus("Enter a player username or UserId.", false)
        return
    end

    setStatus("Searching player data...", true)
    local result = request("Lookup", {Target = query})
    if not result.Ok then
        setStatus(result.Message or "Lookup failed.", false)
        return
    end

    if result.NeverJoined then
        setStatus(
            tostring(result.Username) .. " (UserId " .. tostring(result.UserId) .. ")\nPLAYER HAS NEVER JOINED THIS GAME",
            false
        )
        return
    end

    if result.Profile then
        renderProfile(result.Profile)
    else
        setStatus(result.Message or "No profile data was returned.", false)
    end
end

local function runAction(action)
    local target = getTarget()
    if target == "" then
        setStatus("Enter a player username or UserId first.", false)
        return
    end

    local payload = {
        Target = target,
        Amount = tonumber(valueBox.Text),
        Reason = reasonBox.Text
    }
    if (action == "SetMoney" or action == "AddMoney" or action == "RemoveMoney"
        or action == "SetSpeed" or action == "SetJump") and payload.Amount == nil then
        setStatus("Enter a valid number in the Value field.", false)
        return
    end

    setStatus("Applying " .. action .. "...", true)
    local result = request(action, payload)
    setStatus(result.Message or (result.Ok and "Done." or "Action failed."), result.Ok == true)
    if result.Ok and (action == "SetMoney" or action == "AddMoney" or action == "RemoveMoney") then
        task.delay(0.4, runLookup)
    end
end

lookupButton.Activated:Connect(runLookup)
setMoneyButton.Activated:Connect(function() runAction("SetMoney") end)
addMoneyButton.Activated:Connect(function() runAction("AddMoney") end)
removeMoneyButton.Activated:Connect(function() runAction("RemoveMoney") end)
speedButton.Activated:Connect(function() runAction("SetSpeed") end)
jumpButton.Activated:Connect(function() runAction("SetJump") end)
banButton.Activated:Connect(function() runAction("Ban") end)
unbanButton.Activated:Connect(function() runAction("Unban") end)
kickButton.Activated:Connect(function() runAction("Kick") end)

adminButton.Activated:Connect(function()
    overlay.Visible = true
end)
closeButton.Activated:Connect(function()
    overlay.Visible = false
end)
overlay.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        and input.Position.X < panel.AbsolutePosition.X then
        overlay.Visible = false
    end
end)

overlay.Visible = false
print("[LUCKY BRAINROT] TASK 22 ADMIN CLIENT READY:", role)
