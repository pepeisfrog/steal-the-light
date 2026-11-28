# Steal the Light

Co-op/competitive Roblox survival game. Keep your fire burning through the night, and steal fuel from rival bases.

- **Code:** Claude, stored here
- **Map, models, lighting, thumbnails:** built in Roblox Studio (saved to Roblox, not to this repo)

## Where each file goes in Roblox Studio

For now we copy scripts into Studio by hand. The file name ending tells you what type of script to create:

| Ending | Create this in Studio |
|---|---|
| `.server.luau` | **Script** |
| `.client.luau` | **LocalScript** |
| `.luau` (anything else) | **ModuleScript** |

The script's name in Studio is the file name without the ending. For example, `Main.server.luau` becomes a Script named `Main`.

| Repo folder | Studio location |
|---|---|
| `src/shared/` | ReplicatedStorage > Shared |
| `src/server/` | ServerScriptService > Server |
| `src/client/` | StarterPlayer > StarterPlayerScripts > Client |

`default.project.json` is for Rojo, in case we switch to automatic syncing later. You can ignore it for now.

See `docs/PROJECT_LOG.md` for what's built, the object names the code expects, and what's next.
