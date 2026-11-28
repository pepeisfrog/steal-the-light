-- MonsterConfig (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Config > MonsterConfig
--
-- Monster stats and wave sizes. Tune balance here.
-- Difficulty follows each base's own night count (BaseNight), never the server's.

local MonsterConfig = {}

-- Hard cap on monsters alive at once in the whole server, to protect performance.
MonsterConfig.MaxMonstersPerServer = 40

-- How often monster brains think, in seconds. Lower = smarter but more server work.
MonsterConfig.AITickSeconds = 0.25

MonsterConfig.Crawler = {
	WalkSpeed = 14, -- players walk at 16, so you can barely outrun one
	Health = 30,
	Damage = 15, -- per hit
	AttackRange = 4.5, -- studs
	AttackCooldown = 1.2, -- seconds between hits

	DetectRange = 60, -- notices players within this many studs
	LightBuffer = 3, -- how far outside the light's edge it lurks, in studs

	-- Wave size for a base on its Nth night:
	--   WaveBase + 1 extra every WaveExtraEveryNights nights, capped at WaveMax
	WaveBase = 3,
	WaveExtraEveryNights = 2,
	WaveMax = 8,

	RetreatSeconds = 4, -- how long it crawls away at dawn before vanishing
}

return MonsterConfig
