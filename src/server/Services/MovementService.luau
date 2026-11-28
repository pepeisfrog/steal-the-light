-- MovementService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > MovementService
--
-- Sprinting and stamina, decided on the server:
--   - The client only says "sprint held" / "sprint released" (SprintInput remote).
--   - The server tracks stamina and sets each player's WalkSpeed, so it can't be faked
--     by editing your own stamina.
--   - Carried logs slow you down.
-- Shared with each player's screen through attributes:
--   Player: Stamina (0-100), Sprinting (true/false)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared:WaitForChild("Config"):WaitForChild("MovementConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local TICK_SECONDS = 0.1
local MAX_INPUTS_PER_SECOND = 10 -- ignore anyone spamming the remote faster than this

local MovementService = {}

local states = {} -- [Player] = { held, sprinting, stamina, lastSprintEnd, inputCount, inputWindowStart }

local function newState()
	return {
		held = false,
		sprinting = false,
		stamina = MovementConfig.StaminaMax,
		lastSprintEnd = 0,
		inputCount = 0,
		inputWindowStart = 0,
	}
end

local function onSprintInput(player, held)
	local state = states[player]
	if not state or type(held) ~= "boolean" then
		return -- bad data from the client: ignore it
	end

	-- Simple rate limit.
	local now = os.clock()
	if now - state.inputWindowStart >= 1 then
		state.inputWindowStart = now
		state.inputCount = 0
	end
	state.inputCount += 1
	if state.inputCount > MAX_INPUTS_PER_SECOND then
		return
	end

	state.held = held
end

local function speedFor(player, sprinting)
	local carried = player:GetAttribute("CarriedLogs") or 0
	local base = sprinting and MovementConfig.SprintSpeed or MovementConfig.WalkSpeed
	return math.max(MovementConfig.MinSpeed, base - carried * MovementConfig.SlowPerLog)
end

local function update(player, state, dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local canSprint = state.held
		and moving
		and state.stamina > 0
		and (state.sprinting or state.stamina >= MovementConfig.MinStaminaToStart)

	if canSprint then
		state.sprinting = true
		state.stamina = math.max(0, state.stamina - MovementConfig.SprintDrainPerSecond * dt)
	else
		if state.sprinting then
			state.sprinting = false
			state.lastSprintEnd = now
		end
		if now - state.lastSprintEnd >= MovementConfig.RegenDelay then
			state.stamina = math.min(MovementConfig.StaminaMax, state.stamina + MovementConfig.RegenPerSecond * dt)
		end
	end

	local speed = speedFor(player, state.sprinting)
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end

	-- Only send changes (rounded) to keep network traffic low.
	local shown = math.floor(state.stamina + 0.5)
	if player:GetAttribute("Stamina") ~= shown then
		player:SetAttribute("Stamina", shown)
	end
	if player:GetAttribute("Sprinting") ~= state.sprinting then
		player:SetAttribute("Sprinting", state.sprinting)
	end
end

local function setupPlayer(player)
	states[player] = newState()
	player:SetAttribute("StaminaMax", MovementConfig.StaminaMax)
	player:SetAttribute("Stamina", MovementConfig.StaminaMax)
	player:SetAttribute("Sprinting", false)

	player.CharacterAdded:Connect(function()
		local held = states[player] and states[player].held or false
		states[player] = newState()
		states[player].held = held
	end)
end

function MovementService:Start()
	Remotes.Event("SprintInput").OnServerEvent:Connect(onSprintInput)

	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		setupPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	task.spawn(function()
		while true do
			local dt = task.wait(TICK_SECONDS)
			for player, state in states do
				update(player, state, dt)
			end
		end
	end)
end

function MovementService:GetStamina(player)
	local state = states[player]
	return state and state.stamina or 0
end

return MovementService
