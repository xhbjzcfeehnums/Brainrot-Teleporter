-- BRAINROT TELEPORTER V5.5
-- PART 1 OF 4

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local brainrots = workspace:WaitForChild("Brainrots", 15)
local Bases = workspace:WaitForChild("Bases", 15)

local SCRIPT_URL = "https://raw.githubusercontent.com/xhbjzcfeehnums/Brainrot-Teleporter/refs/heads/main/BrainrotTeleporter.lua"
local STATE_FILE = "BrainrotTeleporterState.json"

-- Persistent state
local function loadState()
    local state

    pcall(function()
        if isfile and readfile and isfile(STATE_FILE) then
            state = HttpService:JSONDecode(readfile(STATE_FILE))
        end
    end)

    if not state then
        pcall(function()
            if getgenv then
                state = getgenv().BrainrotTeleporterState
            end
        end)
    end

    return type(state) == "table" and state or {}
end

local startupState = loadState()

local currentSort = "A-Z"
local selectedVariation = "All"
local selectedCatalog = startupState.target
local autoHopEnabled = startupState.enabled == true
local hopBusy = false
local visitedServers = {}
local currentTab = "Server"
local dropdownOpen = false

-- Catalogue refresh state
local catalogDirty = true
local catalogRefreshPending = false
local refreshCatalog

local function saveState()
    local state = {
        target = selectedCatalog,
        enabled = autoHopEnabled
    }

    pcall(function()
        if writefile then
            writefile(STATE_FILE, HttpService:JSONEncode(state))
        end
    end)

    pcall(function()
        if getgenv then
            getgenv().BrainrotTeleporterState = state
        end
    end)
end

local oldGui = playerGui:FindFirstChild("BrainrotTeleporter")
if oldGui then
    oldGui:Destroy()
end

local rarityRanks = {
    Common = 1, Uncommon = 2, Rare = 3, Epic = 4,
    Legendary = 5, Mythic = 6, God = 7, Secret = 8, OG = 9
}

local variations = {
    "All", "Normal", "Gold", "Diamond",
    "Galaxy", "Lava", "Rainbow", "LuckyBlocks"
}

local variationColors = {
    Normal = Color3.fromRGB(160,160,160),
    Gold = Color3.fromRGB(255,205,45),
    Diamond = Color3.fromRGB(60,220,255),
    Galaxy = Color3.fromRGB(175,85,255),
    Lava = Color3.fromRGB(255,90,45),
    Rainbow = Color3.fromRGB(255,100,190),
    LuckyBlocks = Color3.fromRGB(185,185,185)
}

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "BrainrotTeleporter"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(330,450)
main.Position = UDim2.new(0.5,-165,0.5,-225)
main.BackgroundColor3 = Color3.fromRGB(13,13,17)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui
Instance.new("UICorner",main).CornerRadius = UDim.new(0,12)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(220,35,65)
stroke.Thickness = 1.5
stroke.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,-100,0,40)
title.Position = UDim2.fromOffset(10,3)
title.BackgroundTransparency = 1
title.Text = "BRAINROT TELEPORTER"
title.TextColor3 = Color3.fromRGB(255,55,85)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(30,30)
closeButton.Position = UDim2.new(1,-40,0,8)
closeButton.BackgroundColor3 = Color3.fromRGB(190,25,50)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1,1,1)
closeButton.TextSize = 16
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = main
Instance.new("UICorner",closeButton).CornerRadius = UDim.new(0,7)

local openButton = Instance.new("TextButton")
openButton.Name = "ReopenButton"
openButton.Size = UDim2.fromOffset(65,65)
openButton.Position = UDim2.new(1,-85,0.5,-32)
openButton.BackgroundColor3 = Color3.fromRGB(255,20,55)
openButton.Text = "B"
openButton.TextColor3 = Color3.new(1,1,1)
openButton.TextSize = 28
openButton.Font = Enum.Font.GothamBlack
openButton.Visible = false
openButton.Active = true
openButton.ZIndex = 100
openButton.Parent = gui
Instance.new("UICorner",openButton).CornerRadius = UDim.new(1,0)

local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(255,100,120)
openStroke.Thickness = 3
openStroke.Parent = openButton

closeButton.Activated:Connect(function()
    main.Visible = false
    openButton.Visible = true
end)

openButton.Activated:Connect(function()
    main.Visible = true
    openButton.Visible = false
end)

