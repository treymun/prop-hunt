# AGENTS.md - guide for AI agents (opencode etc.) improving Prop Hunt

Read this whole file before changing anything. Keep it up to date when you change
how things work (it is the project's memory between sessions).

## What this is
A small multiplayer **prop hunt** game in **Godot 4.7** (GDScript, no C#), played
by a group of friends: one player hosts, the others join by IP. Hunters must find
and shoot props; props disguise themselves as objects on the map and hide.

## Run it
- Godot binary on the owner's PC: `C:\Users\treym\OneDrive\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe`
  (below written as `godot`).
- Play: `godot --path .` (menu: Host / Join).
- Two windows on one PC: `godot --path . -- --host --name=A` and `godot --path . -- --join=127.0.0.1 --name=B`.
- Dedicated server (no local player): `godot --headless --path . -- --dedicated --autostart=2`.
- Command-line options (after `--`):
  - Network: `--host`, `--dedicated`, `--join=IP`, `--port=N`, `--name=X`
  - Match (server): `--map=N` (0-based), `--hide-time=S`, `--hunt-time=S`, `--ratio=N` (players per hunter),
    `--autostart=N` (start rounds once N players are in)
  - Testing: `--bot` (local player plays itself), `--bot-chat=TEXT` (bot says it once; `_` = space),
    `--first-hunter=NAME` (that player hunts in round 1), `--quit-after=S`
  - Looking: `--screenshot=PATH --screenshot-delay=S` (or `=3,6,9` for several shots, saved as PATH_1.png ...;
    windowed only), `--camera=x,y,z,yaw_deg,pitch_deg` (fixed camera), `--open-menu` (host opens the Esc menu).
    USE THESE to look at every visual/UI change. Yaw 0 looks toward -Z; yaw 90 looks toward -X.
- Test runs that pass `--name` never overwrite the player's saved settings; keep it that way.

## Required checks before you finish any change
1. `godot --headless --path . --import` must print no `SCRIPT ERROR` / `Parse Error`.
2. `powershell -ExecutionPolicy Bypass -File tools/smoke_test.ps1` must print `SMOKE TEST PASSED` (~1.5 min).
   Scenario A: listen host + 1 client, two rounds. Scenario B: dedicated server + 3 clients, a map
   switch via the `/map 2` chat command, chat delivery, duplicate-name handling. Fails on any engine
   error. Run one scenario with `-Only A` / `-Only B` while iterating. Add checks for new features.
3. For visual/UI changes, take a `--screenshot` and look at it.
4. Commit each finished feature separately with a clear message. Never commit `.godot/`,
   `builds/`, or `tools/smoke_logs/`.

## Architecture (all code in `scripts/`, everything is built in code - few .tscn files)
| File | Role |
|---|---|
| `settings.gd` (autoload `Settings`) | Mouse sensitivity, FOV, volume, name, the host's match settings; saved to `user://settings.cfg` |
| `net.gd` (autoload `Net`) | ENet host/join/dedicated, roster `Net.players {peer_id: {name}}` (names made unique), input actions, CLI args (`Net.args`) |
| `main.gd` | Main menu, Esc menu (player settings + host match settings), debug camera/screenshots; creates/destroys the `Game` node at `/root/Main/Game` |
| `game.gd` | Map + players + round state machine (LOBBY -> HIDING -> HUNTING -> ROUND_OVER -> LOBBY), match settings, fair hunter rotation, shooting (+ sanity checks), scoring, recap, auto-taunts, chat + commands, kill feed, effects |
| `player.gd` | CharacterBody3D player: movement, smoothing of remote players, camera (1st person hunter + view gun / 3rd person prop), disguise with room check, unstuck, taunts + hunter "?" marker, spectator follow-cam, footsteps, test bot |
| `hud.gd` | All on-screen UI, recomputed every frame from game state; hit marker, damage flash, notices, chat box, recap |
| `map.gd` (`MapBuilder`) | Maps as data (`_def_warehouse`, `_def_office`): walls, furniture blocks, decoy rooms/surfaces, spawns, sky/sun; built in code with a fixed seed per map |
| `props.gd` (`PropLibrary`) | Disguisable props: collision shape/size + multi-part look (`parts`); cached meshes/materials |
| `sfx.gd` (`Sfx`) | Placeholder synthesized sounds (shots, hits, 6 taunts, footsteps, ...) |
| `ph.gd` (`PH`) | Enums (Team, Phase) and ALL tuning constants |

### Networking rules (breaking these causes desyncs - be careful)
- **Server = host = peer 1** and owns round state: `phase`, `time_left`, `round_num`, `status_text`,
  `map_id`, `hide_time`, `hunt_time`, `players_per_hunter`, `dedicated` (Game `PhaseSync`; changing
  `map_id` rebuilds the map on every peer via its setter), and per player `team`, `health`, `max_health`, `alive`, `score` (player `StateSync`).
  Only change these on the server (`if multiplayer.is_server()`).
- **Each player's own peer** owns `sync_pos`, `sync_look`, `sync_model_yaw`, `prop_id`
  (player `InputSync`). The owner writes them in `_publish()`; every other peer glides the body
  towards them in `_follow_remote()` (smoothing; snaps if > `REMOTE_SNAP_DISTANCE`).
  Don't sync `position` directly. The server moves a player only by calling `reset_to.rpc_id(owner, ...)`.
- When `prop_id` changes, the server rescales that prop's health (`_server_on_form_changed`).
- The player's `Collision` shape turns with `Model` (yaw), so long props like the couch are hit where they look.
- Clients *request* actions with RPCs to the server (`_server_shoot`); the server validates and
  applies them. One-off effects go out as `call_local` RPCs (`_feed`, `_shot_fx`, `_taunt`).
- Players are spawned only by the server through `Game/Spawner` (`spawn_function = _spawn_player`).
  Node name = peer id. Anything a peer needs to build a player must be in the spawn data.
- The map must be identical on every peer (same code + same seed). Decoys are not networked.
- `PropLibrary.PROPS` indexes and `MapBuilder.defs()` indexes are sent over the network: only **append**.
- On a dedicated server peer 1 has no player: never assume `get_player(1)` exists.
- Chat: clients call `game.send_chat(text)` -> server `_chat_request` -> `_chat` to all. Lines starting
  with `/` are commands (`_chat_command`), allowed for the host or anyone on a dedicated server.
- Scores and hunter turns are kept by player name on the server, so rejoining keeps them.

### Adding content
- **New prop:** append to `PropLibrary.PROPS` with `shape`/`size` (collision) and `parts` (look), then add
  its index to some map rooms/blocks. Check it with a `--camera` screenshot.
- **New map:** write `_def_<name>()` in `map.gd` (copy the Office one), append it in `defs()`.
  Rooms place decoys on the floor; blocks with `top`/`n` place decoys on furniture.
  Check with `--map=N --camera=...` screenshots from above and inside; keep paths between rooms open.
- New synced property? Add it to the right SceneReplicationConfig and give it a setter that
  updates visuals, like `team`/`prop_id` do.

## Working unattended (long autonomous sessions)
The owner often leaves an agent working for many hours with nobody watching. Rules:
- **One roadmap item at a time**, smallest useful version first. Loop: pick item -> implement ->
  required checks -> screenshot if visual -> update AGENTS.md (tick it, add notes) -> append to
  `WORKLOG.md` -> `git commit`. Then the next item. Do not stop after one item.
- **Never commit a failing build.** If an item still fails after 3 honest attempts, run
  `git checkout -- . && git clean -fd scripts scenes assets` to drop the attempt, write in `WORKLOG.md` what went wrong,
  mark the item `[~]` with a note, and move on.
- **Never** weaken or delete checks in `tools/smoke_test.ps1` to make it pass, never delete working
  features, never rewrite git history (`reset --hard` to older commits, `rebase`, `push --force`),
  never push, never touch files outside this folder, never install software system-wide.
- Don't ask questions - nobody will answer. Make a sensible choice, note it in `WORKLOG.md`.
- Prefer many small commits over one giant change. Keep each change easy to undo with `git revert`.
- When the roadmap's open items run out, add new ones yourself under "Agent ideas" (fun for a group
  of friends > polish > tech) and keep going.
- Every ~5 commits, run the full smoke test and play-check with screenshots that nothing regressed.

## Code style
- GDScript with static types (`var x: int`, `:=`). Avoid `:=` on Variant results (Dictionary
  lookups, `max()`), use `maxf/maxi/clampf` etc.
- Tabs for indentation. Log important events with `print("[PH] ...")` - the smoke test reads them.
- Tuning numbers go in `ph.gd`, not scattered in code.
- Keep the game runnable after every commit.

## Roadmap (do roughly in order; tick off and add notes as you go)
### Next up - make it fun with friends
- [x] Movement smoothing for remote players (exponential follow, see `_follow_remote`).
- [x] Hit marker + kill marker + sounds for the shooter; red damage flash for whoever got hurt; death confetti + sound.
- [x] Prop health scales with prop size (`PH.prop_max_health`), hunter heals `HUNTER_HEAL_ON_HIT` on a real hit.
- [x] Disguise refused / nudged to a nearby free spot if the new shape doesn't fit (`_find_free_spot`).
- [x] Unstuck key (U) moves you to the nearest free spot.
- [x] Taunts go through the server and give `SCORE_TAUNT` points (rate-limited server-side).
- [x] Scores across rounds (find, hunters win, survive, taunt) on the Tab scoreboard, sorted.
- [x] Fair hunter rotation (fewest times as hunter goes first).
- [x] Esc menu: sensitivity / FOV / volume sliders (saved), Resume, Leave.
- [x] 6 synthesized taunt sounds, random per taunt; hunters see a "?" where it came from.
- [x] Auto-taunt: props quiet for `AUTO_TAUNT_INTERVAL` seconds taunt automatically (no points).
- [x] Scores and hunter turns survive disconnect/rejoin (kept by name; names are made unique).
- [x] Spectator follow-cam (click / right click to switch, Space for free camera).
- [x] Round-end recap: survivors and what they were, best hunter, points leader.
- [x] Text chat (Y) and host commands (/start /map /hide /hunt /ratio).
- [x] First-person gun with recoil; tracers start at the gun.
- [ ] Hunter "scanner"/grenade ability with limited uses (classic counter to great hiding spots).
- [ ] Props: ability to stick to walls or ceilings? (needs care with physics)
- [ ] Spectators can chat only with other spectators (dead chat), to stop ghosting.
- [ ] Map vote at the end of each round instead of host-only choice.
- [ ] Kill cam: show the dead prop where it was spotted from.
### Content
- [ ] Real 3D prop models (.glb) instead of primitives; keep collision shapes simple.
- [x] Multi-part prop looks (handles, cushions, rings...), 23 props, two maps (Warehouse Block, Office).
- [ ] More maps (a house with two floors and stairs, a supermarket, a playground) - see "Adding content".
- [x] Footsteps (props quieter and scrape-y). [ ] Real recorded sound effects + music.
- [ ] Hunter weapons: shotgun spread, grenade with limited ammo.
- [ ] Hunter player model and walk animation (first-person gun view model is done).
### Online / quality
- [x] Host match settings (map, hide/hunt time, players per hunter) in the Esc menu, synced, saved.
- [x] Dedicated server mode (`--dedicated`); any player starts rounds there (Enter or /start).
- [x] Server sanity checks: fire rate and shot origin near the shooter's eyes. [ ] Movement speed limits.
- [ ] Internet play help: document port forwarding; consider a relay (e.g. Steam, or WebRTC with a signalling server).

### Agent ideas (add your own here)
- [ ] Main menu polish: title art, remember last IP, "how to play" panel.
- [ ] Round timer warning sounds (last 30 s / 10 s) and a louder final countdown.
- [ ] Props can "freeze" into a perfectly still pose with no idle bobbing; hunters see slight movement wobble.
- [ ] Hunter stamina for sprinting; props sprint slower when big.
- [ ] Spray-paint / decal on decoys that a hunter already shot (helps teams).
- [ ] End-of-match screen after N rounds with an MVP and fun stats (most taunts, longest survivor).
- [ ] Per-map minimap or room name labels on the HUD.
- [ ] Performance check with 16 bots on the dedicated server (look for frame time / bandwidth issues).

## Known limitations (now)
- Client-authoritative movement (fine for friends, trivially cheatable).
- Remote smoothing is a simple follow (no buffered interpolation/extrapolation); on high ping players lag ~1 frame of the network behind.
- The server's hit check uses the server's (smoothed) copy of a prop, so very fast-moving props can be slightly behind.
- Props are built from primitive shapes (no imported models yet); maps have no ceilings (sunlit).
