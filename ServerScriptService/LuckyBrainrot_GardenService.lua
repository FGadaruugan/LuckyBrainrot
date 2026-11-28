local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local gardens = workspace:WaitForChild("LuckyBrainrot")
    :WaitForChild("Gardens")

local assignments = {}

-- Ensure every garden can be assigned even if its owner attribute
-- was not manually initialized in Studio.
for _, garden in ipairs(gardens:GetChildren()) do
    if garden:GetAttribute("OwnerUserId") == nil then
        garden:SetAttribute("OwnerUserId", 0)
    end

    if garden:GetAttribute("OwnerName") == nil then
        garden:SetAttribute("OwnerName", "")
    end
end

local Meta = {
    NoobiniPizzanini = {
        Name = "Noobini Pizzanini",
        Rarity = "Common",
        Odds = 2,
        Money = 1,
        Emoji = "🍕"
    },
    LiriliLarila = {
        Name = "Lirili Larila",
        Rarity = "Uncommon",
        Odds = 4,
        Money = 3,
        Emoji = "🐘"
    },
    BrrBrrPatapim = {
        Name = "Brr Brr Patapim",
        Rarity = "Rare",
        Odds = 8,
        Money = 8,
        Emoji = "🌳"
    },
    TralaleroTralala = {
        Name = "Tralalero Tralala",
        Rarity = "Epic",
        Odds = 16,
        Money = 20,
        Emoji = "🦈"
    },
    BombardiroCrocodilo = {
        Name = "Bombardiro Crocodilo",
        Rarity = "Legendary",
        Odds = 32,
        Money = 60,
        Emoji = "🐊"
    },
    CappuccinoAssassino = {
        Name = "Cappuccino Assassino",
        Rarity = "Mythic",
        Odds = 64,
        Money = 200,
        Emoji = "☕"
    },
    TungTungTungSahur = {
        Name = "Tung Tung Tung Sahur",
        Rarity = "Secret",
        Odds = 128,
        Money = 750,
        Emoji = "🥁"
    },
    TrippiTroppi = {
        Name = "Trippi Troppi",
        Rarity = "Celestial",
        Odds = 256,
        Money = 2500,
        Emoji = "🦐"
    }
}

local function updateSign(garden, text)
    local sign = garden:FindFirstChild("OwnerSign")
    if not sign then return end

    local gui = sign:FindFirstChildOfClass("SurfaceGui")
    local label = gui and gui:FindFirstChild("TextLabel")

    if label then
        label.Text = "GARDEN " ..
            garden.Name:gsub("Garden", "") ..
            "\n" .. text
    end
end

local function getInventory(player)
    local inventory = player:FindFirstChild("BrainrotInventory")

    if not inventory then
        inventory = Instance.new("Folder")
        inventory.Name = "BrainrotInventory"
        inventory.Parent = player
    end

    return inventory
end

