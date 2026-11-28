# Project Log

## Status

- **Phase 0 (Foundation):** complete, tested in Studio 2026-11-27
- **Phase 1 (Day/night cycle):** complete, tested in Studio 2026-11-27 (single player, multi-client, late join)
- **Next:** Phase 2, fire and fuel (plan proposed, waiting on approval)

## Design decisions (settled)

1. **Saves:** coins, upgrade levels, cosmetics, rebirths. **Resets every server:** fuel and the contents of a base. Nobody gets raided while offline.
2. **Getting caught by a monster:** knocked down, respawn at your base after a few seconds, drop what you were carrying. Nothing lost permanently.
3. **Fire out:** monsters can reach you and your barricades and block refueling. Bases are never destroyed. Barricades that get knocked down stay broken (no free respawn). They must be repaired or rebuilt with coins.
4. **Level-gap rule:** high-rebirth players can't steal much from brand-new players.
5. **Auto-refuel gamepass:** slow, capped drip while you're away from your base during a session. Never works while offline.
6. **Saving library:** ProfileStore (free, from the Toolbox).
7. **Workflow:** scripts pasted into Studio by hand, with GitHub as the source of truth. Rojo is optional later.
8. **Style:** Doors-like. Spooky, never gory.

## Studio objects the code expects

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

Code syncs into Studio with Rojo (`.\rojo.exe serve`, then Plugins > Rojo > Connect). Never edit these scripts inside Studio, because Rojo overwrites them.

## Config values

- `GameConfig.Version` = 0.0.1
- `GameConfig.Debug` = true (turn off before release)
- Cycle (real): Day 240s, Dusk 30s, Night 180s, Dawn 15s
- Cycle (Studio test): Day 30s, Dusk 10s, Night 30s, Dawn 5s (`CycleConfig.UseStudioDurations`)
- Lighting looks for each phase: `CycleConfig.Looks`. Code overrides manual Lighting settings during Play.

## Studio tips

- Multi-player testing (new Studio UI): Play dropdown > Server & Clients. The player window can take 10-20 seconds to appear. Use Add Player from the server window to add more.

## Known bugs

- Fixed: Git doesn't store empty folders, so Rojo never created `Client > Controllers`, and client Main waited for it forever. Main now treats a missing Controllers (or Services) folder as empty.

## Outstanding tasks


- Plan Phase 2 (fire and fuel) and get approval
