-- MonsterService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > MonsterService
--
-- Night waves:
--   - When night starts, every occupied base gets its own wave of Crawlers from the
--     monster spawn points nearest to it. Wave size follows that base's own
--     night count (per-base difficulty rule).
--   - At dawn, every monster retreats into the fog and disappears.
-- Monsters live in Workspace > Monsters (created by this script).
-- The server owns their physics so exploiters can't move them.

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local GameConfig = require(Config:WaitForChild("GameConfig"))
local MonsterConfig = require(Config:WaitForChild("MonsterConfig"))

local MonstersFolder = script.Parent.Parent:WaitForChild("Monsters")
local MonsterModels = require(MonstersFolder:WaitForChild("MonsterModels"))
local CrawlerAI = require(MonstersFolder:WaitForChild("CrawlerAI"))

local MonsterService = {}

-- Monsters don't bump into each other, so packs don't jam up.
local COLLISION_GROUP = "Monsters"

local FireService = nil
local CycleService = nil
local BaseService = nil

local monsters = {} -- list of monster records
local liveFolder = nil

local function waveSize(baseNight)
	local stats = MonsterConfig.Crawler
	local extra = math.floor((baseNight - 1) / stats.WaveExtraEveryNights)
	return math.min(stats.WaveBase + extra, stats.WaveMax)
end

local function getSpawnPoints()
	local points = {}
	local folder = workspace:FindFirstChild("MonsterSpawns")
	if folder then
		for _, part in folder:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(points, part)
			end
		end
	end
	return points
end

-- Spawn points sorted nearest-first to a position.
local function nearestSpawns(position)
	local points = getSpawnPoints()
	table.sort(points, function(a, b)
		return (a.Position - position).Magnitude < (b.Position - position).Magnitude
	end)
	return points
end

local function spawnCrawler(base, spawnPart)
	if #monsters >= MonsterConfig.MaxMonstersPerServer then
		return false
	end

	local model = MonsterModels.Create("Crawler")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart

	local stats = MonsterConfig.Crawler
	humanoid.MaxHealth = stats.Health
	humanoid.Health = stats.Health
	humanoid.WalkSpeed = stats.WalkSpeed

	local offset = Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
	local spawnAt = spawnPart.Position + offset + Vector3.new(0, 2, 0)
	model:PivotTo(CFrame.new(spawnAt))
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = COLLISION_GROUP
		end
	end
	model:SetAttribute("MonsterType", "Crawler")
	model:SetAttribute("TargetBase", base.Name)
	model.Parent = liveFolder

	-- Server owns monster physics (stops exploiters from controlling them).
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	table.insert(monsters, {
		model = model,
		humanoid = humanoid,
		root = root,
		base = base,
		lastAttack = 0,
		retreating = false,
	})
	return true
end

local function spawnWaves()
	local bases = workspace:FindFirstChild("Bases")
	if not bases then
		return
	end

	for _, base in bases:GetChildren() do
		local pit = base:FindFirstChild("FirePit")
		-- Only bases with an owner in the server get a wave.
		if base:IsA("Model") and pit and BaseService:IsActive(base) then
			local baseNight = FireService:GetBaseNight(base)
			local count = waveSize(baseNight)
			local spawns = nearestSpawns(pit.Position)
			if #spawns == 0 then
				warn("[Monsters] No MonsterSpawns found. Can't spawn waves.")
				return
			end

			local spawned = 0
			for i = 1, count do
				-- Alternate between the two nearest spawn points.
				local spawnPart = spawns[(i - 1) % math.min(2, #spawns) + 1]
				if spawnCrawler(base, spawnPart) then
					spawned += 1
				end
			end

			if GameConfig.Debug then
				print(("[Monsters] %s (night %d): %d Crawler(s)"):format(base.Name, baseNight, spawned))
			end
		end
	end
end

local function retreatAll()
	local stats = MonsterConfig.Crawler
	for _, monster in monsters do
		if not monster.retreating then
			monster.retreating = true
			monster.retreatEndsAt = os.clock() + stats.RetreatSeconds
			local spawns = nearestSpawns(monster.root.Position)
			monster.retreatGoal = spawns[1] and spawns[1].Position or monster.root.Position
		end
	end
end

local function removeMonster(index)
	local monster = monsters[index]
	table.remove(monsters, index)
	if monster.model then
		monster.model:Destroy()
	end
end

local function stepAll()
	-- Go backwards so removing entries doesn't skip any.
	for i = #monsters, 1, -1 do
		local monster = monsters[i]
		local alive = monster.model.Parent ~= nil
			and monster.humanoid.Health > 0
			and monster.root.Position.Y > -50

		if alive then
			local ok, keep = pcall(CrawlerAI.Step, monster, FireService)
			if not ok then
				warn("[Monsters] AI error: " .. tostring(keep))
				keep = false
			end
			alive = keep
		end

		if not alive then
			removeMonster(i)
		end
	end
end

function MonsterService:Init(services)
	FireService = services.FireService
	CycleService = services.CycleService
	BaseService = services.BaseService
end

function MonsterService:Start()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(COLLISION_GROUP)
	end)
	PhysicsService:CollisionGroupSetCollidable(COLLISION_GROUP, COLLISION_GROUP, false)

	liveFolder = Instance.new("Folder")
	liveFolder.Name = "Monsters"
	liveFolder.Parent = workspace

	CycleService:OnPhaseChanged(function(phase)
		if phase == "Night" then
			spawnWaves()
		elseif phase == "Dawn" then
			retreatAll()
		end
	end)

	task.spawn(function()
		while true do
			stepAll()
			task.wait(MonsterConfig.AITickSeconds)
		end
	end)
end

function MonsterService:GetMonsterCount()
	return #monsters
end

return MonsterService
