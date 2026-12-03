--// INVISIBILITY + SANDEVISTAN VISUAL EFFECTS (NO CAMERA)
--// RIGHT ALT = Hide / Show UI

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Player = Players.LocalPlayer
local playerGui = Player:WaitForChild("PlayerGui")

-- SETTINGS
local INVIS_OFFSET_DEFAULT = -100
local MAX_OFFSET = 500

-- EFFECT SETTINGS
local AFTERIMAGE_INTERVAL = 0.001
local AFTERIMAGE_LIFETIME = 0.5
local AFTERIMAGE_TRANSPARENCY = 0.25
local RECORD_BLUR = 3
local REPLAY_BLUR = 8

-- TRAIL SETTINGS
local TRAIL_LIFETIME = 0.45
local TRAIL_WIDTH = 1.5

-- STATE
local invis_on = false
local invis_expanded = false
local invisOffset = INVIS_OFFSET_DEFAULT
local dragInvis = false

local character, humanoid, root
local camera = workspace.CurrentCamera

local effectsActive = false
local effectObjects = {}
local effectConnection
local effectGui
local flashFrame
local speedLines = {}
local energyTrail
local trailAttachments = {}
local afterimageLoop = nil

-- KEYBIND STATE
local keybind = nil
local binding = false

--==================================================
-- CHARACTER
--==================================================

local function getCharacter()
    character = Player.Character or Player.CharacterAdded:Wait()
    humanoid = character:WaitForChild("Humanoid")
    root = character:WaitForChild("HumanoidRootPart")
    camera = workspace.CurrentCamera
end

getCharacter()

Player.CharacterAdded:Connect(function()
    task.wait(0.5)
    getCharacter()
end)

--==================================================
-- GUI
--==================================================