local function saveGardenLayout(player, garden)
    -- Never overwrite a previously saved layout with an empty Garden while
    -- the asynchronous restore is still waiting/running.
    if player:GetAttribute("GardenRestoreComplete") ~= true then
        print("[GARDEN] Kept saved layout; restore has not completed:", player.Name)
        return
    end

    local slots = {}

    for _, child in ipairs(garden:GetChildren()) do
        if child:IsA("BasePart") and child.Name:match("^Slot%d+$") then
            table.insert(slots, child)
        end
    end

    table.sort(slots, function(a, b)
        local aNumber = tonumber(a.Name:match("%d+")) or 0
        local bNumber = tonumber(b.Name:match("%d+")) or 0
        return aNumber < bNumber
    end)

    local layout = {}
    for index, slot in ipairs(slots) do
        local id = slot:GetAttribute("BrainrotId")
        if slot:GetAttribute("Occupied") == true
            and type(id) == "string"
            and Meta[id] then
            layout[index] = id
        else
            layout[index] = ""
        end
    end

    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(layout)
    end)

    if ok then
        player:SetAttribute("SavedGardenSlots", encoded)
        print("[GARDEN] Saved placed layout:", player.Name, #slots, "slots")
    else
        warn("[GARDEN] Could not encode placed layout:", player.Name, encoded)
    end
end

local function returnPlacedBrainrots(player, garden)
    local inventory = getInventory(player)

    for _, slot in ipairs(garden:GetChildren()) do
        if slot.Name:match("^Slot%d+$")
            and slot:GetAttribute("Occupied") == true then

            local id = slot:GetAttribute("BrainrotId")
            local meta = Meta[id]

            if meta then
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

                if item:IsA("IntValue") then
                    item.Value += 1
                    item:SetAttribute("DisplayName", meta.Name)
                    item:SetAttribute("Rarity", meta.Rarity)
                    item:SetAttribute("Odds", meta.Odds)
                    item:SetAttribute("MoneyPerSecond", meta.Money)
                    item:SetAttribute("Emoji", meta.Emoji)
                end
            end

            local model = slot:FindFirstChild("PlacedBrainrot")
            if model then
                model:Destroy()
            end

            slot:SetAttribute("Occupied", false)
            slot:SetAttribute("BrainrotId", "")
            slot:SetAttribute("BrainrotName", "")
            slot:SetAttribute("MoneyPerSecond", 0)
            slot:SetAttribute("Rarity", "")

            local prompt = slot:FindFirstChild("PlacePrompt")

            if prompt then
                prompt.ActionText = "Place Brainrot"
                prompt.ObjectText = "Empty Slot"
            end
        end
    end
end

local function assignGarden(player)
    if assignments[player.UserId] then return true end

    for _, garden in ipairs(gardens:GetChildren()) do
        if garden:GetAttribute("OwnerUserId") == 0 then

            garden:SetAttribute("OwnerUserId", player.UserId)
            garden:SetAttribute("OwnerName", player.DisplayName)

            assignments[player.UserId] = garden.Name
            player:SetAttribute("GardenName", garden.Name)

            updateSign(garden, player.DisplayName)

            local spawn = garden:FindFirstChild("Spawn")

            if spawn and spawn:IsA("SpawnLocation") then
                player.RespawnLocation = spawn
            end

            print("[GARDEN] " .. player.Name ..
                " owns " .. garden.Name)

            return true
        end
    end

    return false
end

local function teleport(player, character)
    local name = assignments[player.UserId]
    local garden = name and gardens:FindFirstChild(name)
    local spawn = garden and garden:FindFirstChild("Spawn")

    if not spawn then return end

    local hrp = character:WaitForChild("HumanoidRootPart", 10)

    if hrp then
        character:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
    end
end

local function releaseGarden(player)
    local name = assignments[player.UserId]
    if not name then return end

    local garden = gardens:FindFirstChild(name)

    if garden and garden:GetAttribute("OwnerUserId") == player.UserId then
        -- Persist each slot's Brainrot ID before returning models to Inventory.
        saveGardenLayout(player, garden)

        -- Return deployed Brainrots before clearing the shared Garden.
        returnPlacedBrainrots(player, garden)

        garden:SetAttribute("OwnerUserId", 0)
        garden:SetAttribute("OwnerName", "")

        updateSign(garden, "AVAILABLE")

        print("[GARDEN] Released " .. name)
    end

    assignments[player.UserId] = nil
    player:SetAttribute("GardenName", nil)
end

local function setupPlayer(player)
    if not assignGarden(player) then
        player:Kick("All 4 Gardens are occupied.")
        return
    end

    player.CharacterAdded:Connect(function(character)
        teleport(player, character)
    end)

    if player.Character then
        task.spawn(teleport, player, player.Character)
    end
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(releaseGarden)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(setupPlayer, player)
end

print("[LUCKY BRAINROT] GARDEN OWNER SERVICE UPDATED")