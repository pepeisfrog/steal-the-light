-- FireConfig (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Config > FireConfig
--
-- Every number for fires, fuel chests and fuel logs. Tune balance here.

local FireConfig = {}

-- Fire
FireConfig.MaxFuel = 100 -- how much fuel a fire can hold
FireConfig.StartFuel = 60 -- fuel each fire starts with when the server opens

-- How many nights a completely full fire lasts on its own, on a base's FIRST night
-- (1.5 = one and a half nights). The burn rate is worked out from this,
-- so it scales with the night length.
FireConfig.FullFireLastsNightFraction = 1.5

-- Fires burn hungrier the longer a base survives. This counts nights PER BASE
-- (not per server), so a player who joins late starts at the gentle pace.
FireConfig.DrainIncreasePerNight = 0.10 -- +10% burn speed for each night the base has survived
FireConfig.MaxDrainMultiplier = 2.0 -- never burns faster than double the starting speed

-- Light radius = the safe zone (in studs).
FireConfig.MaxRadius = 30 -- radius when the fire is full
FireConfig.MinRadius = 6 -- radius just before the fire goes out

-- Look of the fire (visual only)
FireConfig.LightBrightness = 3
FireConfig.FlameMinSize = 3
FireConfig.FlameMaxSize = 8

-- Fuel chest (the fire's backup tank; the fire pulls from it automatically)
FireConfig.ChestCapacity = 100

-- Fuel logs
FireConfig.FuelPerLog = 10 -- fuel added per log deposited
FireConfig.CarryLimit = 5 -- most logs a player can carry at once
FireConfig.LogRespawnSeconds = 20 -- how long before a picked-up log spawns again during the day

-- A few logs also spawn at night, so a player whose fire went out has a way back.
FireConfig.NightMaxLogs = 2 -- most logs on the map at once during dusk/night
FireConfig.NightLogRespawnSeconds = 40 -- slower respawn after dark

-- Logs glow faintly so they can be spotted in the dark.
FireConfig.LogGlowRange = 8 -- studs (0 = no glow)
FireConfig.LogGlowBrightness = 1

-- Interactions (hold E / tap)
FireConfig.InteractDistance = 8 -- studs
FireConfig.HoldSeconds = 0.4

return FireConfig
