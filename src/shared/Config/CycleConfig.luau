-- CycleConfig (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Config > CycleConfig
--
-- Everything about the day/night cycle that you might want to tweak:
-- how long each phase lasts and what the world looks like in each one.
-- Change numbers here, not in the scripts.

local RunService = game:GetService("RunService")

local CycleConfig = {}

-- The phases, in the order they happen. Loops back to Day after Dawn.
CycleConfig.Order = { "Day", "Dusk", "Night", "Dawn" }

-- Real game timings, in seconds.
CycleConfig.Durations = {
	Day = 240, -- 4 minutes
	Dusk = 30,
	Night = 180, -- 3 minutes
	Dawn = 15,
}

-- Short timings used when testing in Studio, so you don't wait 7 minutes per loop.
CycleConfig.StudioDurations = {
	Day = 30,
	Dusk = 10,
	Night = 30,
	Dawn = 5,
}

-- Set to false to test the real timings in Studio.
CycleConfig.UseStudioDurations = true

-- How many seconds the lighting takes to fade into each phase's look.
-- "Full" means the fade lasts the entire phase (dusk slowly darkens, dawn slowly brightens).
CycleConfig.FadeTimes = {
	Day = 5,
	Dusk = "Full",
	Night = 5,
	Dawn = "Full",
}

-- What the world looks like at each phase. This is where you tune the mood.
--   ClockTime        sun/moon position (0-24). 14 = afternoon, 0 = midnight
--   Brightness       strength of sun/moon light
--   Ambient          light color inside/under things (RGB 0-255)
--   OutdoorAmbient   light color outdoors (RGB 0-255). Keep night above ~30 so players can see
--   Fog*             settings for the Atmosphere object in Lighting
--     FogDensity     0 = clear, 1 = can't see anything
--     FogColor       color of the fog
--     FogDecay       color of the fog far away
--     FogHaze        how hazy the horizon is (0-10)
CycleConfig.Looks = {
	Day = {
		ClockTime = 14,
		Brightness = 2,
		Ambient = { 70, 70, 80 },
		OutdoorAmbient = { 120, 120, 135 },
		FogDensity = 0.35,
		FogColor = { 180, 185, 195 },
		FogDecay = { 100, 105, 115 },
		FogHaze = 1.5,
	},
	Dusk = {
		ClockTime = 18,
		Brightness = 1,
		Ambient = { 60, 45, 50 },
		OutdoorAmbient = { 90, 70, 80 },
		FogDensity = 0.45,
		FogColor = { 150, 110, 110 },
		FogDecay = { 80, 60, 70 },
		FogHaze = 2,
	},
	Night = {
		ClockTime = 0,
		Brightness = 0.6,
		Ambient = { 45, 50, 70 },
		OutdoorAmbient = { 75, 85, 115 },
		FogDensity = 0.4,
		FogColor = { 60, 75, 105 },
		FogDecay = { 35, 45, 70 },
		FogHaze = 1.8,
	},
	Dawn = {
		ClockTime = 6.5,
		Brightness = 1.2,
		Ambient = { 55, 55, 70 },
		OutdoorAmbient = { 100, 95, 110 },
		FogDensity = 0.45,
		FogColor = { 160, 150, 160 },
		FogDecay = { 90, 85, 100 },
		FogHaze = 2,
	},
}

-- Banners shown in the middle of the screen when a phase starts. nil = no banner.
CycleConfig.Banners = {
	Dusk = "THE LIGHT IS FADING...",
	Dawn = "DAWN HAS ARRIVED",
}

-- Returns how long a phase lasts, using the short timings in Studio if enabled.
function CycleConfig.GetDuration(phase)
	if CycleConfig.UseStudioDurations and RunService:IsStudio() then
		return CycleConfig.StudioDurations[phase]
	end
	return CycleConfig.Durations[phase]
end

return CycleConfig
