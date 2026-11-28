-- CrawlerAI (ModuleScript)
-- Studio location: ServerScriptService > Server > Monsters > CrawlerAI
--
-- The Crawler's brain. MonsterService calls CrawlerAI.Step(...) a few times a second.
-- What it does, in order of priority:
--   1. At dawn: crawl back toward the fog, then vanish.
--   2. Chase the nearest player who is OUT of the light, and bite them.
--   3. If nearby players are all safe in the light, lurk at the edge of that light.
--   4. Otherwise, creep toward its assigned base and lurk at the edge of its light.
--      If that fire is out, walk straight in.
-- It never steps into a lit safe zone. That rule is checked on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("MonsterConfig"))

local STATS = MonsterConfig.Crawler

-- When a base's fire is out, crawlers gather this close to the fire pit's center
-- (plus LightBuffer), instead of trying to walk into the block.
local FIRE_OUT_CIRCLE = 2

local CrawlerAI = {}

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- A point just outside a light's edge, on the side facing `from`.
local function edgePoint(center, radius, from)
	local direction = flat(from - center)
	if direction.Magnitude < 0.1 then
		local angle = math.random() * math.pi * 2
		direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
	end
	local point = center + direction.Unit * (radius + STATS.LightBuffer)
	return Vector3.new(point.X, from.Y, point.Z)
end

-- Move toward a goal, and get unstuck if we haven't made progress.
-- (Crawlers walk in straight lines, so they can snag on blocks like the fire pit.)
local STUCK_CHECK_SECONDS = 1
local STUCK_MIN_PROGRESS = 0.75 -- studs moved per check, below this counts as stuck
local UNSTICK_SECONDS = 0.8

local function moveTo(monster, goal)
	local humanoid = monster.humanoid
	local position = monster.root.Position
	local now = os.clock()

	-- Busy sidestepping around an obstacle.
	if monster.unstickUntil and now < monster.unstickUntil then
		humanoid:MoveTo(monster.unstickGoal)
		return
	end

	-- Every second, check whether we actually got anywhere.
	if not monster.lastCheckAt or now - monster.lastCheckAt >= STUCK_CHECK_SECONDS then
		local farFromGoal = (flat(goal) - flat(position)).Magnitude > 3
		local moved = monster.lastCheckPos and (position - monster.lastCheckPos).Magnitude or math.huge
		monster.lastCheckAt = now
		monster.lastCheckPos = position

		if farFromGoal and moved < STUCK_MIN_PROGRESS then
			-- Sidestep to the left or right of where we were heading, with a hop.
			local forward = flat(goal - position)
			forward = forward.Magnitude > 0.1 and forward.Unit or Vector3.new(0, 0, -1)
			local side = Vector3.new(-forward.Z, 0, forward.X) * (math.random() < 0.5 and -1 or 1)
			monster.unstickGoal = position + side * 6 - forward * 2
			monster.unstickUntil = now + UNSTICK_SECONDS
			humanoid.Jump = true
			humanoid:MoveTo(monster.unstickGoal)
			return
		end
	end

	humanoid:MoveTo(goal)
end

-- If a goal is inside any lit zone, move it to that zone's edge instead.
local function keepOutOfLight(fireService, goal, from)
	local zone, center, radius = fireService:GetSafeZoneInfoAt(goal)
	if zone then
		return edgePoint(center, radius, from)
	end
	return goal
end

-- Nearest living player within range. Returns the player's root part and whether they're in light.
local function findPlayers(fireService, position)
	local exposed, exposedDist = nil, STATS.DetectRange
	local sheltered, shelteredDist = nil, STATS.DetectRange

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and humanoid.Health > 0 then
			local distance = (root.Position - position).Magnitude
			if fireService:GetSafeZoneAt(root.Position) then
				if distance < shelteredDist then
					sheltered, shelteredDist = root, distance
				end
			elseif distance < exposedDist then
				exposed, exposedDist = root, distance
			end
		end
	end

	return exposed, sheltered
end

-- monster: { model, humanoid, root, base, lastAttack, retreating, retreatGoal, retreatEndsAt }
-- Returns false when the monster should be removed.
function CrawlerAI.Step(monster, fireService)
	local root = monster.root
	local humanoid = monster.humanoid
	local position = root.Position

	-- 1. Retreat at dawn
	if monster.retreating then
		humanoid:MoveTo(monster.retreatGoal)
		return os.clock() < monster.retreatEndsAt
	end

	-- If the light grew around it, back out to the edge.
	local zone, center, radius = fireService:GetSafeZoneInfoAt(position)
	if zone then
		moveTo(monster, edgePoint(center, radius, position))
		return true
	end

	local exposed, sheltered = findPlayers(fireService, position)

	-- 2. Chase and bite exposed players
	if exposed then
		moveTo(monster, keepOutOfLight(fireService, exposed.Position, position))

		local inRange = (exposed.Position - position).Magnitude <= STATS.AttackRange
		if inRange and os.clock() - monster.lastAttack >= STATS.AttackCooldown then
			local targetHumanoid = exposed.Parent:FindFirstChildOfClass("Humanoid")
			if targetHumanoid and targetHumanoid.Health > 0 then
				monster.lastAttack = os.clock()
				targetHumanoid:TakeDamage(STATS.Damage)
			end
		end
		return true
	end

	-- 3. Lurk at the edge of the light a nearby player is hiding in
	if sheltered then
		local _, zoneCenter, zoneRadius = fireService:GetSafeZoneInfoAt(sheltered.Position)
		if zoneCenter then
			moveTo(monster, edgePoint(zoneCenter, zoneRadius, position))
			return true
		end
	end

	-- 4. Head for its base: lurk at the light's edge, or walk in if the fire is out
	local baseCenter, baseRadius = fireService:GetBaseZone(monster.base)
	if baseCenter then
		if baseRadius > 0 then
			moveTo(monster, edgePoint(baseCenter, baseRadius, position))
		else
			-- Fire's out: swarm in and circle the dead fire pit (not into the block itself).
			moveTo(monster, edgePoint(baseCenter, FIRE_OUT_CIRCLE, position))
		end
	end
	return true
end

return CrawlerAI