local gui = Instance.new("ScreenGui")
gui.Name = "InvisSandevistan"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(200, 210)
frame.Position = UDim2.new(0.5, -100, 0.5, -105)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "INVIS + SANDEVISTAN"
title.TextColor3 = Color3.fromRGB(0, 200, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = frame

local status = Instance.new("TextLabel")
status.Position = UDim2.fromOffset(10, 32)
status.Size = UDim2.new(1, -20, 0, 20)
status.BackgroundTransparency = 1
status.Text = "READY"
status.TextColor3 = Color3.new(1, 1, 1)
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.Parent = frame

-- Invis toggle button
local btnInvis = Instance.new("TextButton")
btnInvis.Position = UDim2.fromOffset(15, 56)
btnInvis.Size = UDim2.new(1, -30, 0, 30)
btnInvis.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
btnInvis.Text = "INVIS: OFF"
btnInvis.TextColor3 = Color3.new(1, 1, 1)
btnInvis.Font = Enum.Font.GothamBold
btnInvis.TextSize = 12
btnInvis.Parent = frame
Instance.new("UICorner", btnInvis).CornerRadius = UDim.new(0, 6)

local arrowInvis = Instance.new("TextButton", btnInvis)
arrowInvis.Name = "ArrowToggle"
arrowInvis.Size = UDim2.new(0, 28, 0, 30)
arrowInvis.Position = UDim2.new(1, -28, 0, 0)
arrowInvis.BackgroundTransparency = 1
arrowInvis.Text = "V"
arrowInvis.TextColor3 = Color3.fromRGB(255, 255, 255)
arrowInvis.Font = Enum.Font.GothamBold
arrowInvis.TextSize = 12

local invisSliderC = Instance.new("Frame", btnInvis)
invisSliderC.Name = "SliderContainer"
invisSliderC.Size = UDim2.new(1, 0, 0, 32)
invisSliderC.Position = UDim2.new(0, 0, 0, 18)
invisSliderC.BackgroundTransparency = 1
invisSliderC.Visible = false

local invisSliderBg = Instance.new("Frame", invisSliderC)
invisSliderBg.Size = UDim2.new(0.8, 0, 0, 4)
invisSliderBg.Position = UDim2.new(0.1, 0, 0.2, 0)
invisSliderBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
invisSliderBg.BorderSizePixel = 0
Instance.new("UICorner", invisSliderBg).CornerRadius = UDim.new(1, 0)

local invisSliderFill = Instance.new("Frame", invisSliderBg)
invisSliderFill.Size = UDim2.new(0.4, 0, 1, 0)
invisSliderFill.BackgroundColor3 = Color3.new(1, 1, 1)
invisSliderFill.BorderSizePixel = 0
Instance.new("UICorner", invisSliderFill).CornerRadius = UDim.new(1, 0)

local invisSliderTrig = Instance.new("TextButton", invisSliderBg)
invisSliderTrig.Size = UDim2.new(1, 0, 6, 0)
invisSliderTrig.Position = UDim2.new(0, 0, -2.5, 0)
invisSliderTrig.BackgroundTransparency = 1
invisSliderTrig.Text = ""
invisSliderTrig.ZIndex = 10

local invisValText = Instance.new("TextLabel", invisSliderC)
invisValText.Size = UDim2.new(1, 0, 0, 14)
invisValText.Position = UDim2.new(0, 0, 0.45, 0)
invisValText.BackgroundTransparency = 1
invisValText.Text = "OFFSET: -100"
invisValText.TextColor3 = Color3.fromRGB(200, 200, 200)
invisValText.Font = Enum.Font.Gotham
invisValText.TextSize = 10

local keyLabel = Instance.new("TextLabel")
keyLabel.Position = UDim2.fromOffset(15, 92)
keyLabel.Size = UDim2.new(1, -30, 0, 18)
keyLabel.BackgroundTransparency = 1
keyLabel.Text = "KEYBIND: NONE"
keyLabel.TextColor3 = Color3.new(1, 1, 1)
keyLabel.Font = Enum.Font.Gotham
keyLabel.TextSize = 11
keyLabel.Parent = frame

local bindButton = Instance.new("TextButton")
bindButton.Position = UDim2.fromOffset(15, 112)
bindButton.Size = UDim2.new(0.5, -20, 0, 26)
bindButton.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
bindButton.Text = "BIND KEY"
bindButton.TextColor3 = Color3.fromRGB(120, 220, 255)
bindButton.Font = Enum.Font.GothamBold
bindButton.TextSize = 11
bindButton.Parent = frame
Instance.new("UICorner", bindButton).CornerRadius = UDim.new(0, 6)

local unbindButton = Instance.new("TextButton")
unbindButton.Position = UDim2.new(0.5, 5, 0, 112)
unbindButton.Size = UDim2.new(0.5, -20, 0, 26)
unbindButton.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
unbindButton.Text = "UNBIND"
unbindButton.TextColor3 = Color3.fromRGB(255, 120, 120)
unbindButton.Font = Enum.Font.GothamBold
unbindButton.TextSize = 11
unbindButton.Parent = frame
Instance.new("UICorner", unbindButton).CornerRadius = UDim.new(0, 6)

local hintLabel = Instance.new("TextLabel")
hintLabel.Position = UDim2.fromOffset(15, 145)
hintLabel.Size = UDim2.new(1, -30, 0, 28)
hintLabel.BackgroundTransparency = 1
hintLabel.Text = "RIGHT ALT = HIDE UI"
hintLabel.TextColor3 = Color3.fromRGB(130, 200, 230)
hintLabel.Font = Enum.Font.Gotham
hintLabel.TextSize = 10
hintLabel.TextWrapped = true
hintLabel.Parent = frame

--==================================================
-- INVISIBILITY LOGIC
--==================================================

local function setInvisState(state)
    local c = character
    if not c then return end
    for _, o in pairs(workspace:GetChildren()) do
        if o.Name == "invischair" then
            pcall(function() o:Destroy() end)
        end
    end
    for _, v in pairs(c:GetDescendants()) do
        if v:IsA("BasePart") and v.Name ~= "HumanoidRootPart" then
            v.Transparency = 0
        end
    end
    if state then
        local r = c:FindFirstChild("HumanoidRootPart")
        if not r then return end
        task.wait(0.05)
        local scf = r.CFrame
        local under = r.Position + Vector3.new(0, invisOffset, 0)
        c:MoveTo(under)
        task.wait(0.1)
        local s = Instance.new("Seat", workspace)
        s.Anchored = true
        s.CanCollide = false
        s.Transparency = 1
        s.Position = under
        s.Name = "invischair"
        local w = Instance.new("Weld", s)
        w.Part0 = s
        w.Part1 = r
        task.wait()
        s.CFrame = scf
        s.Anchored = false
        for _, v in pairs(c:GetDescendants()) do
            if v:IsA("BasePart") and v.Name ~= "HumanoidRootPart" then
                v.Transparency = 0.5
            end
        end
    end
end

--==================================================
-- SCREEN EFFECTS (SANDEVISTAN)
--==================================================

local function createSpeedLines()
    speedLines = {}
    for i = 1, 22 do
        local line = Instance.new("Frame")
        line.Name = "SpeedLine"
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.Size = UDim2.fromOffset(math.random(35, 100), math.random(1, 3))
        line.Position = UDim2.new(math.random(0, 100) / 100, 0, math.random(0, 100) / 100, 0)
        line.Rotation = math.random(0, 359)
        line.BackgroundColor3 = Color3.fromRGB(70, 210, 255)
        line.BackgroundTransparency = 0.65
        line.BorderSizePixel = 0
        line.Parent = effectGui
        table.insert(speedLines, line)
    end
end

local function flashScreen()
    if not flashFrame then return end
    flashFrame.BackgroundTransparency = 0.15
    TweenService:Create(flashFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {BackgroundTransparency = 1}):Play()
end

local function startEffects(mode)
    if effectsActive then return end
    effectsActive = true

    effectGui = Instance.new("ScreenGui")
    effectGui.Name = "InvisVisualEffects"
    effectGui.IgnoreGuiInset = true
    effectGui.ResetOnSpawn = false
    effectGui.DisplayOrder = 999
    effectGui.Parent = playerGui

    local tint = Instance.new("Frame")
    tint.Name = "BlueTint"
    tint.Size = UDim2.fromScale(1, 1)
    tint.BackgroundColor3 = Color3.fromRGB(0, 130, 255)
    tint.BackgroundTransparency = mode == "REPLAY" and 0.88 or 0.95
    tint.BorderSizePixel = 0
    tint.Parent = effectGui

    flashFrame = Instance.new("Frame")
    flashFrame.Name = "ActivationFlash"
    flashFrame.Size = UDim2.fromScale(1, 1)
    flashFrame.BackgroundColor3 = Color3.fromRGB(100, 220, 255)
    flashFrame.BackgroundTransparency = 1
    flashFrame.BorderSizePixel = 0
    flashFrame.ZIndex = 10
    flashFrame.Parent = effectGui

    createSpeedLines()

    local blur = Instance.new("BlurEffect")
    blur.Name = "InvisBlur"
    blur.Size = mode == "REPLAY" and REPLAY_BLUR or RECORD_BLUR
    blur.Parent = Lighting
    table.insert(effectObjects, blur)

    local color = Instance.new("ColorCorrectionEffect")
    color.Name = "InvisColor"
    color.TintColor = Color3.fromRGB(155, 220, 255)
    color.Contrast = 0.2
    color.Saturation = -0.15
    color.Brightness = 0.03
    color.Parent = Lighting
    table.insert(effectObjects, color)

    flashScreen()

    effectConnection = RunService.RenderStepped:Connect(function()
        if not effectsActive then return end
        for _, line in ipairs(speedLines) do
            line.BackgroundTransparency = 0.45 + math.random() * 0.4
        end
    end)
end

local function stopEffects()
    if not effectsActive then return end
    effectsActive = false

    if effectConnection then
        effectConnection:Disconnect()
        effectConnection = nil
    end
    if effectGui then
        effectGui:Destroy()
        effectGui = nil
    end
    flashFrame = nil
    speedLines = {}

    for _, object in ipairs(effectObjects) do
        if object and object.Parent then
            object:Destroy()
        end
    end
    table.clear(effectObjects)
end

--==================================================
-- AFTERIMAGES
--==================================================

local function createAfterimage()
    if not character or not character.Parent then return end
    local oldArchivable = character.Archivable
    character.Archivable = true
    local success, ghost = pcall(function() return character:Clone() end)
    character.Archivable = oldArchivable
    if not success or not ghost then return end

    ghost.Name = "InvisAfterimage"
    local hue = math.random()
    for _, object in ipairs(ghost:GetDescendants()) do
        if object:IsA("Script") or object:IsA("LocalScript") or object:IsA("Humanoid") or object:IsA("Animator") then
            object:Destroy()
        elseif object:IsA("BasePart") then
            object.Anchored = true
            object.CanCollide = false
            object.CanTouch = false
            object.CanQuery = false
            object.Material = Enum.Material.Neon
            object.Color = Color3.fromHSV(hue, 1, 1)
            object.Transparency = AFTERIMAGE_TRANSPARENCY
        elseif object:IsA("Decal") or object:IsA("Texture") then
            object.Transparency = 1
        end
    end
    ghost.Parent = workspace
    pcall(function() ghost:PivotTo(character:GetPivot()) end)
    Debris:AddItem(ghost, AFTERIMAGE_LIFETIME)
end

--==================================================
-- ENERGY TRAIL
--==================================================

local function createEnergyTrail()
    if not root or energyTrail then return end
    local attachment0 = Instance.new("Attachment")
    attachment0.Name = "InvisTrailTop"
    attachment0.Position = Vector3.new(0, 1.5, 0)
    attachment0.Parent = root

    local attachment1 = Instance.new("Attachment")
    attachment1.Name = "InvisTrailBottom"
    attachment1.Position = Vector3.new(0, -1.5, 0)
    attachment1.Parent = root

    local trail = Instance.new("Trail")
    trail.Name = "InvisEnergyTrail"
    trail.Attachment0 = attachment0
    trail.Attachment1 = attachment1
    trail.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 220, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 100, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 0, 255))
    })
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1),
        NumberSequenceKeypoint.new(1, 1)
    })
    trail.WidthScale = NumberSequence.new({
        NumberSequenceKeypoint.new(0, TRAIL_WIDTH),
        NumberSequenceKeypoint.new(1, 0)
    })
    trail.Lifetime = TRAIL_LIFETIME
    trail.LightEmission = 1
    trail.FaceCamera = true
    trail.Enabled = true
    trail.Parent = root

    energyTrail = trail
    trailAttachments = {attachment0, attachment1}
