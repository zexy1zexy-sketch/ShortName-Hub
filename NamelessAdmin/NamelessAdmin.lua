-- Nameless Admin - standalone client utility panel
-- Clean-room UI inspired by the supplied dark/purple icon-grid reference.
-- Local-player utilities only. No remote firing, server permission bypasses, or control of other players.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local old = PlayerGui:FindFirstChild("NamelessAdmin")
if old then old:Destroy() end

local State = {speed=16, jump=50, gravity=workspace.Gravity, flying=false, noclip=false, fullbright=false, flySpeed=55}
local connections = {}
local function character()
    return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end
local function humanoid()
    return character():FindFirstChildOfClass("Humanoid")
end
local function root()
    return character():FindFirstChild("HumanoidRootPart")
end
local collisionCache = {}
local function setNoclip(enabled)
    State.noclip = enabled
    local c = LocalPlayer.Character
    if not c then return end
    if enabled then
        table.clear(collisionCache)
        for _,v in ipairs(c:GetDescendants()) do
            if v:IsA("BasePart") then
                collisionCache[v] = v.CanCollide
                v.CanCollide = false
            end
        end
    else
        for part,canCollide in pairs(collisionCache) do
            if part and part.Parent then part.CanCollide = canCollide end
        end
        table.clear(collisionCache)
    end
end
local function notify(message)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title="Nameless Admin", Text=tostring(message), Duration=3
        })
    end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "NamelessAdmin"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

local purple = Color3.fromRGB(139, 92, 246)
local panel = Instance.new("Frame")
panel.Name = "Main"
panel.Size = UDim2.fromOffset(370, 330)
panel.Position = UDim2.new(0.5, -185, 0.28, 0)
panel.BackgroundColor3 = Color3.fromRGB(15, 15, 19)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", panel)
stroke.Color = purple
stroke.Thickness = 1.5
stroke.Transparency = 0.2

local function label(parent, text, size, position, fontSize)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(245,245,250)
    l.Font = Enum.Font.GothamSemibold
    l.TextSize = fontSize or 14
    l.Size = size
    l.Position = position
    l.Parent = parent
    return l
end
local header = label(panel, "◈  NAMELESS ADMIN", UDim2.new(1,-60,0,42), UDim2.fromOffset(14,0), 16)
header.TextXAlignment = Enum.TextXAlignment.Left
local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(34,30)
close.Position = UDim2.new(1,-43,0,6)
close.Text = "×"
close.TextSize = 24
close.Font = Enum.Font.Gotham
close.TextColor3 = Color3.new(1,1,1)
close.BackgroundColor3 = Color3.fromRGB(32,27,42)
close.Parent = panel
Instance.new("UICorner",close).CornerRadius = UDim.new(0,8)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

-- Drag panel from its title area.
do
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
        end
    end)
end

local tabs = Instance.new("Frame")
tabs.BackgroundTransparency = 1
tabs.Position = UDim2.fromOffset(10,48)
tabs.Size = UDim2.new(1,-20,0,46)
tabs.Parent = panel
local tabLayout = Instance.new("UIGridLayout",tabs)
tabLayout.CellSize = UDim2.new(0,60,0,42)
tabLayout.CellPadding = UDim2.fromOffset(5,5)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder

local contentFrame = Instance.new("Frame")
contentFrame.BackgroundColor3 = Color3.fromRGB(21,21,27)
contentFrame.BorderSizePixel = 0
contentFrame.Position = UDim2.fromOffset(10,102)
contentFrame.Size = UDim2.new(1,-20,1,-112)
contentFrame.Parent = panel
Instance.new("UICorner",contentFrame).CornerRadius = UDim.new(0,9)

local function clearContent()
    for _,v in ipairs(contentFrame:GetChildren()) do
        if not v:IsA("UICorner") then v:Destroy() end
    end
end
local function actionButton(parent, text, callback, pos, size)
    local b = Instance.new("TextButton")
    b.Text = text
    b.TextColor3 = Color3.fromRGB(245,245,250)
    b.TextSize = 13
    b.Font = Enum.Font.GothamMedium
    b.BackgroundColor3 = Color3.fromRGB(34,30,44)
    b.BorderSizePixel = 0
    b.Position = pos
    b.Size = size
    b.Parent = parent
    Instance.new("UICorner",b).CornerRadius = UDim.new(0,8)
    local s = Instance.new("UIStroke",b)
    s.Color = purple
    s.Transparency = 0.55
    b.MouseButton1Click:Connect(function()
        local ok,err = pcall(callback)
        if not ok then notify("Error: "..tostring(err)) end
    end)
    return b
