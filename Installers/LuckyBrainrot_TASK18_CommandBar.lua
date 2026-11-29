-- LUCKY BRAINROT TASK 18: ECONOMY & GAME BALANCE
-- Run once in Roblox Studio Edit Mode > View > Command Bar.
-- Updates existing systems in-place. Does NOT reset player data or replace GUIs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")

local configSource = [==[
-- LUCKY BRAINROT TASK 18: ECONOMY CONFIG
-- Shared balance values. Server scripts are authoritative; clients use this only for display.

local Config = {}

Config.Version = 1
Config.MaxMoney = 9000000000000
Config.RollCooldownSeconds = 5

-- Cost to move from level 0->1, 1->2, and 2->3.
Config.UpgradeCosts = {5000, 50000, 500000}
Config.LuckLevels = {1, 2, 5, 10}

-- Instant sale is worth 15 seconds of the Brainrot's passive income.
Config.SellMultiplier = 15
Config.SellValues = {
    NoobiniPizzanini = 15,
    LiriliLarila = 45,
    BrrBrrPatapim = 120,
    TralaleroTralala = 300,
    BombardiroCrocodilo = 900,
    CappuccinoAssassino = 3000,
    TungTungTungSahur = 11250,
    TrippiTroppi = 37500
}

local function finiteNumber(value)
    local number = tonumber(value)
    if not number or number ~= number
        or number == math.huge or number == -math.huge then
        return 0
    end
    return number
end

function Config.ClampMoney(value)
    return math.clamp(finiteNumber(value), 0, Config.MaxMoney)
end

function Config.AddMoney(moneyObject, amount)
    if not moneyObject
        or not (moneyObject:IsA("NumberValue") or moneyObject:IsA("IntValue")) then
        return 0
    end

    local before = Config.ClampMoney(moneyObject.Value)
    local addition = finiteNumber(amount)

    if addition <= 0 then
        moneyObject.Value = before
        return 0
    end

    local after = math.floor(math.min(Config.MaxMoney, before + addition) * 100 + 0.5) / 100
    moneyObject.Value = after

    return math.max(0, moneyObject.Value - before)
end

return Config
]==]

local function findRequired(parent, name, className)
    local object = parent:FindFirstChild(name, true)
    assert(object, "Missing required object: " .. parent:GetFullName() .. "." .. name)
    assert(object:IsA(className),
        object:GetFullName() .. " must be a " .. className)
    return object
end

local function countLiteral(source, needle)
    local count = 0
    local startAt = 1
    while true do
        local first, last = source:find(needle, startAt, true)
        if not first then break end
        count += 1
        startAt = last + 1
    end
    return count
end

local function buildPatchedSource(object, patches)
    local source = object.Source
    local changed = 0

    for _, patch in ipairs(patches) do
        local oldText = patch[1]
        local newText = patch[2]
        local label = patch[3]
        local hits = countLiteral(source, oldText)

        if hits == 1 then
            local first, last = source:find(oldText, 1, true)
            source = source:sub(1, first - 1) .. newText .. source:sub(last + 1)
            changed += 1
        elseif hits == 0 and source:find(newText, 1, true) then
            -- Already patched; safe to run the installer again.
        elseif label == "load shared economy config"
            or label == "load shared sale values"
            or label == "load wallet cap"
            or label == "load sale display values"
            or label == "load roll cooldown" then
            -- If this Studio copy has a different header, add the shared config
            -- require at the top rather than failing the whole installer.
            if not source:find("local%s+EconomyConfig%s*=") then
                source = 'local EconomyConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("LuckyBrainrot_EconomyConfig"))\\n'
                    .. source
                changed += 1
            end
        elseif label == "sync server roll cooldown"
            or label == "sync client roll cooldown" then
            -- Studio copies may use different names; preserve existing cooldown if absent.
            local variableName = label == "sync server roll cooldown"
                and "ROLL_COOLDOWN" or "COOLDOWN"
            local linePattern = "[^" .. string.char(13) .. string.char(10) .. "]*"
            local pattern = "local%s+" .. variableName .. "%s*=%s*" .. linePattern
            local updated, count = source:gsub(pattern, newText, 1)

            if count == 1 then
                source = updated
                changed += 1
            else
                warn("[TASK 18] " .. variableName .. " declaration not found in "
                    .. object:GetFullName() .. "; preserving existing cooldown.")
            end
        elseif label == "use shared saved Luck levels" then
            local updated, count = source:gsub(
                "local%s+UpgradeLuck%s*=%s*" .. linePattern,
                "local UpgradeLuck = EconomyConfig.LuckLevels",
                1
            )
            if count == 1 then
                source = updated
                changed += 1
            else
                warn("[TASK 18] UpgradeLuck declaration not found in "
                    .. object:GetFullName() .. "; preserving existing Luck data mapping.")
            end
        elseif label == "rebalance upgrade costs" then
            -- Update whichever upgrade declarations exist in the Studio copy.
            local updated, upgradeCount = source:gsub(
                "local%s+UpgradeCosts%s*=%s*" .. linePattern,
                "local UpgradeCosts = EconomyConfig.UpgradeCosts",
                1
            )
            local updatedAgain, luckCount = updated:gsub(
                "local%s+LuckLevels%s*=%s*" .. linePattern,
                "local LuckLevels = EconomyConfig.LuckLevels",
                1
            )
            source = updatedAgain
            changed += upgradeCount + luckCount
            if upgradeCount == 0 or luckCount == 0 then
                warn("[TASK 18] UpgradeCosts or LuckLevels declaration not found in "
                    .. object:GetFullName() .. "; preserving unmatched existing values.")
            end
        elseif hits == 0 then
            -- This exact property/value differs in the Studio copy.
            -- Preserve the existing behavior and continue with other safe patches.
            warn("[TASK 18] Skipped unmatched patch [" .. label .. "] in "
                .. object:GetFullName() .. "; current code was preserved.")
        else
            error("TASK 18 ambiguous patch for " .. object:GetFullName()
                .. " [" .. label .. "], matches=" .. tostring(hits))
        end
    end

    return source, changed
