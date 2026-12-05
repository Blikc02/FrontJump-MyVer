--// SANDEVISTAN CAMERA REPLAY V3.8
--// BIND KEY = Set your Record / Replay key (UNBIND = remove it)
--// WASD = Camera movement | SPACE = Jump | SHIFT = Sprint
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
local CAMERA_SPEED = 55
local CAMERA_BOOST = 3
local MOUSE_SENSITIVITY = 0.0060
local JUMP_HEIGHT = 20
local JUMP_DURATION = 1
local RECORD_INTERVAL = 1/30
local PLAYBACK_SPEED = 1000

-- EFFECT SETTINGS
local AFTERIMAGE_INTERVAL = 0.00001
local AFTERIMAGE_LIFETIME = 0.1
local AFTERIMAGE_TRANSPARENCY = 0.25
local RECORD_BLUR = 3
local REPLAY_BLUR = 8

-- TRAIL SETTINGS
local TRAIL_LIFETIME = 0.45
local TRAIL_WIDTH = 1.5

-- STATE
local recording = false
local playing = false
local busy = false
local path = {}
local recordConnection

local character, humanoid, root
local camera = workspace.CurrentCamera
local controls
local saved = {}

local camPosition
local yaw = 0
local pitch = 0
local jumpOffset = 0
local jumpStart = nil
local jumpCooldown = false

-- EFFECT STATE
local effectsActive = false
local effectObjects = {}
local effectConnection
local effectGui
local flashFrame
local speedLines = {}
local energyTrail
local trailAttachments = {}

local function getCharacter()
    character = Player.Character or Player.CharacterAdded:Wait()
    humanoid = character:WaitForChild("Humanoid")
    root = character:WaitForChild("HumanoidRootPart")
    camera = workspace.CurrentCamera
end

getCharacter()

pcall(function()
    local playerModule = require(
        Player.PlayerScripts:WaitForChild("PlayerModule")
    )
    controls = playerModule:GetControls()
end)

--==================================================
-- GUI
--==================================================

