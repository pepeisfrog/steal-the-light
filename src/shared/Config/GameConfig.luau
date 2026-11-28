-- GameConfig (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Config > GameConfig
--
-- Game-wide settings. Each system gets its own config file later
-- (CycleConfig, FireConfig, ...) as we build it.

local GameConfig = {
	-- Bump this when we publish a new build so the Output shows which version is running.
	Version = "0.0.1",

	-- While true, systems print extra information to the Output window.
	-- Turn off before release.
	Debug = true,
}

return GameConfig
