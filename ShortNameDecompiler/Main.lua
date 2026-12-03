--[[
    SHORTNAME DECOMPILER
    Version: 1.1.0
    Target: Delta Android
    Standalone build; no ShortName-Hub dependencies.

    Notes:
    - Scans client-visible instances only.
    - Calls native decompile(instance) only if the executor exposes it.
    - Source access may be blocked by Roblox or the executor.
    - Does not invoke remotes or modify game state.
]]

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local Player = Players.LocalPlayer

local function getGuiParent()
    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    if Player and Player:FindFirstChildOfClass("PlayerGui") then
        return Player:FindFirstChildOfClass("PlayerGui")
    end
    return CoreGui
end

local Parent = getGuiParent()
local old = Parent:FindFirstChild("ShortNameDecompiler")
if old then old:Destroy() end

local Scripts, Remotes = {}, {}
local Selected = nil
local CurrentTab = "Scripts"
local scanToken = 0

local Gui = Instance.new("ScreenGui")
Gui.Name = "ShortNameDecompiler"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0.94, 0, 0, 430)
Main.Position = UDim2.new(0.03, 0, 0.5, -215)
Main.BackgroundColor3 = Color3.fromRGB(19, 20, 27)
Main.BorderSizePixel = 0
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local Header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = Color3.fromRGB(29, 31, 42),
    BorderSizePixel = 0
}, Main)

make("TextLabel", {
    Size = UDim2.new(1, -95, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1,
    Text = "SHORTNAME DECOMPILER  |  v1.0",
    TextColor3 = Color3.fromRGB(225, 228, 255),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, Header)

local Close = make("TextButton", {
    Size = UDim2.fromOffset(34, 30),
    Position = UDim2.new(1, -40, 0, 6),
    Text = "×",
    TextSize = 20,
    TextColor3 = Color3.new(1, 1, 1),
    BackgroundColor3 = Color3.fromRGB(155, 55, 65),
    Font = Enum.Font.GothamBold
}, Header)

Close.MouseButton1Click:Connect(function() Gui:Destroy() end)

-- Dragging (mouse and touch)
local dragging, dragStart, startPosition = false, nil, nil
Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = Main.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local Nav = make("Frame", {
    Size = UDim2.new(1, -16, 0, 34),
    Position = UDim2.fromOffset(8, 48),
    BackgroundTransparency = 1
}, Main)

local function button(parent, text, x, width)
    return make("TextButton", {
        Size = UDim2.new(0, width, 0, 30),
        Position = UDim2.fromOffset(x, 0),
        BackgroundColor3 = Color3.fromRGB(43, 46, 61),
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 11,
        Font = Enum.Font.GothamSemibold,
        BorderSizePixel = 0
    }, parent)
end

local ScriptTab = button(Nav, "SCRIPTS", 0, 78)
local RemoteTab = button(Nav, "REMOTES", 84, 78)
local ScanButton = button(Nav, "SCAN", 168, 65)
local Status = make("TextLabel", {
    Size = UDim2.new(1, -245, 1, 0),
    Position = UDim2.fromOffset(242, 0),
    BackgroundTransparency = 1,
    Text = "Ready",
    TextColor3 = Color3.fromRGB(130, 210, 160),
    TextSize = 10,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Right
}, Nav)

local Search = make("TextBox", {
    Size = UDim2.new(1, -16, 0, 29),
    Position = UDim2.fromOffset(8, 88),
    BackgroundColor3 = Color3.fromRGB(31, 33, 44),
    TextColor3 = Color3.new(1, 1, 1),
    PlaceholderText = "Search by name or full path...",
    PlaceholderColor3 = Color3.fromRGB(130, 130, 145),
    Text = "",
    TextSize = 11,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
    BorderSizePixel = 0
}, Main)

local Results = make("ScrollingFrame", {
    Size = UDim2.new(0.43, -8, 1, -210),
    Position = UDim2.fromOffset(8, 124),
    BackgroundColor3 = Color3.fromRGB(25, 27, 36),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new()
}, Main)
local ResultLayout = make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Results)
ResultLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    Results.CanvasSize = UDim2.new(0, 0, 0, ResultLayout.AbsoluteContentSize.Y + 8)
end)

local Viewer = make("TextBox", {
    Size = UDim2.new(0.57, -12, 1, -210),
    Position = UDim2.new(0.43, 4, 0, 124),
    BackgroundColor3 = Color3.fromRGB(13, 15, 21),
    TextColor3 = Color3.fromRGB(180, 220, 190),
    PlaceholderText = "Select a script or remote...",
    PlaceholderColor3 = Color3.fromRGB(110, 110, 120),
    Text = "",
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = false,
    MultiLine = true,
    ClearTextOnFocus = false,
    BorderSizePixel = 0
}, Main)

local Copy = button(Main, "COPY SOURCE", 8, 105)
Copy.Position = UDim2.new(0, 8, 1, -38)
local Inspect = button(Main, "DECOMPILE", 119, 95)
Inspect.Position = UDim2.new(0, 119, 1, -38)
local StatsLabel = make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 22),
    Position = UDim2.new(0, 8, 1, -67),
    BackgroundTransparency = 1,
    Text = "Scripts: 0 | Remotes: 0",
    TextColor3 = Color3.fromRGB(150, 155, 175),
    TextSize = 10,
    Font = Enum.Font.Gotham
}, Main)

local Export = button(Main, "SAVE FOR CHATGPT", 0, 108)
Export.Position = UDim2.new(1, -116, 1, -38)

