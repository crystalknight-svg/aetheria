--[[ 
    ULTIMATE TAS PLAYER - EXC PLAYBACK (MINIMIZE VERSION)
    Repo: crystalknight-svg/cek
    
    FEATURES:
    1. Minimize/Expand UI System (Icon Mode)
    2. Clean Status (No CP counting text)
    3. Loop & Speed Control Included
    4. Coil & Sprint Fix Included
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")

local Plr = Players.LocalPlayer
local Char = Plr.Character or Plr.CharacterAdded:Wait()
local Root = Char:WaitForChild("HumanoidRootPart")
local Hum = Char:WaitForChild("Humanoid")

-- === KONFIGURASI ===
local REPO_USER = "crystalknight-svg"
local REPO_NAME = "cek"
local BRANCH = "main" 
local START_CP = 0    
local END_CP = 49     

-- === DATA STORAGE & STATE ===
local TASDataCache = {} 
local isCached = false  
local isPlaying = false
local isLooping = false 
local PlaybackSpeed = 1 
local SpeedList = {0.5, 0.75, 1, 2, 3}
local SpeedIdx = 3 

local SavedCP = START_CP    
local SavedFrame = 1        

-- === HELPER FUNCTION ===
local function SendNotif(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "EXC Playback";
            Text = text;
            Duration = 3;
        })
    end)
end

-- === GUI SETUP ===
local ScreenGui = Instance.new("ScreenGui")
local MainFrame = Instance.new("Frame")
local OpenIcon = Instance.new("TextButton") -- Ikon Kecil
local MinBtn = Instance.new("TextButton")   -- Tombol Minimize
local Title = Instance.new("TextLabel")
local StartBtn = Instance.new("TextButton")
local StopBtn = Instance.new("TextButton")
local ResetBtn = Instance.new("TextButton")
local LoopBtn = Instance.new("TextButton")  
local SpeedBtn = Instance.new("TextButton") 
local StatusLbl = Instance.new("TextLabel")
local ProgressBar = Instance.new("Frame")
local ProgressFill = Instance.new("Frame")
local UICorner = Instance.new("UICorner")

-- Setup GUI Visuals
ScreenGui.Name = "EXC_Playback_UI"
if gethui then
    ScreenGui.Parent = gethui()
elseif game:GetService("CoreGui") then
    ScreenGui.Parent = game:GetService("CoreGui")
else
    ScreenGui.Parent = Plr:WaitForChild("PlayerGui")
end
ScreenGui.ResetOnSpawn = false

-- 1. OPEN ICON (Muncul saat di-minimize)
OpenIcon.Name = "OpenIcon"
OpenIcon.Parent = ScreenGui
OpenIcon.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
OpenIcon.Position = UDim2.new(0.02, 0, 0.9, 0) -- Pojok kiri bawah
OpenIcon.Size = UDim2.new(0, 50, 0, 50)
OpenIcon.Visible = false -- Hidden by default
OpenIcon.Font = Enum.Font.GothamBold
OpenIcon.Text = "EXC"
OpenIcon.TextColor3 = Color3.fromRGB(255, 255, 255)
OpenIcon.TextSize = 14
OpenIcon.Draggable = true
OpenIcon.Active = true
Instance.new("UICorner", OpenIcon).CornerRadius = UDim.new(0, 25) -- Bulat
Instance.new("UIStroke", OpenIcon).Color = Color3.fromRGB(255,255,255)
OpenIcon.UIStroke.Thickness = 2
OpenIcon.UIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- 2. MAIN FRAME
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainFrame.Position = UDim2.new(0.5, -110, 0.5, -135)
MainFrame.Size = UDim2.new(0, 220, 0, 290)
MainFrame.Active = true
MainFrame.Draggable = true
UICorner.Parent = MainFrame

-- 3. MINIMIZE BUTTON (-)
MinBtn.Parent = MainFrame
MinBtn.BackgroundColor3 = Color3.fromRGB(231, 76, 60)
MinBtn.Position = UDim2.new(1, -30, 0, 5) -- Pojok kanan atas frame
MinBtn.Size = UDim2.new(0, 25, 0, 25)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.TextSize = 18
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 4)

Title.Parent = MainFrame
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0, 10, 0, 5)
Title.Size = UDim2.new(0.8, 0, 0, 25)
Title.Font = Enum.Font.GothamBold
Title.Text = "EXC PLAYBACK" -- JUDUL BARU
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 20
Title.TextXAlignment = Enum.TextXAlignment.Left

