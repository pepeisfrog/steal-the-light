-- BaseService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > BaseService
--
-- Who owns which base.
--   - When a player joins, they get the lowest-numbered free base, starting fresh
--     (new fire, empty chest, night count back to 1).
--   - Players spawn and respawn at their base's SpawnPoint.
--   - When a player leaves, their base is held for HOLD_SECONDS. Rejoin in time and
--     you get the same base back exactly as you left it. After that it's freed and reset.
--   - A base is "active" only while its owner is in the server. Inactive bases don't
--     burn fuel or get monster waves.
-- Shared through attributes:
--   Base model: OwnerUserId, OwnerName
--   Player:     BaseName ("" if the server had no free base)
-- Squads (Phase 9) will share one base; ownership is kept in one place so that's easy to add.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("GameConfig"))

local HOLD_SECONDS = 60

local BaseService = {}

local FireService = nil

local bases = {} -- base models, sorted Base_1, Base_2, ...
local ownerOf = {} -- [base] = UserId
local baseOfUser = {} -- [UserId] = base
local heldUntil = {} -- [base] = os.clock() time the hold runs out (only while the owner is away)

local function baseNumber(base)
	return tonumber(base.Name:match("%d+")) or math.huge
end

local function loadBases()
	local folder = workspace:WaitForChild("Bases")
	for _, base in folder:GetChildren() do
		if base:IsA("Model") and base.Name:match("^Base_%d+$") then
			table.insert(bases, base)
		end
	end
	table.sort(bases, function(a, b)
		return baseNumber(a) < baseNumber(b)
	end)
end

local function spawnAtBase(player, character)
	local base = baseOfUser[player.UserId]
	local spawnPoint = base and base:FindFirstChild("SpawnPoint")
	if not spawnPoint then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		character:PivotTo(spawnPoint.CFrame + Vector3.new(0, 3, 0))
	end
end

local function claim(player, base)
	ownerOf[base] = player.UserId
	baseOfUser[player.UserId] = base
	heldUntil[base] = nil
	base:SetAttribute("OwnerUserId", player.UserId)
	base:SetAttribute("OwnerName", player.DisplayName)
	player:SetAttribute("BaseName", base.Name)
end

local function release(base)
	local userId = ownerOf[base]
	if userId then
		baseOfUser[userId] = nil
	end
	ownerOf[base] = nil
	heldUntil[base] = nil
	base:SetAttribute("OwnerUserId", nil)
	base:SetAttribute("OwnerName", nil)
	FireService:ResetBase(base)
	if GameConfig.Debug then
		print(("[Base] %s is free again"):format(base.Name))
	end
end

local function assign(player)
	-- Coming back within the hold time? Give them the same base, untouched.
	local held = baseOfUser[player.UserId]
	if held and ownerOf[held] == player.UserId then
		claim(player, held)
		if GameConfig.Debug then
			print(("[Base] %s rejoined and got %s back"):format(player.Name, held.Name))
		end
		return held
	end

	for _, base in bases do
		if not ownerOf[base] then
			FireService:ResetBase(base)
			claim(player, base)
			if GameConfig.Debug then
				print(("[Base] %s got %s"):format(player.Name, base.Name))
			end
			return base
		end
	end

	player:SetAttribute("BaseName", "")
	warn(("[Base] No free base for %s. Set Max Players to the number of bases (%d)."):format(player.Name, #bases))
	return nil
end

local function onPlayerAdded(player)
	assign(player)
	player.CharacterAdded:Connect(function(character)
		spawnAtBase(player, character)
	end)
	-- In Studio the character can load before this runs.
	if player.Character then
		task.spawn(spawnAtBase, player, player.Character)
	end
end

local function onPlayerRemoving(player)
	local base = baseOfUser[player.UserId]
	if base then
		heldUntil[base] = os.clock() + HOLD_SECONDS
		if GameConfig.Debug then
			print(("[Base] %s left. Holding %s for %ds"):format(player.Name, base.Name, HOLD_SECONDS))
		end
	end
end

function BaseService:Init(services)
	FireService = services.FireService
end

function BaseService:Start()
	loadBases()

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Free bases whose hold ran out.
	task.spawn(function()
		while true do
			task.wait(2)
			local now = os.clock()
			for base, untilTime in heldUntil do
				if now >= untilTime then
					release(base)
				end
			end
		end
	end)
end

-- The base this player owns, or nil.
function BaseService:GetBase(player)
	return baseOfUser[player.UserId]
end

function BaseService:OwnsBase(player, base)
	return base ~= nil and baseOfUser[player.UserId] == base and ownerOf[base] == player.UserId
end

-- True while the base has an owner who is in the server right now.
function BaseService:IsActive(base)
	return ownerOf[base] ~= nil and heldUntil[base] == nil
end

function BaseService:GetBases()
	return bases
end

return BaseService
