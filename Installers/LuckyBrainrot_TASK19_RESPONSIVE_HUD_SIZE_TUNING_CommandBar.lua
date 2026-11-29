-- LUCKY BRAINROT TASK 19: FINAL HUD SIZE TUNING
-- Run in Roblox Studio Edit Mode > View > Command Bar.
-- Keeps the existing HUD positions; only reduces element dimensions and StatsPanel text size.
-- Targets only LuckyBrainrot_ResponsiveUIController. Does not delete or replace other GUIs/scripts.

local TARGET_NAME = "LuckyBrainrot_ResponsiveUIController"

local finalValues = {
    -- Phone
    {"setButtonStacks(122, 54, 14, 11, 8, 0.50)", "setButtonStacks(96, 42, 14, 11, 8, 0.50)"},
    {"setButtonStacks(104, 46, 14, 11, 8, 0.50)", "setButtonStacks(96, 42, 14, 11, 8, 0.50)"},
    {"setStats(178, 62, 8, 126, 12)", "setStats(139, 49, 8, 4, 9)"},
    {"setStats(178, 62, 8, 4, 12)", "setStats(139, 49, 8, 4, 9)"},
    {"setStats(151, 53, 8, 4, 10)", "setStats(139, 49, 8, 4, 9)"},
    {"setLuck(108, 36, 8, 11)", "setLuck(85, 29, 8, 11)"},
    {"setLuck(92, 31, 8, 11)", "setLuck(85, 29, 8, 11)"},
    {"setRoll(190, 76, 8)", "setRoll(149, 60, 8)"},
    {"setRoll(162, 65, 8)", "setRoll(149, 60, 8)"},

    -- Tablet
    {"setButtonStacks(150, 60, 18, 13, 12, 0.50)", "setButtonStacks(118, 47, 18, 13, 12, 0.50)"},
    {"setButtonStacks(128, 51, 18, 13, 12, 0.50)", "setButtonStacks(118, 47, 18, 13, 12, 0.50)"},
    {"setStats(292, 70, 16, 126, 14)", "setStats(228, 55, 16, 6, 11)"},
    {"setStats(292, 70, 16, 6, 14)", "setStats(228, 55, 16, 6, 11)"},
    {"setStats(248, 60, 16, 6, 12)", "setStats(228, 55, 16, 6, 11)"},
    {"setLuck(134, 40, 12, 13)", "setLuck(105, 31, 12, 13)"},
    {"setLuck(114, 34, 12, 13)", "setLuck(105, 31, 12, 13)"},
    {"setRoll(270, 94, 12)", "setRoll(212, 74, 12)"},
    {"setRoll(230, 80, 12)", "setRoll(212, 74, 12)"},

    -- Small PC
    {"setButtonStacks(142, 56, 16, 12, 12, 0.50)", "setButtonStacks(111, 44, 16, 12, 12, 0.50)"},
    {"setButtonStacks(121, 48, 16, 12, 12, 0.50)", "setButtonStacks(111, 44, 16, 12, 12, 0.50)"},
    {"setStats(240, 66, 14, 14, 14)", "setStats(188, 52, 14, 14, 11)"},
    {"setStats(204, 56, 14, 14, 12)", "setStats(188, 52, 14, 14, 11)"},
    {"setLuck(126, 40, 12, 12)", "setLuck(98, 31, 12, 12)"},
    {"setLuck(107, 34, 12, 12)", "setLuck(98, 31, 12, 12)"},
    {"setRoll(220, 88, 12)", "setRoll(172, 69, 12)"},
    {"setRoll(187, 75, 12)", "setRoll(172, 69, 12)"},

    -- Desktop
    {"setButtonStacks(166, 64, 20, 14, 16, 0.50)", "setButtonStacks(130, 50, 20, 14, 16, 0.50)"},
    {"setButtonStacks(141, 54, 20, 14, 16, 0.50)", "setButtonStacks(130, 50, 20, 14, 16, 0.50)"},
    {"setStats(380, 78, 18, 18, 16)", "setStats(297, 61, 18, 18, 13)"},
    {"setStats(323, 66, 18, 18, 14)", "setStats(297, 61, 18, 18, 13)"},
    {"setLuck(154, 44, 16, 15)", "setLuck(120, 34, 16, 15)"},
    {"setLuck(131, 37, 16, 15)", "setLuck(120, 34, 16, 15)"},
    {"setRoll(330, 110, 18)", "setRoll(259, 86, 18)"},
    {"setRoll(281, 94, 18)", "setRoll(259, 86, 18)"}
}

local function replaceAllLiteral(source, oldText, newText)
    local count = 0
    local startAt = 1

    while true do
        local first, last = source:find(oldText, startAt, true)
        if not first then
            break
        end

        source = source:sub(1, first - 1) .. newText .. source:sub(last + 1)
        startAt = first + #newText
        count += 1
    end

    return source, count
end

local found = 0
local updated = 0
local alreadyFinal = 0

for _, object in ipairs(game:GetDescendants()) do
    if object:IsA("LocalScript") and object.Name == TARGET_NAME then
        found += 1

        local source = object.Source
        local changes = 0

        for _, pair in ipairs(finalValues) do
            local amount
            source, amount = replaceAllLiteral(source, pair[1], pair[2])
            changes += amount
        end

        if changes > 0 then
            object.Source = source
            updated += changes
            print("[TASK 19 HUD SIZE] Updated:", object:GetFullName(), "replacements:", changes)
        else
            alreadyFinal += 1
            print("[TASK 19 HUD SIZE] No known old values found:", object:GetFullName())
        end
    end
end

print("================================")
print("[TASK 19 HUD SIZE] Controllers found:", found)
print("[TASK 19 HUD SIZE] Replacements:", updated)
print("[TASK 19 HUD SIZE] Already final / no matching values:", alreadyFinal)

if found == 0 then
    warn("[TASK 19 HUD SIZE] Controller not found. No changes made.")
end