-- Tabs
local serverTab = Instance.new("TextButton")
serverTab.Size = UDim2.new(0.5,-7,0,30)
serverTab.Position = UDim2.fromOffset(10,43)
serverTab.BackgroundColor3 = Color3.fromRGB(190,30,60)
serverTab.Text = "SERVER BRAINROTS"
serverTab.TextColor3 = Color3.new(1,1,1)
serverTab.TextSize = 11
serverTab.Font = Enum.Font.GothamBold
serverTab.Parent = main
Instance.new("UICorner",serverTab).CornerRadius = UDim.new(0,6)

local catalogTab = Instance.new("TextButton")
catalogTab.Size = UDim2.new(0.5,-7,0,30)
catalogTab.Position = UDim2.new(0.5,3,0,43)
catalogTab.BackgroundColor3 = Color3.fromRGB(45,45,53)
catalogTab.Text = "CATALOGUE"
catalogTab.TextColor3 = Color3.new(1,1,1)
catalogTab.TextSize = 11
catalogTab.Font = Enum.Font.GothamBold
catalogTab.Parent = main
Instance.new("UICorner",catalogTab).CornerRadius = UDim.new(0,6)

local serverPanel = Instance.new("Frame")
serverPanel.Size = UDim2.new(1,-20,1,-112)
serverPanel.Position = UDim2.fromOffset(10,80)
serverPanel.BackgroundTransparency = 1
serverPanel.Parent = main

local catalogPanel = Instance.new("Frame")
catalogPanel.Size = serverPanel.Size
catalogPanel.Position = serverPanel.Position
catalogPanel.BackgroundTransparency = 1
catalogPanel.Visible = false
catalogPanel.Parent = main

serverTab.Activated:Connect(function()
    currentTab = "Server"
    serverPanel.Visible = true
    catalogPanel.Visible = false
    serverTab.BackgroundColor3 = Color3.fromRGB(190,30,60)
    catalogTab.BackgroundColor3 = Color3.fromRGB(45,45,53)
end)

catalogTab.Activated:Connect(function()
    currentTab = "Catalog"
    serverPanel.Visible = false
    catalogPanel.Visible = true
    catalogTab.BackgroundColor3 = Color3.fromRGB(190,30,60)
    serverTab.BackgroundColor3 = Color3.fromRGB(45,45,53)

    if catalogDirty and refreshCatalog then
        refreshCatalog()
    end
end)

local function makeSearch(parent,placeholder)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1,-20,0,35)
    box.Position = UDim2.fromOffset(10,0)
    box.BackgroundColor3 = Color3.fromRGB(28,28,35)
    box.TextColor3 = Color3.new(1,1,1)
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = Color3.fromRGB(130,130,140)
    box.Text = ""
    box.TextSize = 14
    box.Font = Enum.Font.Gotham
    box.ClearTextOnFocus = false
    box.Parent = parent
    Instance.new("UICorner",box).CornerRadius = UDim.new(0,7)
    return box
end

local search = makeSearch(serverPanel,"Search brainrots...")
local catalogSearch = makeSearch(catalogPanel,"Search catalogue...")

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1,-20,0,25)
status.Position = UDim2.new(0,10,1,-35)
status.BackgroundTransparency = 1
status.Text = "Loading brainrots..."
status.TextColor3 = Color3.fromRGB(160,160,170)
status.TextSize = 12
status.Font = Enum.Font.Gotham
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = main

local function escapeRichText(value)
    value = tostring(value)
    value = value:gsub("&","&amp;"):gsub("<","&lt;")
    value = value:gsub(">","&gt;"):gsub('"',"&quot;")
    return value
end

local function findChildIgnoreCase(parent,wantedName)
    if not parent then return nil end
    wantedName = wantedName:lower()
    for _,child in ipairs(parent:GetDescendants()) do
        if child.Name:lower() == wantedName then
            return child
        end
    end
    return nil
end

local function getMoneyPerSecond(model)
    local cash = findChildIgnoreCase(model,"CharCash")
    if cash and (cash:IsA("TextLabel")
        or cash:IsA("TextButton") or cash:IsA("TextBox")) then
        return cash.Text
    end
    return "N/A"
end

