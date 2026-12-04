--[[
	NPC ESP (highlight only) + Instant Interact + Noclip + CFrame Move

	Executor script. Paste into your executor and execute.

	Menu (centered, draggable, minimize with the "–" button):
	  - NPC ESP          : red Highlight through walls on NPCs
	  - Instant Interact : every ProximityPrompt is forced to HoldDuration 0,
	                       so pressing E interacts immediately
	  - Noclip           : walk through walls and props
	  - CFrame Move      : fly with WASD, Space up, Left Ctrl down

	Every feature has a key chip on the right of its button: left-click the chip
	and press a key to bind it, right-click the button (or its chip) to unbind.
	No feature is bound by default. Right Alt hides/shows the whole menu.

	CFrame Move stays level: WASD follows the camera but ignores its pitch, so
	looking up or down never lifts or sinks you. Set the speed in the box at the
	bottom of the menu.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer

local CONFIG = {
	UiToggleKey = Enum.KeyCode.RightAlt,

	MaxDistance = 1500,

	HighlightFill = Color3.fromRGB(255, 64, 64),
	HighlightOutline = Color3.fromRGB(255, 190, 190),
	HighlightFillTransparency = 0.65,
	HighlightOutlineTransparency = 0.15,

	MoveSpeed = 20, -- studs per second, editable in the menu
}

local state = {
	esp = true,
	instantInteract = true,
	noclip = false,
	cframeMove = false,
	cframeSpeed = CONFIG.MoveSpeed,
}

--------------------------------------------------------------------------------
-- helpers
--------------------------------------------------------------------------------

local function notify(text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "NPC ESP",
			Text = text,
			Duration = 2,
		})
	end)
end

local applyAllPrompts -- defined with instant interact below
local getModelPosition -- defined with the per-frame update below

local function isPlayerCharacter(model)
	return model == LocalPlayer.Character or Players:GetPlayerFromCharacter(model) ~= nil
end

-- Returns the Humanoid when the model is a trackable NPC, otherwise nil.
local function isNpc(model)
	if not model or not model:IsA("Model") or isPlayerCharacter(model) then
		return nil
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end

	local lower = model.Name:lower()
	if model:GetAttribute("RangeDummy") or lower:find("dummy", 1, true) then
		return nil
	end
	if lower:find("corpse", 1, true) then
		return nil
	end

	local corpses = workspace:FindFirstChild("Corpses")
	if corpses and model:IsDescendantOf(corpses) then
		return nil
	end

	if humanoid.Health <= 0 then
		return nil
	end

	return humanoid
end

--------------------------------------------------------------------------------
-- highlight ESP
--------------------------------------------------------------------------------

local tracked = {}

local function destroyEntry(model)
	local entry = tracked[model]
	if not entry then
		return
	end
	if entry.highlight then
		entry.highlight:Destroy()
	end
	tracked[model] = nil
end

local function addEsp(model)
	if tracked[model] then
		return
	end

	local humanoid = isNpc(model)
	if not humanoid then
		return
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "NPC_ESP_Highlight"
	highlight.FillColor = CONFIG.HighlightFill
	highlight.FillTransparency = CONFIG.HighlightFillTransparency
	highlight.OutlineColor = CONFIG.HighlightOutline
	highlight.OutlineTransparency = CONFIG.HighlightOutlineTransparency
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = model

	tracked[model] = {
		highlight = highlight,
		humanoid = humanoid,
	}
end

local function clearEsp()
	for model in pairs(tracked) do
		destroyEntry(model)
	end
end

--------------------------------------------------------------------------------
-- humanoid registry (used by aim assist)
--------------------------------------------------------------------------------

local humanoids = {}

local function registerHumanoid(model)
	if not model or not model:IsA("Model") or model == LocalPlayer.Character then
		return
	end
	if humanoids[model] then
		return
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	humanoids[model] = { humanoid = humanoid }
end

local function consider(model)
	if not model or not model:IsA("Model") then
		return
	end
	registerHumanoid(model)
	if state.esp then
		addEsp(model)
	end
end

local function scan()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("Model") then
			consider(descendant)
		end
	end
	applyAllPrompts()
end

--------------------------------------------------------------------------------
-- instant interact (ProximityPrompts)
--------------------------------------------------------------------------------

