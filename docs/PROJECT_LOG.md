# Project Log

## Status

- **Phase 0 (Foundation):** complete, tested in Studio 2026-11-27
- **Phase 1 (Day/night cycle):** complete, tested in Studio 2026-11-27 (single player, multi-client, late join)
- **Phase 2 (Fire and fuel):** complete, playtested and tuned 2026-11-28
- **Phase 3 (Crawler):** complete, tested 2026-11-28
- **Phase 3.5 (Sprint and stamina):** complete, tested 2026-11-28
- **Phase 4 (Base ownership):** code written, waiting on Studio test
- **Next:** Phase 5, stealing

## Design decisions (settled)

1. **Saves:** coins, upgrade levels, cosmetics, rebirths. **Resets every server:** fuel and the contents of a base. Nobody gets raided while offline.
2. **Getting caught by a monster:** knocked down, respawn at your base after a few seconds, drop what you were carrying. Nothing lost permanently.
3. **Fire out:** monsters can reach you and your barricades and block refueling. Bases are never destroyed. Barricades that get knocked down stay broken (no free respawn). They must be repaired or rebuilt with coins.
4. **Level-gap rule:** high-rebirth players can't steal much from brand-new players.
5. **Auto-refuel gamepass:** slow, capped drip while you're away from your base during a session. Never works while offline.
6. **Saving library:** ProfileStore (free, from the Toolbox).
7. **Workflow:** GitHub is the source of truth, synced into Studio with Rojo. Claude manages the scripts AND the gameplay skeleton (Bases, MonsterSpawns, FuelSpawns, ServerStorage > Monsters folder). Austin's hand-built art goes in Workspace > Map, which Rojo never touches. To move a base or spawn point, change `LAYOUT` in `tools/build_map.py`, run it, and push.
13. **Bases:** 8 bases in a ring (radius 160) around a shared middle. Server size 8 (set on Creator Hub > Places > Access > Maximum Visitor Count). Players get the lowest free base, spawn there, and can only deposit into their own chest. Leaving holds your base for 60s; rejoin in time and it's untouched. Bases without an owner present don't burn fuel, count nights, or get waves.
12. **Art:** Claude builds part-based models, map generation, lighting, effects, UI and code animation. Austin can drop a custom model into ServerStorage > Monsters (same name, e.g. `Crawler`) to replace a code-built one.
8. **Style:** Doors-like. Spooky, never gory.
9. **Fire feeding:** automatic. The fire pulls from its chest whenever it has room, so the chest acts as the fire's backup tank.
10. **Difficulty is per base, never per server.** Each base counts its own nights (`BaseNight`), starting at 1 when its owner gets it. Fuel drain, monster count and monster strength all scale off that count, so joining a server late never punishes you. Nights never get longer; the shared clock is the same for everyone.
    - Fuel drain: +10% per base night, capped at 2x.
    - Monsters (Phases 3 and 8): each base gets its own wave scaled to its BaseNight. Roaming monsters (Stalkers) scale to the player they're chasing. All difficulty caps out.
11. **Monsters:** Crawler (swarm, avoids light), Stalker (fast hunter outside light), Mauler (renamed from "Brute": tanky, pushes into dim light, breaks barricades).
    - Fire upgrades (Phase 6): higher tiers hold more fuel and throw a bigger safe zone but burn somewhat faster. Always a net win, so upgrading never feels like a punishment.

## Studio objects the code expects

Bases, MonsterSpawns and FuelSpawns are generated from `tools/build_map.py` into `map/*.model.json` and synced by Rojo. Don't edit them in Studio.

| Object | Type | Location | Notes |
|---|---|---|---|
| Bases | Folder | Workspace | |
| Base_1, Base_2, ... | Model | Workspace > Bases | Named exactly `Base_<number>` |
| Boundary | Part | inside each base | Anchored, CanCollide off |
| FirePit | Part | inside each base | Anchored |
| FireAttachment | Attachment | inside FirePit | |
| FuelChest | Part | inside each base | Anchored |
| SpawnPoint | Part | inside each base | Anchored, CanCollide off |
| MonsterSpawns | Folder | Workspace | |
| Spawn | Part | Workspace > MonsterSpawns | Anchored, invisible, one or more |
| Monsters | Folder | ServerStorage | |
| Atmosphere | Atmosphere | Lighting | Code controls it during Play |
| FuelSpawns | Folder | Workspace | |
| Spawn | Part | Workspace > FuelSpawns | Anchored, CanCollide off, invisible. 14 total: 6 in the middle ring plus 1 between each pair of bases (see tools/build_map.py) |

## Scripts

