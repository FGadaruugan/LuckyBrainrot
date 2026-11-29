-- LUCKY BRAINROT TASK 19: NEW BAG + SELL UI
-- Uses the existing inventory values and SellBrainrot RemoteFunction.
-- No DataStore or server-side sale logic is replaced.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local EconomyConfig = require(ReplicatedStorage:WaitForChild("LuckyBrainrot_EconomyConfig"))
local remotes = ReplicatedStorage:WaitForChild("LuckyBrainrotRemotes")
local SelectRemote = remotes:WaitForChild("SelectBrainrot")
local MessageRemote = remotes:WaitForChild("PlacementMessage")
local SellRemote = remotes:WaitForChild("SellBrainrot")

local gui = script.Parent
local toggle = gui:WaitForChild("InventoryToggle")
local bagMain = gui:WaitForChild("BagMain")
local sellMain = gui:WaitForChild("SellMain")
local bagList = bagMain:WaitForChild("ItemList")
local selectedLabel = bagMain:WaitForChild("SelectedLabel")
local bagSubtitle = bagMain:WaitForChild("Subtitle")
local sellList = sellMain:WaitForChild("SellList")
local sellStatus = sellMain:WaitForChild("StatusLabel")

local selectedId, selectedName, inventory, rebuildInventory
local bagGridLayout
local folderConnections, itemConnections = {}, {}
local sellBusy, confirmingAll = {}, {}

local RarityColors = {
    Common = Color3.fromRGB(170,180,195), Uncommon = Color3.fromRGB(95,205,130),
    Rare = Color3.fromRGB(85,165,255), Epic = Color3.fromRGB(175,105,255),
    Legendary = Color3.fromRGB(255,180,70), Mythic = Color3.fromRGB(255,95,145),
    Secret = Color3.fromRGB(225,90,240), Celestial = Color3.fromRGB(255,220,90)
}
local DefaultMeta = {
    NoobiniPizzanini = {Emoji="🍕",Rarity="Common",Odds=2},
    LiriliLarila = {Emoji="🐘",Rarity="Uncommon",Odds=4},
    BrrBrrPatapim = {Emoji="🌳",Rarity="Rare",Odds=8},
    TralaleroTralala = {Emoji="🦈",Rarity="Epic",Odds=16},
    BombardiroCrocodilo = {Emoji="🐊",Rarity="Legendary",Odds=32},
    CappuccinoAssassino = {Emoji="☕",Rarity="Mythic",Odds=64},
    TungTungTungSahur = {Emoji="🥁",Rarity="Secret",Odds=128},
    TrippiTroppi = {Emoji="🦐",Rarity="Celestial",Odds=256}
}
local SellValues = EconomyConfig.SellValues

local function viewport()
    local camera = Workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1280,720)
end
local function compact()
    local v = viewport()
    return UserInputService.TouchEnabled or v.X < 700
end
local function moneyText(value)
    value = tonumber(value) or 0
    if value >= 1e12 then return string.format("$%.2fT",value/1e12) end
    if value >= 1e9 then return string.format("$%.2fB",value/1e9) end
    if value >= 1e6 then return string.format("$%.2fM",value/1e6) end
    if value >= 1e3 then return string.format("$%.1fK",value/1e3) end
    return "$"..string.format("%.0f",value)
end
local function corner(object,radius)
    local c=object:FindFirstChild("Task19RuntimeCorner")
    if not c then c=Instance.new("UICorner"); c.Name="Task19RuntimeCorner"; c.Parent=object end
    c.CornerRadius=UDim.new(0,radius)
end
local function stroke(object,color,thickness)
    local s=object:FindFirstChild("Task19RuntimeStroke")
    if not s then s=Instance.new("UIStroke"); s.Name="Task19RuntimeStroke"; s.Parent=object end
    s.Color=color; s.Thickness=thickness or 1; s.Transparency=0.18
end
local function label(parent,name,text,pos,size,textSize,color,font)
    local x=Instance.new("TextLabel")
    x.Name=name; x.Position=pos; x.Size=size; x.BackgroundTransparency=1
    x.BorderSizePixel=0; x.Text=text; x.TextColor3=color or Color3.fromRGB(240,246,255)
    x.TextSize=textSize or 14; x.Font=font or Enum.Font.Gotham
    x.TextWrapped=true; x.TextXAlignment=Enum.TextXAlignment.Left
    x.TextYAlignment=Enum.TextYAlignment.Center; x.Parent=parent
    return x
