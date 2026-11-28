-- FireService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > FireService
--
-- Owns every base's fire and fuel chest.
--   - At night, fires burn fuel. Less fuel = smaller light = smaller safe zone.
--   - Fires automatically pull fuel from their chest whenever they have room.
--   - At 0 fuel the fire goes out and the safe zone disappears.
--
-- Only bases whose owner is in the server burn fuel or count nights (see BaseService).
-- Difficulty is per base: each base counts its own nights (BaseNight), and fires
-- burn faster as that count rises. Late joiners start at night 1, not the server's night.
--
-- State is shared with every player through attributes:
--   FirePit:   Fuel, MaxFuel, Radius, Lit, BaseNight
--   FuelChest: Fuel, Capacity
--
-- Other services use:
--   FireService:GetSafeZoneAt(position)  -> the base whose light covers that spot, or nil
--   FireService:GetChestRoom(base)       -> how much more fuel the chest can take
--   FireService:AddFuelToChest(base, n)  -> adds fuel, returns how much was actually added

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local GameConfig = require(Config:WaitForChild("GameConfig"))
local FireConfig = require(Config:WaitForChild("FireConfig"))
local CycleConfig = require(Config:WaitForChild("CycleConfig"))

local TICK_SECONDS = 0.5
local MAX_LIGHT_RANGE = 60 -- Roblox's limit for PointLight range

local FireService = {}

local CycleService = nil
local BaseService = nil
local fires = {} -- list of fire records
local fireByBase = {} -- [base Model] = fire record

local function round1(n)
	return math.floor(n * 10 + 0.5) / 10
end

local function radiusFor(fuel)
	if fuel <= 0 then
		return 0
	end
	return FireConfig.MinRadius + (FireConfig.MaxRadius - FireConfig.MinRadius) * (fuel / FireConfig.MaxFuel)
end

-- Burn speed multiplier for a base on its Nth night (1 on its first night).
local function drainMultiplier(baseNight)
	return math.min(1 + FireConfig.DrainIncreasePerNight * (baseNight - 1), FireConfig.MaxDrainMultiplier)
end

local function burnPerSecond(baseNight)
	local base = FireConfig.MaxFuel / (CycleConfig.GetDuration("Night") * FireConfig.FullFireLastsNightFraction)
	return base * drainMultiplier(baseNight)
end

-- Push a fire's numbers out to its visuals and attributes.
local function refresh(fire)
	local radius = radiusFor(fire.fuel)
	local lit = fire.fuel > 0
	local fraction = fire.fuel / FireConfig.MaxFuel

	fire.flame.Enabled = lit
	fire.flame.Size = FireConfig.FlameMinSize + (FireConfig.FlameMaxSize - FireConfig.FlameMinSize) * fraction
	fire.light.Enabled = lit
	fire.light.Range = math.min(radius, MAX_LIGHT_RANGE)

	-- Rounded so tiny changes don't flood the network.
	fire.pit:SetAttribute("Fuel", round1(fire.fuel))
	fire.pit:SetAttribute("Radius", round1(radius))
	fire.chest:SetAttribute("Fuel", round1(fire.chestFuel))

	if fire.pit:GetAttribute("Lit") ~= lit then
		fire.pit:SetAttribute("Lit", lit)
		if GameConfig.Debug then
			print(("[Fire] %s's fire %s"):format(fire.base.Name, lit and "is lit" or "WENT OUT"))
		end
	end
end

local function setupBase(base)
	local pit = base:FindFirstChild("FirePit")
	local chest = base:FindFirstChild("FuelChest")
	local attachment = pit and pit:FindFirstChild("FireAttachment")
	if not (pit and chest and attachment) then
		warn(("[Fire] %s is missing FirePit, FuelChest or FireAttachment. Skipping it."):format(base.Name))
		return
	end

	-- Placeholder fire visuals. Swap for custom effects later.
	local flame = Instance.new("Fire")
	flame.Name = "FireEffect"
	flame.Heat = 8
	flame.Color = Color3.fromRGB(255, 140, 50)
	flame.SecondaryColor = Color3.fromRGB(255, 60, 20)
	flame.Parent = attachment

	local light = Instance.new("PointLight")
	light.Name = "FireLight"
	light.Color = Color3.fromRGB(255, 160, 80)
	light.Brightness = FireConfig.LightBrightness
	light.Shadows = false -- shadows are expensive on phones
	light.Parent = attachment

	pit:SetAttribute("MaxFuel", FireConfig.MaxFuel)
	chest:SetAttribute("Capacity", FireConfig.ChestCapacity)

	local fire = {
		base = base,
		pit = pit,
		chest = chest,
		flame = flame,
		light = light,
		fuel = FireConfig.StartFuel,
		chestFuel = 0,
		baseNight = 1, -- this base's own night count; drives difficulty for its owner
	}
	pit:SetAttribute("BaseNight", 1)
	table.insert(fires, fire)
	fireByBase[base] = fire
	refresh(fire)
