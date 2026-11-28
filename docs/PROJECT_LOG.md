# Project Log

## Status

- **Phase 0 (Foundation):** complete, tested in Studio 2026-11-27
- **Next:** Phase 1, the day/night cycle (plan proposed, waiting on approval)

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

## Scripts

| File | Type | Studio location |
|---|---|---|
| `src/shared/Config/GameConfig.luau` | ModuleScript | ReplicatedStorage > Shared > Config > GameConfig |
| `src/shared/Remotes.luau` | ModuleScript | ReplicatedStorage > Shared > Remotes |
| `src/server/Main.server.luau` | Script | ServerScriptService > Server > Main |
| `src/server/Services/MapCheckService.luau` | ModuleScript | ServerScriptService > Server > Services > MapCheckService |
| `src/server/Services/PlayerService.luau` | ModuleScript | ServerScriptService > Server > Services > PlayerService |
| `src/client/Main.client.luau` | LocalScript | StarterPlayer > StarterPlayerScripts > Client > Main |

Code syncs into Studio with Rojo (`.\rojo.exe serve`, then Plugins > Rojo > Connect). Never edit these scripts inside Studio, because Rojo overwrites them.

## Config values

- `GameConfig.Version` = 0.0.1
- `GameConfig.Debug` = true (turn off before release)

## Known bugs

- Fixed: Git doesn't store empty folders, so Rojo never created `Client > Controllers`, and client Main waited for it forever. Main now treats a missing Controllers (or Services) folder as empty.

## Outstanding tasks


- Plan Phase 1 (day/night cycle) and get approval
