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
