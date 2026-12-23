-- MANHUNT STEALTH & TAKEDOWN SYSTEM v1.3 // #CASPERLAB
-- Built by fall-debug | R6 & R15 Motor6D Animation (No Dash / No Snap)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local CONFIG = {
    MaxRange = 8.0,
    BackAngleThreshold = 0.50,
    Cooldown = 2.5,
    StealthWalkSpeed = 11,
    NormalWalkSpeed = 16
}

local isStealth = false
local isExecuting = false
local lastExecTime = 0
local currentTarget = nil

local guiParent = (gethui and gethui()) or CoreGui
if guiParent:FindFirstChild("CasperManhuntUI") then
    guiParent:FindFirstChild("CasperManhuntUI"):Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CasperManhuntUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

-- Vignette / Flash Layar Eksekusi
local FlashFrame = Instance.new("Frame")
FlashFrame.Size = UDim2.new(1, 0, 1, 0)
FlashFrame.BackgroundColor3 = Color3.fromRGB(180, 0, 25)
FlashFrame.BackgroundTransparency = 1
FlashFrame.BorderSizePixel = 0
FlashFrame.ZIndex = 1
FlashFrame.Parent = ScreenGui

-- Panel HUD Atas (Status Stealth & Shadow)
local HudFrame = Instance.new("Frame")
HudFrame.Size = UDim2.new(0, 260, 0, 42)
HudFrame.Position = UDim2.new(0.5, -130, 0, 12)
HudFrame.BackgroundColor3 = Color3.fromRGB(10, 13, 20)
HudFrame.BackgroundTransparency = 0.15
HudFrame.BorderSizePixel = 0
HudFrame.ZIndex = 5
HudFrame.Parent = ScreenGui

local HudCorner = Instance.new("UICorner")
HudCorner.CornerRadius = UDim.new(0, 12)
HudCorner.Parent = HudFrame

local HudStroke = Instance.new("UIStroke")
HudStroke.Color = Color3.fromRGB(0, 255, 136)
HudStroke.Thickness = 1.3
HudStroke.Parent = HudFrame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -16, 1, 0)
StatusLabel.Position = UDim2.new(0, 8, 0, 0)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextSize = 12
StatusLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
StatusLabel.Text = "MANHUNT // SHADOW: SAFE"
StatusLabel.ZIndex = 6
StatusLabel.Parent = HudFrame

-- Tombol Toggle Stealth (Kiri Bawah)
local StealthBtn = Instance.new("TextButton")
StealthBtn.Size = UDim2.new(0, 122, 0, 42)
StealthBtn.Position = UDim2.new(0, 22, 1, -165)
StealthBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
StealthBtn.Font = Enum.Font.GothamBlack
StealthBtn.TextSize = 12
StealthBtn.TextColor3 = Color3.fromRGB(0, 255, 136)
StealthBtn.Text = "STEALTH: OFF"
StealthBtn.ZIndex = 10
StealthBtn.Parent = ScreenGui

local StealthCorner = Instance.new("UICorner")
StealthCorner.CornerRadius = UDim.new(0, 12)
StealthCorner.Parent = StealthBtn

local StealthStroke = Instance.new("UIStroke")
StealthStroke.Color = Color3.fromRGB(0, 255, 136)
StealthStroke.Thickness = 1.5
StealthStroke.Parent = StealthBtn

-- Tombol EXECUTE Takedown
local ExecBtn = Instance.new("TextButton")
ExecBtn.Size = UDim2.new(0, 155, 0, 48)
ExecBtn.Position = UDim2.new(1, -175, 1, -215)
ExecBtn.BackgroundColor3 = Color3.fromRGB(220, 20, 60)
ExecBtn.Font = Enum.Font.GothamBlack
ExecBtn.TextSize = 13
ExecBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ExecBtn.Text = "⚡ EXECUTE"
ExecBtn.Visible = false
ExecBtn.ZIndex = 10
ExecBtn.Parent = ScreenGui

local ExecCorner = Instance.new("UICorner")
ExecCorner.CornerRadius = UDim.new(0, 14)
ExecCorner.Parent = ExecBtn

local ExecStroke = Instance.new("UIStroke")
ExecStroke.Color = Color3.fromRGB(255, 140, 160)
ExecStroke.Thickness = 1.5
ExecStroke.Parent = ExecBtn