StatusLbl.Parent = MainFrame
StatusLbl.BackgroundTransparency = 1
StatusLbl.Position = UDim2.new(0, 0, 0, 30)
StatusLbl.Size = UDim2.new(1, 0, 0, 20)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.Text = "Status: Ready" -- BERSIH
StatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
StatusLbl.TextSize = 11

-- Progress Bar
ProgressBar.Parent = MainFrame
ProgressBar.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
ProgressBar.Position = UDim2.new(0.1, 0, 0.18, 0)
ProgressBar.Size = UDim2.new(0.8, 0, 0.03, 0)
ProgressBar.BorderSizePixel = 0

ProgressFill.Parent = ProgressBar
ProgressFill.BackgroundColor3 = Color3.fromRGB(0, 255, 128)
ProgressFill.Size = UDim2.new(0, 0, 1, 0)
ProgressFill.BorderSizePixel = 0

-- BUTTON LAYOUT
local btnHeight = 0.13
local startY = 0.25
local gap = 0.14

-- Start
StartBtn.Parent = MainFrame
StartBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
StartBtn.Position = UDim2.new(0.1, 0, startY, 0)
StartBtn.Size = UDim2.new(0.8, 0, btnHeight, 0)
StartBtn.Font = Enum.Font.GothamBold
StartBtn.Text = "START / RESUME"
StartBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
StartBtn.TextSize = 13
Instance.new("UICorner", StartBtn).CornerRadius = UDim.new(0, 6)

-- Pause
StopBtn.Parent = MainFrame
StopBtn.BackgroundColor3 = Color3.fromRGB(241, 196, 15)
StopBtn.Position = UDim2.new(0.1, 0, startY + gap, 0)
StopBtn.Size = UDim2.new(0.8, 0, btnHeight, 0)
StopBtn.Font = Enum.Font.GothamBold
StopBtn.Text = "PAUSE"
StopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
StopBtn.TextSize = 13
Instance.new("UICorner", StopBtn).CornerRadius = UDim.new(0, 6)

-- Loop
LoopBtn.Parent = MainFrame
LoopBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
LoopBtn.Position = UDim2.new(0.1, 0, startY + (gap * 2), 0)
LoopBtn.Size = UDim2.new(0.38, 0, btnHeight, 0)
LoopBtn.Font = Enum.Font.GothamBold
LoopBtn.Text = "LOOP: OFF"
LoopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
LoopBtn.TextSize = 11
Instance.new("UICorner", LoopBtn).CornerRadius = UDim.new(0, 6)

-- Speed
SpeedBtn.Parent = MainFrame
SpeedBtn.BackgroundColor3 = Color3.fromRGB(52, 152, 219)
SpeedBtn.Position = UDim2.new(0.52, 0, startY + (gap * 2), 0)
SpeedBtn.Size = UDim2.new(0.38, 0, btnHeight, 0)
SpeedBtn.Font = Enum.Font.GothamBold
SpeedBtn.Text = "SPEED: 1x"
SpeedBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedBtn.TextSize = 11
Instance.new("UICorner", SpeedBtn).CornerRadius = UDim.new(0, 6)

-- Reset
ResetBtn.Parent = MainFrame
ResetBtn.BackgroundColor3 = Color3.fromRGB(231, 76, 60)
ResetBtn.Position = UDim2.new(0.1, 0, startY + (gap * 3), 0)
ResetBtn.Size = UDim2.new(0.8, 0, btnHeight, 0)
ResetBtn.Font = Enum.Font.GothamBold
ResetBtn.Text = "RESET"
ResetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ResetBtn.TextSize = 13
Instance.new("UICorner", ResetBtn).CornerRadius = UDim.new(0, 6)

-- === LOGIKA MINIMIZE / EXPAND ===
MinBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    OpenIcon.Visible = true
end)

OpenIcon.MouseButton1Click:Connect(function()
    MainFrame.Visible = true
    OpenIcon.Visible = false
end)

-- === FUNGSI LOGIKA UTAMA ===

local function UpdateProgress(current, total)
    local percentage = current / total
    ProgressFill:TweenSize(UDim2.new(percentage, 0, 1, 0), "Out", "Quad", 0.1)
