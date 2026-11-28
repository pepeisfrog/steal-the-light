-- FireConfig (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Config > FireConfig
--
-- Every number for fires, fuel chests and fuel logs. Tune balance here.

local FireConfig = {}

-- Fire
FireConfig.MaxFuel = 100 -- how much fuel a fire can hold
FireConfig.StartFuel = 60 -- fuel each fire starts with when the server opens

-- How much of a night a completely full fire lasts on its own (0.8 = 80% of the night).
-- Below 1 means players must refuel to survive a whole night.
-- The burn rate is worked out from this, so it scales with the night length.
FireConfig.FullFireLastsNightFraction = 0.8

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
