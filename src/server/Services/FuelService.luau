-- FuelService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > FuelService
--
-- Fuel logs and carrying:
--   - During the day, a log appears at each Workspace > FuelSpawns > Spawn part.
--   - Hold E (or tap) on a log to pick it up. Players carry up to FireConfig.CarryLimit.
--   - Hold E on YOUR base's FuelChest to deposit what you're carrying.
-- How many logs a player carries is stored on the player as the "CarriedLogs" attribute.
-- For now, dying drops nothing on the ground. Carried logs are just lost
-- (dropping them comes with stealing in Phase 5).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local GameConfig = require(Config:WaitForChild("GameConfig"))
local FireConfig = require(Config:WaitForChild("FireConfig"))

local FuelService = {}

local FireService = nil
local CycleService = nil
local BaseService = nil

local spawnStates = {} -- [spawn Part] = { log = Part or nil, readyAt = number }
local logsFolder = nil

local function getCarried(player)
	return player:GetAttribute("CarriedLogs") or 0
end

-- Server-side check that the player is really standing near the thing.
-- (Never trust the client; exploiters can fire prompts from far away.)
local function isNear(player, part)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	return (root.Position - part.Position).Magnitude <= FireConfig.InteractDistance + 4
end

local function makePrompt(parent, actionText, objectText)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = FireConfig.HoldSeconds
	prompt.MaxActivationDistance = FireConfig.InteractDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

local function onPickUp(player, spawnPart, log)
	local state = spawnStates[spawnPart]
	if state.log ~= log or not log.Parent then
		return -- someone else already took it
	end
	if not isNear(player, log) then
		return
	end
	local carried = getCarried(player)
	if carried >= FireConfig.CarryLimit then
		return
	end

	player:SetAttribute("CarriedLogs", carried + 1)
	state.log = nil
	local isDay = CycleService:GetPhase() == "Day" or CycleService:GetPhase() == "Dawn"
	state.readyAt = os.clock() + (isDay and FireConfig.LogRespawnSeconds or FireConfig.NightLogRespawnSeconds)
	log:Destroy()

	if GameConfig.Debug then
		print(("[Fuel] %s picked up a log (%d/%d)"):format(player.Name, carried + 1, FireConfig.CarryLimit))
	end
end

local function spawnLog(spawnPart)
	local groundY = spawnPart.Position.Y - spawnPart.Size.Y / 2

	-- Placeholder log. Can be replaced with a custom model later.
	local log = Instance.new("Part")
	log.Name = "FuelLog"
	log.Shape = Enum.PartType.Cylinder
	log.Size = Vector3.new(2.5, 0.8, 0.8)
	log.Color = Color3.fromRGB(110, 75, 45)
	log.Material = Enum.Material.Wood
	log.Anchored = true
	log.CanCollide = false
	log.CFrame = CFrame.new(spawnPart.Position.X, groundY + 0.4, spawnPart.Position.Z)
		* CFrame.Angles(0, math.random() * math.pi * 2, 0)
	if FireConfig.LogGlowRange > 0 then
		local glow = Instance.new("PointLight")
		glow.Range = FireConfig.LogGlowRange
		glow.Brightness = FireConfig.LogGlowBrightness
		glow.Color = Color3.fromRGB(255, 180, 110)
		glow.Shadows = false
		glow.Parent = log
	end

	log.Parent = logsFolder

	local prompt = makePrompt(log, "Pick Up", "Fuel Log")
	prompt.Triggered:Connect(function(player)
		onPickUp(player, spawnPart, log)
	end)

	spawnStates[spawnPart].log = log
end

local function onDeposit(player, chest)
	if not isNear(player, chest) then
		return
	end
	local carried = getCarried(player)
	if carried <= 0 then
		return
	end

	local base = chest.Parent
	if not BaseService:OwnsBase(player, base) then
		return -- you can only deposit into your own chest
	end
	local logsThatFit = math.floor(FireService:GetChestRoom(base) / FireConfig.FuelPerLog)
	local logs = math.min(carried, logsThatFit)
	if logs <= 0 then
		return -- chest is full
	end

	FireService:AddFuelToChest(base, logs * FireConfig.FuelPerLog)
	player:SetAttribute("CarriedLogs", carried - logs)

	if GameConfig.Debug then
		print(("[Fuel] %s deposited %d log(s) into %s"):format(player.Name, logs, base.Name))
	end
end

local function setupPlayer(player)
	player:SetAttribute("CarriedLogs", 0)
	player.CharacterAdded:Connect(function()
		player:SetAttribute("CarriedLogs", 0)
	end)
end

function FuelService:Init(services)
	FireService = services.FireService
	CycleService = services.CycleService
	BaseService = services.BaseService
end

function FuelService:Start()
	logsFolder = Instance.new("Folder")
	logsFolder.Name = "FuelLogs"
	logsFolder.Parent = workspace

	-- Spawn points
	local spawns = workspace:FindFirstChild("FuelSpawns")
	if spawns then
		for _, spawnPart in spawns:GetChildren() do
			if spawnPart:IsA("BasePart") then
				spawnStates[spawnPart] = { log = nil, readyAt = 0 }
			end
		end
	end

	-- Deposit prompts on every fuel chest
	local bases = workspace:WaitForChild("Bases")
	for _, base in bases:GetChildren() do
		local chest = base:FindFirstChild("FuelChest")
		if chest then
			local prompt = makePrompt(chest, "Deposit Fuel", "Fuel Chest")
			prompt.Triggered:Connect(function(player)
				onDeposit(player, chest)
			end)
		end
	end

	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		setupPlayer(player)
	end

	-- Respawn logs. Every spawn point refills during the day; after dark,
	-- only a few logs can be out on the map at once.
	task.spawn(function()
		while true do
			local phase = CycleService:GetPhase()
			if phase then
				local isDay = phase == "Day" or phase == "Dawn"
				local logsOut = 0
				for _, state in spawnStates do
					if state.log then
						logsOut += 1
					end
				end

				local now = os.clock()
				for spawnPart, state in spawnStates do
					if not isDay and logsOut >= FireConfig.NightMaxLogs then
						break
					end
					if not state.log and now >= state.readyAt and spawnPart.Parent then
						spawnLog(spawnPart)
						logsOut += 1
					end
				end
			end
			task.wait(1)
		end
	end)
end

return FuelService