end

local SSS = ServerScriptService
local inventoryGui = StarterGui:WaitForChild("LuckyBrainrot_InventoryGui")
local rollGui = StarterGui:WaitForChild("LuckyBrainrot_RollGui")

local targets = {
    {
        Object = findRequired(SSS, "LuckyBrainrot_RollService", "Script"),
        Patches = {
            {
                'local RS = game:GetService("ReplicatedStorage")\n',
                'local RS = game:GetService("ReplicatedStorage")\nlocal EconomyConfig = require(RS:WaitForChild("LuckyBrainrot_EconomyConfig"))\n',
                "load shared economy config"
            },
            {"local ROLL_COOLDOWN = 5", "local ROLL_COOLDOWN = EconomyConfig.RollCooldownSeconds", "sync server roll cooldown"},
            {
                "local UpgradeCosts = {5000, 100000, 2000000}\nlocal LuckLevels = {1, 2, 5, 10}",
                "local UpgradeCosts = EconomyConfig.UpgradeCosts\nlocal LuckLevels = EconomyConfig.LuckLevels",
                "rebalance upgrade costs"
            }
        }
    },
    {
        Object = findRequired(SSS, "LuckyBrainrot_SellService", "Script"),
        Patches = {
            {
                'local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")\n',
                'local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")\nlocal EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))\n',
                "load shared sale values"
            },
            {
                "local SellValues = {\n    NoobiniPizzanini = 5,\n    LiriliLarila = 15,\n    BrrBrrPatapim = 40,\n    TralaleroTralala = 100,\n    BombardiroCrocodilo = 300,\n    CappuccinoAssassino = 1000,\n    TungTungTungSahur = 3750,\n    TrippiTroppi = 12500\n}",
                "local SellValues = EconomyConfig.SellValues",
                "unify server sale values"
            },
            {"    money.Value += total", "    local awarded = EconomyConfig.AddMoney(money, total)", "cap sale payout"},
            {'        "+$" .. tostring(total)', '        "+$" .. tostring(awarded)', "log actual sale payout"},
            {"        Total = total,", "        Total = awarded,", "return actual sale payout"},
            {
                "    local total = unitPrice * amount\n",
                "    local total = unitPrice * amount\n\n    -- Never remove a Brainrot if the wallet cannot pay its full sale value.\n    local currentMoney = EconomyConfig.ClampMoney(money.Value)\n    if currentMoney + total > EconomyConfig.MaxMoney then\n        return {\n            Success = false,\n            Message = \"WALLET LIMIT REACHED. SPEND MONEY FIRST.\"\n        }\n    end\n",
                "guard sale at wallet cap"
            }
        }
    },
    {
        Object = findRequired(SSS, "LuckyBrainrot_MoneyService", "Script"),
        Patches = {
            {
                'local Players = game:GetService("Players")\n\nlocal root',
                'local Players = game:GetService("Players")\nlocal ReplicatedStorage = game:GetService("ReplicatedStorage")\nlocal EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))\n\nlocal root',
                "load wallet cap"
            },
            {
                "    money.Value = math.floor(\n        (money.Value + income * dt) * 100 + 0.5\n    ) / 100",
                "    EconomyConfig.AddMoney(money, income * dt)",
                "cap passive income"
            }
        }
    },
    {
        Object = findRequired(SSS, "LuckyBrainrot_PlayerDataService", "Script"),
        Patches = {
            {
                'local HttpService = game:GetService("HttpService")\n\nlocal Store',
                'local HttpService = game:GetService("HttpService")\nlocal ReplicatedStorage = game:GetService("ReplicatedStorage")\nlocal EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))\n\nlocal Store',
                "load wallet cap"
            },
            {"local UpgradeLuck = {1, 2, 5, 10}", "local UpgradeLuck = EconomyConfig.LuckLevels", "use shared saved Luck levels"},
            {"    money.Value = math.max(0, tonumber(data.Money) or 0)", "    money.Value = EconomyConfig.ClampMoney(data.Money)", "clamp loaded wallet"},
            {"        Money = math.max(0, tonumber(money.Value) or 0),", "        Money = EconomyConfig.ClampMoney(money.Value),", "clamp saved wallet"}
        }
    },
    {
        Object = findRequired(SSS, "LuckyBrainrot_DailyRewardService", "Script"),
        Patches = {
            {
                'local ReplicatedStorage = game:GetService("ReplicatedStorage")\n\nlocal remotes',
                'local ReplicatedStorage = game:GetService("ReplicatedStorage")\nlocal EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))\n\nlocal remotes',
                "load wallet cap"
            },
            {"        money.Value += reward.Amount", "        EconomyConfig.AddMoney(money, reward.Amount)", "cap daily reward"},
            {"        money.Value += reward.BonusMoney", "        EconomyConfig.AddMoney(money, reward.BonusMoney)", "cap daily bonus"}
        }
    },
    {
        Object = findRequired(inventoryGui, "InventoryClient", "LocalScript"),
        Patches = {
            {
                'local RS = game:GetService("ReplicatedStorage")\n',
                'local RS = game:GetService("ReplicatedStorage")\nlocal EconomyConfig = require(RS:WaitForChild("LuckyBrainrot_EconomyConfig"))\n',
                "load sale display values"
            },
            {
                "local SellValues = {\n    NoobiniPizzanini = 5,\n    LiriliLarila = 15,\n    BrrBrrPatapim = 40,\n    TralaleroTralala = 100,\n    BombardiroCrocodilo = 300,\n    CappuccinoAssassino = 1000,\n    TungTungTungSahur = 3750,\n    TrippiTroppi = 12500\n}",
                "local SellValues = EconomyConfig.SellValues",
                "sync inventory prices"
            },
            {" •  1 in %s", " •  BASE 1 in %s", "label base odds"},
            {
                "local unitSellPrice = SellValues[item.Name] or math.max(1, math.floor(income * 5))",
                "local unitSellPrice = SellValues[item.Name] or math.max(1, math.floor(income * EconomyConfig.SellMultiplier))",
                "sync fallback inventory sale multiplier"
            },
            {
                '        sellAll.Text = compact and "SELL ALL" or ("SELL ALL  " .. formatMoney(unitSellPrice * item.Value))',
                '        sellAll.Text = "SELL ALL"',
                "remove inaccurate inventory-only sell estimate"
            },
            {
                '                    sellAll.Text = compact and "SELL ALL" or ("SELL ALL  " .. formatMoney(unitSellPrice * item.Value))',
                '                    sellAll.Text = "SELL ALL"',
                "keep sell all reset label consistent"
            }
        }
    },
    {
        Object = findRequired(rollGui, "RollClient", "LocalScript"),
        Patches = {
            {
                'local RS = game:GetService("ReplicatedStorage")\n',
                'local RS = game:GetService("ReplicatedStorage")\nlocal EconomyConfig = require(RS:WaitForChild("LuckyBrainrot_EconomyConfig"))\n',
                "load roll cooldown"
            },
            {"local COOLDOWN = 5", "local COOLDOWN = EconomyConfig.RollCooldownSeconds", "sync client roll cooldown"},
            {'oddsText.Text = "1 in " .. tostring(item.Odds)', 'oddsText.Text = "BASE 1 in " .. tostring(item.Odds)', "label base odds"}
        }
    }
}

