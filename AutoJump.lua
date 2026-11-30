--!strict
-- Bhop.client.lua
-- Put this LocalScript in StarterPlayer > StarterPlayerScripts
-- Hold Space to auto-jump every time you land (bunny hop).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- How long after a jump before the script may jump again (seconds).
-- Keeps the script from spamming ChangeState while still feeling instant.
local JUMP_COOLDOWN = 0.05

local spaceHeld = false
local lastJumpAt = 0

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if input.KeyCode ~= Enum.KeyCode.Space then
		return
	end
	-- Ignore Space typed into chat or a text box.
	if gameProcessed then
		return
	end
	spaceHeld = true
end

local function onInputEnded(input: InputObject, gameProcessed: boolean)
	if input.KeyCode == Enum.KeyCode.Space then
		spaceHeld = false
	end
end

UserInputService.InputBegan:Connect(onInputBegan)
UserInputService.InputEnded:Connect(onInputEnded)

-- Reset the held state if the window loses focus while Space is down,
-- otherwise the script would keep jumping after you tab back in.
UserInputService.WindowFocusReleased:Connect(function()
	spaceHeld = false
end)

local function getHumanoid(): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return humanoid
end

local function tryJump()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end

	-- Only jump from the ground; in the air FloorMaterial is Air.
	if humanoid.FloorMaterial == Enum.Material.Air then
		return
	end

	local now = os.clock()
	if now - lastJumpAt < JUMP_COOLDOWN then
		return
	end
	lastJumpAt = now

	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end

RunService.Heartbeat:Connect(function()
	if spaceHeld then
		tryJump()
	end
end)

-- Keep the flag correct if the player respawns with Space still down.
player.CharacterAdded:Connect(function()
	lastJumpAt = 0
end)