end
local function button(parent,name,text,pos,size,color)
    local x=Instance.new("TextButton")
    x.Name=name; x.Position=pos; x.Size=size; x.BackgroundColor3=color
    x.BorderSizePixel=0; x.AutoButtonColor=true; x.Text=text
    x.TextColor3=Color3.new(1,1,1); x.TextSize=compact() and 10 or 11
    x.Font=Enum.Font.GothamBold; x.Parent=parent; corner(x,8)
    return x
end
local function clearRows(list,prefix)
    for _,child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") and child.Name:sub(1,#prefix)==prefix then child:Destroy() end
    end
end
local function empty(list,name,text)
    local x=Instance.new("TextLabel")
    x.Name=name; x.Size=UDim2.new(1,-8,0,78); x.BackgroundTransparency=1
    x.Text=text; x.TextColor3=Color3.fromRGB(174,191,211)
    x.TextSize=compact() and 12 or 14; x.Font=Enum.Font.GothamSemibold
    x.TextWrapped=true; x.Parent=list
end
local function itemsNow()
    local items={}
    if inventory then
        for _,item in ipairs(inventory:GetChildren()) do
            if item:IsA("IntValue") and item.Value>0 then table.insert(items,item) end
        end
    end
    table.sort(items,function(a,b)
        return (a:GetAttribute("DisplayName") or a.Name)<(b:GetAttribute("DisplayName") or b.Name)
    end)
    return items
end
local function metadata(item)
    local d=DefaultMeta[item.Name] or {}
    local name=item:GetAttribute("DisplayName") or item.Name
    local rarity=item:GetAttribute("Rarity") or d.Rarity or "Common"
    local odds=item:GetAttribute("Odds") or d.Odds or "?"
    local emoji=item:GetAttribute("Emoji") or d.Emoji or "🧩"
    local income=math.max(0,tonumber(item:GetAttribute("MoneyPerSecond")) or 0)
    local price=SellValues[item.Name] or math.max(1,math.floor(income*(EconomyConfig.SellMultiplier or 1)))
    return name,rarity,odds,emoji,income,price
end
local function updateSelection()
    if selectedId and selectedName then
        local item=inventory and inventory:FindFirstChild(selectedId)
        local n=item and item:IsA("IntValue") and item.Value or 0
        selectedLabel.Text="SELECTED  •  "..selectedName.."  x"..n
        selectedLabel.TextColor3=Color3.fromRGB(122,237,174)
    else
        selectedLabel.Text="SELECT A BRAINROT TO PLACE"
        selectedLabel.TextColor3=Color3.fromRGB(184,199,219)
    end
end
local function setStatus(text,color)
    sellStatus.Text=tostring(text)
    sellStatus.TextColor3=color or Color3.fromRGB(220,231,245)
end
local function sellItem(id,mode)
    if sellBusy[id] then return end
    sellBusy[id]=true
    local ok,response=pcall(function() return SellRemote:InvokeServer(id,mode) end)
    sellBusy[id]=nil
    if not ok or type(response)~="table" then
        setStatus("SELL FAILED — SERVER ERROR",Color3.fromRGB(255,115,115)); return
    end
    if response.Success then
        setStatus("SOLD x"..tostring(response.Amount).."   +"..moneyText(response.Total),Color3.fromRGB(112,244,164))
        if rebuildInventory then rebuildInventory() end
    else
        setStatus(tostring(response.Message or "SELL FAILED"),Color3.fromRGB(255,151,116))
    end
end
local function selectItem(item)
    selectedId=item.Name; selectedName=item:GetAttribute("DisplayName") or item.Name
    updateSelection(); SelectRemote:FireServer(item.Name)
    if rebuildInventory then rebuildInventory() end
end

