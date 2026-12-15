# Networking rules
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2, as they were. Breaking these causes desyncs.

### Networking rules (breaking these causes desyncs - be careful)
- **Server = host = peer 1** and owns round state: `phase`, `time_left`, `round_num`, `status_text`,
  `map_id`, `night`, `weather`, `hide_time`, `hunt_time`, `players_per_hunter`, `match_rounds`, `last_stand_on`, `vote_counts`,
  `dedicated` (Game `PhaseSync`; changing
  `map_id` or `night` rebuilds the map on every peer via its setter), and per player `team`, `health`, `max_health`, `alive`, `score`, `finds`, `taunts`, `deaths`, `survived`, `armed`, `look` (player `StateSync`).
  Only change these on the server (`if multiplayer.is_server()`).
- **Each player's own peer** owns `sync_pos`, `sync_look`, `sync_model_yaw`, `prop_id`
  (player `InputSync`). The owner writes them in `_publish()`; every other peer glides the body
  towards them in `_follow_remote()` (smoothing; snaps if > `REMOTE_SNAP_DISTANCE`).
  Don't sync `position` directly. The server moves a player only by calling `reset_to.rpc_id(owner, ...)`.
- When `prop_id` changes, the server first validates it (`player._server_refuses_form`, 1.14.0): in
  HIDING/HUNTING a living prop may only take the form of a decoy, a clone or (1.26.0) stock that looks like one
  (`PickRank.sources`) it can see within
  `DISGUISE_RANGE` + prop camera distance + `DISGUISE_SERVER_SLACK`, at most once per `DISGUISE_COOLDOWN`
  (0.25 s jitter allowed), never while armed. A refused value is not applied on the server and the owner
  gets `_disguise_refused` (switch back). Changes that keep the form (-1 <-> 0, the spawn crate) and the
  lobby/round-start resets are not checked; `start_round` resets `prop_id` on the server first. Then the
  server rescales the prop's health (`_server_on_form_changed`) with a carried fraction, so switching back
  and forth can never round health up.
- **Picking a disguise (1.26.0):** until 1.25.0 the key took whatever one thin line through the middle of the screen hit, with
  nothing on the screen to show it. Now `PropPick` ranks everything round the crosshair (`PickRank.rank`): the nearest wins, small
  things get a head start of up to `EASE` degrees, the mouse wheel goes through the other kinds, the key takes what is
  outlined. Stock and dressing count too when their kind has a real fake on that map (cars and park lamps stay scenery).
  `tools/pick_check.gd` aims 1 degree off at a third of all things: small ones right 89-100 % (before 60-85 %), all of them
  reachable with the wheel. After changing the numbers run it, and `-Only PK`. One job a frame in `_physics_process`, or shelves
  full of tins stutter (it was 13 ms in one frame, now 2).
- The player's `Collision` shape turns with `Model` (yaw), so long props like the couch are hit where they look.
- Clients *request* actions with RPCs to the server (`_server_shoot`); the server validates and
  applies them. One-off effects go out as `call_local` RPCs (`_feed`, `_shot_fx`, `_taunt`).
- Server movement sanity check: a remote player's reported `sync_pos` that repeatedly jumps faster than
  `PH.MAX_SPEED_CHECK` (25 m/s, well above sprint + speed burst) is snapped back with `reset_to` and logged;
  the host's own player is trusted. `--teleport-hack` is the smoke test hook.
- Players are spawned only by the server through `Game/Spawner` (`spawn_function = _spawn_player`).
  Node name = peer id. Anything a peer needs to build a player must be in the spawn data.
- Grenades are spawned only by the server through `Game/GrenadeSpawner` (`_spawn_grenade`): the server
  moves it in traced steps (`Grenade`, since 1.27.0 no physics body), clients get a copy whose position/rotation is synced. The fuse
  timer and damage run on the server; the explosion is an RPC (`_grenade_fx`).
