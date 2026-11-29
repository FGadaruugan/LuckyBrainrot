-- LUCKY BRAINROT TASK 16: DAILY REWARDS SERVICE
-- Server-authoritative 7-day reward cycle. State is saved in existing player profile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))

local remotes = ReplicatedStorage:FindFirstChild("LuckyBrainrotRemotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "LuckyBrainrotRemotes"
    remotes.Parent = ReplicatedStorage
end

local function getRemote(name)
    local remote = remotes:FindFirstChild(name)
    if remote and not remote:IsA("RemoteFunction") then
        remote:Destroy()
        remote = nil
    end
    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = name
        remote.Parent = remotes
    end
    return remote
end

local GetDailyRewards = getRemote("GetDailyRewards")
local ClaimDailyReward = getRemote("ClaimDailyReward")

local Brainrots = {
    NoobiniPizzanini = {Name = "Noobini Pizzanini", Rarity = "Common", Odds = 2, Money = 1, Emoji = "🍕"},
    LiriliLarila = {Name = "Lirili Larila", Rarity = "Uncommon", Odds = 4, Money = 3, Emoji = "🐘"},
    BrrBrrPatapim = {Name = "Brr Brr Patapim", Rarity = "Rare", Odds = 8, Money = 8, Emoji = "🌳"},
    TralaleroTralala = {Name = "Tralalero Tralala", Rarity = "Epic", Odds = 16, Money = 20, Emoji = "🦈"}
}

local Rewards = {
    {Kind = "Money", Amount = 250, Title = "$250", Description = "Starter cash", Emoji = "💵"},
    {Kind = "Brainrot", Id = "NoobiniPizzanini", Amount = 2, Title = "Noobini x2", Description = "2 Common Brainrots", Emoji = "🍕"},
    {Kind = "Money", Amount = 750, Title = "$750", Description = "Bonus cash", Emoji = "💰"},
    {Kind = "Brainrot", Id = "LiriliLarila", Amount = 1, Title = "Lirili Larila", Description = "1 Uncommon Brainrot", Emoji = "🐘"},
    {Kind = "Money", Amount = 1500, Title = "$1,500", Description = "Big cash reward", Emoji = "💎"},
    {Kind = "Brainrot", Id = "BrrBrrPatapim", Amount = 1, Title = "Brr Brr Patapim", Description = "1 Rare Brainrot", Emoji = "🌳"},
    {Kind = "Brainrot", Id = "TralaleroTralala", Amount = 1, BonusMoney = 3000, Title = "Tralalero + $3,000", Description = "Epic final reward", Emoji = "🦈"}
}

local claiming = {}
local lastRequest = {}
local REQUEST_COOLDOWN = 0.25

local function todayUtc()
    return math.floor(os.time() / 86400)
end

local function nextStreak(lastDay, oldStreak, today)
    if lastDay == today - 1 then
        return (oldStreak % 7) + 1
    end
    return 1
end

local function makeStatus(player, message, success)
    local today = todayUtc()
    local lastDay = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardLastClaimDay")) or 0))
    local storedStreak = math.clamp(math.floor(tonumber(player:GetAttribute("DailyRewardStreak")) or 0), 0, 7)
    local total = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 0))
    local claimed = lastDay >= today and lastDay > 0
    local activeStreak = (claimed or lastDay == today - 1) and storedStreak or 0
    local rewardDay = claimed and math.max(1, storedStreak) or nextStreak(lastDay, storedStreak, today)

    local cards = {}
    for day, reward in ipairs(Rewards) do
        local completed = activeStreak < 7 and day <= activeStreak
            or (claimed and day <= activeStreak)
        table.insert(cards, {
            Day = day,
            Title = reward.Title,
            Description = reward.Description,
            Emoji = reward.Emoji,
            Completed = completed,
            IsNext = day == rewardDay,
            ClaimedToday = claimed and day == storedStreak
        })
    end

    return {
        Ready = true,
        Success = success == true,
        Message = message or "",
        ClaimedToday = claimed,
        CanClaim = not claimed,
        Streak = activeStreak,
        NextRewardDay = rewardDay,
        TotalClaims = total,
        Rewards = cards
    }
end