end

local function GetURL(index)
    return string.format("https://raw.githubusercontent.com/%s/%s/%s/cp_%d.json", REPO_USER, REPO_NAME, BRANCH, index)
end

-- [COIL FIX]
local function ResetCharacter()
    if Hum then
        Hum.PlatformStand = false 
        Hum.AutoRotate = true     
        -- WalkSpeed tidak disentuh
        Hum:ChangeState(Enum.HumanoidStateType.Running)
    end
    
    if Root then
        Root.Anchored = false     
        Root.AssemblyLinearVelocity = Vector3.zero 
        Root.AssemblyAngularVelocity = Vector3.zero
    end
end

-- [SMART RESUME]
local function FindClosestPoint()
    local myPos = Root.Position
    local bestCP = SavedCP
    local bestFrame = SavedFrame
    local bestPos = myPos
    local minDist = math.huge
    
    StatusLbl.Text = "Scanning..." -- Simple Text
    
    for i = START_CP, END_CP do
        local data = TASDataCache[i]
        if data then
            for f = 1, #data, 10 do 
                local frame = data[f]
                local fPos = Vector3.new(frame.POS.x, frame.POS.y, frame.POS.z)
                local dist = (myPos - fPos).Magnitude
                
                if dist < minDist then
                    minDist = dist
                    bestCP = i
                    bestFrame = f
                    bestPos = fPos
                end
            end
        end
        if i % 5 == 0 then RunService.Heartbeat:Wait() end
    end
    
    return bestCP, bestFrame, bestPos, minDist
end

local function WalkToTarget(targetPos)
    Hum.AutoRotate = true
    Hum.PlatformStand = false
    Root.Anchored = false
    
    local oldSpeed = Hum.WalkSpeed 
    Hum.WalkSpeed = 50 
    
    StatusLbl.Text = "Resuming..." -- Simple Text
    
    while isPlaying do
        local dist = (Root.Position - targetPos).Magnitude
        if dist < 3 then break end 
        
        Hum:MoveTo(targetPos)
        
        if Root.Position.Y < -50 then
            Root.CFrame = CFrame.new(targetPos)
            break
        end
        RunService.Heartbeat:Wait()
    end
    
    Hum.WalkSpeed = oldSpeed 
end

-- === STEP 1: DOWNLOADER ===
local function DownloadData()
    local totalFiles = (END_CP - START_CP) + 1
    local count = 0
    
    StatusLbl.Text = "Downloading..." -- Simple Text
    StartBtn.Text = "DOWNLOADING..."
    
    for i = START_CP, END_CP do
        if not isPlaying then return false end 

        if not TASDataCache[i] then
            local url = GetURL(i)
            local success, response = pcall(function() return game:HttpGet(url) end)
            
            if success then
                TASDataCache[i] = HttpService:JSONDecode(response)
            else
                warn("Gagal download CP_" .. i)
                task.wait(0.5)
                TASDataCache[i] = {}
            end
        end
        
        count = count + 1
        UpdateProgress(count, totalFiles)
        -- StatusLbl.Text = "Caching..." -- Tidak perlu spam update
        task.wait() 
    end
    
    isCached = true
    return true
end