end
local function showHome()
    clearContent()
    label(contentFrame,"Quick actions",UDim2.new(1,-20,0,25),UDim2.fromOffset(10,7),14).TextXAlignment=Enum.TextXAlignment.Left
    local actions = {
        {"Speed +",function() State.speed=math.clamp(State.speed+5,0,200); if humanoid() then humanoid().WalkSpeed=State.speed end; notify("WalkSpeed: "..State.speed) end},
        {"Speed reset",function() State.speed=16; if humanoid() then humanoid().WalkSpeed=16 end; notify("Speed reset") end},
        {"Jump +",function() State.jump=math.clamp(State.jump+10,0,250); if humanoid() then humanoid().JumpPower=State.jump end; notify("Jump: "..State.jump) end},
        {"Jump reset",function() State.jump=50; if humanoid() then humanoid().JumpPower=50 end; notify("Jump reset") end},
        {"Fly toggle",function() State.flying=not State.flying; notify("Fly "..(State.flying and "enabled" or "disabled")) end},
        {"Noclip toggle",function() setNoclip(not State.noclip); notify("Noclip "..(State.noclip and "enabled" or "disabled")) end},
        {"Fullbright",function() State.fullbright=not State.fullbright; if State.fullbright then Lighting.Brightness=3; Lighting.ClockTime=14; Lighting.FogEnd=100000; Lighting.GlobalShadows=false else Lighting.Brightness=1; Lighting.ClockTime=14; Lighting.FogEnd=100000; Lighting.GlobalShadows=true end; notify("Fullbright "..tostring(State.fullbright)) end},
        {"Reset movement",function() State.flying=false; State.noclip=false; State.speed=16; State.jump=50; workspace.Gravity=State.gravity; local h=humanoid(); if h then h.WalkSpeed=16; h.JumpPower=50 end; notify("Movement reset") end},
    }
    for i,item in ipairs(actions) do
        local col=(i-1)%2
        local row=math.floor((i-1)/2)
        actionButton(contentFrame,item[1],item[2],UDim2.fromOffset(10+col*171,40+row*48),UDim2.fromOffset(160,40))
    end
end
local function showInfo()
    clearContent()
    local h=humanoid()
    local lines={
        "Player: "..LocalPlayer.Name,
        "UserId: "..LocalPlayer.UserId,
        "PlaceId: "..game.PlaceId,
        "JobId: "..game.JobId,
        "Health: "..(h and math.floor(h.Health) or "N/A"),
        "WalkSpeed: "..(h and h.WalkSpeed or "N/A"),
        "Players: "..#Players:GetPlayers(),
    }
    for i,v in ipairs(lines) do label(contentFrame,v,UDim2.new(1,-20,0,25),UDim2.fromOffset(10,8+(i-1)*29),13).TextXAlignment=Enum.TextXAlignment.Left end
end
local function showCommands()
    clearContent()
    local cmds={"help","commands","speed [number]","jump [number]","fly","noclip","fullbright","fov [number]","gravity [number]","reset","info","rejoin","hidegui"}
    for i,v in ipairs(cmds) do label(contentFrame,"; "..v,UDim2.new(1,-20,0,21),UDim2.fromOffset(10,6+(i-1)*22),12).TextXAlignment=Enum.TextXAlignment.Left end
end
local pages={
    {"⚙","Settings",showHome},
    {"☰","Commands",showCommands},
    {"▤","Player",showInfo},
    {"⌖","Camera",function()
        clearContent()
        actionButton(contentFrame,"FOV 70",function() workspace.CurrentCamera.FieldOfView=70; notify("FOV 70") end,UDim2.fromOffset(10,12),UDim2.fromOffset(155,40))
        actionButton(contentFrame,"FOV 90",function() workspace.CurrentCamera.FieldOfView=90; notify("FOV 90") end,UDim2.fromOffset(180,12),UDim2.fromOffset(155,40))
        actionButton(contentFrame,"FOV reset",function() workspace.CurrentCamera.FieldOfView=70; notify("FOV reset") end,UDim2.fromOffset(10,62),UDim2.fromOffset(155,40))
    end},
    {"♪","Audio",function()
        clearContent()
        label(contentFrame,"Audio controls are intentionally local-only.",UDim2.new(1,-20,0,45),UDim2.fromOffset(10,12),12).TextWrapped=true
    end},
}
for i,p in ipairs(pages) do
    local b=Instance.new("TextButton")
    b.LayoutOrder=i
    b.Text=p[1]
    b.TextSize=21
    b.Font=Enum.Font.Gotham
    b.TextColor3=Color3.new(1,1,1)
    b.BackgroundColor3=Color3.fromRGB(29,26,37)
    b.Parent=tabs
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    local s=Instance.new("UIStroke",b); s.Color=purple; s.Transparency=0.5
    b.MouseButton1Click:Connect(p[3])
