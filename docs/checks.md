# Checks before you finish
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2, as it was; the short version is on the start page.

## Required checks before you finish any change
1. `godot --headless --path . --import` must print no `SCRIPT ERROR` / `Parse Error`.
2. `powershell -ExecutionPolicy Bypass -File tools/smoke_test.ps1` must print `SMOKE TEST PASSED` (the whole test: before every release).
   **Faster in between (1.31.1):** run only what your change touches: `tools/smoke_pick.ps1 [-Base REF] [-Why]` names the scenarios for
   the files changed since REF (default origin/master) plus the uncommitted ones, and `smoke_test.ps1 -Only A,UP,KT` runs a list in one
   go (one import, one sound check). `smoke_test.ps1` itself changed = everything. Add a rule to `smoke_pick.ps1` for a new script.
   **Early endings:** a scenario's last `Wait-All` gets its checks as `$tail`; every 2 s they are tried on the logs so far, and once all
   of them pass the games are told to quit through `--quit-file` (main.gd, the same way as `--quit-after`), then the same checks run on
   the finished logs. Write new scenarios that way (see any of them), with at least one check that something happened: checks that
   only say "no error" would pass at once. Anything that starts programs or changes files stays out of `$tail`.
   The last line before the result gives each scenario's seconds ("Times ...").
   Scenario A: listen host + 1 client, two rounds, map vote to Office, the `/laststand off` command,
   the lobby MOTD reaching the client, the client's generated `--sfx-dir` sound-file override (other
   sounds must still synthesize) and the Warehouse and Office decoy-density guards (Warehouse 600-800, Office 650-850). Scenario B: dedicated server
   + 3 clients, a map switch via the `/map 2` chat command, chat delivery, duplicate-name handling.
   Scenario C: Last Stand (1 hunter vs 2 props, last prop gets armed). Scenario E: dead chat - a prop is
   killed via `--kill-player`, its line must not reach the living hunter; the dead bot also flies the
   free camera (`--bot-freecam`) and the camera resets on respawn. Scenario L: Last Stand disabled
   with `--last-stand=0`, the last prop must never get a sniper. Scenario S: 1 hunter vs 1 prop, the lone
   prop is armed at 30 s left. Scenario T: a calm 32 s hunt crosses the 30 s timer warning. Scenario G:
   a hunter bot switches to the shotgun and fires its pellets. Scenario M: a 1-round match ends with the
   MVP summary and score reset. Scenario H: the two-storey House map builds on every peer at night
   (`--night=1`, hunter flashlights) and a round runs (decoy guard 700-880 since the 1.15.0 lawn fill).
   Scenario I: the Supermarket map builds on every peer (decoy density 420-600, 300+ static shelf stock) and a round runs. Scenario J: the Playground park
   builds on every peer and a round runs, with a decoy-density guard (380-500 since the 1.15.0 lawn fill). Scenario W: `--weather=rain` gives a client the rain view and
   sound, and the `/weather snow` chat command switches every peer to snow live. Scenario K: the School map builds on every peer and a round
   runs (decoy guard 900-1100). Current decoy guards, all maps: Warehouse 600-800, Office 650-850, House
   700-880, Supermarket 420-600, Playground 380-500, School 900-1100 (dated roadmap entries below quote the
   150-220 guard of their time). Scenario O: no two separate areas of a map share a room name
   (`tools/room_names.gd`; an L- or U-shaped room may use several touching rects); every map keeps 85%+ of
   its decoys with a look-alike within 8 m (`tools/lookalike_audit.gd`) and logs its twin pass; a hunter
   walking across the Playground shoe pair is not stopped by it (`--walk-test`, step-up); `--bind` puts
   shoot and a vote slot on mouse buttons. Scenario Q: a client reports impossible position jumps (`--teleport-hack`) and the server snaps it
   back. Scenario R: a late joiner spectates during round 1 and plays round 2. Scenario U: the host quits and
   the client returns to the menu with a clear message. Scenario N: LAN discovery - a client started with
   `--discover-join=LanHost` finds the dedicated server's UDP beacon (carrying its random game port) and
   joins through it. Scenario F: the Official server button - a menu client sees a local dedicated server
   online through `--status-port` and joins with `--official-join`; one pointed at a dead address shows
   "not answering" and fails with the restart hint; the official ports match `server/prophunt.service`.
   Scenario Z: lag compensation - `tools/lag_comp_check.gd` (ray-vs-shape maths and the rewind cap), then a
   hunter bot whose shots are held back 200 ms fires at a strafing prop: with lag compensation at least 80%
   hit, without it at most half do. Scenario X: the taunt wheel (big/medium/small score +3/+2/+1 and are
   heard as 3/2/1 sounds, a too-early taunt is refused), each team's first-time tips (props four, hunters three), and
   `tools/tuning_check.gd` (grenade falloff, taunt sizes), `tools/gun_check.gd` (every gun file of `scripts/guns/` complete, 1.31.2); since 1.18.0 also the muffled hiding music, the
   last-30-s intensity layer and a footstep/taunt muffled by a wall. Scenario P: the dedicated lobby -
   the countdown starts over on each join, "X joined"/"X left" feed lines, the automatic hunt time, a spawn
   pair 30 m+ apart, a round voided (no survival points) when its only hunter leaves, the brightness
   setting, server traffic under 40 KB/s with 3 players. Scenario RL: switching weapon mid reload keeps the
   AK's rounds, an empty AK reloads on the trigger, a killed hunter only watches hunters (no prop labels,
   no free camera), and with the host option a found prop comes back as a hunter. O also runs
   `tools/spawn_check.gd`, and A checks the Round MVP comes from that round's points. Scenario V: join rules - a client with another build version is refused with a
   clear message, a non-admin's command and a wrong `/login` are refused on a dedicated server, an admin's
   `/login` + command works, `/bots` is refused without `--allow-bots`. Q also refuses a 20-shot burst
   (`--fire-hack`) and an out-of-reach disguise (`--disguise-hack`, remote in C too); S hides the hunter's
   HUD and the blindfold must stay up. Fails on any engine error.
   Since 1.24.0: V also checks that the first player on a dedicated server runs the match settings and the next one
   takes over; IN infection, the play of the round and experience; MI thrown voices and ghosts (opens a small
   window, because lamps are not built headless); VO voice chat; SK a server whose socket fails; PK picking a disguise
   (1.26.0: `tools/pick_check.gd` on every map, then `--pick-test`, a client with the real key and mouse wheel).
   Since 1.27.0: HB shots against every prop's real shape, the grenade's flight, fakes that fall, limp bodies; RU the
   lone hunter's second life, side jobs, even hunter turns; KT hunter tools; FF a fallen fake lies in the same place on every screen and
   stands again next round; KV vote to kick, the closed door, a hunter who is away.
   Since 1.28.0: UP the update button against a pretend GitHub: breaks off twice, a damaged file, the two programs change places;
   SB a player's PC, then the server, says nothing for 9 s over every map it loads, and nobody is dropped.
   Since 1.29.0: LB the lobby: ready, taken back, somebody away, who was shown as the next hunter hunts, map and night together are one
   build that the players finish before a slow server, the game's own countdowns (25 s, then 10 s), which hold while the Match menu is open,
   and a press while the server still builds its map.
   Since 1.29.0: HB also runs `tools/walk_preview.gd`: how the three people walk, in numbers (feet apart, sliding, sinking, knees, jumps), and that their clothes' maps exist,
   and `tools/break_check.gd`: every prop has good pieces to break into, none of them still looks like the prop, they stay this side of walls, calm down and are gone in time. MI (the only window) sees one break for real.
   FU the taunt fuse (one prop after the other, only the one concerned knows, a taunt puts it out, the last call) and careful mode (speed, steps that others
   see, breaking out of a freeze).
   DU the Last Stand: the rules (`tools/duel_check.gd`: clock, rifle cone, when and where a room call comes), nobody can shoot in the head start, the hunters
   are told the room of a quiet sniper, no running with the eye at the scope, the film for a sniped hunter, who looks through the sniper's eyes and who may not,
   the picture after the camera key (Pat has a small window), how the duel ends for everybody. IN also checks that a found prop who hunts in a moment sees hunters only.
   Since 1.30.0: GN the baked floors still fit the maps; GM the shooter modes, bots against bots (even sides, no shots at the own side, a result, back to prop
   hunt, the room moves on, the bomb is planted); ZO Zombies (waves, shopping, joining late, the big one, going down, the end); MR rules of their own for a mode, who may change them;
   GN also walks every map for places where no zombie can get at you (`tools/perch_check.gd`). Z also checks `LagComp.ray_person`.
   Run one scenario with `-Only A` / `-Only B` / `-Only C` / `-Only E` /
   `-Only L` / `-Only S` / `-Only T` / `-Only G` / `-Only M` / `-Only H` / `-Only I` / `-Only J` /
   `-Only W` / `-Only V` / `-Only K` / `-Only Q` / `-Only R` / `-Only U` / `-Only N` / `-Only F` / `-Only Z` /
   `-Only X` / `-Only P` / `-Only RL` / `-Only O` / `-Only MC` / `-Only MN` / `-Only IN` / `-Only MI` /
   `-Only PK` / `-Only VO` / `-Only SK` / `-Only HB` / `-Only RU` / `-Only KT` / `-Only FF` / `-Only KV` / `-Only UP` / `-Only SB` / `-Only LB` / `-Only DU` / `-Only GN` / `-Only GM` / `-Only ZO` / `-Only MR` while iterating. Add checks for new features.
   Optional scenario D: `-Only D` starts a 12-bot dedicated server for two rounds with `--perf-log` and
   fails if the worst server process frame time is over 16 ms. It is not part of the normal run.
   Before the scenarios it runs `godot --headless -s tools/sfx_list.gd -- --check` and fails when a
   sound played in `scripts/` is missing from `Sfx.CATALOG` (the ElevenLabs slot list).
   Note: if several bots quit in the same instant, ENet can log "Unable to send packet" - end
   scenarios with the server quitting first (like C) instead of hiding the error.
   Scenario C depends on the hunter bot finding a prop within 35 s, which is random (passed 5 of 6 runs in 1.21.0, 3 of 6 in 1.20.0, 1 of 6 in 1.19.1).
   If C fails only with "never got the sniper", run that scenario again before assuming a bug. L's hunter
   uses `--bot-seek` (1.20.0), so an L "never found a prop" is worth a look.
   RL fails when its Gunner happens to find the only prop in the first seconds ("every prop was found" before the reloads): run it again.
   Scenario MC (1.21.0) runs the map checker `tools/map_check.gd` on all six maps, plus its `--self-test`.
   **After any change to a map run it yourself** (`godot --headless --path . -s tools/map_check.gd -- --maps=N`,
   about 12 s a map), then `tools/spawn_check.gd`. Make builds with `tools/build.ps1` (checks the maps,
   compares the graphics settings, exports, updates the Desktop copy; since 1.31.2 it skips the two checks and the packs when nothing they
   read changed since they last passed; `-Full` runs both checks anyway: use it for every release. An unchanged pack keeps its bytes
   even with `-Full`, so players who have it download nothing; `-Repack` exports it anyway); `server/deploy.sh` runs the same map check before its export.
   **After any change to light, materials, plants or anything that asks `Materials.quality()`** run the fair graphics check (1.28.0; needs
   a window, 25-40 s a map): `godot --path . --resolution 960x540 --position 4000,4000 -s tools/fair_check.gd -- --maps=N [--list] [--out=DIR]`.
3. For visual/UI changes, take a `--screenshot` and look at it.
4. Commit each finished feature separately with a clear message. Never commit `.godot/`,
   `builds/`, or `tools/smoke_logs/`.
