local Factory = {}

local function makePart(model, name, size, position, color, shape, material, rotation)
    local p

    if shape == "Wedge" then
        p = Instance.new("WedgePart")
    else
        p = Instance.new("Part")
        if shape == "Ball" then
            p.Shape = Enum.PartType.Ball
        elseif shape == "Cylinder" then
            p.Shape = Enum.PartType.Cylinder
        end
    end

    p.Name = name
    p.Size = size
    p.CFrame = CFrame.new(position) *
        (rotation or CFrame.new())

    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.Parent = model

    return p
end

local function billboard(rootPart, data)
    local gui = Instance.new("BillboardGui")
    gui.Name = "BrainrotInfo"
    gui.Size = UDim2.fromOffset(230, 65)
    gui.StudsOffset = Vector3.new(0, 4.5, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 100
    gui.Adornee = rootPart
    gui.Parent = rootPart

    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Text = data.Name .. "\n$" ..
        tostring(data.Money) .. "/s"

    text.TextColor3 = Color3.new(1, 1, 1)
    text.TextStrokeTransparency = 0.15
    text.TextScaled = true
    text.Font = Enum.Font.GothamBlack
    text.Parent = gui
end

local function face(model, center, eyeColor)
    for i = 1, 2 do
        local x = i == 1 and -0.65 or 0.65

        makePart(
            model,
            "Eye" .. i,
            Vector3.new(0.48, 0.65, 0.3),
            center + Vector3.new(x, 0.4, -1.7),
            eyeColor or Color3.fromRGB(25, 25, 35),
            "Ball"
        )
    end

    makePart(
        model,
        "Smile",
        Vector3.new(0.75, 0.13, 0.15),
        center + Vector3.new(0, -0.5, -1.85),
        Color3.fromRGB(45, 25, 30)
    )
end

function Factory.Create(slot, data)
    local model = Instance.new("Model")
    model.Name = "PlacedBrainrot"

    local center = slot.Position + Vector3.new(0, 3.25, 0)
    local body
    local id = data.Id or ""

    if type(id) ~= "string" or id == "" then
        model:Destroy()
        warn("[MODEL FACTORY] Refused to create Brainrot without a valid ID")
        return nil
    end

    local gold = Color3.fromRGB(255, 205, 75)
    local white = Color3.fromRGB(245, 245, 245)
    local dark = Color3.fromRGB(45, 45, 55)

    -- 1. NOOBINI PIZZANINI
    if id == "NoobiniPizzanini" then
        body = makePart(
            model, "PizzaBody",
            Vector3.new(4.5, 4, 2),
            center,
            Color3.fromRGB(255, 190, 65),
            "Wedge"
        )

        makePart(model, "Crust",
            Vector3.new(4.5, 0.7, 2.1),
            center + Vector3.new(0, -1.5, 0),
            Color3.fromRGB(150, 85, 40))

        for i = 1, 5 do
            local x = ((i - 1) % 3 - 1) * 0.9
            local y = 0.1 - math.floor((i - 1) / 3) * 0.7

            makePart(model, "Pepperoni" .. i,
                Vector3.new(0.55, 0.2, 0.55),
                center + Vector3.new(x, y, -1.05),
                Color3.fromRGB(205, 50, 55),
                "Ball"
            )
        end

        face(model, center, dark)

    -- 2. LIRILI LARILA
    elseif id == "LiriliLarila" then
        body = makePart(
            model, "ElephantBody",
            Vector3.new(4.5, 4, 3.5),
            center + Vector3.new(0, -0.2, 0),
            Color3.fromRGB(100, 190, 220),
            "Ball"
        )

        makePart(model, "ElephantHead",
            Vector3.new(3.2, 3.2, 3),
            center + Vector3.new(0, 1.1, -0.5),
            Color3.fromRGB(115, 205, 235), "Ball")

        makePart(model, "LeftEar",
            Vector3.new(2.1, 2.8, 0.8),
            center + Vector3.new(-2, 1.1, -0.2),
            Color3.fromRGB(95, 170, 210), "Ball")

        makePart(model, "RightEar",
            Vector3.new(2.1, 2.8, 0.8),
            center + Vector3.new(2, 1.1, -0.2),
            Color3.fromRGB(95, 170, 210), "Ball")

        makePart(model, "Trunk",
            Vector3.new(1, 2.6, 1),
            center + Vector3.new(0, -0.6, -1.8),
            Color3.fromRGB(80, 155, 200), "Cylinder",
            Enum.Material.SmoothPlastic,
            CFrame.Angles(math.rad(90), 0, 0))

        face(model, center + Vector3.new(0, 0.8, -0.35))

    -- 3. BRR BRR PATAPIM
    elseif id == "BrrBrrPatapim" then
        body = makePart(
            model, "TreeTrunk",
            Vector3.new(2.4, 5, 2.4),
            center + Vector3.new(0, -0.8, 0),
            Color3.fromRGB(125, 80, 45),
            "Cylinder"
        )

        makePart(model, "TreeHead",
            Vector3.new(4.5, 3.5, 4),
            center + Vector3.new(0, 1.7, 0),
            Color3.fromRGB(65, 170, 85),
            "Ball"
        )

        for i = 1, 3 do
            local x = (i - 2) * 1.1

            makePart(model, "Leaf" .. i,
                Vector3.new(1.8, 2, 1.8),
                center + Vector3.new(x, 3.1, 0.2),
                Color3.fromRGB(90, 205, 85), "Ball")
        end

        makePart(model, "LeftArm",
            Vector3.new(1, 3, 1),
            center + Vector3.new(-2.1, -0.6, 0),
            Color3.fromRGB(115, 75, 40), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(35)))

        makePart(model, "RightArm",
            Vector3.new(1, 3, 1),
            center + Vector3.new(2.1, -0.6, 0),
            Color3.fromRGB(115, 75, 40), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(-35)))

        face(model, center + Vector3.new(0, 1.4, 0))

    -- 4. TRALALERO TRALALA
    elseif id == "TralaleroTralala" then
        body = makePart(
            model, "SharkBody",
            Vector3.new(3.5, 2.7, 5.5),
            center,
            Color3.fromRGB(70, 130, 215),
            "Ball"
        )

        makePart(model, "SharkBelly",
            Vector3.new(2.7, 1.3, 4.5),
            center + Vector3.new(0, -0.9, 0),
            Color3.fromRGB(220, 225, 235), "Ball")

        makePart(model, "DorsalFin",
            Vector3.new(2, 2.2, 1.7),
            center + Vector3.new(0, 1.9, 0.5),
            Color3.fromRGB(45, 95, 180), "Wedge")

        makePart(model, "Tail",
            Vector3.new(2.8, 2.8, 1.5),
            center + Vector3.new(0, 0, 3),
            Color3.fromRGB(60, 115, 200), "Wedge")

        makePart(model, "LeftFin",
            Vector3.new(2, 0.8, 2.4),
            center + Vector3.new(-2.3, -0.4, 0.5),
            Color3.fromRGB(65, 120, 205), "Wedge")

        makePart(model, "RightFin",
            Vector3.new(2, 0.8, 2.4),
            center + Vector3.new(2.3, -0.4, 0.5),
            Color3.fromRGB(65, 120, 205), "Wedge")

        face(model, center + Vector3.new(0, 0, -0.7))

    -- 5. BOMBARDIRO CROCODILO
    elseif id == "BombardiroCrocodilo" then
        body = makePart(
            model, "CrocBody",
            Vector3.new(4.2, 2.5, 5.5),
            center + Vector3.new(0, -0.5, 0),
            Color3.fromRGB(75, 160, 90), "Ball"
        )

        makePart(model, "CrocSnout",
            Vector3.new(3, 1.3, 2.5),
            center + Vector3.new(0, -0.2, -3),
            Color3.fromRGB(110, 190, 100), "Ball")

        for i = 1, 5 do
            makePart(model, "BackSpike" .. i,
                Vector3.new(0.8, 1.2, 0.8),
                center + Vector3.new(0, 1.2, (i - 3) * 0.8),
                Color3.fromRGB(55, 120, 65), "Wedge")
        end

        for i = 1, 4 do
            local x = i % 2 == 0 and 1.8 or -1.8
            local z = i <= 2 and -1.5 or 1.5

            makePart(model, "Leg" .. i,
                Vector3.new(1, 1.8, 1),
                center + Vector3.new(x, -1.4, z),
                Color3.fromRGB(70, 145, 80), "Ball")
        end

        face(model, center + Vector3.new(0, 0, -1))

    -- 6. CAPPUCCINO ASSASSINO
    elseif id == "CappuccinoAssassino" then
        body = makePart(
            model, "CupBody",
            Vector3.new(3.8, 4, 3.8),
            center + Vector3.new(0, -0.2, 0),
            Color3.fromRGB(190, 120, 75),
            "Cylinder"
        )

        makePart(model, "Saucer",
            Vector3.new(5.2, 0.35, 5.2),
            center + Vector3.new(0, -2.2, 0),
            white, "Cylinder")

        makePart(model, "CoffeeFoam",
            Vector3.new(3.3, 0.5, 3.3),
            center + Vector3.new(0, 1.85, 0),
            Color3.fromRGB(245, 220, 185), "Cylinder")

        makePart(model, "CupSleeve",
            Vector3.new(3.9, 1, 3.9),
            center + Vector3.new(0, -0.4, 0),
            Color3.fromRGB(135, 75, 50), "Cylinder")

        makePart(model, "Handle",
            Vector3.new(1.1, 1.7, 0.5),
            center + Vector3.new(2.2, 0.2, 0),
            gold, "Ball")

        face(model, center + Vector3.new(0, -0.1, 0))

    -- 7. TUNG TUNG TUNG SAHUR
    elseif id == "TungTungTungSahur" then
        body = makePart(
            model, "DrumBody",
            Vector3.new(3.8, 4.7, 3.8),
            center + Vector3.new(0, 0, 0),
            Color3.fromRGB(175, 105, 55),
            "Cylinder"
        )

        makePart(model, "DrumTop",
            Vector3.new(3.9, 0.25, 3.9),
            center + Vector3.new(0, 2.4, 0),
            Color3.fromRGB(230, 200, 145), "Cylinder")

        makePart(model, "LeftStick",
            Vector3.new(0.35, 4.5, 0.35),
            center + Vector3.new(-2, 1.8, -0.2),
            Color3.fromRGB(115, 65, 35), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(30)))

        makePart(model, "RightStick",
            Vector3.new(0.35, 4.5, 0.35),
            center + Vector3.new(2, 1.8, -0.2),
            Color3.fromRGB(115, 65, 35), "Cylinder",
            nil,
            CFrame.Angles(0, 0, math.rad(-30)))

        face(model, center + Vector3.new(0, 0, -1.1))

    -- 8. TRIPPI TROPPI
    elseif id == "TrippiTroppi" then
        body = makePart(
            model, "ShrimpHead",
            Vector3.new(3.5, 3.2, 3.2),
            center + Vector3.new(0, 0.2, -1.6),
            Color3.fromRGB(245, 125, 145),
            "Ball"
        )

        for i = 1, 4 do
            local z = (i - 2) * 0.9 + 1.2
            local width = 3 - (i * 0.25)

            makePart(model, "ShrimpSegment" .. i,
                Vector3.new(width, 2.3, 1.5),
                center + Vector3.new(0, 0.1, z),
                Color3.fromRGB(235 - i * 12, 105, 140),
                "Ball"
            )
        end

        makePart(model, "ShrimpTail",
            Vector3.new(2.2, 1.8, 1.2),
            center + Vector3.new(0, 0.3, 4),
            Color3.fromRGB(220, 85, 130), "Wedge")

        makePart(model, "Antenna1",
            Vector3.new(0.25, 3, 0.25),
            center + Vector3.new(-0.8, 2.7, -1.8),
            Color3.fromRGB(180, 65, 105), "Cylinder")

        makePart(model, "Antenna2",
            Vector3.new(0.25, 3, 0.25),
            center + Vector3.new(0.8, 2.7, -1.8),
            Color3.fromRGB(180, 65, 105), "Cylinder")

        face(model, center + Vector3.new(0, 0.2, -1.6))

    else
        body = makePart(
            model, "DefaultBody",
            Vector3.new(4, 4, 4),
            center,
            data.Color or gold,
            "Ball"
        )

        face(model, center)
    end

    if not body then
        model:Destroy()
        return
    end

    body.Name = "MainBody"
    model.PrimaryPart = body

    -- Subtle colored display platform
    makePart(
        model,
        "DisplayAura",
        Vector3.new(6.5, 0.18, 6.5),
        slot.Position + Vector3.new(0, 0.65, 0),
        data.Color or gold,
        "Cylinder",
        Enum.Material.Neon
    ).Transparency = 0.55

    billboard(body, data)

    model:SetAttribute("BrainrotId", id)
    model:SetAttribute("BrainrotDisplayName", data.Name)
    model.Parent = slot
    return model
end

return Factory