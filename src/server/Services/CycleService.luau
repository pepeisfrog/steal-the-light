-- CycleService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > CycleService
--
-- Runs the one shared day/night clock for the whole server.
-- It writes the current state onto Workspace as attributes, which every
-- player's game can read automatically:
--   CyclePhase      "Day", "Dusk", "Night" or "Dawn"
--   CycleDay        which day we're on (1, 2, 3, ...). Night 1 follows Day 1.
--   CycleEndsAt     server time when the current phase ends
--   CycleDuration   how long the current phase lasts, in seconds
-- Because every player counts down to the same CycleEndsAt, timers can't drift apart.
--
-- Other services can react to phase changes:
--   services.CycleService:OnPhaseChanged(function(phase, dayNumber) ... end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local CycleConfig = require(Shared:WaitForChild("Config"):WaitForChild("CycleConfig"))

local CycleService = {}

local listeners = {}
local currentPhase = nil
local dayNumber = 1

local function setPhase(phase, duration)
	currentPhase = phase

	-- Set the details first and CyclePhase last, because clients react to CyclePhase changing.
	workspace:SetAttribute("CycleDay", dayNumber)
	workspace:SetAttribute("CycleDuration", duration)
	workspace:SetAttribute("CycleEndsAt", workspace:GetServerTimeNow() + duration)
	workspace:SetAttribute("CyclePhase", phase)

	if GameConfig.Debug then
		print(("[Cycle] %s (day %d) for %ds"):format(phase, dayNumber, duration))
	end

	for _, callback in listeners do
		task.spawn(function()
			local ok, err = pcall(callback, phase, dayNumber)
			if not ok then
				warn("[Cycle] A phase listener failed: " .. tostring(err))
			end
		end)
	end
end

local function runCycle()
	local index = 1
	while true do
		local phase = CycleConfig.Order[index]
		local duration = CycleConfig.GetDuration(phase)
		setPhase(phase, duration)

		-- Wait until the exact end time, so small delays don't add up over many loops.
		local endsAt = workspace:GetAttribute("CycleEndsAt")
		task.wait(math.max(0, endsAt - workspace:GetServerTimeNow()))

		index = index % #CycleConfig.Order + 1
		if CycleConfig.Order[index] == "Day" then
			dayNumber += 1
		end
	end
end

function CycleService:Start()
	task.spawn(runCycle)
end

-- Register a function to run whenever the phase changes.
function CycleService:OnPhaseChanged(callback)
	table.insert(listeners, callback)
end

function CycleService:GetPhase()
	return currentPhase
end

function CycleService:GetDay()
	return dayNumber
end

function CycleService:IsNight()
	return currentPhase == "Night"
end

-- Seconds left in the current phase.
function CycleService:GetTimeLeft()
	local endsAt = workspace:GetAttribute("CycleEndsAt")
	if not endsAt then
		return 0
	end
	return math.max(0, endsAt - workspace:GetServerTimeNow())
end

return CycleService