local hookedPrompts = {}

local function applyPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") then
		return
	end

	if state.instantInteract and prompt.HoldDuration ~= 0 then
		prompt.HoldDuration = 0
	end

	if not hookedPrompts[prompt] then
		hookedPrompts[prompt] = true
		prompt:GetPropertyChangedSignal("HoldDuration"):Connect(function()
			if state.instantInteract and prompt.HoldDuration ~= 0 then
				prompt.HoldDuration = 0
			end
		end)
		prompt.Destroying:Connect(function()
			hookedPrompts[prompt] = nil
		end)
	end
end

function applyAllPrompts()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") then
			applyPrompt(descendant)
		end
	end
end

--------------------------------------------------------------------------------
-- noclip
--------------------------------------------------------------------------------

local originalCollide = setmetatable({}, { __mode = "k" })

-- Runs every frame while enabled, and once more on disable to put CanCollide back.
local function applyNoclip()
	local character = LocalPlayer.Character
	if not character then
		return
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			if state.noclip then
				if originalCollide[descendant] == nil then
					originalCollide[descendant] = descendant.CanCollide
				end
				descendant.CanCollide = false
			elseif originalCollide[descendant] ~= nil then
				descendant.CanCollide = originalCollide[descendant]
				originalCollide[descendant] = nil
			end
		end
	end
end

--------------------------------------------------------------------------------
-- cframe movement
--------------------------------------------------------------------------------

-- Drops the vertical part of a camera vector, so it points level.
local function flatten(vector)
	local horizontal = Vector3.new(vector.X, 0, vector.Z)
	if horizontal.Magnitude < 0.001 then
		return Vector3.zero
	end
	return horizontal.Unit
end

local function updateMovement(dt)
	if not state.cframeMove then
		return
	end

	local character = LocalPlayer.Character
	local part = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
	if not (part and part:IsA("BasePart")) then
		return
	end

	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	-- flattened so looking up or down never lifts or sinks the character
	local look = flatten(camera.CFrame.LookVector)
	local right = flatten(camera.CFrame.RightVector)

	local direction = Vector3.new(0, 0, 0)
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		direction = direction + look
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		direction = direction - look
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		direction = direction + right
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		direction = direction - right
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		direction = direction + Vector3.yAxis
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
		direction = direction - Vector3.yAxis
	end

	if direction.Magnitude > 0 then
		direction = direction.Unit
	end

	part.AssemblyLinearVelocity = Vector3.zero
	part.CFrame = part.CFrame + direction * state.cframeSpeed * math.clamp(dt, 0, 0.1)
end

--------------------------------------------------------------------------------
-- per-frame update
--------------------------------------------------------------------------------

function getModelPosition(model)
	local part = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if part then
		return part.Position
	end
	return model:GetPivot().Position
end

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	-- prune dead / removed entries
	for model, entry in pairs(tracked) do
		if not model.Parent or not entry.humanoid.Parent then
			destroyEntry(model)
		else
			local distance = (camera.CFrame.Position - getModelPosition(model)).Magnitude
			entry.highlight.Enabled = entry.humanoid.Health > 0 and distance <= CONFIG.MaxDistance
		end
	end

	for model in pairs(humanoids) do
		if not model.Parent then
			humanoids[model] = nil
		end
	end

	updateMovement(dt)

	if state.noclip then
		applyNoclip()
	end
end)

--------------------------------------------------------------------------------
-- GUI
--------------------------------------------------------------------------------

local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "NPC_ESP_Menu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100

if gethui then
	local ok = pcall(function()
		gui.Parent = gethui()
	end)
	if not ok then
		gui.Parent = playerGui
	end
else
	gui.Parent = playerGui
end

local MENU_EXPANDED = UDim2.fromOffset(190, 214)
local MENU_MINIMIZED = UDim2.fromOffset(190, 30)

local frame = Instance.new("Frame")
frame.Name = "Menu"
frame.Size = MENU_EXPANDED
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui

local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 8)
frameCorner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -48, 0, 26)
title.Position = UDim2.fromOffset(8, 2)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(240, 240, 245)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "NPC ESP"
title.Parent = frame