end

local function removeEnergyTrail()
    if energyTrail then
        energyTrail:Destroy()
        energyTrail = nil
    end
    for _, attachment in ipairs(trailAttachments) do
        if attachment then attachment:Destroy() end
    end
    table.clear(trailAttachments)
end

--==================================================
-- SOUND SYSTEM
--==================================================

local SoundService = game:GetService("SoundService")
local oldSounds = SoundService:FindFirstChild("InvisV38Sounds")
if oldSounds then oldSounds:Destroy() end

local soundFolder = Instance.new("Folder")
soundFolder.Name = "InvisV38Sounds"
soundFolder.Parent = SoundService

local SOUND_IDS = {
    Activate = "130840290979991",
    Hum = "87407861133127",
    ReplayStart = "104594227753486",
    ReplayEnd = "123844681344865",
}

local function makeSound(name, assetId, volume, looped)
    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = "rbxassetid://" .. assetId
    sound.Volume = volume
    sound.Looped = looped or false
    sound.Parent = soundFolder
    return sound
end

local SFX = {
    Activate = makeSound("InvisActivate", SOUND_IDS.Activate, 1, false),
    Hum = makeSound("InvisHum", SOUND_IDS.Hum, 0.75, true),
    ReplayStart = makeSound("InvisInstant", SOUND_IDS.ReplayStart, 1, false),
    ReplayEnd = makeSound("InvisFinish", SOUND_IDS.ReplayEnd, 1, false),
}