end

local function tick(dt)
	local burning = CycleService ~= nil and CycleService:IsNight()
	for _, fire in fires do
		-- Only bases whose owner is in the server burn fuel.
		local active = BaseService == nil or BaseService:IsActive(fire.base)
		if burning and active and fire.fuel > 0 then
			fire.fuel = math.max(0, fire.fuel - burnPerSecond(fire.baseNight) * dt)
		end

		-- Automatic refuel from the chest.
		local room = FireConfig.MaxFuel - fire.fuel
		if room > 0 and fire.chestFuel > 0 then
			local take = math.min(room, fire.chestFuel)
			fire.fuel += take
			fire.chestFuel -= take
		end

		refresh(fire)
	end
end

-- Debug helper: prints when a player walks into or out of a safe zone.
local lastZone = {}
local function debugSafeZones()
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local zone = root and FireService:GetSafeZoneAt(root.Position) or nil
		local zoneName = zone and zone.Name or "none"
		if lastZone[player] ~= zoneName then
			lastZone[player] = zoneName
			if zone then
				print(("[SafeZone] %s is INSIDE %s's light"):format(player.Name, zone.Name))
			else
				print(("[SafeZone] %s is OUTSIDE any light"):format(player.Name))
			end
		end
	end
end

function FireService:Init(services)
	CycleService = services.CycleService
	BaseService = services.BaseService
end

function FireService:Start()
	local bases = workspace:WaitForChild("Bases")
	for _, base in bases:GetChildren() do
		if base:IsA("Model") then
			setupBase(base)
		end
	end
	print(("[Fire] Set up %d fire(s)"):format(#fires))

	-- Each dawn, every base has survived one more night.
	CycleService:OnPhaseChanged(function(phase)
		if phase ~= "Dawn" then
			return
		end
		for _, fire in fires do
			if BaseService and not BaseService:IsActive(fire.base) then
				continue -- empty or held bases don't count nights
			end
			fire.baseNight += 1
			fire.pit:SetAttribute("BaseNight", fire.baseNight)
			if GameConfig.Debug then
				print(("[Fire] %s is now on its night %d (burn speed x%.1f)"):format(
					fire.base.Name,
					fire.baseNight,
					drainMultiplier(fire.baseNight)
				))
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastZone[player] = nil
	end)

	task.spawn(function()
		local sinceDebug = 0
		while true do
			local dt = task.wait(TICK_SECONDS)
			tick(dt)

			sinceDebug += dt
			if GameConfig.Debug and sinceDebug >= 1 then
				sinceDebug = 0
				debugSafeZones()
			end
		end
	end)
end

-- Returns the base whose lit safe zone covers this position, or nil.
-- Uses flat (horizontal) distance from the fire, so jumping doesn't matter.
function FireService:GetSafeZoneAt(position)
	return (self:GetSafeZoneInfoAt(position))
end

-- Like GetSafeZoneAt, but also returns the zone's center and radius
-- (monsters use this to stop at the edge of the light).
function FireService:GetSafeZoneInfoAt(position)
	for _, fire in fires do
		if fire.fuel > 0 then
			local offset = position - fire.pit.Position
			local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
			local radius = radiusFor(fire.fuel)
			if flatDistance <= radius then
				return fire.base, fire.pit.Position, radius
			end
		end
	end
	return nil
end

-- A base's fire position and current safe-zone radius (0 if the fire is out).
function FireService:GetBaseZone(base)
	local fire = fireByBase[base]
	if not fire then
		return nil, 0
	end
	return fire.pit.Position, radiusFor(fire.fuel)
end

function FireService:GetChestRoom(base)
	local fire = fireByBase[base]
	if not fire then
		return 0
	end
	return math.max(0, FireConfig.ChestCapacity - fire.chestFuel)
end

function FireService:AddFuelToChest(base, amount)
	local fire = fireByBase[base]
	if not fire or amount <= 0 then
		return 0
	end
	local added = math.min(amount, FireConfig.ChestCapacity - fire.chestFuel)
	if added <= 0 then
		return 0
	end
	fire.chestFuel += added
	refresh(fire)
	return added
end

-- This base's own night count (1 = its first night).
function FireService:GetBaseNight(base)
	local fire = fireByBase[base]
	return fire and fire.baseNight or 1
end

-- Fresh start for a base: starting fuel, empty chest, night count back to 1.
-- BaseService calls this when a base gets a new owner or is freed.
function FireService:ResetBase(base)
	local fire = fireByBase[base]
	if fire then
		fire.fuel = FireConfig.StartFuel
		fire.chestFuel = 0
		fire.baseNight = 1
		fire.pit:SetAttribute("BaseNight", 1)
		refresh(fire)
	end
end

function FireService:GetFireFuel(base)
	local fire = fireByBase[base]
	return fire and fire.fuel or 0
end

return FireService
