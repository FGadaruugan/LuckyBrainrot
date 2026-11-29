-- LUCKY BRAINROT TASK 22: ADMIN SYSTEM INSTALLER
-- Run in Roblox Studio Edit Mode > View > Command Bar.
-- Creates/updates only the Admin system; does not replace gameplay or player data scripts.

local ADMIN_SERVER_SOURCE = [==[
-- LUCKY BRAINROT TASK 22: SERVER-AUTHORITATIVE ADMIN SYSTEM
-- Super Admin: full permissions. Small Admin: read-only until permissions are defined.
-- Never trust client-supplied roles or permissions.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))

local SUPER_ADMIN_USER_IDS = {
    [8464145260] = true
}

-- Add confirmed Small Admin UserIds here after their permission scope is approved.
local SMALL_ADMIN_USER_IDS = {}

local ProfileStore = DataStoreService:GetDataStore("LuckyBrainrot_PlayerData_v1")
local BanStore = DataStoreService:GetDataStore("LuckyBrainrot_AdminBans_v1")

local REMOTE_FOLDER_NAME = "LuckyBrainrotAdminRemotes"
local REMOTE_NAME = "AdminRequest"

local remotes = ReplicatedStorage:FindFirstChild(REMOTE_FOLDER_NAME)
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = REMOTE_FOLDER_NAME
    remotes.Parent = ReplicatedStorage
end

local requestRemote = remotes:FindFirstChild(REMOTE_NAME)
if not requestRemote then
    requestRemote = Instance.new("RemoteFunction")
    requestRemote.Name = REMOTE_NAME
    requestRemote.Parent = remotes
end
assert(requestRemote:IsA("RemoteFunction"), REMOTE_FOLDER_NAME .. "." .. REMOTE_NAME .. " must be a RemoteFunction")

local lastRequestAt = {}
local requestCooldown = 0.3
local MAX_LOOKUP_TEXT_LENGTH = 40
local MAX_REASON_LENGTH = 120

local function getRole(userId)
    if SUPER_ADMIN_USER_IDS[userId] then
        return "Super Admin"
    end
    if SMALL_ADMIN_USER_IDS[userId] then
        return "Small Admin"
    end
    return nil
end

local function isSuperAdmin(player)
    return getRole(player.UserId) == "Super Admin"
end

local function getMoneyObject(player)
    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")
    if money and (money:IsA("IntValue") or money:IsA("NumberValue")) then
        return money
    end
    return nil
end

local function getInventoryCounts(player)
    local counts = {}
    local total = 0
    local inventory = player:FindFirstChild("BrainrotInventory")
    if inventory then
        for _, item in ipairs(inventory:GetChildren()) do
            if item:IsA("IntValue") and item.Value > 0 then
                counts[item.Name] = item.Value
                total += item.Value
            end
        end
    end
    return counts, total
end

local function countGardenSlots(player)
    local root = workspace:FindFirstChild("LuckyBrainrot")
    local gardens = root and root:FindFirstChild("Gardens")
    if not gardens then
        return 0, 0
    end

    for _, garden in ipairs(gardens:GetChildren()) do
        if garden:GetAttribute("OwnerUserId") == player.UserId then
            local total = 0
            local occupied = 0
            for _, slot in ipairs(garden:GetChildren()) do
                if slot:IsA("BasePart") and slot.Name:match("^Slot%d+$") then
                    total += 1
                    if slot:GetAttribute("Occupied") == true then
                        occupied += 1
                    end
                end
            end
            return occupied, total
        end
    end
    return 0, 0
end

local function makeOnlineProfile(target)
    local money = getMoneyObject(target)
    local counts, totalBrainrots = getInventoryCounts(target)
    local occupied, totalSlots = countGardenSlots(target)

    local discovered = 0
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
        if target:GetAttribute("Collection_" .. id) == true then
            discovered += 1
        end
    end

    return {
        Joined = true,
        Online = true,
        UserId = target.UserId,
        Username = target.Name,
        DisplayName = target.DisplayName,
        Money = money and money.Value or 0,
        Brainrots = counts,
        TotalBrainrots = totalBrainrots,
        GardenOccupied = occupied,
        GardenSlots = totalSlots,
        RollUpgradeLevel = tonumber(target:GetAttribute("RollUpgradeLevel")) or 0,
        RollLuckMultiplier = tonumber(target:GetAttribute("RollLuckMultiplier")) or 1,
        CollectionUnlocked = discovered,
        DailyRewardStreak = tonumber(target:GetAttribute("DailyRewardStreak")) or 0,
        DailyRewardTotalClaims = tonumber(target:GetAttribute("DailyRewardTotalClaims")) or 0,
        DataState = target:GetAttribute("DataProfileState") or "UNKNOWN"
    }