end
showHome()

-- Lightweight command input, toggled with RightControl.
local commandBox=Instance.new("TextBox")
commandBox.PlaceholderText="Type a command...  (RightControl)"
commandBox.ClearTextOnFocus=false
commandBox.Text=""
commandBox.TextColor3=Color3.new(1,1,1)
commandBox.PlaceholderColor3=Color3.fromRGB(160,155,170)
commandBox.Font=Enum.Font.Gotham
commandBox.TextSize=13
commandBox.BackgroundColor3=Color3.fromRGB(30,27,38)
commandBox.BorderSizePixel=0
commandBox.Size=UDim2.new(1,-20,0,32)
commandBox.Position=UDim2.new(0,10,1,-40)
commandBox.Visible=false
commandBox.Parent=panel
Instance.new("UICorner",commandBox).CornerRadius=UDim.new(0,7)

local function runCommand(raw)
    local args={}
    for token in tostring(raw):gmatch("%S+") do args[#args+1]=token end
    local cmd=(args[1] or ""):lower():gsub("^;","")
    local n=tonumber(args[2])
    local h=humanoid()
    if cmd=="help" or cmd=="commands" then showCommands()
    elseif cmd=="speed" and n and h then State.speed=math.clamp(n,0,200); h.WalkSpeed=State.speed; notify("Speed set: "..State.speed)
    elseif cmd=="jump" and n and h then State.jump=math.clamp(n,0,250); h.JumpPower=State.jump; notify("Jump set: "..State.jump)
    elseif cmd=="gravity" and n then workspace.Gravity=math.clamp(n,0,500); notify("Gravity set: "..workspace.Gravity)
    elseif cmd=="fly" then State.flying=not State.flying; notify("Fly "..tostring(State.flying))
    elseif cmd=="noclip" then setNoclip(not State.noclip); notify("Noclip "..tostring(State.noclip))
    elseif cmd=="fullbright" then State.fullbright=not State.fullbright; Lighting.Brightness=State.fullbright and 3 or 1; Lighting.GlobalShadows=not State.fullbright; notify("Fullbright "..tostring(State.fullbright))
    elseif cmd=="fov" and n then workspace.CurrentCamera.FieldOfView=math.clamp(n,40,120); notify("FOV: "..workspace.CurrentCamera.FieldOfView)
    elseif cmd=="info" then showInfo()
    elseif cmd=="reset" then State.flying=false; State.noclip=false; State.speed=16; State.jump=50; workspace.Gravity=State.gravity; if h then h.WalkSpeed=16; h.JumpPower=50 end; notify("Reset complete")
    elseif cmd=="hidegui" then panel.Visible=false
    elseif cmd=="showgui" then panel.Visible=true
    elseif cmd=="rejoin" then game:GetService("TeleportService"):Teleport(game.PlaceId,LocalPlayer)
    else notify("Unknown command. Type ;help") end
end
commandBox.FocusLost:Connect(function(enter)
    if enter then runCommand(commandBox.Text); commandBox.Text="" end
    commandBox.Visible=false
end)
UserInputService.InputBegan:Connect(function(input,processed)
    if processed then return end
    if input.KeyCode==Enum.KeyCode.RightControl and gui.Parent then
        panel.Visible=true
        commandBox.Visible=true
        commandBox:CaptureFocus()
    end
end)

connections.fly=RunService.RenderStepped:Connect(function()
    if not State.flying then return end
    local r=root()
    if not r then return end
    local cam=workspace.CurrentCamera
    local dir=Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir+=cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir-=cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir-=cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir+=cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.yAxis end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir-=Vector3.yAxis end
    r.AssemblyLinearVelocity=dir.Magnitude>0 and dir.Unit*State.flySpeed or Vector3.zero
end)
connections.noclip=LocalPlayer.CharacterAdded:Connect(function(c)
    if State.noclip then
        task.wait(0.25)
        setNoclip(true)
    end
end)
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    local h=humanoid()
    if h then h.WalkSpeed=State.speed; h.JumpPower=State.jump end
end)

notify("Loaded. RightControl opens the command bar.")