- The map must be identical on every peer (same code + same seed). Decoys are not networked.
- `PropLibrary.PROPS` indexes and `MapBuilder.defs()` indexes are sent over the network: only **append**.
- On a dedicated server peer 1 has no player: never assume `get_player(1)` exists.
- Chat: clients call `game.send_chat(text)` -> server `_chat_request` -> `_chat` to all. Lines starting
  with `/` are commands (`_chat_command`), allowed for `game.is_admin(peer)`: the listen host, or on a
  dedicated server a player who sent `/login <--admin-password>` (5 wrong tries, then ignored). `/bots`
  on a dedicated server also needs `--allow-bots`. The client Start key (`_request_start`) uses the same rule.
- Join: a client's first RPC is `Net._register(name, version)`; the server refuses any other build
  (`Net.game_version()`, from `application/config/version`) with `_version_mismatch` and drops the peer.
  Keep `_register`'s signature; declare new `Net` RPCs after it (pre-1.14 builds send only the name and
  are refused too, though Godot's own RPC checksum errors are logged for them).
- Rules (1.14.0): taunts score only in HUNTING (a taunt while hunters are blindfolded plays but gives 0);
  auto-taunts also hit frozen props; a round needs `MIN_ROUND_PLAYERS` (2) unless `--allow-solo`; the
  hunter rotation (`_times_hunter`) resets with each match and a new name starts at the fewest turns of
  the players present; props sprint on the same stamina as hunters; `_find_free_spot` (disguise and
  unstuck) only accepts spots with a clear straight line from the player (ignoring only what its current
  shape is stuck in). Balance: `HUNTER_HEAL_ON_HIT` 2, AK `DECOY_PENALTY` 3, `SHOTGUN_DECOY_PENALTY` 2.
- Info and visuals (1.14.0): props hit by a scanner get a "scanned" notice (not who or where); the HUD
  top bar shows "N props left" in HIDING/HUNTING; other players see a hunter's current gun (the weapon is
  part of `player._visual_key`; `PropLibrary.make_human_visual(..., gun)`); a late joiner gets the decoy
  copies already standing (`game._send_clones_to` / `_late_clone`, smoke Y); rain and snow hide on
  contact with a `GPUParticlesCollisionHeightField3D` ("RoofMap", 1 m steps around the camera), so no
  weather falls indoors; the hunter flashlight casts shadows (walls stop it); the results card and text
  summary list every player (two columns past 8).
- Weapons (1.14.0): no hunter weapon fires while `reloading` (server refuses, client blocks); a shotgun
  blast pays the fake-prop penalty only when none of its pellets hit a real prop; grenade damage and the
  grenade's fake-prop penalty need a clear line from the blast (`game._blast_reaches`: world geometry,
  incl. other decoys, blocks it), and non-lethal grenade hits are not announced in the feed (the thrower
  gets a hit marker and health tag; kills still are).
- Fire rate: `handle_shot` books a next-shot slot per shooter (one cooldown on from the later of now and the
  last slot) and accepts shots up to `SHOT_JITTER_SLACK` early, so the average can never beat the cooldown.
- LAN discovery is one-way and never part of gameplay: the server broadcasts a JSON beacon (name, map,
  `players`/`max`, phase, game port, version, a per-process id) to UDP `PH.DISCOVERY_PORT`
  (`DEFAULT_PORT + 1`) every 1 s while hosting, both to `255.255.255.255` and `127.0.0.1`.
  Menu-only clients bind that port and keep beacons for `PH.LAN_GAME_EXPIRE` (4 s); only one
  process per PC can listen, so a busy port logs one line and the manual IP join still works.
  `Net.lan_info_provider` is set by the server Game and read at send time, so the list stays live;
  `Net.leave()` stops the beacon. The beacon carries the real game port, so `--port`/random test
  ports work. Never trust beacon text beyond display: joining still goes through the normal ENet path.
- Scores and hunter turns are kept by player name on the server, so rejoining keeps them.