end

local function makeOfflineProfile(userId, username, data)
    local counts = {}
    local total = 0
    local saved = type(data.Brainrots) == "table" and data.Brainrots or {}

    for id, amount in pairs(saved) do
        local count = math.max(0, math.floor(tonumber(amount) or 0))
        if count > 0 then
            counts[tostring(id)] = count
            total += count
        end
    end

    local discovered = 0
    if type(data.DiscoveredBrainrots) == "table" then
        for _, unlocked in pairs(data.DiscoveredBrainrots) do
            if unlocked == true then
                discovered += 1
            end
        end
    end

    local occupied = 0
    local slotCount = 0
    if type(data.GardenSlots) == "string" and data.GardenSlots ~= "" then
        local ok, decoded = pcall(function()
            return game:GetService("HttpService"):JSONDecode(data.GardenSlots)
        end)
        if ok and type(decoded) == "table" then
            slotCount = #decoded
            for _, id in ipairs(decoded) do
                if type(id) == "string" and id ~= "" then
                    occupied += 1
                end
            end
        end
    end

    local daily = type(data.DailyRewards) == "table" and data.DailyRewards or {}
    return {
        Joined = true,
        Online = false,
        UserId = userId,
        Username = username,
        Money = tonumber(data.Money) or 0,
        Brainrots = counts,
        TotalBrainrots = total,
        GardenOccupied = occupied,
        GardenSlots = slotCount,
        RollUpgradeLevel = tonumber(data.RollUpgradeLevel) or 0,
        RollLuckMultiplier = 1,
        CollectionUnlocked = discovered,
        DailyRewardStreak = tonumber(daily.Streak) or 0,
        DailyRewardTotalClaims = tonumber(daily.TotalClaims) or 0,
        DataState = "SAVED PROFILE"
    }
end

local function resolveUserId(query)
    if type(query) ~= "string" then
        return nil, nil, "Enter a Roblox username or UserId."
    end

    query = string.gsub(query, "^%s*(.-)%s*$", "%1")
    if query == "" or #query > MAX_LOOKUP_TEXT_LENGTH then
        return nil, nil, "Enter a valid username or UserId."
    end

    local numericId = tonumber(query)
    if numericId then
        numericId = math.floor(numericId)
        if numericId < 1 or numericId > 9007199254740991 then
            return nil, nil, "UserId is outside the valid range."
        end

        local online = Players:GetPlayerByUserId(numericId)
        if online then
            return numericId, online.Name
        end

        local ok, name = pcall(function()
            return Players:GetNameFromUserIdAsync(numericId)
        end)
        if not ok or type(name) ~= "string" then
            return nil, nil, "Roblox UserId was not found."
        end
        return numericId, name
    end

    local ok, userId = pcall(function()
        return Players:GetUserIdFromNameAsync(query)
    end)
    if not ok or type(userId) ~= "number" then
        return nil, nil, "Roblox username was not found."
    end

    local online = Players:GetPlayerByUserId(userId)
    return userId, online and online.Name or query
end

local function lookupPlayer(query)
    local userId, username, resolveError = resolveUserId(query)
    if not userId then
        return {Ok = false, Message = resolveError or "Player not found."}
    end

    local online = Players:GetPlayerByUserId(userId)
    if online then
        if online:GetAttribute("DataLoadFailed") == true then
            return {Ok = false, Message = "Player is online, but their game data failed to load. Try again later."}
        end
        if online:GetAttribute("DataLoaded") == true then
            return {Ok = true, Profile = makeOnlineProfile(online)}
        end
        return {Ok = false, Message = "Player data is still loading. Try again shortly."}
    end

    local key = "Player_" .. tostring(userId)
    local ok, data = pcall(function()
        return ProfileStore:GetAsync(key)
    end)

    if not ok then
        warn("[ADMIN] Profile lookup failed for UserId", userId, data)
        return {Ok = false, Message = "Could not read saved player data. DataStore request failed."}
    end

    if data == nil then
        return {
            Ok = true,
            NeverJoined = true,
            UserId = userId,
            Username = username,
            Message = "PLAYER HAS NEVER JOINED THIS GAME"
        }
    end

    if type(data) ~= "table" then
        return {Ok = false, Message = "Saved profile has an invalid format."}
    end

    return {Ok = true, Profile = makeOfflineProfile(userId, username, data)}
end

local function getOnlineTarget(userId)
    return Players:GetPlayerByUserId(userId)
end