local function renderBag(items)
    clearRows(bagList,"BagTile_")
    clearRows(bagList,"BagRow_")

    local copies=0
    for _,item in ipairs(items) do copies+=item.Value end
    bagSubtitle.Text=string.format("%d TYPES  •  %d BRAINROTS OWNED",#items,copies)

    if #items==0 then
        local blank=Instance.new("TextLabel")
        local cell=bagGridLayout and bagGridLayout.CellSize.X.Offset or 48
        blank.Name="BagTile_Empty"
        blank.Size=UDim2.fromOffset(cell,cell)
        blank.BackgroundColor3=Color3.fromRGB(29,43,62)
        blank.BorderSizePixel=0
        blank.Text="EMPTY"
        blank.TextColor3=Color3.fromRGB(174,191,211)
        blank.TextSize=math.clamp(math.floor(cell*0.17),7,10)
        blank.Font=Enum.Font.GothamBold
        blank.Parent=bagList
        corner(blank,9)
        return
    end

    local cellSize = bagGridLayout and bagGridLayout.CellSize.X.Offset or 48
    local iconSize = math.max(14, math.min(44, math.floor(cellSize * 0.50)))
    local smallText = math.clamp(math.floor(cellSize * 0.16), 7, 11)

    for i,item in ipairs(items) do
        local name,rarity,odds,emoji,income=metadata(item)
        local selected=selectedId==item.Name
        local rarityColor=RarityColors[rarity] or RarityColors.Common

        local tile=Instance.new("TextButton")
        tile.Name="BagTile_"..item.Name
        tile.LayoutOrder=i
        tile.Size=UDim2.fromOffset(cellSize,cellSize)
        tile.BackgroundColor3=selected and Color3.fromRGB(37,100,79) or Color3.fromRGB(35,52,73)
        tile.BorderSizePixel=0
        tile.AutoButtonColor=true
        tile.Text=""
        tile.Parent=bagList
        corner(tile,9)
        stroke(tile,selected and Color3.fromRGB(104,237,159) or rarityColor,selected and 2 or 1)

        local plate=Instance.new("Frame")
        plate.Name="ItemIconPlate"
        plate.AnchorPoint=Vector2.new(0.5,0)
        plate.Position=UDim2.new(0.5,0,0,3)
        plate.Size=UDim2.fromOffset(iconSize,iconSize)
        plate.BackgroundColor3=Color3.fromRGB(50,70,95)
        plate.BorderSizePixel=0
        plate.Parent=tile
        corner(plate,7)

        local icon=label(plate,"Icon",emoji,UDim2.fromScale(0,0),UDim2.fromScale(1,1),
            math.max(12,math.floor(iconSize*0.68)),Color3.new(1,1,1),Enum.Font.GothamBlack)
        icon.TextXAlignment=Enum.TextXAlignment.Center
        icon.TextYAlignment=Enum.TextYAlignment.Center

        local titleY=iconSize+4
        local titleHeight=math.max(9,cellSize-titleY-3)
        local title=label(tile,"ItemName",name,
            UDim2.new(0,2,0,titleY),UDim2.new(1,-4,0,titleHeight),
            smallText,Color3.fromRGB(246,249,255),Enum.Font.GothamBold)
        title.TextXAlignment=Enum.TextXAlignment.Center
        title.TextTruncate=Enum.TextTruncate.AtEnd

        local count=label(tile,"ItemCount","x"..tostring(item.Value),
            UDim2.new(1,-25,0,1),
            UDim2.fromOffset(23,13),
            math.max(7,smallText-1),Color3.fromRGB(255,255,255),
            Enum.Font.GothamBlack)
        count.BackgroundColor3=Color3.fromRGB(22,31,45)
        count.BackgroundTransparency=0.12
        count.TextXAlignment=Enum.TextXAlignment.Center
        corner(count,5)
        count.TextXAlignment=Enum.TextXAlignment.Center
        count.TextTruncate=Enum.TextTruncate.AtEnd

        tile.Activated:Connect(function()
            selectItem(item)
        end)
    end
end

local function renderSell(items)
    clearRows(sellList,"SellRow_")
    if #items==0 then empty(sellList,"SellRow_Empty","NOTHING TO SELL\nFind Brainrots from the ROLL button first."); return end
    local isSmall=compact()
    for i,item in ipairs(items) do
        local name,rarity,odds,emoji,income,price=metadata(item)
        local rarityColor=RarityColors[rarity] or RarityColors.Common
        local row=Instance.new("Frame")
        row.Name="SellRow_"..item.Name; row.LayoutOrder=i
        row.Size=UDim2.new(1,-8,0,isSmall and 116 or 120)
        row.BackgroundColor3=Color3.fromRGB(35,52,73); row.BorderSizePixel=0
        row.Parent=sellList; corner(row,10); stroke(row,rarityColor,1)

        local plate=Instance.new("Frame")
        plate.Name="ItemIconPlate"; plate.Position=UDim2.fromOffset(9,9)
        plate.Size=UDim2.fromOffset(isSmall and 42 or 48,isSmall and 42 or 48)
        plate.BackgroundColor3=Color3.fromRGB(50,70,95); plate.BorderSizePixel=0
        plate.Parent=row; corner(plate,9)
        local icon=label(plate,"Icon",emoji,UDim2.fromScale(0,0),UDim2.fromScale(1,1),
            isSmall and 21 or 24,Color3.new(1,1,1),Enum.Font.GothamBlack)
        icon.TextXAlignment=Enum.TextXAlignment.Center

        local left=isSmall and 60 or 68
        local width=isSmall and -72 or -84
        local title=label(row,"ItemName",name.."  x"..item.Value,
            UDim2.fromOffset(left,7),UDim2.new(1,width,0,22),isSmall and 11 or 13,
            Color3.fromRGB(246,249,255),Enum.Font.GothamBold)
        title.TextTruncate=Enum.TextTruncate.AtEnd
        local detail=label(row,"SellPrice",string.upper(rarity).."  •  "..moneyText(price).." EACH",
            UDim2.fromOffset(left,30),UDim2.new(1,width,0,20),isSmall and 9 or 10,
            rarityColor,Enum.Font.GothamSemibold)
        detail.TextTruncate=Enum.TextTruncate.AtEnd

        local one=button(row,"SellOneButton","SELL 1  •  "..moneyText(price),
            UDim2.new(0,9,1,-48),UDim2.new(0.5,-12,0,38),Color3.fromRGB(39,148,101))
        one.Activated:Connect(function() sellItem(item.Name,"One") end)

        local all=button(row,"SellAllButton",confirmingAll[item.Name] and "CONFIRM ALL?" or "SELL ALL  x"..item.Value,
            UDim2.new(0.5,3,1,-48),UDim2.new(0.5,-12,0,38),
            confirmingAll[item.Name] and Color3.fromRGB(190,65,65) or Color3.fromRGB(184,99,54))
        all.Activated:Connect(function()
            if confirmingAll[item.Name] then
                confirmingAll[item.Name]=nil; sellItem(item.Name,"All"); return
            end
            confirmingAll[item.Name]=true
            all.Text="CONFIRM ALL?"; all.BackgroundColor3=Color3.fromRGB(190,65,65)
            task.delay(3,function()
                if confirmingAll[item.Name] and all.Parent then
                    confirmingAll[item.Name]=nil
                    all.Text="SELL ALL  x"..tostring(item.Value)
                    all.BackgroundColor3=Color3.fromRGB(184,99,54)
                end
            end)
        end)
    end
end

rebuildInventory=function()
    local items=itemsNow()
    if selectedId then
        local selected=inventory and inventory:FindFirstChild(selectedId)
        if not selected or not selected:IsA("IntValue") or selected.Value<=0 then
            selectedId=nil; selectedName=nil
        end
    end
    updateSelection(); renderBag(items); renderSell(items)
end

local function openBag()
    bagMain.Visible=true; sellMain.Visible=false
    if rebuildInventory then rebuildInventory() end
end
local function openSell()
    bagMain.Visible=false; sellMain.Visible=true
    setStatus("SELECT A BRAINROT TO SELL",Color3.fromRGB(190,208,230))
    if rebuildInventory then rebuildInventory() end
end
local function closePanels()
    bagMain.Visible=false; sellMain.Visible=false
end

bagMain:WaitForChild("SellButton").Activated:Connect(openSell)
bagMain:WaitForChild("CloseButton").Activated:Connect(closePanels)
sellMain:WaitForChild("BackButton").Activated:Connect(openBag)
sellMain:WaitForChild("CloseButton").Activated:Connect(closePanels)
toggle.Activated:Connect(function()
    if bagMain.Visible or sellMain.Visible then closePanels() else openBag() end
end)
MessageRemote.OnClientEvent:Connect(function(text)
    setStatus(tostring(text),Color3.fromRGB(255,220,135))
end)

local function clearConnections()
    for _,connection in ipairs(folderConnections) do connection:Disconnect() end
    table.clear(folderConnections)
    for item,connections in pairs(itemConnections) do
        for _,connection in ipairs(connections) do connection:Disconnect() end
        itemConnections[item]=nil
    end
end
local function connectItem(item)
    if not item:IsA("IntValue") or itemConnections[item] then return end
    local connections={}; itemConnections[item]=connections
    table.insert(connections,item:GetPropertyChangedSignal("Value"):Connect(function()
        if rebuildInventory then rebuildInventory() end
    end))
    for _,attribute in ipairs({"DisplayName","Rarity","Odds","MoneyPerSecond","Emoji"}) do
        table.insert(connections,item:GetAttributeChangedSignal(attribute):Connect(function()
            if rebuildInventory then rebuildInventory() end
        end))
    end
end
local function connectInventory(folder)
    clearConnections(); inventory=folder
    table.insert(folderConnections,inventory.ChildAdded:Connect(function(item)
        connectItem(item); if rebuildInventory then rebuildInventory() end
    end))
    table.insert(folderConnections,inventory.ChildRemoved:Connect(function(item)
        local connections=itemConnections[item]
        if connections then
            for _,connection in ipairs(connections) do connection:Disconnect() end
            itemConnections[item]=nil
        end
        if rebuildInventory then rebuildInventory() end
    end))
    for _,item in ipairs(inventory:GetChildren()) do connectItem(item) end
    if rebuildInventory then rebuildInventory() end
end

local existing=player:FindFirstChild("BrainrotInventory")
if existing and existing:IsA("Folder") then
    connectInventory(existing)
else
    table.insert(folderConnections,player.ChildAdded:Connect(function(child)
        if child.Name=="BrainrotInventory" and child:IsA("Folder") then connectInventory(child) end
    end))
end

for _,list in ipairs({bagList,sellList}) do
    if list:IsA("ScrollingFrame") then
        list.AutomaticCanvasSize=Enum.AutomaticSize.Y
        list.CanvasSize=UDim2.new(0,0,0,0)
        list.ScrollBarThickness=5
        list.ClipsDescendants=true

        if list==bagList then
            -- Replace the old vertical Bag list layout with a fixed six-column grid.
            local oldListLayout=list:FindFirstChildOfClass("UIListLayout")
            if oldListLayout then oldListLayout:Destroy() end

            bagGridLayout=list:FindFirstChildOfClass("UIGridLayout")
            if not bagGridLayout then
                bagGridLayout=Instance.new("UIGridLayout")
                bagGridLayout.Name="BagSixColumnGrid"
                bagGridLayout.Parent=list
            end
            bagGridLayout.FillDirection=Enum.FillDirection.Horizontal
            bagGridLayout.FillDirectionMaxCells=6
            bagGridLayout.SortOrder=Enum.SortOrder.LayoutOrder
            bagGridLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
            bagGridLayout.VerticalAlignment=Enum.VerticalAlignment.Top
            bagGridLayout.CellPadding=UDim2.fromOffset(4,4)
        else
            local layout=list:FindFirstChildOfClass("UIListLayout")
            if not layout then
                layout=Instance.new("UIListLayout")
                layout.SortOrder=Enum.SortOrder.LayoutOrder
                layout.Padding=UDim.new(0,7)
                layout.Parent=list
            end
        end
    end
end

local function updateBagGridCellSize()
    if not bagGridLayout or not bagList then return end
    local width=bagList.AbsoluteSize.X
    if width<=0 then return end

    local gap=4
    local usable=math.max(180,width-8-(gap*5))
    local cell=math.floor(usable/6)
    cell=math.clamp(cell,34,104)
    bagGridLayout.CellSize=UDim2.fromOffset(cell,cell)
end

local function applyResponsive()
    local v=viewport()
    local w,h
    if UserInputService.TouchEnabled or v.X<700 then
        -- Keep the two mobile windows noticeably smaller than full screen.
        w,h=0.88,0.72
    else
        w,h=math.min(0.72,600/math.max(v.X,1)),math.min(0.78,560/math.max(v.Y,1))
    end
    for _,frame in ipairs({bagMain,sellMain}) do
        frame.AnchorPoint=Vector2.new(0.5,0.5)
        frame.Position=UDim2.fromScale(0.5,0.5)
        frame.Size=UDim2.new(w,0,h,0)
    end
    task.defer(function()
        updateBagGridCellSize()
        -- Re-render after the grid has its real responsive cell size.
        if rebuildInventory then rebuildInventory() end
    end)
end
applyResponsive()
bagList:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    task.defer(function()
        updateBagGridCellSize()
        if rebuildInventory then rebuildInventory() end
    end)
end)
if Workspace.CurrentCamera then
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        applyResponsive()
    end)
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(applyResponsive)

print("[LUCKY BRAINROT] NEW BAG + SELL UI READY")
