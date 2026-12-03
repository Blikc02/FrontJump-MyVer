-- Click to Teleport Script (Roblox)
-- Universal click-to-teleport: press the toggle button, then click anywhere
-- in the world to teleport your character to that spot.
--
-- Usage: paste into a LocalScript inside StarterPlayerScripts (or a tool).
-- Works in most Roblox games. Toggle with the on-screen button or the bound key.
-- Bind/unbind the toggle key: click the blue "Bind" button then press a key,
-- or right-click it to unbind.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- ===== Config =====
local DEFAULT_TOGGLE_KEY = Enum.KeyCode.T
local BUTTON_POSITION = UDim2.new(0.02, 0, 0.5, 0)

-- ===== State =====
local stickyEnabled = false   -- toggled by the on-screen button
local keyHeld = false         -- true while the bound key is held down
local toggleKey = DEFAULT_TOGGLE_KEY
local binding = false -- true while waiting for a new key press
local uiVisible = true -- toggled by Right Alt

local function effectiveEnabled()
	return stickyEnabled or keyHeld
end

-- ===== GUI =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ClickToTP"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 170, 0, 75)
frame.Position = BUTTON_POSITION
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.Text = "Click Teleport"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = frame

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0.85, 0, 0, 26)
toggleBtn.Position = UDim2.new(0.075, 0, 0.42, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
toggleBtn.Text = "TP: OFF"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.BorderSizePixel = 0
toggleBtn.Parent = frame

local bindBtn = Instance.new("TextButton")
bindBtn.Size = UDim2.new(0.85, 0, 0, 22)
bindBtn.Position = UDim2.new(0.075, 0, 0.72, 0)
bindBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 180)
bindBtn.Text = "Bind: " .. toggleKey.Name
bindBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
bindBtn.Font = Enum.Font.Gotham
bindBtn.TextSize = 12
bindBtn.BorderSizePixel = 0
bindBtn.Parent = frame

local bindCorner = Instance.new("UICorner")
bindCorner.CornerRadius = UDim.new(0, 5)
bindCorner.Parent = bindBtn

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 6)
btnCorner.Parent = toggleBtn

-- ===== Helpers =====
local function refreshEnabled()
	local on = effectiveEnabled()
	if on then
		toggleBtn.Text = "TP: ON"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 80)
	else
		toggleBtn.Text = "TP: OFF"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	end
end

local function unbindKey()
	toggleKey = nil
	bindBtn.Text = "Bind: (none)"
	print("[ClickToTP] Key unbound.")
end

local function bindKey(keyCode)
	if keyCode == Enum.KeyCode.Unknown then return end
	toggleKey = keyCode
	bindBtn.Text = "Bind: " .. keyCode.Name
	binding = false
	print("[ClickToTP] Bound toggle to " .. keyCode.Name)
end

local function teleportTo(pos)
	local character = player.Character
	if not character then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- Avoid teleporting inside walls by raycasting downward for ground
	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = { character }
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local result = workspace:Raycast(pos + Vector3.new(0, 5, 0), Vector3.new(0, -20, 0), rayParams)
	local target = result and result.Position or pos
	hrp.CFrame = CFrame.new(target + Vector3.new(0, 3, 0))
end

-- ===== Input =====
toggleBtn.MouseButton1Click:Connect(function()
	stickyEnabled = not stickyEnabled
	refreshEnabled()
end)

-- Click "Bind" then press any key to rebind; right-click to unbind.
bindBtn.MouseButton1Click:Connect(function()
	binding = true
	bindBtn.Text = "Press a key..."
	bindBtn.BackgroundColor3 = Color3.fromRGB(220, 180, 40)
end)

bindBtn.MouseButton2Click:Connect(function()
	unbindKey()
	bindBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 180)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed and not binding then return end
	if binding then
		if input.KeyCode ~= Enum.KeyCode.Unknown then
			bindKey(input.KeyCode)
			bindBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 180)
		end
		return
	end
	-- Right Alt toggles the UI visibility
	if input.KeyCode == Enum.KeyCode.RightAlt then
		uiVisible = not uiVisible
		screenGui.Enabled = uiVisible
		return
	end
	if toggleKey and input.KeyCode == toggleKey then
		keyHeld = true
		refreshEnabled()
	end
end)

UserInputService.InputEnded:Connect(function(input, gameProcessed)
	if binding then return end
	if toggleKey and input.KeyCode == toggleKey then
		keyHeld = false
		refreshEnabled()
	end
end)

mouse.Button1Down:Connect(function()
	if not effectiveEnabled() then return end
	-- Only teleport when clicking on a valid part in the world
	if not mouse.Target then return end
	teleportTo(mouse.Hit.Position)
end)

-- ===== Init =====
refreshEnabled()
print("[ClickToTP] Loaded. Hold the bound key (or toggle the button) to enable TP, then click to teleport.")