local function clearResults()
    for _, child in ipairs(Results:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
end

local function setSource(target)
    Selected = target
    Status.Text = "Inspecting..."
    Viewer.Text = ""

    if type(decompile) == "function" then
        local ok, result = pcall(decompile, target)
        if ok and type(result) == "string" and #result > 0 then
            Viewer.Text = result
            Status.Text = "Decompiled source loaded"
            return
        end
    end

    local ok, result = pcall(function() return target.Source end)
    if ok and type(result) == "string" and #result > 0 then
        Viewer.Text = result
        Status.Text = "Readable source loaded"
    else
        Viewer.Text = "-- Source is not exposed to this client.\n" ..
            "-- Delta may not provide a compatible decompiler.\n" ..
            "-- Server-only code cannot be recovered from a client scan."
        Status.Text = "Source unavailable"
    end
end

local function addResult(target, kind)
    local ok, path = pcall(function() return target:GetFullName() end)
    if not ok then path = target.Name end

    local row = make("TextButton", {
        Size = UDim2.new(1, -8, 0, 34),
        BackgroundColor3 = Color3.fromRGB(37, 40, 53),
        TextColor3 = Color3.fromRGB(220, 225, 240),
        TextSize = 9,
        Font = Enum.Font.Gotham,
        Text = target.Name .. "  [" .. kind .. "]",
        TextXAlignment = Enum.TextXAlignment.Left,
        BorderSizePixel = 0,
        AutoButtonColor = true
    }, Results)

    row.MouseButton1Click:Connect(function()
        Selected = target
        if kind == "SCRIPT" then
            setSource(target)
        else
            Viewer.Text = "-- Remote instance (discovery only)\n" ..
                "-- Name: " .. target.Name .. "\n" ..
                "-- Class: " .. target.ClassName .. "\n" ..
                "-- Path: " .. path .. "\n\n" ..
                "-- No remote calls are performed by this tool."
            Status.Text = "Remote selected"
        end
    end)
end

local function renderTab()
    clearResults()
    local list = CurrentTab == "Scripts" and Scripts or Remotes
    for _, obj in ipairs(list) do
        if obj and obj.Parent then
            addResult(obj, CurrentTab == "Scripts" and "SCRIPT" or "REMOTE")
        end
    end
    Search.Text = ""
end

local function scan()
    scanToken += 1
    local thisScan = scanToken
    Scripts, Remotes = {}, {}
    Selected = nil
    Viewer.Text = ""
    clearResults()
    Status.Text = "Scanning client-visible instances..."
    StatsLabel.Text = "Scanning..."

    task.spawn(function()
        local ok, descendants = pcall(function() return game:GetDescendants() end)
        if not ok then
            Status.Text = "Scan failed"
            return
        end

        for i, obj in ipairs(descendants) do
            if thisScan ~= scanToken then return end
            if obj:IsA("LocalScript") or obj:IsA("ModuleScript") or obj:IsA("Script") then
                table.insert(Scripts, obj)
            elseif obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                table.insert(Remotes, obj)
            end
            if i % 300 == 0 then task.wait() end
        end

        CurrentTab = "Scripts"
        renderTab()
        StatsLabel.Text = string.format("Scripts: %d | Remotes: %d",
            #Scripts, #Remotes)
        Status.Text = "Scan complete"
    end)
end

ScriptTab.MouseButton1Click:Connect(function()
    CurrentTab = "Scripts"
    renderTab()
    Status.Text = "Script list"
end)
RemoteTab.MouseButton1Click:Connect(function()
    CurrentTab = "Remotes"
    renderTab()
    Status.Text = "Remote list"
end)
ScanButton.MouseButton1Click:Connect(scan)

Search:GetPropertyChangedSignal("Text"):Connect(function()
    local query = Search.Text:lower()
    for _, item in ipairs(Results:GetChildren()) do
        if item:IsA("TextButton") then
            local targetText = item.Text:lower()
            local target = item:GetAttribute("SearchPath") or ""
            item.Visible = query == "" or targetText:find(query, 1, true) ~= nil
                or target:lower():find(query, 1, true) ~= nil
        end
    end
end)

Copy.MouseButton1Click:Connect(function()
    if not Selected or Viewer.Text == "" then
        Status.Text = "Nothing to copy"
        return
    end
    if type(setclipboard) == "function" then
        local ok = pcall(setclipboard, Viewer.Text)
        Status.Text = ok and "Copied to clipboard" or "Clipboard failed"
    else
        Status.Text = "Clipboard API unavailable"
    end
end)

Inspect.MouseButton1Click:Connect(function()
    if Selected and (Selected:IsA("LocalScript")
        or Selected:IsA("ModuleScript") or Selected:IsA("Script")) then
        setSource(Selected)
    else
        Status.Text = "Select a script first"
    end
end)

Export.MouseButton1Click:Connect(function()
    if not Selected then
        Status.Text = "Select a script first"
        return
    end

    local okPath, path = pcall(function() return Selected:GetFullName() end)
    if not okPath then path = Selected.Name end

    local exportText = "-- ShortName Decompiler export for ChatGPT\\n"
        .. "-- Instance: " .. tostring(path) .. "\\n"
        .. "-- Class: " .. tostring(Selected.ClassName) .. "\\n"
        .. "-- Exported: " .. os.date("!%Y-%m-%d %H:%M:%S UTC") .. "\\n\\n"
        .. (Viewer.Text or "")

    if #exportText <= 0 then
        Status.Text = "Nothing to export"
        return
    end

    if type(writefile) == "function" then
        local saved, err = pcall(writefile, "ShortNameDecompiler_ChatGPT_Export.txt", exportText)
        if saved then
            Status.Text = "Saved export file - upload it here"
            return
        end
    end

    if type(setclipboard) == "function" then
        local copied = pcall(setclipboard, exportText)
        if copied then
            Status.Text = "Copied export - paste into a .txt file"
            return
        end
    end

    Status.Text = "No file or clipboard API available"
end)

Gui.Parent = Parent
scan()