local function getIncomeNumber(value)
    local s = tostring(value):upper():gsub(",",""):gsub("%s","")
    local numberText,suffix = s:match("(%d+%.?%d*)([KMBT]?)")
    local n = tonumber(numberText)
    if not n then return -1 end
    local mult = {K=1e3,M=1e6,B=1e9,T=1e12}
    return n*(mult[suffix] or 1)
end

local rarityColors = {
    Common="rgb(160,160,160)", Uncommon="rgb(50,220,90)",
    Rare="rgb(65,140,255)", Epic="rgb(180,70,255)",
    Legendary="rgb(255,220,40)", Mythic="rgb(255,45,45)",
    Secret="rgb(0,0,0)", OG="rgb(255,100,190)"
}

local rainbowColors = {
    "rgb(255,50,50)","rgb(255,150,40)","rgb(255,240,50)",
    "rgb(50,255,80)","rgb(50,150,255)","rgb(160,70,255)"
}

local function getRarity(model)
    return tostring(model:GetAttribute("RarityType") or "Unknown")
end

local function getRarityRichText(rarity)
    if rarity == "God" then
        local result = ""
        for i=1,#rarity do
            result = result..'<font color="'..
                (rainbowColors[i] or "rgb(255,255,255)")..'">'..
                escapeRichText(rarity:sub(i,i))..'</font>'
        end
        return result
    end
    if rarity == "Secret" then
        return '<font color="rgb(0,0,0)" bgcolor="rgb(230,230,230)">Secret</font>'
    end
    return '<font color="'..(rarityColors[rarity] or "rgb(200,200,200)")..'">'..
        escapeRichText(rarity)..'</font>'
end

-- Teleport beside the selected Brainrot so it can be grabbed
local function teleportTo(model)
    if not model or not model:IsA("Model") then return end

    if not brainrots or not model:IsDescendantOf(brainrots) then
        status.Text = "Brainrot no longer exists!"
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not root then
        status.Text = "Character root not found!"
        return
    end

    local boxCFrame, boxSize
    local gotBounds = pcall(function()
        boxCFrame, boxSize = model:GetBoundingBox()
    end)

    if gotBounds and boxCFrame and boxSize then
        local destination =
            boxCFrame.Position
            + boxCFrame.RightVector * (boxSize.X / 2 + 3)
            + boxCFrame.UpVector * (3 - boxSize.Y / 2)

        root.CFrame = CFrame.lookAt(destination, boxCFrame.Position)
    else
        root.CFrame = model:GetPivot() * CFrame.new(0,5,3)
    end

    status.Text = "Beside "..model.Name.." — grab it!"
end

local function sortBrainrots(models)
    table.sort(models,function(a,b)
        if currentSort == "A-Z" then
            return a.Name:lower() < b.Name:lower()
        elseif currentSort == "Z-A" then
            return a.Name:lower() > b.Name:lower()
        elseif currentSort == "Best Rarity" then
            local x = rarityRanks[getRarity(a)] or 0
            local y = rarityRanks[getRarity(b)] or 0
            if x == y then return a.Name:lower() < b.Name:lower() end
            return x > y
        else
            local x = getIncomeNumber(getMoneyPerSecond(a))
            local y = getIncomeNumber(getMoneyPerSecond(b))
            if x == y then return a.Name:lower() < b.Name:lower() end
            return x > y
        end
    end)
end

-- PART 2 OF 4

-- Server list controls
local sortOptions = {"A-Z","Z-A","Best Rarity","Most Income"}
local sortButtons = {}
local refreshList

local sortButton = Instance.new("TextButton")
sortButton.Size = UDim2.fromOffset(30,30)
sortButton.Position = UDim2.new(1,-48,0,2)
sortButton.BackgroundColor3 = Color3.fromRGB(85,85,95)
sortButton.Text = "≡"
sortButton.TextColor3 = Color3.new(1,1,1)
sortButton.TextSize = 20
sortButton.Font = Enum.Font.GothamBold
sortButton.ZIndex = 20
sortButton.Parent = serverPanel
Instance.new("UICorner",sortButton).CornerRadius = UDim.new(0,7)

local dropdown = Instance.new("Frame")
dropdown.Size = UDim2.fromOffset(145,142)
dropdown.Position = UDim2.new(1,-153,0,37)
dropdown.BackgroundColor3 = Color3.fromRGB(45,45,53)
dropdown.BorderSizePixel = 0
dropdown.Visible = false
dropdown.ZIndex = 30
dropdown.Parent = serverPanel
Instance.new("UICorner",dropdown).CornerRadius = UDim.new(0,8)

