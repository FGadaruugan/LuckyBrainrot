local RS = game:GetService("ReplicatedStorage")
local EconomyConfig = require(RS:WaitForChild("LuckyBrainrot_EconomyConfig"))
local remotes = RS:WaitForChild("LuckyBrainrotRemotes")
local RollRemote = remotes:WaitForChild("RollBrainrot")

local container = script.Parent:WaitForChild("RollContainer")
local oddsText = container:WaitForChild("OddsText")
local nameText = container:WaitForChild("NameText")
local rollButton = container:WaitForChild("RollButton")

local busy = false

local ROLL_DURATION = 2
local PREVIEW_COUNT = 15
local RESULT_DURATION = 2
local COOLDOWN = EconomyConfig.RollCooldownSeconds

local previewList = {
    {Name = "Noobini Pizzanini", Odds = 2, Emoji = "🍕"},
    {Name = "Lirili Larila", Odds = 4, Emoji = "🐘"},
    {Name = "Brr Brr Patapim", Odds = 8, Emoji = "🌳"},
    {Name = "Tralalero Tralala", Odds = 16, Emoji = "🦈"},
    {Name = "Bombardiro Crocodilo", Odds = 32, Emoji = "🐊"},
    {Name = "Cappuccino Assassino", Odds = 64, Emoji = "☕"},
    {Name = "Tung Tung Tung Sahur", Odds = 128, Emoji = "🥁"},
    {Name = "Trippi Troppi", Odds = 256, Emoji = "🦐"}
}

local function showBrainrot(item)
    oddsText.Text = "BASE 1 in " .. tostring(item.Odds)
    nameText.Text = item.Name

    oddsText.Visible = true
    nameText.Visible = true
end

local function hideResult()
    oddsText.Text = ""
    nameText.Text = ""
    oddsText.Visible = false
    nameText.Visible = false
end

local function randomPreview(previous)
    local index = math.random(1, #previewList)

    while index == previous do
        index = math.random(1, #previewList)
    end

    return index
end

local function roll()
    if busy then return end
    busy = true

    local startTime = os.clock()

    rollButton.Active = false
    rollButton.AutoButtonColor = false
    rollButton.BackgroundColor3 = Color3.fromRGB(100, 115, 110)

    local previous = 0

    -- 15 rapid changes in 2 seconds
    for i = 1, PREVIEW_COUNT do
        local index = randomPreview(previous)
        previous = index

        showBrainrot(previewList[index])

        rollButton.Text = "ROLLING " .. i .. "/" .. PREVIEW_COUNT

        local targetTime = startTime +
            (ROLL_DURATION * i / PREVIEW_COUNT)

        task.wait(math.max(0, targetTime - os.clock()))
    end

    -- Receive actual reward from server
    local ok, response = pcall(function()
        return RollRemote:InvokeServer()
    end)

    if ok and response and response.Success then
        showBrainrot(response.Brainrot)
        rollButton.Text = "YOU GOT IT!"

        print(
            "[LUCKY BRAINROT] GOT:",
            response.Brainrot.Name,
            "1 in",
            response.Brainrot.Odds
        )
    else
        oddsText.Text = ""
        nameText.Text = response and response.Message
            or "ROLL FAILED"

        rollButton.Text = "TRY AGAIN"
    end

    -- Show final result for 2 seconds
    task.wait(RESULT_DURATION)

    hideResult()

    -- Complete 5-second cooldown
    local remaining = COOLDOWN - (os.clock() - startTime)

    if remaining > 0 then
        rollButton.Text = "WAIT..."
        task.wait(remaining)
    end

    rollButton.Text = "ROLL"
    rollButton.BackgroundColor3 = Color3.fromRGB(45, 190, 105)
    rollButton.Active = true
    rollButton.AutoButtonColor = true

    busy = false
end

hideResult()
rollButton.Activated:Connect(roll)

print("[LUCKY BRAINROT] FAST ROLL V3 READY")