local function playSFX(name)
    local sound = SFX[name]
    if not sound then return end
    pcall(function()
        sound:Stop()
        sound.TimePosition = 0
        sound:Play()
    end)
end

local function stopSFX(name)
    local sound = SFX[name]
    if not sound then return end
    pcall(function() sound:Stop() end)
end

--==================================================
-- TOGGLE
--==================================================

local function toggleInvis()
    invis_on = not invis_on
    if invis_on then
        btnInvis.Text = "INVIS: ON"
        btnInvis.BackgroundColor3 = Color3.fromRGB(0, 180, 100)
        status.Text = "INVIS ACTIVE"
        setInvisState(true)
        startEffects("RECORD")
        createEnergyTrail()
        playSFX("Activate")
        SFX.Hum:Play()
        -- afterimage loop
        if afterimageLoop then afterimageLoop:Disconnect() end
        afterimageLoop = RunService.Heartbeat:Connect(function()
            if not invis_on then return end
            createAfterimage()
        end)
    else
        btnInvis.Text = "INVIS: OFF"
        btnInvis.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
        status.Text = "READY"
        setInvisState(false)
        stopEffects()
        removeEnergyTrail()
        stopSFX("Hum")
        playSFX("ReplayEnd")
        if afterimageLoop then afterimageLoop:Disconnect(); afterimageLoop = nil end
    end