-- Procedural Motor6D Animation (Pause default Animator sementara biar gerakannya kelihatan jelas!)
local function playProceduralTakedown(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    local animator = hum:FindFirstChildOfClass("Animator")
    local stoppedTracks = {}
    if animator then
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            track:Stop(0.05)
            table.insert(stoppedTracks, track)
        end
    end

    if hum.RigType == Enum.HumanoidRigType.R15 then
        local rUpper = char:FindFirstChild("RightUpperArm")
        local rLower = char:FindFirstChild("RightLowerArm")
        local lUpper = char:FindFirstChild("LeftUpperArm")
        local uTorso = char:FindFirstChild("UpperTorso")

        local rShoulder = rUpper and rUpper:FindFirstChild("RightShoulder")
        local rElbow = rLower and rLower:FindFirstChild("RightElbow")
        local lShoulder = lUpper and lUpper:FindFirstChild("LeftShoulder")
        local waist = uTorso and uTorso:FindFirstChild("Waist")

        if rShoulder and waist then
            local origRS = rShoulder.C0
            local origRE = rElbow and rElbow.C0
            local origLS = lShoulder and lShoulder.C0
            local origW = waist.C0

            -- Fase 1: Angkat tangan & putar badan siap eksekusi (Windup)
            TweenService:Create(rShoulder, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                C0 = origRS * CFrame.Angles(math.rad(155), math.rad(20), math.rad(-25))
            }):Play()
            if rElbow then
                TweenService:Create(rElbow, TweenInfo.new(0.22), {
                    C0 = origRE * CFrame.Angles(math.rad(55), 0, 0)
                }):Play()
            end
            if lShoulder then
                TweenService:Create(lShoulder, TweenInfo.new(0.22), {
                    C0 = origLS * CFrame.Angles(math.rad(75), 0, math.rad(25))
                }):Play()
            end
            TweenService:Create(waist, TweenInfo.new(0.22), {
                C0 = origW * CFrame.Angles(0, math.rad(-40), 0)
            }):Play()

            task.wait(0.26)

            -- Fase 2: Hantam / Tebas cepat ke depan (Strike)
            TweenService:Create(rShoulder, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                C0 = origRS * CFrame.Angles(math.rad(30), math.rad(-30), math.rad(35))
            }):Play()
            if rElbow then
                TweenService:Create(rElbow, TweenInfo.new(0.14), {
                    C0 = origRE * CFrame.Angles(math.rad(15), 0, 0)
                }):Play()
            end
            TweenService:Create(waist, TweenInfo.new(0.14), {
                C0 = origW * CFrame.Angles(math.rad(-20), math.rad(45), 0)
            }):Play()

            task.wait(0.45)

            -- Fase 3: Kembalikan pose normal
            TweenService:Create(rShoulder, TweenInfo.new(0.22), {C0 = origRS}):Play()
            if rElbow then TweenService:Create(rElbow, TweenInfo.new(0.22), {C0 = origRE}):Play() end
            if lShoulder then TweenService:Create(lShoulder, TweenInfo.new(0.22), {C0 = origLS}):Play() end
            TweenService:Create(waist, TweenInfo.new(0.22), {C0 = origW}):Play()
        end
    else
        -- R6 Fallback
        local torso = char:FindFirstChild("Torso")
        local rShoulder = torso and torso:FindFirstChild("Right Shoulder")
        local lShoulder = torso and torso:FindFirstChild("Left Shoulder")
        if rShoulder then
            local origRS = rShoulder.C0
            local origLS = lShoulder and lShoulder.C0

            TweenService:Create(rShoulder, TweenInfo.new(0.22), {
                C0 = origRS * CFrame.Angles(0, 0, math.rad(155))
            }):Play()
            if lShoulder then
                TweenService:Create(lShoulder, TweenInfo.new(0.22), {
                    C0 = origLS * CFrame.Angles(0, 0, math.rad(-75))
                }):Play()
            end

            task.wait(0.26)

            TweenService:Create(rShoulder, TweenInfo.new(0.14), {
                C0 = origRS * CFrame.Angles(0, 0, math.rad(25))
            }):Play()

            task.wait(0.45)

            TweenService:Create(rShoulder, TweenInfo.new(0.22), {C0 = origRS}):Play()
            if lShoulder then TweenService:Create(lShoulder, TweenInfo.new(0.22), {C0 = origLS}):Play() end
        end
    end
end