local minimizeButton = Instance.new("TextButton")
minimizeButton.Name = "Minimize"
minimizeButton.Size = UDim2.fromOffset(22, 22)
minimizeButton.Position = UDim2.new(1, -28, 0, 4)
minimizeButton.BackgroundTransparency = 1
minimizeButton.Font = Enum.Font.GothamBold
minimizeButton.TextSize = 16
minimizeButton.TextColor3 = Color3.fromRGB(210, 210, 220)
minimizeButton.Text = "-"
minimizeButton.Parent = frame

local dragging = false
local dragStart = nil
local startPos = nil

frame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
	then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging or not dragStart then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
	then
		local delta = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

local refreshButtons -- forward declaration

-- Keybinds: one per feature. The chip on the right of a button shows its key.
local bindEntries = {}
local listeningFor = nil

local keyAliases = {
	LeftControl = "LCtrl",
	RightControl = "RCtrl",
	LeftShift = "LShift",
	RightShift = "RShift",
	LeftAlt = "LAlt",
	RightAlt = "RAlt",
	Comma = ",",
	Period = ".",
	Semicolon = ";",
	Slash = "/",
	Tab = "Tab",
}

local function keyLabel(keyCode)
	if not keyCode then
		return "-"
	end
	local name = keyCode.Name
	if keyAliases[name] then
		return keyAliases[name]
	end
	if #name > 5 then
		return name:sub(1, 5)
	end
	return name
end

local function redrawBinds()
	for _, entry in pairs(bindEntries) do
		if listeningFor == entry then
			entry.chip.Text = "..."
			entry.chip.BackgroundColor3 = Color3.fromRGB(126, 94, 40)
		else
			entry.chip.Text = keyLabel(entry.key)
			entry.chip.BackgroundColor3 = entry.key
					and Color3.fromRGB(58, 58, 72)
				or Color3.fromRGB(42, 42, 52)
		end
	end
end

local function clearBind(entry)
	entry.key = nil
	if listeningFor == entry then
		listeningFor = nil
	end
	redrawBinds()
end

local function makeToggle(id, text, order, onClick)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -16, 0, 30)
	button.Position = UDim2.new(0, 8, 0, 32 + (order - 1) * 36)
	button.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamSemibold
	button.TextSize = 12
	button.TextColor3 = Color3.fromRGB(232, 232, 238)
	button.Text = text
	button.Parent = frame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button

	-- key chip: click to bind, right-click to unbind
	local chip = Instance.new("TextButton")
	chip.Name = "Keybind"
	chip.Size = UDim2.fromOffset(28, 16)
	chip.Position = UDim2.new(1, -34, 0.5, -8)
	chip.BackgroundColor3 = Color3.fromRGB(42, 42, 52)
	chip.BorderSizePixel = 0
	chip.AutoButtonColor = false
	chip.Font = Enum.Font.GothamBold
	chip.TextSize = 10
	chip.TextColor3 = Color3.fromRGB(232, 232, 238)
	chip.Text = "-"
	chip.ZIndex = 2
	chip.Parent = button

	local chipCorner = Instance.new("UICorner")
	chipCorner.CornerRadius = UDim.new(0, 4)
	chipCorner.Parent = chip

	local entry = { chip = chip, toggle = onClick }
	bindEntries[id] = entry

	chip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			listeningFor = entry
			redrawBinds()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			clearBind(entry)
		end
	end)

	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			clearBind(entry)
		end
	end)

	button.MouseButton1Click:Connect(function()
		onClick()
		refreshButtons()
	end)

	return button
end

local buttons = {}