local function updateSortButtons()
    for _,b in ipairs(sortButtons) do
        b.BackgroundColor3 = b.Name == currentSort
            and Color3.fromRGB(190,30,60)
            or Color3.fromRGB(58,58,68)
    end
end

for i,option in ipairs(sortOptions) do
    local b = Instance.new("TextButton")
    b.Name = option
    b.Size = UDim2.new(1,-12,0,29)
    b.Position = UDim2.fromOffset(6,6+(i-1)*33)
    b.BackgroundColor3 = Color3.fromRGB(58,58,68)
    b.BorderSizePixel = 0
    b.Text = option
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.ZIndex = 31
    b.Parent = dropdown
    Instance.new("UICorner",b).CornerRadius = UDim.new(0,5)
    table.insert(sortButtons,b)

    b.Activated:Connect(function()
        currentSort = option
        dropdown.Visible = false
        dropdownOpen = false
        updateSortButtons()
        if refreshList then refreshList() end
    end)
end

sortButton.Activated:Connect(function()
    dropdownOpen = not dropdownOpen
    dropdown.Visible = dropdownOpen
end)

updateSortButtons()

local list = Instance.new("ScrollingFrame")
list.Name = "BrainrotList"
list.Size = UDim2.new(1,-20,1,-92)
list.Position = UDim2.fromOffset(10,43)
list.BackgroundColor3 = Color3.fromRGB(20,20,26)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = Color3.fromRGB(255,45,80)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new(0,0,0,0)
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Parent = serverPanel
Instance.new("UICorner",list).CornerRadius = UDim.new(0,7)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0,6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0,7)
padding.PaddingLeft = UDim.new(0,7)
padding.PaddingRight = UDim.new(0,7)
padding.PaddingBottom = UDim.new(0,7)
padding.Parent = list