-- Cek Bayangan
local function checkShadowStatus(hrp)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character}

    local sunDir = Lighting:GetSunDirection()
    local ray = workspace:Raycast(hrp.Position, sunDir * 120, params)
    if ray ~= nil or Lighting.ClockTime >= 18.5 or Lighting.ClockTime <= 5.5 then
        return true
    end
    return false
end

-- Cari Target di Belakang
local function findValidBackstabTarget()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myHrp or not myHum or myHum.Health <= 0 then return nil end

    local closestTarget = nil
    local shortestDist = CONFIG.MaxRange

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
            if tHrp and tHum and tHum.Health > 0 then
                local offset = myHrp.Position - tHrp.Position
                local dist = offset.Magnitude
                if dist <= shortestDist then
                    local dirToMe = offset.Unit
                    local targetLook = tHrp.CFrame.LookVector
                    local dot = targetLook:Dot(dirToMe)
                    if dot <= -CONFIG.BackAngleThreshold then
                        shortestDist = dist
                        closestTarget = plr.Character
                    end
                end
            end
        end
    end
    return closestTarget
end

-- Eksekusi Takedown (Tanpa Dash / Teleport, murni di tempat + animasi tangan!)
local function performTakedown(targetChar)
    if isExecuting or (tick() - lastExecTime < CONFIG.Cooldown) then return end
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local tHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
    if not myHrp or not tHrp then return end

    isExecuting = true
    lastExecTime = tick()
    ExecBtn.Visible = false

    -- 1. Hadapkan karakter ke arah target di posisi sekarang (tanpa dash/teleport)
    local lookTarget = Vector3.new(tHrp.Position.X, myHrp.Position.Y, tHrp.Position.Z)
    myHrp.CFrame = CFrame.lookAt(myHrp.Position, lookTarget)

    -- 2. Efek flash layar merah
    FlashFrame.BackgroundTransparency = 0.4
    TweenService:Create(FlashFrame, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1
    }):Play()

    -- 3. Jalankan animasi Motor6D custom
    task.spawn(function()
        playProceduralTakedown(myChar)
    end)

    -- 4. Kamera sinematik close-up
    local oldCamType = Camera.CameraType
    Camera.CameraType = Enum.CameraType.Scriptable
    local startCam = myHrp.CFrame * CFrame.new(4.2, 2.0, -3.2)
    local endCam = myHrp.CFrame * CFrame.new(-3.6, 1.6, 3.6)
    Camera.CFrame = CFrame.lookAt(startCam.Position, tHrp.Position + Vector3.new(0, 1, 0))

    TweenService:Create(Camera, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(endCam.Position, tHrp.Position + Vector3.new(0, 1, 0))
    }):Play()

    task.wait(0.95)
    Camera.CameraType = oldCamType
    isExecuting = false
end

StealthBtn.MouseButton1Click:Connect(function()
    isStealth = not isStealth
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if isStealth then
        StealthBtn.Text = "STEALTH: ON"
        StealthBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 136)
        StealthBtn.TextColor3 = Color3.fromRGB(5, 15, 10)
        if hum then hum.WalkSpeed = CONFIG.StealthWalkSpeed end
    else
        StealthBtn.Text = "STEALTH: OFF"
        StealthBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
        StealthBtn.TextColor3 = Color3.fromRGB(0, 255, 136)
        if hum then hum.WalkSpeed = CONFIG.NormalWalkSpeed end
    end
end)

ExecBtn.MouseButton1Click:Connect(function()
    if currentTarget then
        performTakedown(currentTarget)
    end
end)

RunService.Heartbeat:Connect(function()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end

    local inShadow = checkShadowStatus(myHrp)
    if inShadow then
        StatusLabel.Text = "MANHUNT // SHADOW: HIDDEN"
        HudStroke.Color = Color3.fromRGB(0, 210, 255)
    else
        StatusLabel.Text = "MANHUNT // SHADOW: EXPOSED"
        HudStroke.Color = Color3.fromRGB(255, 180, 0)
    end

    if not isExecuting then
        currentTarget = findValidBackstabTarget()
        if currentTarget and (tick() - lastExecTime >= CONFIG.Cooldown) then
            ExecBtn.Visible = true
            ExecBtn.Text = "⚡ EXECUTE [" .. currentTarget.Name .. "]"
        else
            ExecBtn.Visible = false
        end
    end
end)