| File | Type | Studio location |
|---|---|---|
| `src/shared/Config/GameConfig.luau` | ModuleScript | ReplicatedStorage > Shared > Config > GameConfig |
| `src/shared/Remotes.luau` | ModuleScript | ReplicatedStorage > Shared > Remotes |
| `src/server/Main.server.luau` | Script | ServerScriptService > Server > Main |
| `src/server/Services/MapCheckService.luau` | ModuleScript | ServerScriptService > Server > Services > MapCheckService |
| `src/server/Services/PlayerService.luau` | ModuleScript | ServerScriptService > Server > Services > PlayerService |
| `src/client/Main.client.luau` | LocalScript | StarterPlayer > StarterPlayerScripts > Client > Main |
| `src/shared/Config/CycleConfig.luau` | ModuleScript | ReplicatedStorage > Shared > Config > CycleConfig |
| `src/server/Services/CycleService.luau` | ModuleScript | ServerScriptService > Server > Services > CycleService |
| `src/client/Controllers/LightingController.luau` | ModuleScript | StarterPlayerScripts > Client > Controllers > LightingController |
| `src/client/Controllers/HudController.luau` | ModuleScript | StarterPlayerScripts > Client > Controllers > HudController |
| `src/shared/Config/FireConfig.luau` | ModuleScript | ReplicatedStorage > Shared > Config > FireConfig |
| `src/server/Services/FireService.luau` | ModuleScript | ServerScriptService > Server > Services > FireService |
| `src/server/Services/FuelService.luau` | ModuleScript | ServerScriptService > Server > Services > FuelService |
| `src/client/Controllers/FireController.luau` | ModuleScript | StarterPlayerScripts > Client > Controllers > FireController |
| `src/shared/Config/MonsterConfig.luau` | ModuleScript | ReplicatedStorage > Shared > Config > MonsterConfig |
| `src/server/Services/MonsterService.luau` | ModuleScript | ServerScriptService > Server > Services > MonsterService |
| `src/server/Monsters/MonsterModels.luau` | ModuleScript | ServerScriptService > Server > Monsters > MonsterModels (code-built models; custom model in ServerStorage > Monsters overrides) |
| `src/server/Monsters/CrawlerAI.luau` | ModuleScript | ServerScriptService > Server > Monsters > CrawlerAI |
| `src/client/Controllers/MonsterAnimController.luau` | ModuleScript | StarterPlayerScripts > Client > Controllers > MonsterAnimController |
| `src/shared/Config/MovementConfig.luau` | ModuleScript | ReplicatedStorage > Shared > Config > MovementConfig |
| `src/server/Services/MovementService.luau` | ModuleScript | ServerScriptService > Server > Services > MovementService |
| `src/client/Controllers/SprintController.luau` | ModuleScript | StarterPlayerScripts > Client > Controllers > SprintController |
| `src/server/Services/BaseService.luau` | ModuleScript | ServerScriptService > Server > Services > BaseService |

Code syncs into Studio with Rojo (`.\rojo.exe serve`, then Plugins > Rojo > Connect). Never edit these scripts inside Studio, because Rojo overwrites them.

## Config values

- `GameConfig.Version` = 0.0.1
- `GameConfig.Debug` = true (turn off before release)
- Cycle (real): Day 240s, Dusk 30s, Night 180s, Dawn 15s
- Cycle (Studio test): Day 30s, Dusk 10s, Night 30s, Dawn 5s (`CycleConfig.UseStudioDurations`)
- Lighting looks for each phase: `CycleConfig.Looks`. Code overrides manual Lighting settings during Play.
- Fire: max 100 fuel, starts at 60. On a base's first night, a full fire lasts 1.5 nights. Burns 10% faster per base night, capped at 2x. Radius runs from 30 studs (full) down to 6 (almost out).
- Chest holds 100. 10 fuel per log. Carry limit 5 logs. Logs respawn after 20s during the day. At night, at most 2 logs are out at once, respawning every 40s. Logs glow faintly (8-stud range).
- Crawler: speed 14 (players 16; raised from 10 on 2026-11-28), 30 HP, 15 damage per hit, 1.2s cooldown, detects players within 60 studs, lurks 3 studs outside light. Wave = 3 + 1 per 2 base nights, max 8 per base. Server cap 40 monsters.
- Movement: walk 16, sprint 24. Stamina 100, drains 20/s (5s sprint), refills 25/s after a 1s pause, can't start a sprint below 20. Each carried log: -1 speed (min 8).
- Night look brightened 2026-11-28 after playtest feedback (too dark to find logs).

## Studio tips

- Multi-player testing (new Studio UI): Play dropdown > Server & Clients. The player window can take 10-20 seconds to appear. Use Add Player from the server window to add more.

## Fixes from playtesting

- 2026-11-28: Crawlers got stuck on the fire pit block. They now circle a dead fire instead of walking into it, sidestep with a hop when they stop making progress, and don't collide with each other.
- 2026-11-28: FirePit was floating (placed at Y 6). Correct Y is 0.5 on the standard baseplate (top of ground = 0).

## Known bugs

- Fixed: Git doesn't store empty folders, so Rojo never created `Client > Controllers`, and client Main waited for it forever. Main now treats a missing Controllers (or Services) folder as empty.

## Outstanding tasks



- Release prep: real movement anti-cheat (speed/teleport checks). Server-set WalkSpeed doesn't stop client-side speed hacks.
- Phase 6: stamina upgrades
- Pathfinding for monsters once the map has walls and buildings (currently straight-line movement)
- Phase 5: dropping carried logs on death (currently they're just lost)
