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