local function getObjects(player)
    local stats = player:FindFirstChild("leaderstats")
    local money = stats and stats:FindFirstChild("Money")
    local inventory = player:FindFirstChild("BrainrotInventory")

    if not money or not (money:IsA("IntValue") or money:IsA("NumberValue")) then
        return nil, nil
    end
    if not inventory or not inventory:IsA("Folder") then
        return nil, nil
    end
    return money, inventory
end

local function giveBrainrot(player, inventory, id, amount)
    local meta = Brainrots[id]
    if not meta then return false end

    local item = inventory:FindFirstChild(id)
    if item and not item:IsA("IntValue") then
        item:Destroy()
        item = nil
    end
    if not item then
        item = Instance.new("IntValue")
        item.Name = id
        item.Value = 0
        item.Parent = inventory
    end

    item.Value += amount
    item:SetAttribute("DisplayName", meta.Name)
    item:SetAttribute("Rarity", meta.Rarity)
    item:SetAttribute("Odds", meta.Odds)
    item:SetAttribute("MoneyPerSecond", meta.Money)
    item:SetAttribute("Emoji", meta.Emoji)
    player:SetAttribute("Collection_" .. id, true)
    return true
end

GetDailyRewards.OnServerInvoke = function(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return {Ready = false, Success = false, Message = "Loading player data..."}
    end
    if player:GetAttribute("DataLoadFailed") == true then
        return {Ready = false, Success = false, Message = "Data load failed. Rejoin to protect your save."}
    end
    return makeStatus(player, "Daily rewards loaded.", true)
end

ClaimDailyReward.OnServerInvoke = function(player)
    if player:GetAttribute("DataLoaded") ~= true then
        return {Success = false, Message = "Your data is still loading."}
    end
    if player:GetAttribute("DataLoadFailed") == true then
        return {Success = false, Message = "Data load failed. Claiming is disabled."}
    end

    local now = os.clock()
    local previous = lastRequest[player.UserId]
    if claiming[player.UserId] or (previous and now - previous < REQUEST_COOLDOWN) then
        return {Success = false, Message = "Please wait a moment."}
    end

    claiming[player.UserId] = true
    lastRequest[player.UserId] = now
    local function finish(result)
        claiming[player.UserId] = nil
        return result
    end

    local today = todayUtc()
    local lastDay = math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardLastClaimDay")) or 0))
    local oldStreak = math.clamp(math.floor(tonumber(player:GetAttribute("DailyRewardStreak")) or 0), 0, 7)
    if lastDay >= today and lastDay > 0 then
        return finish(makeStatus(player, "You already claimed today's reward.", false))
    end

    local day = nextStreak(lastDay, oldStreak, today)
    local reward = Rewards[day]
    local money, inventory = getObjects(player)
    if not reward or not money then
        return finish({Success = false, Message = "Player data is not ready."})
    end

    -- No yielding between eligibility validation and applying the reward.
    player:SetAttribute("DailyRewardLastClaimDay", today)
    player:SetAttribute("DailyRewardStreak", day)
    player:SetAttribute("DailyRewardTotalClaims",
        math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 0)) + 1
    )

    if reward.Kind == "Money" then
        EconomyConfig.AddMoney(money, reward.Amount)
    elseif reward.Kind == "Brainrot" then
        if not giveBrainrot(player, inventory, reward.Id, reward.Amount) then
            player:SetAttribute("DailyRewardLastClaimDay", lastDay)
            player:SetAttribute("DailyRewardStreak", oldStreak)
            player:SetAttribute("DailyRewardTotalClaims",
                math.max(0, math.floor(tonumber(player:GetAttribute("DailyRewardTotalClaims")) or 1)) - 1
            )
            return finish({Success = false, Message = "Brainrot reward could not be granted."})
        end
    end
    if reward.BonusMoney then
        EconomyConfig.AddMoney(money, reward.BonusMoney)
    end

    print("[LUCKY DAILY]", player.Name, "DAY " .. tostring(day), reward.Title,
        "Total claims:", player:GetAttribute("DailyRewardTotalClaims"))
    return finish(makeStatus(player, "Claimed Day " .. tostring(day) .. ": " .. reward.Title, true))
end

Players.PlayerRemoving:Connect(function(player)
    claiming[player.UserId] = nil
    lastRequest[player.UserId] = nil
end)

print("[LUCKY BRAINROT] DAILY REWARDS TASK 16 READY")
