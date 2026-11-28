-- MovementConfig (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Config > MovementConfig
--
-- Walking, sprinting and stamina. Upgrades later just change these numbers per player.

local MovementConfig = {}

MovementConfig.WalkSpeed = 16 -- Roblox default
MovementConfig.SprintSpeed = 24

-- Stamina
MovementConfig.StaminaMax = 100
MovementConfig.SprintDrainPerSecond = 20 -- 100 / 20 = 5 seconds of sprint from full
MovementConfig.RegenPerSecond = 25 -- 100 / 25 = 4 seconds to refill from empty
MovementConfig.RegenDelay = 1 -- seconds after you stop sprinting before stamina refills
MovementConfig.MinStaminaToStart = 20 -- can't START a new sprint below this (stops stutter-sprinting)

-- Carrying logs slows you down (applies to walking and sprinting).
MovementConfig.SlowPerLog = 1 -- 5 logs = 16 - 5 = 11 walk speed (slower than a Crawler)
MovementConfig.MinSpeed = 8 -- never slower than this

return MovementConfig