end

btnInvis.MouseButton1Click:Connect(toggleInvis)

-- Expand slider
arrowInvis.MouseButton1Click:Connect(function()
    invis_expanded = not invis_expanded
    if invis_expanded then
        arrowInvis.Text = "^"
        btnInvis:TweenSize(UDim2.new(1, -30, 0, 60), "Out", "Quad", 0.3, true)
        invisSliderC.Visible = true
    else
        arrowInvis.Text = "V"
        btnInvis:TweenSize(UDim2.new(1, -30, 0, 30), "Out", "Quad", 0.3, true)
        invisSliderC.Visible = false
    end
end)

local function setInvisScale(input)
    local p = math.clamp((input.Position.X - invisSliderBg.AbsolutePosition.X) / invisSliderBg.AbsoluteSize.X, 0, 1)
    invisSliderFill.Size = UDim2.new(p, 0, 1, 0)
    invisOffset = math.floor((p * (MAX_OFFSET * 2)) - MAX_OFFSET)
    invisValText.Text = "OFFSET: " .. invisOffset
end

invisSliderTrig.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragInvis = true
        setInvisScale(i)
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragInvis and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
        setInvisScale(i)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        if dragInvis then
            dragInvis = false
            if invis_on then setInvisState(true) end
        end
    end
end)

--==================================================
-- KEYBIND
--==================================================

local function keyName()
    if not keybind then return "NONE" end
    return string.upper(keybind.Name)
end

local function updateKeybindUi()
    keyLabel.Text = "KEYBIND: " .. keyName()
    bindButton.Text = binding and "PRESS A KEY..." or "BIND KEY"
end

bindButton.MouseButton1Click:Connect(function()
    if binding then return end
    binding = true
    updateKeybindUi()
    status.Text = "PRESS A KEY"
end)

unbindButton.MouseButton1Click:Connect(function()
    binding = false
    keybind = nil
    updateKeybindUi()
    status.Text = "KEY UNBOUND"
end)

--==================================================
-- INPUT
--==================================================

UIS.InputBegan:Connect(function(input, processed)
    -- Capturing the next key press as the activation key
    if binding then
        if processed then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        if input.KeyCode == Enum.KeyCode.RightAlt then
            status.Text = "RIGHT ALT IS RESERVED"
            return
        end
        keybind = input.KeyCode
        binding = false
        updateKeybindUi()
        status.Text = "KEY BOUND"
        return
    end

    -- Right Alt hides / shows the UI
    if input.KeyCode == Enum.KeyCode.RightAlt then
        if processed then return end
        gui.Enabled = not gui.Enabled
        return
    end

    -- Bound key triggers invis toggle
    if keybind and input.KeyCode == keybind then
        if processed and not invis_on then return end
        toggleInvis()
    end
end)

-- Reset on death
local function resetInvis()
    if invis_on then
        invis_on = false
        pcall(function()
            btnInvis.Text = "INVIS: OFF"
            btnInvis.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
            status.Text = "READY"
            for _, o in pairs(workspace:GetChildren()) do
                if o.Name == "invischair" then
                    pcall(function() o:Destroy() end)
                end
            end
            stopEffects()
            removeEnergyTrail()
            stopSFX("Hum")
            if afterimageLoop then afterimageLoop:Disconnect(); afterimageLoop = nil end
        end)
    end
end

if Player.Character and Player.Character:FindFirstChild("Humanoid") then
    Player.Character.Humanoid.Died:Connect(resetInvis)
end
Player.CharacterAdded:Connect(function(char)
    resetInvis()
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then hum.Died:Connect(resetInvis) end
    task.wait(0.5)
    getCharacter()
end)

print("INVIS + SANDEVISTAN LOADED")
print("RIGHT ALT = HIDE UI")