-- === STEP 2: PLAYER ===
local function RunPlayback()
    StartBtn.Text = "PLAYING..."
    StatusLbl.Text = "Status: Playing..." -- CLEAN STATUS
    
    -- Smart Resume
    local foundCP, foundFrame, foundPos, dist = FindClosestPoint()
    if dist > 5 then WalkToTarget(foundPos) end
    SavedCP = foundCP
    SavedFrame = foundFrame
    
    -- Main Loop
    while isPlaying do
        
        -- Update status sekali saja jika perlu, jangan di dalam loop frame
        StatusLbl.Text = "Status: Playing..." 
        
        if isPlaying then
            Root.Anchored = false
            Hum.PlatformStand = false 
            Hum.AutoRotate = false
            Root.AssemblyLinearVelocity = Vector3.zero
            
            for i = SavedCP, END_CP do
                if not isPlaying then break end
                SavedCP = i
                
                local data = TASDataCache[i]
                if not data then continue end
                
                -- HAPUS TULISAN CP PENGHITUNG
                -- StatusLbl.Text = ... (DIHILANGKAN)
                
                for f = SavedFrame, #data do
                    if not isPlaying then break end
                    SavedFrame = f 
                    
                    local frame = data[f]
                    if not Char or not Root then isPlaying = false break end

                    -- Set Posisi
                    if frame.HIP then Hum.HipHeight = frame.HIP end
                    local posX, posY, posZ = frame.POS.x, frame.POS.y, frame.POS.z
                    local rotY = frame.ROT or 0
                    Root.CFrame = CFrame.new(posX, posY, posZ) * CFrame.Angles(0, rotY, 0)

                    if frame.VEL then
                        local vel = Vector3.new(frame.VEL.x, frame.VEL.y, frame.VEL.z)
                        Root.AssemblyLinearVelocity = vel
                    end

                    if frame.STA then
                        local s = frame.STA
                        if s == "Jumping" then Hum:ChangeState(Enum.HumanoidStateType.Jumping) Hum.Jump = true
                        elseif s == "Freefall" then Hum:ChangeState(Enum.HumanoidStateType.Freefall)
                        elseif s == "Landed" then Hum:ChangeState(Enum.HumanoidStateType.Landed)
                        elseif s == "Running" then Hum:ChangeState(Enum.HumanoidStateType.Running)
                        end
                    end

                    -- === LOGIKA SPEED ===
                    if PlaybackSpeed >= 1 then
                        if f % math.floor(PlaybackSpeed) == 0 then
                            RunService.Heartbeat:Wait()
                        end
                    else
                        local t = tick()
                        while tick() - t < (1/60) / PlaybackSpeed do
                            RunService.Heartbeat:Wait()
                        end
                    end
                end
                
                if isPlaying then SavedFrame = 1 end
            end
        end

        -- === LOGIKA LOOPING ===
        if isPlaying then
            if isLooping then
                SavedCP = START_CP
                SavedFrame = 1
                SendNotif("Looping...")
            else
                isPlaying = false
                StartBtn.Text = "REPLAY"
                StatusLbl.Text = "Finished" -- Simple Text
                SavedCP = START_CP
                SavedFrame = 1
                ResetCharacter()
                SendNotif("EXC Playback Finished!")
                break 
            end
        else
            break 
        end
    end
    
    if not isPlaying and StatusLbl.Text ~= "Finished" then
        StatusLbl.Text = "Status: Paused" 
        StartBtn.Text = "RESUME"
        ResetCharacter()
    end
end

-- === CONTROL LOGIC ===

-- Toggle Loop
LoopBtn.MouseButton1Click:Connect(function()
    isLooping = not isLooping
    if isLooping then
        LoopBtn.Text = "LOOP: ON"
        LoopBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113) 
    else
        LoopBtn.Text = "LOOP: OFF"
        LoopBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100) 
    end
end)

-- Toggle Speed
SpeedBtn.MouseButton1Click:Connect(function()
    SpeedIdx = SpeedIdx + 1
    if SpeedIdx > #SpeedList then SpeedIdx = 1 end
    
    PlaybackSpeed = SpeedList[SpeedIdx]
    SpeedBtn.Text = "SPEED: " .. PlaybackSpeed .. "x"
end)

StartBtn.MouseButton1Click:Connect(function()
    if isPlaying then return end
    isPlaying = true
    
    task.spawn(function()
        Char = Plr.Character or Plr.CharacterAdded:Wait()
        Root = Char:WaitForChild("HumanoidRootPart")
        Hum = Char:WaitForChild("Humanoid")
        
        if not isCached then
            local downloadSuccess = DownloadData()
            if not downloadSuccess then 
                isPlaying = false 
                StatusLbl.Text = "Failed"
                StartBtn.Text = "RETRY"
                ResetCharacter()
                return 
            end
        end
        RunPlayback()
    end)
end)

StopBtn.MouseButton1Click:Connect(function()
    if isPlaying then
        isPlaying = false 
        RunService.Heartbeat:Wait()
        ResetCharacter()
        StatusLbl.Text = "Paused"
        StartBtn.Text = "RESUME"
    end
end)

ResetBtn.MouseButton1Click:Connect(function()
    isPlaying = false
    task.wait(0.1)
    
    SavedCP = START_CP
    SavedFrame = 1
    
    ResetCharacter()
    
    StatusLbl.Text = "Ready"
    StartBtn.Text = "START NEW"
    UpdateProgress(0, 1)
end)

SendNotif("EXC Playback Loaded!")