local function applyMovementValues(player, humanoid)
    local walk = tonumber(player:GetAttribute("AdminWalkSpeed"))
    local jump = tonumber(player:GetAttribute("AdminJumpPower"))

    if walk then
        humanoid.WalkSpeed = math.clamp(walk, 0, 100)
    end
    if jump then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = math.clamp(jump, 0, 200)
    end
end

local function bindMovement(player)
    player.CharacterAdded:Connect(function(character)
        local humanoid = character:WaitForChild("Humanoid", 10)
        if humanoid then
            applyMovementValues(player, humanoid)
        end
    end)

    if player.Character then
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            applyMovementValues(player, humanoid)
        end
    end
end

local function checkBan(player)
    local key = "Ban_" .. tostring(player.UserId)
    for attempt = 1, 3 do
        local ok, record = pcall(function()
            return BanStore:GetAsync(key)
        end)

        if ok then
            if type(record) == "table" then
                local reason = tostring(record.Reason or "Game rules violation")
                player:Kick("You are banned from Lucky Brainrot. Reason: " .. reason)
            end
            return
        end

        warn("[ADMIN] Ban check failed (" .. tostring(attempt) .. "/3):", player.Name, record)
        task.wait(attempt)
    end

    -- Fail closed: do not allow a player to bypass a ban while the BanStore is unavailable.
    player:Kick("Unable to verify your ban status. Please rejoin in a moment.")
end

Players.PlayerAdded:Connect(function(player)
    bindMovement(player)
    task.spawn(checkBan, player)
end)

for _, player in ipairs(Players:GetPlayers()) do
    bindMovement(player)
    task.spawn(checkBan, player)
end

local function saveOfflineMoney(userId, amount, mode)
    if getOnlineTarget(userId) then
        return false, "Player joined the server. Run the action again to update their live profile."
    end

    local key = "Player_" .. tostring(userId)
    local updatedData
    local ok, result = pcall(function()
        return ProfileStore:UpdateAsync(key, function(oldData)
            if getOnlineTarget(userId) then
                return nil
            end
            if type(oldData) ~= "table" then
                return nil
            end

            local oldMoney = EconomyConfig.ClampMoney(oldData.Money)
            local nextMoney = amount
            if mode == "AddMoney" then
                nextMoney = oldMoney + amount
            elseif mode == "RemoveMoney" then
                nextMoney = oldMoney - amount
            end

            local copy = {}
            for field, value in pairs(oldData) do
                copy[field] = value
            end
            copy.Money = EconomyConfig.ClampMoney(nextMoney)
            updatedData = copy
            return copy
        end)
    end)

    if not ok then
        warn("[ADMIN] Offline money update failed:", userId, result)
        return false, "DataStore could not update the player's saved money."
    end
    if type(result) ~= "table" then
        return false, "No saved profile was found, or the player joined during the update."
    end

    return true, "Saved money updated to " .. tostring(result.Money) .. "."
end

local function modifyMoney(userId, amount, mode)
    if amount == nil or amount ~= amount or amount == math.huge or amount == -math.huge then
        return false, "Enter a valid amount."
    end

    amount = math.floor(amount)
    if amount < 0 or amount > EconomyConfig.MaxMoney then
        return false, "Money amount is outside the allowed range."
    end

    local target = getOnlineTarget(userId)
    if target then
        if target:GetAttribute("DataLoaded") ~= true then
            return false, "Player data is not loaded yet."
        end

        local money = getMoneyObject(target)
        if not money then
            return false, "Player Money value was not found."
        end

        local current = EconomyConfig.ClampMoney(money.Value)
        local nextValue = amount
        if mode == "AddMoney" then
            nextValue = current + amount
        elseif mode == "RemoveMoney" then
            nextValue = current - amount
        end

        nextValue = EconomyConfig.ClampMoney(nextValue)
        if money:IsA("IntValue") then
            nextValue = math.floor(nextValue)
        end
        money.Value = nextValue
        return true, target.Name .. " money is now " .. tostring(nextValue) .. "."
    end

    return saveOfflineMoney(userId, amount, mode)
end