local function clearButtons(parent)
    for _,child in ipairs(parent:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

refreshList = function()
    if not brainrots then
        status.Text = "ERROR: Brainrots folder missing!"
        return
    end

    clearButtons(list)
    local query = search.Text:lower()
    local models = {}

    for _,model in ipairs(brainrots:GetChildren()) do
        if model:IsA("Model") and model.Name:lower():find(query,1,true) then
            table.insert(models,model)
        end
    end

    sortBrainrots(models)

    for count,model in ipairs(models) do
        local button = Instance.new("TextButton")
        button.Name = "Brainrot_"..count
        button.Size = UDim2.new(1,-4,0,42)
        button.BackgroundColor3 = Color3.fromRGB(38,23,30)
        button.Text = ""
        button.LayoutOrder = count
        button.Parent = list
        Instance.new("UICorner",button).CornerRadius = UDim.new(0,6)

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(0.43,-4,1,0)
        nameLabel.Position = UDim2.fromOffset(7,0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = model.Name
        nameLabel.TextColor3 = Color3.new(1,1,1)
        nameLabel.TextSize = 12
        nameLabel.Font = Enum.Font.GothamSemibold
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
        nameLabel.Parent = button

        local rarityLabel = Instance.new("TextLabel")
        rarityLabel.Size = UDim2.new(0.25,0,1,0)
        rarityLabel.Position = UDim2.new(0.43,0,0,0)
        rarityLabel.BackgroundTransparency = 1
        rarityLabel.RichText = true
        rarityLabel.Text = getRarityRichText(getRarity(model))
        rarityLabel.TextColor3 = Color3.new(1,1,1)
        rarityLabel.TextSize = 11
        rarityLabel.Font = Enum.Font.GothamBold
        rarityLabel.TextXAlignment = Enum.TextXAlignment.Center
        rarityLabel.TextTruncate = Enum.TextTruncate.AtEnd
        rarityLabel.Parent = button

        local incomeLabel = Instance.new("TextLabel")
        incomeLabel.Size = UDim2.new(0.32,-7,1,0)
        incomeLabel.Position = UDim2.new(0.68,0,0,0)
        incomeLabel.BackgroundTransparency = 1
        incomeLabel.Text = getMoneyPerSecond(model)
        incomeLabel.TextColor3 = Color3.fromRGB(65,230,120)
        incomeLabel.TextSize = 11
        incomeLabel.Font = Enum.Font.GothamBold
        incomeLabel.TextXAlignment = Enum.TextXAlignment.Right
        incomeLabel.TextTruncate = Enum.TextTruncate.AtEnd
        incomeLabel.Parent = button

        button.Activated:Connect(function()
            teleportTo(model)
        end)
    end

    status.Text = #models.." brainrots found | Sort: "..currentSort
end

search:GetPropertyChangedSignal("Text"):Connect(function()
    refreshList()
end)

-- Catalogue controls
local catalogHopButton = Instance.new("TextButton")
catalogHopButton.Size = UDim2.new(1,-20,0,30)
catalogHopButton.Position = UDim2.fromOffset(10,40)
catalogHopButton.BackgroundColor3 = Color3.fromRGB(65,40,42)
catalogHopButton.Text = "AUTO HOP: OFF | SELECT A BRAINROT FIRST"
catalogHopButton.TextColor3 = Color3.new(1,1,1)
catalogHopButton.TextSize = 11
catalogHopButton.Font = Enum.Font.GothamBold
catalogHopButton.Parent = catalogPanel
Instance.new("UICorner",catalogHopButton).CornerRadius = UDim.new(0,6)

local catalogSortButton = Instance.new("TextButton")
catalogSortButton.Size = UDim2.new(0.5,-12,0,28)
catalogSortButton.Position = UDim2.fromOffset(10,76)
catalogSortButton.BackgroundColor3 = Color3.fromRGB(85,85,95)
catalogSortButton.Text = "Sort: A-Z ▾"
catalogSortButton.TextColor3 = Color3.new(1,1,1)
catalogSortButton.TextSize = 11
catalogSortButton.Font = Enum.Font.GothamBold
catalogSortButton.Parent = catalogPanel
Instance.new("UICorner",catalogSortButton).CornerRadius = UDim.new(0,6)

local variationButton = Instance.new("TextButton")
variationButton.Size = UDim2.new(0.5,-12,0,28)
variationButton.Position = UDim2.new(0.5,2,0,76)
variationButton.BackgroundColor3 = Color3.fromRGB(85,85,95)
variationButton.Text = "Variation: All ▾"
variationButton.TextColor3 = Color3.new(1,1,1)
variationButton.TextSize = 11
variationButton.Font = Enum.Font.GothamBold
variationButton.Parent = catalogPanel
Instance.new("UICorner",variationButton).CornerRadius = UDim.new(0,6)

local catalogList = Instance.new("ScrollingFrame")
catalogList.Size = UDim2.new(1,-20,1,-145)
catalogList.Position = UDim2.fromOffset(10,110)
catalogList.BackgroundColor3 = Color3.fromRGB(20,20,26)
catalogList.BorderSizePixel = 0
catalogList.ScrollBarThickness = 5
catalogList.ScrollBarImageColor3 = Color3.fromRGB(255,45,80)
catalogList.AutomaticCanvasSize = Enum.AutomaticSize.Y
catalogList.CanvasSize = UDim2.new(0,0,0,0)
catalogList.Parent = catalogPanel
Instance.new("UICorner",catalogList).CornerRadius = UDim.new(0,7)

local catalogLayout = Instance.new("UIListLayout")
catalogLayout.Padding = UDim.new(0,6)
catalogLayout.SortOrder = Enum.SortOrder.LayoutOrder
catalogLayout.Parent = catalogList

local catalogPadding = Instance.new("UIPadding")
catalogPadding.PaddingTop = UDim.new(0,7)
catalogPadding.PaddingLeft = UDim.new(0,7)
catalogPadding.PaddingRight = UDim.new(0,7)
catalogPadding.PaddingBottom = UDim.new(0,7)
catalogPadding.Parent = catalogList

local updateHopButton

-- Build the spawned-name lookup ONCE per catalogue refresh.
local function getCatalogEntries()
    local entries = {}
    local root = ReplicatedStorage:FindFirstChild("Brainrots")
    if not root then return entries end

    local spawnedNames = {}

    if brainrots then
        for _,spawned in ipairs(brainrots:GetChildren()) do
            if spawned:IsA("Model") then
                spawnedNames[spawned.Name] = true
            end
        end
    end

    for _,folder in ipairs(root:GetChildren()) do
        if folder:IsA("Folder") and variationColors[folder.Name] then
            for _,model in ipairs(folder:GetChildren()) do
                if model:IsA("Model") and not spawnedNames[model.Name] then
                    table.insert(entries,{
                        Name = model.Name,
                        Variation = folder.Name,
                        Color = variationColors[folder.Name],
                        Rarity = getRarity(model),
                        Income = getIncomeNumber(getMoneyPerSecond(model))
                    })
                end
            end
        end
    end

    return entries
end

refreshCatalog = function()
    catalogDirty = false
    clearButtons(catalogList)

    local query = catalogSearch.Text:lower()
    local entries = {}

    for _,entry in ipairs(getCatalogEntries()) do
        local variationMatch = selectedVariation == "All"
            or entry.Variation == selectedVariation

        local searchMatch = entry.Name:lower():find(query,1,true)

        if variationMatch and searchMatch then
            table.insert(entries,entry)
        end
    end

    table.sort(entries,function(a,b)
        if currentSort == "A-Z" then
            return a.Name:lower() < b.Name:lower()
        elseif currentSort == "Z-A" then
            return a.Name:lower() > b.Name:lower()
        elseif currentSort == "Best Rarity" then
            local x = rarityRanks[a.Rarity] or 0
            local y = rarityRanks[b.Rarity] or 0
            if x == y then
                return a.Name:lower() < b.Name:lower()
            end
            return x > y
        else
            return a.Income > b.Income
        end
    end)

    for i,entry in ipairs(entries) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1,-4,0,38)
        b.BackgroundColor3 = Color3.fromRGB(38,23,30)
        b.Text = "  "..entry.Name.."  ["..entry.Variation.."]"
        b.TextColor3 = entry.Color
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.LayoutOrder = i
        b.Parent = catalogList
        Instance.new("UICorner",b).CornerRadius = UDim.new(0,6)

        if selectedCatalog == entry.Name then
            b.BackgroundColor3 = Color3.fromRGB(90,35,42)
        end

        b.Activated:Connect(function()
            selectedCatalog = entry.Name
            saveState()
            status.Text = "Selected catalogue brainrot: "..entry.Name
            refreshCatalog()
            if updateHopButton then
                updateHopButton()
            end
        end)
    end

    if #entries == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1,-4,0,32)
        empty.BackgroundTransparency = 1
        empty.Text = "No matching catalogue brainrots"
        empty.TextColor3 = Color3.fromRGB(160,160,170)
        empty.TextSize = 12
        empty.Font = Enum.Font.Gotham
        empty.Parent = catalogList
    end
end

-- Only refresh automatically for actual brainrot additions/removals.
-- Multiple changes close together are combined into one refresh.
local function scheduleCatalogRefresh()
    catalogDirty = true

    if currentTab ~= "Catalog" or catalogRefreshPending then
        return
    end

    catalogRefreshPending = true

    task.delay(0.5,function()
        catalogRefreshPending = false

        if currentTab == "Catalog" and catalogDirty then
            refreshCatalog()
        end
    end)
end

catalogSearch:GetPropertyChangedSignal("Text"):Connect(function()
    refreshCatalog()
end)

catalogSortButton.Activated:Connect(function()
    local i = table.find(sortOptions,currentSort) or 1
    currentSort = sortOptions[i % #sortOptions + 1]
    catalogSortButton.Text = "Sort: "..currentSort.." ▾"
    refreshCatalog()
end)

variationButton.Activated:Connect(function()
    local i = table.find(variations,selectedVariation) or 1
    selectedVariation = variations[i % #variations + 1]
    variationButton.Text = "Variation: "..selectedVariation.." ▾"
    refreshCatalog()
end)

-- PART 3 OF 4

-- Public server finder
local function getRequestFunction()
    if typeof(request) == "function" then
        return request
    end
    if typeof(http_request) == "function" then
        return http_request
    end
    if syn and typeof(syn.request) == "function" then
        return syn.request
    end
    if http and typeof(http.request) == "function" then
        return http.request
    end
    return nil
end

local function fetchServers(url)
    local req = getRequestFunction()

    if req then
        local response = req({
            Url = url,
            Method = "GET"
        })

        if response and response.Body then
            return HttpService:JSONDecode(response.Body)
        end
    end

    return HttpService:JSONDecode(game:HttpGet(url))
end

local function findRandomServer()
    local cursor = ""
    local choices = {}

    for page = 1,4 do
        local url = "https://games.roblox.com/v1/games/"
            ..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100"

        if cursor ~= "" then
            url = url.."&cursor="..HttpService:UrlEncode(cursor)
        end

        local ok,data = pcall(function()
            return fetchServers(url)
        end)

        if not ok or not data or not data.data then
            warn("[Brainrot Teleporter] Server list request failed.")
            return nil
        end

        for _,server in ipairs(data.data) do
            if server.id ~= game.JobId
            and server.playing < server.maxPlayers
            and not visitedServers[server.id] then
                table.insert(choices,server.id)
            end
        end

        cursor = data.nextPageCursor or ""
        if cursor == "" then
            break
        end
    end

    if #choices == 0 then
        visitedServers = {}
        return nil
    end

    return choices[math.random(1,#choices)]
end

-- Find the actual target model in this server
local function findTargetModel()
    if not selectedCatalog or not brainrots then
        return nil
    end

    for _,model in ipairs(brainrots:GetChildren()) do
        if model:IsA("Model") and model.Name == selectedCatalog then
            return model
        end
    end

    return nil
end

local function targetIsHere()
    return findTargetModel() ~= nil
end

-- Queue script reload before teleport
local function queueScriptForTeleport()
    saveState()

    local queueFunction =
        queue_on_teleport
        or queueonteleport
        or (syn and syn.queue_on_teleport)

    if typeof(queueFunction) ~= "function" then
        warn("[Brainrot Teleporter] Teleport queue is not supported.")
        return false
    end

    local queuedCode =
        "if not game:IsLoaded() then game.Loaded:Wait() end; "
        .."loadstring(game:HttpGet("
        ..string.format("%q",SCRIPT_URL).."))()"

    local ok,err = pcall(function()
        queueFunction(queuedCode)
    end)

    if not ok then
        warn("[Brainrot Teleporter] Queue failed: "..tostring(err))
        return false
    end

    return true
end

-- Owned base detection
local function getBaseOwner(base)
    local attributeOwner = base:GetAttribute("Owner")

    if attributeOwner ~= nil then
        return tostring(attributeOwner)
    end

    local ownerObject = base:FindFirstChild("Owner")

    if ownerObject and ownerObject:IsA("ValueBase") then
        return tostring(ownerObject.Value)
    end

    return nil
end

local function findPlayerBase()
    if not Bases then return nil end

    for i = 1,5 do
        local base = Bases:FindFirstChild(tostring(i))

        if base and getBaseOwner(base) == player.Name then
            return base
        end
    end

    return nil
end

local function teleportToOwnedBase()
    local base = findPlayerBase()

    if not base then
        status.Text = "Could not find your owned base!"
        warn("[Brainrot Teleporter] No base found for "..player.Name)
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not root then
        status.Text = "Character root not found!"
        return
    end

    root.CFrame = base:GetPivot()*CFrame.new(0,5,0)
    status.Text = "Returned to Base "..base.Name.."!"
end

-- Pickup prompt connections
local connectedPrompts = {}

local function connectPickupPrompt(object)
    if not object:IsA("ProximityPrompt") then
        return
    end

    if object.Name:lower() ~= "pickupprompt" then
        return
    end

    if connectedPrompts[object] then
        return
    end

    connectedPrompts[object] = true

    object.Triggered:Connect(function(triggeringPlayer)
        if triggeringPlayer and triggeringPlayer ~= player then
            return
        end

        teleportToOwnedBase()
    end)
end

-- PART 4 OF 4

-- Auto Hop button
updateHopButton = function()
    if autoHopEnabled then
        catalogHopButton.Text =
            "AUTO HOP: ON | "..tostring(selectedCatalog or "")

        catalogHopButton.BackgroundColor3 =
            Color3.fromRGB(35,115,65)
    else
        catalogHopButton.Text = selectedCatalog
            and "AUTO HOP: OFF"
            or "AUTO HOP: OFF | SELECT A BRAINROT FIRST"

        catalogHopButton.BackgroundColor3 =
            Color3.fromRGB(65,40,42)
    end
end

local function stopAutoHop(message)
    autoHopEnabled = false
    hopBusy = false
    saveState()
    updateHopButton()
    status.Text = message or "Auto Hop disabled"
end

-- Find another public server and join it
local function hopOnce()
    if hopBusy or not autoHopEnabled then
        return
    end

    hopBusy = true

    local serverId = findRandomServer()

    if not serverId then
        status.Text = "Could not fetch servers; retrying..."
        hopBusy = false
        return
    end

    status.Text = "Saving target and preparing reload..."

    saveState()

    if not queueScriptForTeleport() then
        status.Text = "Teleport queue failed; check executor support."
        hopBusy = false
        return
    end

    visitedServers[serverId] = true
    status.Text = "Joining another public server..."

    local sourceJobId = game.JobId

    local ok,err = pcall(function()
        TeleportService:TeleportToPlaceInstance(
            game.PlaceId,
            serverId,
            player
        )
    end)

    if not ok then
        status.Text = "Teleport failed: "..tostring(err)
        hopBusy = false
        return
    end

    task.delay(30,function()
        if game.JobId == sourceJobId then
            hopBusy = false
        end
    end)
end

-- Auto Hop loop: stop and teleport beside the target when found
local function runAutoHopLoop()
    task.spawn(function()
        while autoHopEnabled do
            local foundModel = findTargetModel()

            if foundModel then
                stopAutoHop("Found "..selectedCatalog.."! Teleporting beside it...")
                task.wait(0.3)
                teleportTo(foundModel)
                break
            end

            hopOnce()
            task.wait(12)
        end
    end)
end

local function startAutoHop()
    if not selectedCatalog then
        status.Text = "Select a catalogue brainrot first!"
        return
    end

    if autoHopEnabled then
        return
    end

    autoHopEnabled = true
    saveState()
    updateHopButton()

    status.Text = "Looking for "..selectedCatalog
    runAutoHopLoop()
end

catalogHopButton.Activated:Connect(function()
    if not selectedCatalog then
        status.Text = "Select a catalogue brainrot first!"
        return
    end

    if autoHopEnabled then
        stopAutoHop("Auto Hop disabled")
    else
        startAutoHop()
    end
end)

-- Draggable GUI
local function makeDraggable(object,dragArea)
    local dragging = false
    local dragStart
    local startPosition
    local dragInput

    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = object.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    dragArea.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position-dragStart

            object.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset+delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset+delta.Y
            )
        end
    end)
end

makeDraggable(main,title)
makeDraggable(openButton,openButton)

-- Connect pickup prompts already in the game
math.randomseed(os.clock()*100000)

if brainrots then
    for _,object in ipairs(brainrots:GetDescendants()) do
        connectPickupPrompt(object)
    end

    brainrots.DescendantAdded:Connect(function(object)
        connectPickupPrompt(object)
    end)

    -- Refresh the server list and catalogue after a brainrot is added.
    brainrots.ChildAdded:Connect(function()
        task.delay(0.2,function()
            refreshList()
            scheduleCatalogRefresh()
        end)
    end)

    -- Refresh the server list and catalogue after a brainrot is removed.
    brainrots.ChildRemoved:Connect(function()
        task.delay(0.2,function()
            refreshList()
            scheduleCatalogRefresh()
        end)
    end)
end

-- Initial refresh
refreshList()
refreshCatalog()
updateHopButton()

-- Restore Auto Hop after script reload
if autoHopEnabled and selectedCatalog then
    task.spawn(function()
        task.wait(3)

        if not autoHopEnabled then
            return
        end

        if targetIsHere() then
            local foundModel = findTargetModel()
            stopAutoHop("Found "..selectedCatalog.."! Teleporting beside it...")
            task.wait(0.3)

            if foundModel then
                teleportTo(foundModel)
            end

            return
        end

        runAutoHopLoop()
    end)
end

-- Handle teleport failures
pcall(function()
    TeleportService.TeleportInitFailed:Connect(function(
        teleportPlayer,
        teleportResult,
        errorMessage
    )
        if teleportPlayer == player then
            hopBusy = false

            if autoHopEnabled then
                status.Text = "Teleport failed; retrying..."
                warn("[Brainrot Teleporter] "..tostring(errorMessage))
            end
        end
    end)
end)

print("====================================")
print("BRAINROT TELEPORTER V5.5")
print("SERVER BRAINROTS: ENABLED")
print("RARITY: ENABLED")
print("MONEY/SEC: ENABLED")
print("SORTING: ENABLED")
print("PICKUP TO OWNED BASE: ENABLED")
print("VARIATION CATALOGUE: ENABLED")
print("CATALOGUE EVENT REFRESH: ENABLED")
print("AUTO HOP: ENABLED")
print("JSON STATE PERSISTENCE: ENABLED")
print("====================================")