local gui = Instance.new("ScreenGui")
gui.Name = "SandevistanCameraReplay"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(260, 320)
frame.Position = UDim2.new(0.5, -130, 0.5, -160)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 35)
title.BackgroundTransparency = 1
title.Text = "SANDEVISTAN REPLAY"
title.TextColor3 = Color3.fromRGB(0, 200, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Parent = frame

local status = Instance.new("TextLabel")
status.Position = UDim2.fromOffset(10, 40)
status.Size = UDim2.new(1, -20, 0, 25)
status.BackgroundTransparency = 1
status.Text = "READY"
status.TextColor3 = Color3.new(1,1,1)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.Parent = frame

local toggle = Instance.new("TextButton")
toggle.Position = UDim2.fromOffset(15, 72)
toggle.Size = UDim2.new(1, -30, 0, 35)
toggle.BackgroundColor3 = Color3.fromRGB(0, 130, 190)
toggle.Text = "ACTIVATE"
toggle.TextColor3 = Color3.new(1,1,1)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 13
toggle.Parent = frame

local speedLabel = Instance.new("TextLabel")
speedLabel.Position = UDim2.fromOffset(15, 112)
speedLabel.Size = UDim2.new(1, -30, 0, 20)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "PLAYBACK SPEED"
speedLabel.TextColor3 = Color3.new(1,1,1)
speedLabel.Font = Enum.Font.Gotham
speedLabel.TextSize = 11
speedLabel.Parent = frame

local speedBox = Instance.new("TextBox")
speedBox.Position = UDim2.fromOffset(15, 137)
speedBox.Size = UDim2.new(1, -30, 0, 25)
speedBox.BackgroundColor3 = Color3.fromRGB(35,35,45)
speedBox.Text = "1000"
speedBox.TextColor3 = Color3.new(1,1,1)
speedBox.Font = Enum.Font.Gotham
speedBox.TextSize = 12
speedBox.Parent = frame

local keyLabel = Instance.new("TextLabel")
keyLabel.Position = UDim2.fromOffset(15, 170)
keyLabel.Size = UDim2.new(1, -30, 0, 20)
keyLabel.BackgroundTransparency = 1
keyLabel.Text = "KEYBIND: NONE"
keyLabel.TextColor3 = Color3.new(1,1,1)
keyLabel.Font = Enum.Font.Gotham
keyLabel.TextSize = 11
keyLabel.Parent = frame

local bindButton = Instance.new("TextButton")
bindButton.Position = UDim2.fromOffset(15, 194)
bindButton.Size = UDim2.new(0.5, -20, 0, 28)
bindButton.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
bindButton.Text = "BIND KEY"
bindButton.TextColor3 = Color3.fromRGB(120, 220, 255)
bindButton.Font = Enum.Font.GothamBold
bindButton.TextSize = 11
bindButton.Parent = frame

local unbindButton = Instance.new("TextButton")
unbindButton.Position = UDim2.new(0.5, 5, 0, 194)
unbindButton.Size = UDim2.new(0.5, -20, 0, 28)
unbindButton.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
unbindButton.Text = "UNBIND"
unbindButton.TextColor3 = Color3.fromRGB(255, 120, 120)
unbindButton.Font = Enum.Font.GothamBold
unbindButton.TextSize = 11
unbindButton.Parent = frame

local hintLabel = Instance.new("TextLabel")
hintLabel.Position = UDim2.fromOffset(15, 232)
hintLabel.Size = UDim2.new(1, -30, 0, 40)
hintLabel.BackgroundTransparency = 1
hintLabel.Text = "NO HEAT LIMIT\n[RIGHT ALT] HIDE UI"
hintLabel.TextColor3 = Color3.fromRGB(130, 200, 230)
hintLabel.Font = Enum.Font.Gotham
hintLabel.TextSize = 11
hintLabel.TextWrapped = true
hintLabel.Parent = frame

speedBox.FocusLost:Connect(function()
    local value = tonumber(speedBox.Text)
    if value and value > 0 and value < math.huge then
        PLAYBACK_SPEED = value
    end
    speedBox.Text = tostring(PLAYBACK_SPEED)
end)

local function setStatus(value)
    status.Text = value
end

--==================================================
-- SCREEN EFFECTS
--==================================================

local function createSpeedLines()
    speedLines = {}

    for i = 1, 22 do
        local line = Instance.new("Frame")
        line.Name = "SpeedLine"
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.Size = UDim2.fromOffset(
            math.random(35, 100),
            math.random(1, 3)
        )
        line.Position = UDim2.new(
            math.random(0, 100) / 100,
            0,
            math.random(0, 100) / 100,
            0
        )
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

    TweenService:Create(
        flashFrame,
        TweenInfo.new(0.4, Enum.EasingStyle.Quad),
        {BackgroundTransparency = 1}
    ):Play()
end

local function startEffects(mode)
    if effectsActive then return end
    effectsActive = true

    effectGui = Instance.new("ScreenGui")
    effectGui.Name = "SandevistanVisualEffects"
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
    blur.Name = "SandevistanBlur"
    blur.Size = mode == "REPLAY" and REPLAY_BLUR or RECORD_BLUR
    blur.Parent = Lighting
    table.insert(effectObjects, blur)

    local color = Instance.new("ColorCorrectionEffect")
    color.Name = "SandevistanColor"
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
-- RAINBOW CHARACTER AFTERIMAGES
--==================================================

local function createAfterimage()
    if not character or not character.Parent then return end

    local oldArchivable = character.Archivable
    character.Archivable = true

    local success, ghost = pcall(function()
        return character:Clone()
    end)

    character.Archivable = oldArchivable
    if not success or not ghost then return end

    ghost.Name = "SandevistanAfterimage"
    local hue = math.random()

    for _, object in ipairs(ghost:GetDescendants()) do
        if object:IsA("Script")
            or object:IsA("LocalScript")
            or object:IsA("Humanoid")
            or object:IsA("Animator") then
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
    pcall(function()
        ghost:PivotTo(character:GetPivot())
    end)
    Debris:AddItem(ghost, AFTERIMAGE_LIFETIME)
end

--==================================================
-- ENERGY TRAIL
--==================================================

local function createEnergyTrail()
    if not root or energyTrail then return end

    local attachment0 = Instance.new("Attachment")
    attachment0.Name = "SandevistanTrailTop"
    attachment0.Position = Vector3.new(0, 1.5, 0)
    attachment0.Parent = root

    local attachment1 = Instance.new("Attachment")
    attachment1.Name = "SandevistanTrailBottom"
    attachment1.Position = Vector3.new(0, -1.5, 0)
    attachment1.Parent = root

    local trail = Instance.new("Trail")
    trail.Name = "SandevistanEnergyTrail"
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
-- CAMERA AND MOUSE RESTORATION
--==================================================

local function saveView()
    camera = workspace.CurrentCamera
    saved.cameraType = camera.CameraType
    saved.cameraSubject = camera.CameraSubject
    saved.mouseBehavior = UIS.MouseBehavior
    saved.mouseIconEnabled = UIS.MouseIconEnabled
end

local function restoreControls()
    if controls then
        pcall(function() controls:Enable() end)
    end

    camera = workspace.CurrentCamera
    if camera then
        camera.CameraSubject = saved.cameraSubject or humanoid
        camera.CameraType = saved.cameraType or Enum.CameraType.Custom
    end

    UIS.MouseBehavior = saved.mouseBehavior or Enum.MouseBehavior.Default
    UIS.MouseIconEnabled = saved.mouseIconEnabled ~= false
end

local function restoreCharacter()
    if not root or not humanoid then return end

    root.Anchored = saved.anchored or false
    humanoid.AutoRotate = saved.autoRotate ~= false
    humanoid.WalkSpeed = saved.walkSpeed or 16
    humanoid.JumpPower = saved.jumpPower or 50
    humanoid.JumpHeight = saved.jumpHeight or 7.2
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end

--==================================================
-- RECORD
--==================================================

local function startRecording()
    if busy then return end
    getCharacter()

    busy = true
    recording = true
    path = {}

    saveView()

    saved.anchored = root.Anchored
    saved.autoRotate = humanoid.AutoRotate
    saved.walkSpeed = humanoid.WalkSpeed
    saved.jumpPower = humanoid.JumpPower
    saved.jumpHeight = humanoid.JumpHeight

    root.Anchored = true
    humanoid.AutoRotate = false

    if controls then
        pcall(function() controls:Disable() end)
    end

    camPosition = root.Position + Vector3.new(0, 2.5, 0)

    local look = root.CFrame.LookVector
    yaw = math.atan2(-look.X, -look.Z)
    pitch = 0
    jumpOffset = 0
    jumpStart = nil
    jumpCooldown = false

    camera.CameraType = Enum.CameraType.Scriptable
    camera.CFrame = CFrame.new(camPosition) * CFrame.Angles(0, yaw, 0)

    UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
    UIS.MouseIconEnabled = false

    startEffects("RECORD")

    local accumulator = 0
    table.insert(path, camera.CFrame)

    setStatus("RECORDING")
    toggle.Text = "STOP / REPLAY"
    toggle.BackgroundColor3 = Color3.fromRGB(0, 150, 200)

    recordConnection = RunService.RenderStepped:Connect(function(dt)
        if not recording then return end

        local delta = UIS:GetMouseDelta()
        yaw = yaw - delta.X * MOUSE_SENSITIVITY
        pitch = math.clamp(
            pitch - delta.Y * MOUSE_SENSITIVITY,
            -math.rad(85),
            math.rad(85)
        )

        local rotation =
            CFrame.Angles(0, yaw, 0) *
            CFrame.Angles(pitch, 0, 0)

        local x, z = 0, 0
        if UIS:IsKeyDown(Enum.KeyCode.A) then x -= 1 end
        if UIS:IsKeyDown(Enum.KeyCode.D) then x += 1 end
        if UIS:IsKeyDown(Enum.KeyCode.W) then z -= 1 end
        if UIS:IsKeyDown(Enum.KeyCode.S) then z += 1 end

        local movement = Vector3.new(x, 0, z)
        if movement.Magnitude > 0 then movement = movement.Unit end

        local speed = CAMERA_SPEED
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
            speed *= CAMERA_BOOST
        end

        camPosition +=
            CFrame.Angles(0, yaw, 0):VectorToWorldSpace(movement)
            * speed * dt

        if UIS:IsKeyDown(Enum.KeyCode.Space) and not jumpCooldown then
            jumpStart = os.clock()
            jumpCooldown = true
        end

        if jumpStart then
            local alpha = math.clamp(
                (os.clock() - jumpStart) / JUMP_DURATION,
                0, 1
            )
            jumpOffset = math.sin(alpha * math.pi) * JUMP_HEIGHT

            if alpha >= 1 then
                jumpOffset = 0
                jumpStart = nil
                task.delay(0.15, function()
                    jumpCooldown = false
                end)
            end
        end

        camera.CFrame =
            CFrame.new(camPosition + Vector3.new(0, jumpOffset, 0))
            * rotation

        accumulator += dt
        if accumulator >= RECORD_INTERVAL then
            accumulator = 0
            table.insert(path, camera.CFrame)
        end
    end)
end

--==================================================
-- REPLAY
--==================================================

local function stopRecording()
    if not recording then return end
    recording = false

    if recordConnection then
        recordConnection:Disconnect()
        recordConnection = nil
    end

    table.insert(path, camera.CFrame)

    if #path < 2 then
        stopEffects()
        removeEnergyTrail()
        restoreCharacter()
        restoreControls()
        busy = false
        setStatus("NOT ENOUGH DATA")
        toggle.Text = "ACTIVATE"
        toggle.BackgroundColor3 = Color3.fromRGB(0, 130, 190)
        return
    end

    playing = true
    setStatus("BLITZ MODE")
    toggle.Text = "REPLAYING..."
    toggle.BackgroundColor3 = Color3.fromRGB(0, 90, 220)

    stopEffects()
    startEffects("REPLAY")
    createEnergyTrail()

    root.Anchored = false
    humanoid.AutoRotate = false
    humanoid.WalkSpeed = 0
    humanoid.JumpPower = 0
    restoreControls()

    task.spawn(function()
        while playing do
            createAfterimage()
            task.wait(AFTERIMAGE_INTERVAL)
        end
    end)

    task.spawn(function()
        local success, err = pcall(function()
            local index = 1
            local segmentProgress = 0

            while playing and index < #path do
                local dt = RunService.Heartbeat:Wait()
                local first = path[index]
                local second = path[index + 1]

                local p1 = first.Position - Vector3.new(0, 2.5, 0)
                local p2 = second.Position - Vector3.new(0, 2.5, 0)
                local distance = (p2 - p1).Magnitude
                local duration = distance / PLAYBACK_SPEED

                if duration <= 0 then
                    index += 1
                else
                    segmentProgress += dt / duration

                    while segmentProgress >= 1 and index < #path do
                        segmentProgress -= 1
                        index += 1
                        if index >= #path then break end

                        first = path[index]
                        second = path[index + 1]
                        p1 = first.Position - Vector3.new(0, 2.5, 0)
                        p2 = second.Position - Vector3.new(0, 2.5, 0)
                        distance = (p2 - p1).Magnitude
                        duration = distance / PLAYBACK_SPEED

                        if duration <= 0 then duration = 0.0000001 end
                    end

                    if index < #path then
                        first = path[index]
                        second = path[index + 1]
                        p1 = first.Position - Vector3.new(0, 2.5, 0)
                        p2 = second.Position - Vector3.new(0, 2.5, 0)

                        local alpha = math.clamp(segmentProgress, 0, 1)
                        local direction = second.LookVector
                        direction = Vector3.new(direction.X, 0, direction.Z)

                        if direction.Magnitude < 0.001 then
                            direction = Vector3.new(0, 0, -1)
                        end

                        local position = p1:Lerp(p2, alpha)
                        root.CFrame = CFrame.lookAt(
                            position,
                            position + direction.Unit
                        )
                    end
                end
            end

            root.CFrame = CFrame.new(
                path[#path].Position - Vector3.new(0, 2.5, 0)
            )
        end)

        playing = false
        if not success then warn("Replay error:", err) end

        stopEffects()
        removeEnergyTrail()
        restoreCharacter()
        restoreControls()
        busy = false

        setStatus("READY")
        toggle.Text = "ACTIVATE"
        toggle.BackgroundColor3 = Color3.fromRGB(0, 130, 190)
    end)
end

--==================================================
-- INPUT
--==================================================

local function toggleReplay()
    if playing or (busy and not recording) then return end

    if recording then
        stopRecording()
    else
        startRecording()
    end
end

toggle.MouseButton1Click:Connect(toggleReplay)

--==================================================
-- KEYBIND (bind / unbind the record-replay key)
--==================================================

local keybind = nil
local binding = false

local function keyName()
    if not keybind then return "NONE" end
    return string.upper(keybind.Name)
end

local function updateKeybindUi()
    keyLabel.Text = "KEYBIND: " .. keyName()
    bindButton.Text = binding and "PRESS A KEY..." or "BIND KEY"
end

bindButton.MouseButton1Click:Connect(function()
    if playing or recording or busy then return end
    binding = true
    updateKeybindUi()
    setStatus("PRESS A KEY")
end)

unbindButton.MouseButton1Click:Connect(function()
    binding = false
    keybind = nil
    updateKeybindUi()
    setStatus("KEY UNBOUND")
end)

UIS.InputBegan:Connect(function(input, processed)
    -- Capturing the next key press as the activation key
    if binding then
        if processed then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        if input.KeyCode == Enum.KeyCode.RightAlt then
            setStatus("RIGHT ALT IS RESERVED")
            return
        end

        keybind = input.KeyCode
        binding = false
        updateKeybindUi()
        setStatus("KEY BOUND")
        return
    end

    -- Right Alt hides / shows the UI
    if input.KeyCode == Enum.KeyCode.RightAlt then
        if processed then return end
        gui.Enabled = not gui.Enabled
        return
    end

    -- Bound key triggers record / replay
    if keybind and input.KeyCode == keybind then
        if processed and not recording then return end
        toggleReplay()
    end
end)

--==================================================
-- SOUND SYSTEM V3.8
--==================================================

local SoundService = game:GetService("SoundService")

local oldSounds = SoundService:FindFirstChild("SandevistanV38Sounds")
if oldSounds then oldSounds:Destroy() end

local soundFolder = Instance.new("Folder")
soundFolder.Name = "SandevistanV38Sounds"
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
    Activate = makeSound("SandevistanActivate", SOUND_IDS.Activate, 1, false),
    Hum = makeSound("SandevistanHum", SOUND_IDS.Hum, 0.75, true),
    ReplayStart = makeSound("SandevistanInstant", SOUND_IDS.ReplayStart, 1, false),
    ReplayEnd = makeSound("SandevistanFinish", SOUND_IDS.ReplayEnd, 1, false),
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

    pcall(function()
        sound:Stop()
    end)
end

-- Detect changes in the existing systems.
local previousRecording = recording
local previousPlaying = playing

RunService.Heartbeat:Connect(function()
    -- Sandevistan activation and recording hum
    if recording and not previousRecording then
        playSFX("Activate")
        SFX.Hum:Play()
    elseif not recording and previousRecording then
        stopSFX("Hum")
    end

    -- Replay starts after recording finishes
    if playing and not previousPlaying then
        stopSFX("Hum")
        playSFX("ReplayStart")
    end

    -- Replay reaches the end of the recorded path
    if not playing and previousPlaying then
        stopSFX("Hum")
        playSFX("ReplayEnd")
    end

    previousRecording = recording
    previousPlaying = playing
end)

print("SANDEVISTAN V3.8 LOADED")
print("RAINBOW AFTERIMAGES ENABLED")
print("ENERGY TRAIL ENABLED")
print("VISUAL EFFECTS ENABLED")
print("SOUND EFFECTS ENABLED")
print("NO HEAT / LOCKOUT LIMIT")
print("BIND A KEY TO RECORD / REPLAY | RIGHT ALT = HIDE UI")