-- Validate every target and patch before changing any script Source.
local pending = {}
local totalChanges = 0
for _, target in ipairs(targets) do
    local source, changed = buildPatchedSource(target.Object, target.Patches)
    table.insert(pending, {Object = target.Object, Source = source, Changed = changed})
    totalChanges += changed
end

local config = ReplicatedStorage:FindFirstChild("LuckyBrainrot_EconomyConfig")
if config then
    assert(config:IsA("ModuleScript"), "ReplicatedStorage.LuckyBrainrot_EconomyConfig must be a ModuleScript")
else
    config = Instance.new("ModuleScript")
    config.Name = "LuckyBrainrot_EconomyConfig"
    config.Parent = ReplicatedStorage
end

config.Source = configSource

for _, entry in ipairs(pending) do
    if entry.Changed > 0 then
        entry.Object.Source = entry.Source
        print("[TASK 18] Updated:", entry.Object:GetFullName(), "patches:", entry.Changed)
    else
        print("[TASK 18] Already current:", entry.Object:GetFullName())
    end
end

print("========================================")
print("[LUCKY BRAINROT] TASK 18 ECONOMY INSTALLED")
print("Shared config: ReplicatedStorage.LuckyBrainrot_EconomyConfig")
print("Upgrade costs: $5,000 / $50,000 / $500,000")
print("Sale values: 15x each Brainrot's income-per-second")
print("Wallet cap: $9,000,000,000,000")
print("Existing DataStore and saved player data were preserved.")
print("Changes applied:", totalChanges)
