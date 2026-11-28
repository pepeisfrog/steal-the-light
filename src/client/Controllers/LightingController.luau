-- LightingController (ModuleScript)
-- Studio location: StarterPlayer > StarterPlayerScripts > Client > Controllers > LightingController
--
-- Fades the sky, light and fog to match the current phase.
-- This is visual only. The server decides when it's night.
-- The looks themselves live in CycleConfig.Looks.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CycleConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("CycleConfig"))

local LightingController = {}

local atmosphere = nil
local fadeConnection = nil

local function rgb(values)
	return Color3.fromRGB(values[1], values[2], values[3])
end

-- Turn a look from the config into actual values we can blend between.
local function lookToState(look)
	return {
		ClockTime = look.ClockTime,
		Brightness = look.Brightness,
		Ambient = rgb(look.Ambient),
		OutdoorAmbient = rgb(look.OutdoorAmbient),
		FogDensity = look.FogDensity,
		FogColor = rgb(look.FogColor),
		FogDecay = rgb(look.FogDecay),
		FogHaze = look.FogHaze,
	}
end

local function readCurrentState()
	return {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogDensity = atmosphere.Density,
		FogColor = atmosphere.Color,
		FogDecay = atmosphere.Decay,
		FogHaze = atmosphere.Haze,
	}
end

local function applyState(state)
	Lighting.ClockTime = state.ClockTime
	Lighting.Brightness = state.Brightness
	Lighting.Ambient = state.Ambient
	Lighting.OutdoorAmbient = state.OutdoorAmbient
	atmosphere.Density = state.FogDensity
	atmosphere.Color = state.FogColor
	atmosphere.Decay = state.FogDecay
	atmosphere.Haze = state.FogHaze
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function blend(from, to, t)
	-- Clock always moves forward (e.g. 18 -> 0 goes through the night, not back through the day).
	local clockStep = (to.ClockTime - from.ClockTime) % 24
	return {
		ClockTime = (from.ClockTime + clockStep * t) % 24,
		Brightness = lerp(from.Brightness, to.Brightness, t),
		Ambient = from.Ambient:Lerp(to.Ambient, t),
		OutdoorAmbient = from.OutdoorAmbient:Lerp(to.OutdoorAmbient, t),
		FogDensity = lerp(from.FogDensity, to.FogDensity, t),
		FogColor = from.FogColor:Lerp(to.FogColor, t),
		FogDecay = from.FogDecay:Lerp(to.FogDecay, t),
		FogHaze = lerp(from.FogHaze, to.FogHaze, t),
	}
end

local function fadeTo(phase, seconds)
	local look = CycleConfig.Looks[phase]
	if not look then
		return
	end
	local target = lookToState(look)

	if fadeConnection then
		fadeConnection:Disconnect()
		fadeConnection = nil
	end

	if seconds <= 0 then
		applyState(target)
		return
	end

	local from = readCurrentState()
	local startTime = os.clock()
	fadeConnection = RunService.RenderStepped:Connect(function()
		local progress = math.min((os.clock() - startTime) / seconds, 1)
		local smooth = progress * progress * (3 - 2 * progress)
		applyState(blend(from, target, smooth))
		if progress >= 1 and fadeConnection then
			fadeConnection:Disconnect()
			fadeConnection = nil
		end
	end)
end

local function fadeSecondsFor(phase)
	local timeLeft = math.max(0, (workspace:GetAttribute("CycleEndsAt") or 0) - workspace:GetServerTimeNow())
	local setting = CycleConfig.FadeTimes[phase]
	if setting == "Full" then
		return timeLeft
	end
	return math.min(setting or 0, timeLeft)
end

function LightingController:Start()
	atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		-- Safety net so the game still works. MapCheck warns about this on the server.
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end

	-- When we first join, snap straight to the current look (no fade).
	local phase = workspace:GetAttribute("CyclePhase")
	if phase then
		fadeTo(phase, 0)
	end

	workspace:GetAttributeChangedSignal("CyclePhase"):Connect(function()
		local newPhase = workspace:GetAttribute("CyclePhase")
		fadeTo(newPhase, fadeSecondsFor(newPhase))
	end)
end

return LightingController