local espButton = makeToggle("esp", "NPC ESP", 1, function()
	state.esp = not state.esp
	if state.esp then
		scan()
		notify("ESP enabled")
	else
		clearEsp()
		notify("ESP disabled")
	end
end)
buttons[#buttons + 1] = espButton

local interactButton = makeToggle("interact", "Instant Interact", 2, function()
	state.instantInteract = not state.instantInteract
	if state.instantInteract then
		applyAllPrompts()
		notify("Instant Interact enabled")
	else
		notify("Instant Interact disabled")
	end
end)
buttons[#buttons + 1] = interactButton

local noclipButton = makeToggle("noclip", "Noclip", 3, function()
	state.noclip = not state.noclip
	if not state.noclip then
		applyNoclip()
	end
	notify(state.noclip and "Noclip enabled" or "Noclip disabled")
end)
buttons[#buttons + 1] = noclipButton

local moveButton = makeToggle("move", "CFrame Move", 4, function()
	state.cframeMove = not state.cframeMove
	notify(state.cframeMove and "CFrame Move enabled" or "CFrame Move disabled")
end)
buttons[#buttons + 1] = moveButton

local speedRow = Instance.new("Frame")
speedRow.Name = "SpeedRow"
speedRow.Size = UDim2.new(1, -16, 0, 30)
speedRow.Position = UDim2.new(0, 8, 0, 176)
speedRow.BackgroundTransparency = 1
speedRow.Parent = frame

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.fromOffset(50, 30)
speedLabel.BackgroundTransparency = 1
speedLabel.Font = Enum.Font.GothamSemibold
speedLabel.TextSize = 13
speedLabel.TextColor3 = Color3.fromRGB(232, 232, 238)
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Text = "Speed"
speedLabel.Parent = speedRow

local speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.new(1, -54, 1, 0)
speedBox.Position = UDim2.fromOffset(54, 0)
speedBox.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
speedBox.BorderSizePixel = 0
speedBox.ClearTextOnFocus = false
speedBox.Font = Enum.Font.GothamSemibold
speedBox.TextSize = 13
speedBox.TextColor3 = Color3.fromRGB(232, 232, 238)
speedBox.Text = tostring(state.cframeSpeed)
speedBox.PlaceholderText = "20"
speedBox.Parent = speedRow

local speedCorner = Instance.new("UICorner")
speedCorner.CornerRadius = UDim.new(0, 6)
speedCorner.Parent = speedBox

speedBox.FocusLost:Connect(function()
	local value = tonumber(speedBox.Text)
	if value then
		state.cframeSpeed = math.clamp(value, 1, 1000)
	end
	speedBox.Text = tostring(state.cframeSpeed)
end)

function refreshButtons()
	espButton.BackgroundColor3 = state.esp and Color3.fromRGB(52, 120, 72) or Color3.fromRGB(40, 40, 50)

	interactButton.BackgroundColor3 = state.instantInteract
			and Color3.fromRGB(52, 120, 72)
		or Color3.fromRGB(40, 40, 50)

	noclipButton.BackgroundColor3 = state.noclip and Color3.fromRGB(52, 120, 72) or Color3.fromRGB(40, 40, 50)

	moveButton.BackgroundColor3 = state.cframeMove and Color3.fromRGB(52, 120, 72) or Color3.fromRGB(40, 40, 50)
end

refreshButtons()
redrawBinds()

local minimized = false

minimizeButton.MouseButton1Click:Connect(function()
	minimized = not minimized

	frame.Size = minimized and MENU_MINIMIZED or MENU_EXPANDED
	minimizeButton.Text = minimized and "+" or "-"
	title.Text = minimized and "NPC ESP  (click + to expand)" or "NPC ESP"

	for _, button in ipairs(buttons) do
		button.Visible = not minimized
	end
	speedRow.Visible = not minimized
end)

--------------------------------------------------------------------------------
-- wiring
--------------------------------------------------------------------------------

scan()

workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") then
		applyPrompt(descendant)
		return
	end

	local model
	if descendant:IsA("Model") then
		model = descendant
	else
		model = descendant:FindFirstAncestorOfClass("Model")
	end
	if model then
		consider(model)
	end
end)

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(1)
	scan()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	-- a key press while a chip is listening becomes that feature's bind
	if listeningFor then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local entry = listeningFor
			listeningFor = nil
			if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown then
				-- one key can only belong to one feature
				for _, other in pairs(bindEntries) do
					if other ~= entry and other.key == input.KeyCode then
						other.key = nil
					end
				end
				entry.key = input.KeyCode
			end
			redrawBinds()
		end
		return
	end

	if input.KeyCode == CONFIG.UiToggleKey then
		gui.Enabled = not gui.Enabled
		return
	end

	if gameProcessed then
		return
	end

	for _, entry in pairs(bindEntries) do
		if entry.key and entry.key == input.KeyCode then
			entry.toggle()
			refreshButtons()
			return
		end
	end
end)

notify("Loaded - " .. CONFIG.UiToggleKey.Name .. " toggles the menu")
