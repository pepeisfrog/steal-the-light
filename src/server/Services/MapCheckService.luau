-- MapCheckService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > MapCheckService
--
-- Checks that the map pieces the code depends on exist and are set up
-- correctly. If something is missing or misnamed, it tells you exactly
-- what to fix in the Output window. Run it any time you change the map.

local ServerStorage = game:GetService("ServerStorage")

local REQUIRED_BASE_PARTS = { "Boundary", "FirePit", "FuelChest", "SpawnPoint" }
local NO_COLLIDE_PARTS = { Boundary = true, SpawnPoint = true }

local MapCheckService = {}

local function checkBase(base, problems)
	for _, partName in REQUIRED_BASE_PARTS do
		local part = base:FindFirstChild(partName)
		if not part then
			table.insert(problems, ("%s is missing a Part named '%s'"):format(base.Name, partName))
		elseif not part:IsA("BasePart") then
			table.insert(problems, ("%s > %s should be a Part"):format(base.Name, partName))
		else
			if not part.Anchored then
				table.insert(problems, ("%s > %s should be Anchored"):format(base.Name, partName))
			end
			if NO_COLLIDE_PARTS[partName] and part.CanCollide then
				table.insert(problems, ("%s > %s should have CanCollide turned off"):format(base.Name, partName))
			end
		end
	end

	local firePit = base:FindFirstChild("FirePit")
	if firePit and not firePit:FindFirstChild("FireAttachment") then
		table.insert(problems, ("%s > FirePit is missing an Attachment named 'FireAttachment'"):format(base.Name))
	end
end

function MapCheckService:Start()
	local problems = {}

	-- Bases
	local bases = workspace:FindFirstChild("Bases")
	local baseCount = 0
	if not bases then
		table.insert(problems, "Workspace is missing a Folder named 'Bases'")
	else
		for _, base in bases:GetChildren() do
			if base:IsA("Model") and base.Name:match("^Base_%d+$") then
				baseCount += 1
				checkBase(base, problems)
			else
				table.insert(problems, ("Unexpected object in Bases: '%s'. Bases must be Models named Base_1, Base_2, ..."):format(base.Name))
			end
		end
		if baseCount == 0 then
			table.insert(problems, "The Bases folder has no Models named Base_1, Base_2, ...")
		end
	end

	-- Monster spawn points
	local spawns = workspace:FindFirstChild("MonsterSpawns")
	local spawnCount = 0
	if not spawns then
		table.insert(problems, "Workspace is missing a Folder named 'MonsterSpawns'")
	else
		for _, spawnPart in spawns:GetChildren() do
			if spawnPart:IsA("BasePart") and spawnPart.Name == "Spawn" then
				spawnCount += 1
				if not spawnPart.Anchored then
					table.insert(problems, "A MonsterSpawns > Spawn part is not Anchored")
				end
			end
		end
		if spawnCount == 0 then
			table.insert(problems, "MonsterSpawns has no Parts named 'Spawn'")
		end
	end

	-- Fuel log spawn points
	local fuelSpawns = workspace:FindFirstChild("FuelSpawns")
	local fuelSpawnCount = 0
	if not fuelSpawns then
		table.insert(problems, "Workspace is missing a Folder named 'FuelSpawns'")
	else
		for _, spawnPart in fuelSpawns:GetChildren() do
			if spawnPart:IsA("BasePart") and spawnPart.Name == "Spawn" then
				fuelSpawnCount += 1
				if not spawnPart.Anchored then
					table.insert(problems, "A FuelSpawns > Spawn part is not Anchored")
				end
			end
		end
		if fuelSpawnCount == 0 then
			table.insert(problems, "FuelSpawns has no Parts named 'Spawn'")
		end
	end

	-- Fog for the day/night cycle
	if not game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere") then
		table.insert(problems, "Lighting is missing an Atmosphere object (needed for fog)")
	end

	-- Monster model storage
	if not ServerStorage:FindFirstChild("Monsters") then
		table.insert(problems, "ServerStorage is missing a Folder named 'Monsters'")
	end

	if #problems == 0 then
		print(("[MapCheck] Map OK: %d base(s), %d monster spawn(s), %d fuel spawn(s)"):format(baseCount, spawnCount, fuelSpawnCount))
	else
		warn(("[MapCheck] Found %d problem(s) with the map:"):format(#problems))
		for _, problem in problems do
			warn("  - " .. problem)
		end
	end
end

return MapCheckService