local function performAction(actor, action, payload)
    local userId, _, resolveError = resolveUserId(payload.Target)
    if not userId then
        return {Ok = false, Message = resolveError or "Target player was not found."}
    end

    local target = getOnlineTarget(userId)
    if action == "SetMoney" or action == "AddMoney" or action == "RemoveMoney" then
        local amount = tonumber(payload.Amount)
        local ok, message = modifyMoney(userId, amount, action)
        if ok then
            print("[ADMIN AUDIT]", actor.UserId, action, userId, amount)
        end
        return {Ok = ok, Message = message}
    elseif action == "SetSpeed" or action == "SetJump" then
        if not target then
            return {Ok = false, Message = "Speed and Jump can only be changed while the player is in this server."}
        end
        local value = tonumber(payload.Amount)
        if not value or value ~= value or value == math.huge or value == -math.huge then
            return {Ok = false, Message = "Enter a valid number."}
        end

        local humanoid = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid then
            return {Ok = false, Message = "Player character is not ready."}
        end

        if action == "SetSpeed" then
            value = math.clamp(value, 0, 100)
            target:SetAttribute("AdminWalkSpeed", value)
            humanoid.WalkSpeed = value
        else
            value = math.clamp(value, 0, 200)
            target:SetAttribute("AdminJumpPower", value)
            humanoid.UseJumpPower = true
            humanoid.JumpPower = value
        end
        print("[ADMIN AUDIT]", actor.UserId, action, userId, value)
        return {Ok = true, Message = action == "SetSpeed"
            and ("WalkSpeed set to " .. tostring(value) .. ".")
            or ("JumpPower set to " .. tostring(value) .. ".")}
    elseif action == "Ban" then
        if getRole(userId) == "Super Admin" then
            return {Ok = false, Message = "A Super Admin cannot be banned through this panel."}
        end
        local reason = tostring(payload.Reason or "Game rules violation")
        reason = string.sub(reason, 1, MAX_REASON_LENGTH)
        if reason == "" then
            reason = "Game rules violation"
        end

        local key = "Ban_" .. tostring(userId)
        local record = {
            Reason = reason,
            By = actor.UserId,
            At = os.time()
        }
        local ok, err = pcall(function()
            BanStore:SetAsync(key, record)
        end)
        if not ok then
            warn("[ADMIN] Ban write failed:", userId, err)
            return {Ok = false, Message = "Ban could not be saved. DataStore request failed."}
        end

        if target then
            target:Kick("You are banned from Lucky Brainrot. Reason: " .. reason)
        end
        print("[ADMIN AUDIT]", actor.UserId, "Ban", userId, reason)
        return {Ok = true, Message = "Player has been banned."}
    elseif action == "Unban" then
        local ok, err = pcall(function()
            BanStore:RemoveAsync("Ban_" .. tostring(userId))
        end)
        if not ok then
            warn("[ADMIN] Unban write failed:", userId, err)
            return {Ok = false, Message = "Unban could not be saved. DataStore request failed."}
        end
        print("[ADMIN AUDIT]", actor.UserId, "Unban", userId)
        return {Ok = true, Message = "Ban record removed."}
    elseif action == "Kick" then
        if not target then
            return {Ok = false, Message = "Player is not in this server."}
        end
        if getRole(userId) == "Super Admin" then
            return {Ok = false, Message = "A Super Admin cannot be kicked through this panel."}
        end
        local reason = tostring(payload.Reason or "Removed by an administrator")
        reason = string.sub(reason, 1, MAX_REASON_LENGTH)
        target:Kick(reason)
        print("[ADMIN AUDIT]", actor.UserId, "Kick", userId, reason)
        return {Ok = true, Message = "Player has been kicked."}
    end

    return {Ok = false, Message = "Unknown admin action."}
end

requestRemote.OnServerInvoke = function(actor, action, payload)
    if type(action) ~= "string" then
        return {Ok = false, Message = "Invalid request."}
    end

    local now = os.clock()
    local previous = lastRequestAt[actor.UserId] or 0
    if now - previous < requestCooldown then
        return {Ok = false, Message = "Please wait before sending another admin request."}
    end
    lastRequestAt[actor.UserId] = now

    local role = getRole(actor.UserId)
    if action == "GetRole" then
        return {Ok = true, Role = role}
    end
    if not role then
        warn("[ADMIN] Unauthorized RemoteFunction call:", actor.Name, actor.UserId, action)
        return {Ok = false, Message = "You do not have permission to use Admin."}
    end

    if action == "Lookup" then
        if type(payload) ~= "table" then
            return {Ok = false, Message = "Invalid lookup request."}
        end
        return lookupPlayer(payload.Target)
    end

    if role ~= "Super Admin" then
        return {Ok = false, Message = "Small Admin is read-only until its permissions are configured."}
    end

    if type(payload) ~= "table" then
        return {Ok = false, Message = "Invalid action request."}
    end
    return performAction(actor, action, payload)
end

Players.PlayerRemoving:Connect(function(player)
    lastRequestAt[player.UserId] = nil
end)

print("[LUCKY BRAINROT] TASK 22 ADMIN SERVICE READY")

]==]

local ADMIN_CLIENT_SOURCE = [==[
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

]==]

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
overlay.Active = true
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
