# AGENTS.md - guide for AI agents (opencode etc.) improving Prop Hunt

Read this whole file before changing anything. Keep it up to date when you change
how things work (it is the project's memory between sessions).

## What this is
A small multiplayer **prop hunt** game in **Godot 4.7** (GDScript, no C#), played
by a group of friends: one player hosts, the others join by IP. Hunters must find
and shoot props; props disguise themselves as objects on the map and hide.
Since 1.30.0 the host can also pick a **shooter mode** (Team Deathmatch, Free for All, Hold the Room, Bomb) or **Zombies**
on the same maps. Prop hunt stays as it is: its numbers and its way of shooting are its own (see "Rules of the 1.30.0 features").

## Run it
- Godot binary on the owner's PC: `C:\Users\treym\OneDrive\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe`
  (below written as `godot`).
- Play: `godot --path .` (menu: Host / Join).
- Two windows on one PC: `godot --path . -- --host --name=A` and `godot --path . -- --join=127.0.0.1 --name=B`.
- Dedicated server (no local player): `godot --headless --path . -- --dedicated --autostart=2`.
- Command-line options (after `--`):
  - Network: `--host`, `--dedicated`, `--join=IP`, `--port=N`, `--name=X`,
    `--discover-join[=NAME]` (client: wait for that LAN beacon, then join it; no name = any game),
    `--status-port=N` (server: answer the menu's UDP status queries there), `--no-lan` (server: no LAN beacon),
    `--official=ADDR:PORT[:STATUS]` (menu: point the Official server button somewhere else, for tests),
    `--official-join[=S]` (menu: press the Official server button after S s, default 4)
  - Match (server): `--map=N` (0-based), `--hide-time=S`, `--hunt-time=S`, `--ratio=N` (players per hunter),
    `--rounds=N` (rounds per match), `--last-stand=0` (disable the Last Stand), `--night=1` (dark map, lamps
    lit, hunter flashlights), `--weather=rain|snow` (particles around the camera, grey sky),
    `--low-gravity=1` (moon gravity), `--motd=TEXT` (lobby welcome message; `_` = space),
    `--autostart=N` (start rounds once N players are in), `--practice-bots=N` (host starts N practice bots),
    `--admin-password=X` (dedicated server: players who type `/login X` may run chat commands; without it
    nobody can), `--allow-bots` (dedicated server: allow the `/bots` command)
  - Practice bots: `--practice-bot` makes this client a practice bot (`BotBrain`: hides and hunts fairly,
    bakes its own navmesh; `--bot-skill=0..2`; `--bot-trace` logs its state every 5 s and a
    "bot round stats" line per hunt). The host starts them with `BotLauncher` (Esc > Match slider, `/bots N`);
    they are separate headless processes, skip prop models (`PropLibrary._bare_visuals`) and cap at
    30 FPS. `--bot` is still the dumb test bot the smoke scenarios rely on - don't change its behaviour
    (new behaviour goes behind an opt-in flag, like `--bot-seek`).
  - Testing: `--bot` (local player plays itself; an armed Last Stand bot aims at hunters), `--bot-seek`
    (a `--bot` hunter walks the navmesh to the nearest prop and holds fire until it is in clear view;
    smoke L), `--bot-zoom`
    (an armed bot looks through the scope, and does so for 0.4 s before its first shot), `--bot-scan` (scan once),
    `--bot-scan-near` (walk into range, then scan; holds fire until it does), `--bot-grenade` (throw once),
    `--bot-shotgun` (use the shotgun this round), `--bot-reload` (reload right after the first AK shot),
    `--ads` (the local hunter aims down the AK sights), `--hold-fire` (the local player holds fire),
    `--bot-clone` (a prop drops its decoy clone), `--bot-vote=N` (vote for map N in ROUND_OVER),
    `--dead-chat=TEXT` (sends a chat after the bot dies),
    `--kill-player=NAME` (server test hook: kill that player when the hunt starts),
    `--quit-after-rounds=N` (server quits 3 s after round N), `--quit-on-disconnect` (client quits when the server goes away), `--bot-chat=TEXT` (bot says it once; `_` = space, `|` splits lines),
    `--reload-swap` (hunter bot fires the shotgun mid AK reload; smoke C), `--armed-hack` (armed sniper bot tries
  a disguise and a clone; smoke S), `--allow-solo` (server: allow a 1-player round with no hunters; smoke T),
  `--auto-taunt=S` (server: auto-taunt interval; smoke Y), `--no-taunt` (dumb bot never taunts),
  `--unstuck-wall-test` (prop bot checks the free-spot search never crosses a wall; smoke T),
  `--login=PW` (bot sends `/login PW` first), `--fake-version=X` (client claims build X; smoke V),
    `--disguise-hack` (prop bot sets an out-of-reach disguise directly; smoke Q/C), `--fire-hack` (hunter bot
    sends 20 AK shots in one frame; smoke Q),
    `--first-hunter=NAME` (that player hunts in round 1), `--quit-after=S`, `--hold-scoreboard` (keep the
    Tab scoreboard up, for screenshots), `--hold-death` (show a sample death screen, for screenshots), `--hold-loading` (keep the map-change card up, for screenshots), `--hold-results[=N]` (sample end-of-match results screen; N score rows, up to 16; smoke V checks 16 in two columns), `--look-yaw=DEG` (local player faces this way at spawn, for screenshots),
    `--teleport-hack` (client test hook: reports impossible position jumps; smoke Q),
    `--perf-log` (server: log frame/process times every 5 s; optional smoke D),
    `--bot-freeze` (prop bot holds freeze, for screenshots), `--bot-freeze-toggle` (prop bot toggles freeze in the hunt and logs how far it moved; smoke T), `--bot-sprint` (bot holds sprint),
    `--bot-crouch` (bot crouches), `--bot-flashlight` (night bot drains its battery fast; smoke H),
    `--bot-freecam` (a dead bot flies the spectator free camera; smoke E),
    `--sfx-dir=DIR` (read sound-file overrides from DIR instead of `res://assets/sfx`; smoke A points
    this at a generated `.wav` so no placeholder audio is committed),
    `--build-profile` (log the time of each map build step), `--no-twins` (skip the look-alike twin pass,
    for before/after audits), `--walk-test=x,z,yaw` (the local hunter walks straight from x,z and logs where
    it stopped and its highest foot; smoke O), `--no-step-up` (turn off the hunter step-up, to compare),
    `--hold-watched` (keep the prop's EYES ON YOU warning up, for screenshots), `--menu-wait=S` (sit in the
    main menu S seconds before `--host`, as a player would; the menu warms textures and prop models),
    `--bind=action:code[,...]` (bind for this run, never saved; code = keycode, or minus a mouse button index,
    e.g. `shoot:-8` = Mouse 4), `--effects-volume=V` / `--voice-volume=V` / `--music-volume=V` (0..1, this run only)
  - Looking: `--screenshot=PATH --screenshot-delay=S` (or `=3,6,9` for several shots, saved as PATH_1.png ...;
    windowed only), `--camera=x,y,z,yaw_deg,pitch_deg` (fixed camera), `--open-menu` (host opens the Esc menu; without `--host` it opens Settings from the main menu),
    `--open-help` (opens How to play; `=N` picks a page), `--open-controls` (opens the Esc key rebinding panel),
    `--hide-hud` (start with the HUD hidden; F1 toggles it), `--crosshair=red,1.5` (crosshair preset for
    screenshots; never saves), `--graphics=low|medium|high` (preview a quality level for screenshots; never saves).
    `--vsync=0` (VSync off and no frame cap for this run; with `--perf-log` the log then shows uncapped `fps=`/`draws=`; never saves).
  - Server memory (1.17.0): `--mem-report` (log static memory and cached prop models 3 s after each map
    build), `--map-cycle=S` (dedicated server in the lobby: change map every S s, for memory runs),
    `--keep-all-models` (dedicated server: keep every map's prop models cached, the old behaviour).
  - Lag compensation (1.17.0): `--no-lag-comp` (server: check shots against where targets are now),
    `--lag-comp-assume=MS` (server: add MS to every measured ping, to test a laggy link on one PC),
    `--lag-log` (server: log each AK shot's hit or miss and how far it rewound), `--lag-test` (bot: the
    lag-comp test - a prop strafes, a hunter fires at its centre; with `--place=x,z,yaw`,
    `--shot-delay=MS` (hold each shot back MS before sending, like a slow link) and `--lag-shots=N`; smoke Z).
  - Taunts and tips (1.17.0): `--bot-taunt=3,2,1` (prop bot taunts those sizes in turn, then once too
    early; smoke X), `--taunt-wheel=N` (hold the taunt wheel open on size N, for screenshots), `--tips`
    (show the first-time tips even if already seen; bots never get them otherwise).
  - Lobby, network, rounds (1.18.0): `--lobby-countdown=S` (dedicated lobby countdown before every round; without it 25 s before the first
    round of a match and 10 s between rounds, cut to 5 s once full; the smoke script passes 2 to every dedicated server that sets none), `--net-stats`
    (server: log KB/s sent/received every 5 s while hunting), `--input-sync-hz=N` (input/position sync
    rate, default 30; 0 = every frame), `--smooth-log` (log how smoothly remote players move),
    `--spawn-pair=N` (force round spawn pair N), `--found-join=1` (found props join the hunters),
    `--kill-player=NAME,@hunter,@prop` (the kill hook now takes a list; @hunter = a hunter other than
    `--first-hunter`), `--trigger-reload` (bot: empty the AK and let the trigger reload it),
    `--reload-cancel` (bot: switch to the shotgun mid reload and back), `--bot-hold-fire` (bot hunter never
    shoots), `--occlusion-log` (log footsteps/taunts muffled by walls), `--brightness=V` (preview the
    brightness setting; never saves). `tools/spawn_check.gd [--find]` checks every map's spawn pairs
    (or lists candidate spots); it takes several minutes.
  - 1.29.0: **watch whole matches:** `python tools/watch_match.py OUT --map 5 --players 4 --seconds 300 --windows 1` (practice bots on a
    dedicated server, a profile of its own; the windows are filmed), then `python tools/watch_report.py OUT` (waits between rounds, finds,
    Last Stands, stutters). The options behind it (`MatchWatch`): `--observe=FILE.jsonl`, `--film=DIR[,S]`, `--spikes[=MS]` (pictures that took longer, by the real clock, and how many
    new pipelines the graphics card had to learn for them).
    Its `--countdown -1` uses the game's own countdowns, `--ready` lets every player press the ready key.
  - 1.29.0, the Last Stand: `--duel=A,B,C,D` (server: the Last Stand begins by itself A to B s into the hunt, whoever else hides is found then,
    and C to D s are left on the clock), `--duel-last=NAME` (who is left; `!NAME` = anybody else), `--duel-face=M` (sniper and nearest hunter
    stand face to face M metres apart when the fight begins, and again after the second life), `--head-start=S`, `--call-quiet=S` (both for this
    run), `--bot-view` (whoever looks through the sniper's eyes presses the camera key once and says what is in the picture then; needs a window; smoke DU),
    `--early-hack` (a `--bot` hunter asks the server for shots and a grenade in the head start; smoke DU), `--watch-behind` (found props start behind the
    sniper, not in their eyes). `--smooth-log` also says how much the sniper's view trembles for whoever looks through it. **Measure the balance**
    (bots, whole Last Stands): `python tools/watch_match.py OUT --map 4 --players 3 --seconds 1200 --countdown 3 --server "--duel=12,25,20,110 --hide-time=10
    --hunt-time=150 --ratio=3 --rounds=20"` (6 players: two hunters, four props), then `python tools/duel_report.py OUT/server.log [--list]`:
    who wins, how long, how many shots.
  - 1.29.0, props: `--bot-careful[=small|big]` (prop bot: creeps, freezes, turns three steps, says which way it stands, runs once it is hit; `small` / `big`
    first becomes the smallest / biggest thing in reach), `--watch-turn=NAME` (say which way that player stands here), `--bot-answer` (taunt when the own
    fuse burns), `--hurt-player=NAME,S` (server: a bullet grazes that player S s into the hunt). `--auto-taunt=S` scales the fuse and the gaps as well.
  - 1.29.0, lobby: `--bot-ready` (this client presses the ready key as soon as it counts; `=2,5,8` presses it 2, 5 and 8 s after its first map is
    there, then goes on like the plain one once a round is over; `=map` presses it once in every lobby, 1 s after its map is there; test
    clients never press it otherwise), `--over-chat=TEXT` (like `--bot-chat`,
    on the first round-over screen), `--open-menu=5 --menu-closes=S` (shut the menu again after S seconds), `--hold-lobby=N` (sample names up
    to N players in the lobby's list), `--hold-ballot` (a sample vote to kick).
  - 1.28.0: `--update-url=http://127.0.0.1:PORT/latest` (the update button asks `tools/release_server.gd` on this PC instead of
    GitHub; any other address is ignored), `--update-exe=FILE` (what gets replaced), `--update-go[=get]` (presses the buttons by
    itself; `get` = only the first one), `--update-then=A|B` (how the new program is started), `--updated=V` (the card after an update).
  - 1.27.0: `--kit=N` (this hunter's tool: 0 grenade, 1 vest, 2 whistle, 3 sensors), `--kit-near`
    (server: the props hop about by the first sensor), `--kit-test` (use the tool every 6 s), `--job=KIND` (only this side job), `--job-test`
    (a prop does a price tag job by itself), `--kill-twice` (the kill hook strikes a lone hunter again), `--no-second-life` (the smoke script
    passes it to every server but RU's), `--away-after=S` and `--away-test` (nobody at the keyboard), `--votekick=NAME` and `--vote=yes|no`,
    `--tumble-test` (server: fakes near the first player are shot, then blown up), `--stand=x,y,z[,yaw,pitch]` (puts the
    local player there a second into every phase, for pictures), `--no-mirrors`.
  - 1.24.0: `--infection` (server: infection mode), `--no-lobby-host` (dedicated server: the first player gets no
    say over the match settings), `--kill-after=S` (the `--kill-player` hook waits S s into the hunt),
    `--mischief-test` (the local prop throws its voice, and once found haunts a lamp and a fake prop; use it
    without `--bot`, whose dead camera flies off; lamps only exist in a window), `--voice-test=FILE` (that sound
    is the microphone), `--voice-save=FILE.wav` (write what this player heard; also switches hearing on in a
    headless client), `--voice-log`, `--hold-voices` (sample talkers on the HUD), `--play-shots=PREFIX` (a
    picture every 0.45 s of the play of the round), `--xp=N` (start with N experience; also makes a bot or a
    headless client earn it; never saved), `--wear=HAT,PAINT,TAUNT` (numbers from `Progress`),
    `--menu-scroll=PX` (with `--open-menu=N`), `--drop-socket=S` (a server's network socket fails once).
  - 1.25.0: `--tour=DIR` (photograph every room of the map, then quit; `--tour-rooms=A,B`, `--tour-at=x,y,z,yaw,pitch;...`,
    `--tour-shots=2`; with `--tour-speed --vsync=0` it logs fps, GPU time and draw calls per spot instead),
    `--no-flavor` (the map without MapFlavor, to compare looks or speed).
    `--bot-jump` (the bot jumps once and logs how high it got; smoke T).
    `--open-menu=N` counts Controls 0, Video 1, Audio 2, HUD 3, Locker 4, Match 5 and now works with `--join`.
    USE THESE to look at every visual/UI change. Yaw 0 looks toward -Z; yaw 90 looks toward -X.
- Test runs that pass `--name` never overwrite the player's saved settings; keep it that way.

## Hosted server (the owner's VPS)
Players can always host and join each other from the menu (default UDP 24565; the host forwards that
port on their router, or plays on one LAN). The owner also rents a Linux VPS that can run an always-on
dedicated server. Its address, SSH key and admin password live only on the owner's PC
(`~/PropHuntServer/README.txt` and `admin-password.txt`, outside the repo). Never put them in the repo.
- Files: `server/deploy.sh` (run on the PC), `server/setup.sh` (runs on the server as root),
  `server/prophunt.service` (systemd, starts on boot, `Restart=always`), export preset "Linux Server"
  -> `builds/linux-server/prophunt_server.x86_64` (full export, run with `--headless`).
- **The Official server button** (main menu, 1.16.0) joins `PH.OFFICIAL_SERVER_ADDRESS` /
  `OFFICIAL_SERVER_PORT` with one press. If the server moves, change those constants at the top of
  `scripts/ph.gd` (and the ports in `server/prophunt.service`; smoke F fails if they disagree), bump the
  version, export and redeploy. The menu asks `OFFICIAL_STATUS_PORT` every 3 s (a padded UDP query; the
  reply is never bigger, and is rate limited per address), and shows online / not answering / version
  mismatch under the button. A failed or lost official join tells the player it may be restarting.
- Server flags: `--dedicated --port=47197 --status-port=47198 --no-lan --autostart=2`, no `--allow-bots`
  (so `/bots` is refused). The admin password comes from `PROPHUNT_ADMIN_PASSWORD` in the root-only
  `/etc/prophunt/admin.env`, not the command line. UDP 47197 (game) and 47198 (status) are used
  because the provider's panel firewall already passes 47197-47199/udp; the server's own ufw already
  allows 47197:47198/udp.
- **Redeploy after each release** (after the version bump, smoke suite and commit), from the repo in
  Git Bash: `bash server/deploy.sh root@<server address>`. It exports the Linux build, uploads it with
  the service and setup script, sends the password through ssh stdin, keeps the previous binary as
  `prophunt_server.previous.x86_64`, and restarts the service. Clients must run the same version
  (exact match), so redeploy whenever the Desktop build changes.
- Check after a deploy: `ssh ... "journalctl -u prophunt -n 30"` shows "dedicated server on port 47197",
  "admin login: on" and "built map"; then join from the PC: `godot --path . -- --join=<address>
  --port=47197 --name=Probe` (add `--bot --login=<pw> --bot-chat=/map_2` to test an admin map change;
  in Git Bash set `MSYS_NO_PATHCONV=1` or `/map_2` is turned into a Windows path).
- Sizing: up to 1.16.0 the server cached every map's prop models after its first build (about 450 MB
  with one map, levelling off near 1.4 GB after all six), and the 4th map change hit the 1.4 GB
  `MemoryMax` and was killed. Since 1.17.0 a dedicated server frees the old map at once and drops prop
  models the next map does not use (`PropLibrary.begin_model_usage` / `end_model_usage`; players never
  see a difference - only the server's cache is trimmed, clients keep theirs). Measured on this PC: about
  0.6-1.0 GB settled per map (House heaviest), 1.02 GB peak during a switch. Map builds take longer the
  first time a map comes back (models are loaded again). On the VPS (18 map changes, 2026-12-11): no
  kill; the process holds ~1.0 GB with a 1.26 GB peak, plus ~320 MB of file cache the kernel reclaims at
  the 1400 MiB `MemoryMax`. Headroom is thin (~140 MB).
  More RAM (4 GB, 2 vCores) is still the comfortable size. Do not shrink visuals to fit: the owner chose
  quality over a smaller server.
- **Sized by the box (1.31.1):** the VPS stays at 1.8 GB for now (owner, 2026-12-15); if it ever grows, nothing needs
  changing: `prophunt.service` has
  `MemoryMax=75%` (1.4 GB on the 1.8 GB box, about 2.9 GB on the 4 GB one) and passes `--keep-models-from=3000`:
  a server with at least 3000 MB of memory keeps every map's prop models (logged at the first map: "N MB of
  memory, keeping every map's prop models"), a smaller one trims per map as above. Measured on this PC
  (`--map-cycle`, 14 changes): keeping them all levels off at ~610 MB static, 800 MB peak, against ~360-500 MB /
  560 MB trimmed, and makes map changes only ~5% quicker: the map build itself is the slow part, not the models.
- **A failed socket (1.25.0):** Godot's own `ENetMultiplayerPeer` closes for good after one failed send or
  receive, and everybody is thrown out. `net_peer.gd` (`NetPeer`) takes its place for hosts, servers and
  clients: same messages on the wire, but a failed send is logged ("a send or receive failed ... carrying on")
  and the game goes on; it gives up only after `GIVE_UP` (10 s) of nothing but failures. Never go back to
  `ENetMultiplayerPeer`, and read pings and links from `NetPeer.ping/link`. It also delivers what came in
  before a disconnect and lets the last messages out, so a refused player sees the reason. Smoke SF
  (`--fail-socket=S`, a server that fails some sends), V (the reason), SK (`--drop-socket`: a truly lost socket;
  `main._reopen_server` starts the game again on the same port, or exits with code 1 so systemd does).
- The same box used to run the Crazy Legs lobby (`clmr-lobbies`, /opt/clmr, also UDP 47197). setup.sh
  disables it and never removes it. To switch back: `systemctl disable --now prophunt && systemctl
  enable --now clmr-lobbies` (only one can hold the port).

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
   `tools/tuning_check.gd` (grenade falloff, taunt sizes); since 1.18.0 also the muffled hiding music, the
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
   compares the graphics settings, exports, updates the Desktop copy); `server/deploy.sh` runs the same map check before its export.
   **After any change to light, materials, plants or anything that asks `Materials.quality()`** run the fair graphics check (1.28.0; needs
   a window, 25-40 s a map): `godot --path . --resolution 960x540 --position 4000,4000 -s tools/fair_check.gd -- --maps=N [--list] [--out=DIR]`.
3. For visual/UI changes, take a `--screenshot` and look at it.
4. Commit each finished feature separately with a clear message. Never commit `.godot/`,
   `builds/`, or `tools/smoke_logs/`.

## Architecture (all code in `scripts/`, everything is built in code - few .tscn files)
| File | Role |
|---|---|
| `settings.gd` (autoload `Settings`) | Mouse + scoped sensitivity, FOV, volume + music volume + announcer voice + mute-in-background, invert-Y, freeze toggle/hold, fullscreen/vsync/frame cap/MSAA/render scale, graphics quality (Low/Medium/High), crosshair colour/size, FPS counter, key bindings, name, last join IP/port, the host's match settings incl. the MOTD; saved to `user://settings.cfg` |
| `net.gd` (autoload `Net`) | ENet host/join/dedicated, roster `Net.players {peer_id: {name}}` (names made unique), input actions + saved key bindings (`REBIND_ACTIONS`, `set_binding`, `reset_bindings`), CLI args (`Net.args`), LAN discovery (host beacon every 1 s on UDP `PH.DISCOVERY_PORT` + menu listener `Net.lan_games`) |
| `net_peer.gd` (`NetPeer`) | The network connection itself (1.25.0): ENet that survives a failed send. See "A failed socket" |
| `how_to_play.gd` (`HowToPlay`) | The How to play card (1.25.0), from the main menu and the Esc menu: pages of key + what it does. Keys come from `Net.key_text`, numbers from `PH`/the running game: never type either into the text. A new key or rule gets a row here |
| `main.gd` | Main menu (a card on the left, a little scene with a hunter and a sneaking prop on the right - `menu_scene.gd` on the Playground, `MENU_MAP` - and a version label from `application/config/version`; How to play and key bindings open as centred cards via `_card_overlay`, name/address/port, **Games on your network** list from the LAN beacons, How to play panel), Esc menu = SETTINGS (also the main menu's Settings button: same panel, Back instead of Resume/Leave, Match tab hidden) with tabs Controls / Video / Audio / HUD / Match (host only; hidden for clients) plus Locker, built by `_tab`, `_header`, `_slider`, `_check`, `_option` (each saves itself), plus the key rebinding panel; `--open-menu=N` opens tab N for screenshots, debug camera/screenshots; creates/destroys the `Game` node at `/root/Main/Game` |
| `game.gd` | Map + players + round state machine (LOBBY -> HIDING -> HUNTING -> ROUND_OVER -> LOBBY), match settings, fair hunter rotation, shooting (+ sanity checks), Last Stand (`_start_last_stand`, sniper hits in `handle_shot`), scoring, recap, auto-taunts, chat + commands, MOTD sync + welcome chat, kill feed, effects, phase music (`_update_music`), local rain/snow particles + rain loop |
| `player.gd` | CharacterBody3D player: movement, smoothing of remote players, camera (1st person hunter + view gun / 3rd person prop), hunter flashlight at night, disguise with room check, unstuck, taunts + hunter "?" marker, spectator follow/free-cam, footsteps, test bot |
| `hud.gd` | All on-screen UI, recomputed every frame from game state. Layout (2026-12 polish pass): top-centre bar panel (round/phase/clock + key help built from the live bindings via `_k(action)`), kill feed as dark chips top-right under it (under the tools while the hunters' waiting board is up, like chat and notices: `_place_texts`), bottom-left status panel (team/score header, health bar, room and ability lines), bottom-right weapon panel (AK ammo / shotgun / sniper rounds, scanner and grenade pips), centred recap and map-vote panels, award cards, low-health red vignette (`PH.HUD_LOW_HEALTH`), blindfold countdown bar (the blindfold is on its own CanvasLayer under the HUD, so F1 never lifts it), "THE HUNT IS ON" / "HUNTERS RELEASED" banner (`[PH] hunt banner`), winner-coloured round result, death band; hit marker, damage flash, notices, chat box, lobby MOTD + new-player hint. Every Label/LabelSettings node must be in the tree (an orphan leaks at exit and smoke fails on engine errors) |
| `ui_theme.gd` (`UiTheme`) | The "garage sale" UI (1.11.0): a theme built in code (price-tag buttons, paper fields, ruler sliders, label-maker tabs) that `main.gd` merges into the default theme once at startup, plus a kit used by the menus and HUD: `card(kind)` (kraft / paper / paper_tape / sticker 9-patch cards with tape and shadow), `tape_box`, `dymo_box`/`dymo_label`, `marker_settings`, `scribble`, `sticker_dot`, `tag_box`, `cardboard_tile`, and the palette (KRAFT, PAPER, INK, RED, GREEN, FLUORO...). Fonts in `assets/fonts` |
| `map.gd` (`MapBuilder`) | Maps as data, one file per map since 1.31.2 (`scripts/maps/warehouse.gd`, `office.gd`, `house.gd`, `supermarket.gd`, `playground.gd`, `school.gd`, each `extends MapBuilder` with `static func def()`; ids follow `MAP_FILES`): walls, furniture blocks, platforms/ramps, decoy rooms/surfaces/fixed placements, spawns, sky/sun, `desc`, painted walls/windows/doors/hoops/trees; optional `floor_mat`/`wall_mat` and per-entry `mat` surface kinds (auto-guessed when missing); real window openings (`_wall_openings`/`_glass_row`) with double-sided frames and collision, invisible `barriers`; `build(root, map_id, night)` builds materials, an ACES `WorldEnvironment` (SSAO, glow, colour grading, soft shadows) and lights lamps at night; `apply_weather` re-tints the sky/sun/fog live without a rebuild; built in code with a fixed seed per map |
| `map.gd` (`MapBuilder`) | Maps as data, one file per map since 1.31.2 (`scripts/maps/warehouse.gd`, `office.gd`, `house.gd`, `supermarket.gd`, `playground.gd`, `school.gd`, each `extends MapBuilder` with `static func def()`; ids follow `MAP_FILES`): walls, furniture blocks, platforms/ramps, decoy rooms/surfaces/fixed placements, spawns, sky/sun, `desc`, painted walls/windows/doors/hoops/trees/bushes; optional `floor_mat`/`wall_mat` and per-entry `mat` surface kinds (auto-guessed when missing); `build(root, map_id, night)` builds materials, an ACES `WorldEnvironment` (SSAO, glow, colour grading, soft shadows) and lights lamps at night; `apply_weather` re-tints the sky/sun/fog live without a rebuild; built in code with a fixed seed per map |
| `map_detail.gd` (`MapDetail`) | Visual-only detail added at the end of `MapBuilder.build` (quality pass 4): furniture fronts/worktops on box furniture, wall decor on blank stretches, door switches, House curtains. All batched by surface kind (`MapDetail.Batch`, vertex colours). Nothing here has collision or is a hiding spot |
| `map_dressing.gd` (`MapDressing`) | Map pass 3 additions merged into each map definition by `MapBuilder.defs()` (`merge`; `extra(map_id)` returns one map's additions): `_rack` pallet racks (uprights, walkable decks, look-alike stock, real decoys on the base), `_server` lit server cabinets, `_frame` / `_board` / `_clock` wall decor, the 2026-12 Tripo props, per-map `haze`. Same keys as a map definition; arrays are appended. Check every placement with `godot --headless --path . -s tools/dress_check.gd` (overlaps with walls/blocks/solids/fixed decoys, doorway and spawn clearance, map edge) - it must print `DRESS CHECK: 0 problems` |
| `bot_brain.gd` (`BotBrain`) | Practice-bot brain (owner side of a `--practice-bot` client), rewritten in 1.20.0 - see "Practice bots (1.20.0)" below. Runtime navmesh from the map's collision, room-by-room hunter search, sight/sound/memory suspicion, test shots, smart props, Last Stand play. `bot_launcher.gd` (`BotLauncher`) starts/stops the bot processes, one per 0.8 s (simultaneous ENet connects log send errors) |
| `gun_fx.gd` (`GunFx`) | Client-side gun effects (quality pass 6): per-surface bullet impacts (debris or sparks, a dust puff, impact sound) with fading bullet-hole decals capped at `PH.IMPACT_HOLE_MAX`, muzzle smoke, ejected casings. The server picks the group (`game._impact_group` -> `MapBuilder.surface_kind`) and sends it with `_shot_fx` / `_shotgun_fx` |
| `foliage.gd` (`Foliage`) | Procedural trees and bushes (quality pass 5): tapered trunk, branches, noise-displaced leaf clumps with vertex-colour shading; all of a map's foliage batched into one bark and one leaf mesh. `MapBuilder._tree` keeps the trunk collision |
| `props.gd` (`PropLibrary`) | Disguisable props: collision shape/size + multi-part look (`parts`); cached meshes/materials; optional per-part `mat` surface kind; `HUNTER_MODELS` (GLB character models) and `make_human_visual`; `id_of(name)` lookup so parallel map work never depends on a numeric id |
| `materials.gd` (`Materials`) | Shared procedural surface library: 15 kinds (concrete, plaster, wood_floor, wood, tile, vinyl, carpet, grass, asphalt, metal, painted_metal, painted, glass, fabric, dirt) as cached `StandardMaterial3D`s with generated 128px textures, world/object triplanar UVs, optional normal maps, colour tinting and a quality level (Low = flat colours, Medium = textures + 55% normals, High = full normals); `refresh()` drops caches when the player changes quality |
| `weapons.gd` (`Weapons`) | The gun models by gun number (`Arsenal`): `make(kind, world)`, their moving parts (`HANDLES`, the magnum's cylinder `wheel`, its loader), `keep(kinds)` loads only the ones this match can have (1.31.0); the old ones also from primitive parts (`--no-gun-models`); each has a `Muzzle` marker. Preview: `godot --path . -s tools/gun_preview.gd -- --out=X.png [--view=ak|sniper|shotgun|hunter]` |
| `sfx.gd` (`Sfx`) | Sound slots (`Sfx.CATALOG`): `<name>.ogg/.wav/.mp3` overrides from `assets/sfx/` (variations `_1`..`_8`) or the synthesized fallback; loops `*_loop` files; `--sfx-dir` test hook; `tools/sfx_list.gd` lists/checks the slots |
| `fx.gd` (`Fx`), `fx_bits.gd` (`FxBits`) | Client-side effects (1.22.0): explosion, muzzle flash, tracers, disguise puff, cracks, scanner pulse; loose bits that fall and bounce without any collision body. `Fx.off()` = headless: nothing is made |
| `warm_up.gd` (`WarmUp`) | What first shows up in the middle of a fight, drawn once behind the loading card (1.29.0), so no picture waits for the graphics card then |
| `prop_pick.gd` (`PropPick`), `pick_rank.gd` (`PickRank`), `pick_marks.gd` (`PickMarks`) | What a prop player can turn into and which one the key takes (1.26.0): the choice and its outline, the sums (also used by the server and `tools/pick_check.gd`), the dots and the tag on the HUD. `pick_test.gd` = `--pick-test[=N]`, `--pick-shots=DIR` |
| `prop_anim.gd` (`PropAnim`), `prop_feel.gd` (`PropFeel`) | How a disguised player moves (roll, waddle, hop, slide by what the prop is), what it is made of. Looks only |
| `prop_break.gd` (`PropBreak`), `break_data.gd` (`BreakData`), `break_fallback.gd` (`BreakFallback`) | A found prop coming apart (1.29.0): flies the pieces; the pieces cut beforehand (`assets/breaks/`) and how they are packed; rougher ones cut on the spot for a prop that has none. See "Rules of the 1.29.0 features" |
| `hunter_body.gd` (`HunterBody`) | Jointed people posed from code (no animation clips): planted steps in every direction (1.29.0), aim, reload, throw, wave, cheer, flinch, fall; the look of skin and cloth (`PERSON_SHADER`) |
| `view_gun.gd` (`ViewGun`), `view_arms.gd` (`ViewArms`), `reticle.gd` (`Reticle`) | Our own hands (1.26.0): the gun in view and how it moves, the arms that hold it, the crosshair and hit marks. See "Our own hands (1.26.0)" |
| `map_light.gd`, `map_sky.gd`, `map_ground.gd`, `map_life.gd`, `map_weather.gd` | Per-map light table; cloud/star dome; "what is grass / open sky" pictures of a map; moving scenery (wind, pond, clocks, fans, film); wet ground, snow, splashes, lamp cones |
| `wall_looks.gd` (`WallLooks`), `map_art.gd` (`MapArt`) | One shared wall material that shows each room its own covering; pictures and posters from `assets/art` |
| `map_flavor.gd` (`MapFlavor`), `flavor_lists.gd`, `flavor_sheet.gd` (made by a tool), `flavor_things.gd` | Each map's own character (1.25.0): its company or family, running joke, signs, posters, murals, cloth, floor paint, small things on walls. See "Map flavor (1.25.0)" |
| `map_sounds.gd` (`MapSounds`) | Each map's voice on the loudspeaker, things that ring when a shot hits them, quiet hums of single rooms |
| `map_tour.gd` (`MapTour`) | `--tour`: photographs or times every room of a map |
| `round_moments.gd` (`RoundMoments`), `moment_cards.gd` (`MomentCards`), `map_photos.gd` (`MapPhotos`), `menu_scene.gd` (`MenuScene`) | Round-end camera tour, kill camera spot, Last Stand pause; their cards plus the waiting board, vote board, loading card and winner photo; three photos per map (`assets/maps`); the menu's scene |
| `match_host.gd` (`MatchHost`) | Who may change the match settings on a dedicated server: the first player in, then whoever has been there longest; `KEYS` lists what they may change |
| `taunt_clock.gd` (`TauntClock`), `fuse_strip.gd` (`FuseStrip`), `heard_marks.gd` (`HeardMarks`) | When a quiet prop has to make itself heard (1.29.0); the burning fuse on its own screen; the arrow that shows a hunter the way to a "?" out of sight |
| `mischief.gd` (`Mischief`) | Thrown voices (X) and ghosts (G lamps, E rattle); the server remembers the spot and pays +1 when a hunter falls for it |
| `voice_chat.gd` (`VoiceChat`), `voice_hud.gd` | Voice chat by distance (hold B): microphone, ADPCM packets, who hears whom, the talker list on the HUD |
| `play_of_round.gd` (`PlayOfRound`) | The film of the best moment after each round: recorder, choice, stand-ins, cameras |
| `progress.gd` (`Progress`), `locker.gd` (`Locker`), `level_card.gd` (`LevelCard`), `hats.gd` (`Hats`) | Levels that carry over (`user://progress.cfg`), the Locker tab, the card after a round, the hats |
| `level_badge.gd` (`LevelBadge`), `xp_bar.gd` (`XpBar`) | 1.31.0: the rank emblem drawn for a level (`LevelBadge.draw`, also on the scoreboard and the level card), and the experience bar at the bottom while one plays (what this round has earned so far, "+N XP" as it comes, the big level-up over everything) |
| `loadouts.gd` (`Loadouts`) | 1.31.0: the five classes of the shooter modes (rule "guns" = `Loadouts.RULE`): their guns, sidearm and knacks (speed, health, aiming, ammo, grenades, the medic's healing) |
| `buy_menu.gd` (`BuyMenu`), `buy_menu_hud.gd` (`BuyHud`) | 1.31.0: Bomb's money and what it buys (rule "guns" = `MatchRules.BUY`, the standard there): prices, pay, armor, the bots' shopping; the menu on the "buy" key (Z) and the money over the health |
| `hit_shape.gd` (`HitShape`), `grenade.gd` (`Grenade`) | What a bullet and a grenade really meet (1.27.0): fine grids of every prop, a grenade that bounces and stops |
| `round_rules.gd` (`RoundRules`), `prop_jobs.gd` (`PropJobs`), `job_card.gd` (`JobCard`) | Fair match length and the lone hunter's way back; points for daring and side jobs with their slip on the HUD (1.27.0) |
| `hunter_kit.gd` (`HunterKit`), `kit_board.gd` (`KitBoard`) | The one extra tool of each hunter and the row it is picked from (1.27.0) |
| `house_rules.gd` (`HouseRules`) | Vote to kick, removing somebody, players who are away (1.27.0) |
| `lobby_desk.gd` (`LobbyDesk`), `lobby_board.gd` (`LobbyBoard`) | Between the rounds (1.29.0): who is ready, whose map is still loading, the countdowns, who hunts next; the list and the tape that show it |
| `last_stand.gd` (`LastStand`), `duel_hud.gd` (`DuelHud`), `scope_glint.gd` (`ScopeGlint`) | The duel (1.29.0): head start, clock, room calls, how it ended; what is on the screen meanwhile; the flash of a scope that points at you |
| `spectator.gd` (`Spectator`), `watch_tag.gd` (`WatchTag`), `sniped_film.gd` (`SnipedFilm`) | Watching when out (1.29.0): the sniper's eyes, the camera behind people, who is watched first; the tag with the name and the keys; the film of a rifle hit |
| `tumble.gd` (`Tumble`), `ragdoll.gd` (`Ragdoll`) | Shot fakes that fall over, the same on every screen; limp bodies, looks only (1.27.0) |
| `mirrors.gd` (`Mirrors`), `scenery.gd` (`Scenery`) | Mirrors that show the room; van, skips, lamps, stalls and the like with a proper shape (1.27.0) |
| `firefight.gd` (`Firefight`, `game.fight`) | The shooter modes (1.30.0): sides, damage, health that comes back, spawns, points, results. Team Deathmatch and Free for All; its children `room_fight.gd`, `bomb_fight.gd` and `horde.gd` add their own rules |
| `gunner.gd` (`Gunner`), `arsenal.gd` (`Arsenal`) | A shooter at their own screen (trigger, recoil, spread, aiming, gun changes, reload, run and slide) while `game.gunning()`; what the eleven guns do there (one row each in `GUNS`; the numbers are sent, so only ever append) |
| `fight_hud.gd` (`FightHud`), `horde_hud.gd` (`HordeHud`) | What one sees in those modes, drawn in one go: score, kill feed, health and gun, praise, gun choice, signs, results; the zombie extras |
| `fight_brain.gd` (`FightBrain`), `horde_bot.gd` (`HordeBot`), `nav_book.gd` (`NavBook`) | The practice bots there; the floors baked by `tools/nav_bake.gd` |
| `horde_shop.gd`, `horde_plan.gd`, `horde_gloom.gd`, `perks.gd`, `zombie_body.gd` | Zombies: boards, wall guns, crate, the Gun Forge (was the workbench), six drinks with a machine and a tune each, presents; where they go on each map; the dark; the drinks; the bodies |
| `machine_fx.gd` | Zombies: the show round each drink machine and the Gun Forge (a turning ring of light on the floor, motes, the drink's own effect, lightning, the burst when somebody buys); windows only, the same on every quality |
| `updater.gd` (`Updater`), `update_card.gd` (`UpdateCard`) | The menu's update button: asks GitHub for the newest release, fetches it, checks it, changes places with it (1.28.0) |
| `data_packs.gd` (autoload `Packs`), `pack_screen.gd` (`PackScreen`) | The guns and the props as data packs beside the program: opened first, fetched before the menu when missing (1.31.1) |
| `ph.gd` (`PH`) | Enums (Team, Phase) and ALL tuning constants |

### Screens and cameras (1.25.0)
- **Reasons have a card.** Back in the menu for any reason but leaving: `main._show_note(text)`. A label that wraps
  wants one frame before its card can be fitted (`reset_size`).
- **Joining** shows the loading card (`LoadingCard.show_join`) with a tip and the seconds waited; the same card
  becomes "Setting up..." when the map is built.
- **Keys under the clock** fold away after `PH.KEYS_SHOWN` s in a role (`Settings.key_hints`: 0 always, 1 first
  seconds, 2 off). Texts that name a key use `Net.key_text` (`hud._wait_tip` for the tips).
- **Nobody starts facing a wall:** `MapBuilder.open_yaw(space, spot, behind)` picks the most open of 24 directions; for a prop
  (`behind` = its camera's distance) also one where the camera itself has room (1.26.0).
- **Names in a staged shot** are put up by the scene itself: players' own tags hide while `RoundMoments.filming()` (1.26.0).
- **A shot of somebody must show them:** `RoundMoments.clear_view(space, eye, aim, near)` (0 hidden, 1 free) counts in
  `find_eye` (best hiding place, kill cam, play of the round) and picks the shoulder camera in `play_of_round.gd`.
- Hedge leaves within about a metre of the camera dissolve (`HEDGE` in `map_life.gd`).

### Our own hands (1.26.0)
- **`ViewGun`** sits under the camera and holds one gun of each kind, the magazine in the hand and the arms. `player._frame_gun`
  tells it what is going on every frame (speed, aim, crouch, what is held); events are calls: `fired()`, `reload()`, `change()`,
  `throw()`, `inspect()` (R with a full magazine: look the gun over, or at the watch). It never decides anything about the game.
  Where a gun sits: `HIP` / `AIM` per kind; what the hands do: the key lists (`PUMP`, `BOLT`, reload) at the top of the file.
- **Its own lens:** everything under it is drawn with a fixed field of view and squeezed in depth, so FOV 110 does not stretch
  it and a wall never cuts it. A material shown in the view must go through `ViewGun.lens(m)` (`through_lens(node)` for a tree).
- **Arms:** `assets/arms/arms.glb` and its skins, made in `tools/blender/` (each file's header has its command): `arm_shape.py`
  is the form, then `build_arms.py` (mesh, weights, baked detail), `sleeve.py` (the shirt, with the cloth solver), `paint_arms.py`
  (one skin per look), `fit_arms.py` (both arms on the hunters' own skeleton, sleeves, watch, bracelet -> the GLB). A look is
  "tee", "tie" or "laststand"; `ViewArms.SICK` on its name = infected (green, like others see). The watch shows the real clock.
- **What we see at once:** our own shot's flash, kick, case, tracer and hole are drawn when we click (`game.own_shot`), and the
  server's message for the same shot is skipped (`_shown_already`). Rounds: show `player.rounds_left()` (counts shots the server
  has not answered yet), never `ak_ammo`. Damage, hits and ammo stay the server's.
- **`Reticle`** draws the true spread (`player.spread_deg`, pellet cone of the shotgun), the reload ring and the hit marks
  (`hit("hit" | "kill" | "fake")`). `demo` = the live pictures on the HUD settings tab.
- **Sounds of the hands** are timed to the keys: `mag_out` / `mag_in` / `bolt` while reloading, `pump` and `rifle_bolt` 0.2 s after
  a shot (`player.work_sound`, everybody hears it). Move a key and the sound's cut has to move with it. Raw takes:
  `C:\PropHuntBoss\elevenlabs\guns_1.26`.
- **Look at it:** `godot --path . -s tools/view_preview.gd -- ...` (its header lists the options) films the view without a game.

### Map flavor (1.25.0)
Every map is somebody's place with one running joke: 0 STILLWELL STORAGE & FREIGHT ("It won't move. We promise.", Dave did
it), 1 ORDINARY OBJECTS LTD ("Fifty years of not being noticed."), 2 the Underwoods at No. 12 (a chair nobody bought is in every family photo), 3 SHELF LIFE
("Food that stays put", Captain Can), 4 STILLWATER PARK (run by the ducks; Gerald), 5 HIDEWELL SCHOOL (houses Chair, Lamp,
Barrel, Cactus). Keep to it when you add something.
- Pictures: `tools/flavor/m<map>.py` draws them as SVG, `python tools/flavor/bake_flavor.py <map>` packs them into
  `assets/art/flavor_<map>.png` and writes `flavor_sheet.gd`; then `--import`. Where they hang: `flavor_lists.gd` (the top of the
  file explains the short notation). The game finds the exact free place itself, so a map can change; the log line
  `[PH] flavor: N pieces hung, no place for ...` names what did not fit. Look at the result with `--tour`.
- Looks only: no collision, nothing on a headless peer, the same places on every computer (nothing random), the same on every
  graphics quality, and nothing that looks like something a prop can turn into. It must never add decoys.
- Measured cost on High: 1-2 % of the frame rate.
- **Sounds (`MapSounds`).** The server picks one of the map's seven lines (`_map_voice` RPC): one while the props hide, then at
  45, 125, 205 ... s left in the hunt, never at its start, near the 60 s and 30 s calls, or in a Last Stand. It comes from the
  nearest wall speaker (`#horn`) within 26 m, else from all around, on the Voice bus, about 8 dB below the announcer, with
  the words on the screen. Esc > Audio > Map announcements: off / voice / voice and words (`Settings.map_voice`).
  `pa_<map>_1..7.ogg` are fixed lines, not random takes: `MapSounds.LINES` holds their words in the same order.
- Things that ring when shot (`toy_*`): `FlavorThings` adds them to `MapSounds.toys`. Every computer works it out from the
  shot it draws, so nothing goes over the network.
- Hums (`hum_*_loop`, `"hums"` in the lists) belong to a room, never to an object: a real fridge that hums next to a player
  disguised as one that does not would give the player away.
- `tools/map_sounds_check.gd` (needs a window) fires at every bell, phone and fish and checks lines, files and hums.
- Raw takes and the scripts that cut and level them: `C:\PropHuntBoss\elevenlabs\maps_1.25`. Voices: ElevenLabs Callum, Matilda,
  River, Laura, George, Alice, model eleven_v4; effects: text to sound v3, the better of two takes by level and spectrum.

### Rules of the 1.24.0 features
- **Jump:** `PH.JUMP_HEIGHT` (1.1 m, was 1.54; owner: "lower jump height"), props and hunters alike. The map tools read it.
  After changing it run `map_check`, `spawn_check` and `hunt_audit` (it must list no "out-of-reach decoy").
- **First player** (dedicated only): `game.lobby_host` is synced. What they change is never written to the server's
  settings and goes back when the last player leaves. Bots, the welcome message and `/login` stay with the admin.
  A setting they may touch must be in `MatchHost.KEYS` (type and range are checked there by the server).
- **Infection:** `infection` is a match setting, `_infected_round` is how this round was started. One hunter per
  `INFECTION_PLAYERS`; found props turn after `FOUND_JOIN_DELAY`; the last one gets the rifle; a round does not end
  while a found prop is still about to turn. Infected hunters wear green (`INFECTED_LOOK`).
- **Mischief:** only fake props and scenery move, never a player in disguise; no rattling within `HAUNT_KEEP_OFF` of a
  prop that still hides; hunters who are out cannot haunt. A thrown voice gives hunters exactly what a small
  taunt gives them, nothing that tells them apart.
- **Voice:** the server decides who gets each packet (`hears`): nobody hears the dead but the dead, and hunters hear
  nothing while blindfolded. A hidden prop heard by a hunter for a second scores like a small taunt. Nothing is
  stored. Practice bots and headless clients get no voices.
- **Play of the round:** the server picks and sends only which moment; every screen films it from its own
  recording, so no positions are sent. It may not change a score or shorten the map vote.
- **Levels:** looks and sounds only. The server hands out the experience, each PC keeps its own file, test runs with
  `--name` never save it. Only append to `HATS`, `PAINTS`, `TAUNTS` (places are synced in `player.wear`). Living
  hunters must never be shown a hiding prop's hat (`player._show_hat`).
- Scripts that `PropLibrary` or `HunterBody` reach must not name the autoloads `Net` or `Settings`: the tools run with
  `-s` compile them without autoloads and fail ("Identifier not found: Net"; `tools/tuning_check.gd` shows it).

### Rules of the 1.30.0 features
- **Match rules** (`MatchRules`, `scripts/match_rules.gd`): one table of everything the host can change about each mode. The Match page, `/rule`, `/rules`, what the server
  accepts, what is saved and the modes themselves all read it. A new rule = one line there (key, text, kind, standard value, limits) and `game.rule("key")` where it counts;
  it must be asked for only in modes that have it ("no rule X in MODE" in the log otherwise; a rule of several modes needs a line in each).
  The standard values ARE the game's balance: they come from `PH`, so prop hunt without changes is what it always was. `own_rules` is the host's choice (only what differs),
  `now_rules` the copy the running round keeps until it ends. With own rules a Zombies game sets no record. Not to be mixed up with `game.rules` (`HouseRules`: kicks, votes).
  Test: `--rules=tdm/health=200,zombies/start=5`.
- **Two ways to ask for the mode.** `game.mode` is what the host picked (synced, what the *next* round plays); `fight.mode` is what runs *now* (0 = none).
  Ask `game.gunning()` in anything that belongs to a round. A new `PH.Mode` needs a name, key, line, least and most in `PH.MODE_*`, an icon is not needed.
- **Prop hunt must not change.** Guns there read `PH.AK_*` and the like, go through `game.handle_shot` and never through `Arsenal`, `Gunner` or `Firefight`. In a
  shooter mode everybody is `Team.HUNTER` with a `side` (1 red, 2 blue, 0 nobody's), so everything that tests for hunters has to say whether it means both.
  The phases are used again: HIDING = countdown, HUNTING = the fight, MATCH_OVER = the results with the map vote. `finds` = kills, `taunts` = assists.
- **What is synced of a mode** is listed in `Firefight.synced()` (paths from the game, all in `PhaseSync`). The children of `Fight` are always there, on every peer, also
  in prop hunt, or the paths would not be found. Only add at the end.
- **Damage** goes through `Firefight.hurt()`, and whoever shoots at people asks `LagComp.ray_person` (head, chest, legs; `tools/lag_comp_check.gd`), not the fat
  collision capsule. Coming back: `spawn_spot()` picks a place nobody on the other side sees. Nobody can be hurt for `FIGHT_SHIELD` s or until they shoot.
- **The walking floors (`assets/nav/`)** are baked: `godot --headless --path . -s tools/nav_bake.gd [-- --maps=0,5]`. Run it **after any change to a map's walls, doors or
  furniture** and after a change to `HordePlan`; smoke GN fails otherwise. The project's `navigation/3d/default_cell_*` are the bake's (0.2 / 0.1).
- **Zombies are not physics bodies.** The server moves them along the floor (`Horde.Beast`), sends small snapshots 15 times a second, and screens draw them `DELAY` ms late
  (`Horde.Seen`). Shots are checked against where the shooter saw them (`Horde.rewind`). At most `MOST` at once.
  - *Shadows:* a thing that moves and throws a shadow makes every lamp near it draw its whole shadow again, each frame. With 20 of them that cost half the frame rate,
    whatever `shadow_caster_mask` says. Zombies, and people while zombies are played, throw none; a soft `Decal` lies under them instead, the same on every quality level.
  - *Shop things* are put at the walls by the bake (`nav_bake._things`, from `HordePlan.THINGS`): never type their places by hand, name a room (and a point to be near).
    Two of them never stand closer than `nav_bake.CLEAR` (1.8 m; a machine once stood inside the workbench): when a thing finds no place it says
    "NO PLACE FOR": give it another room. `--horde-look=DIR` photographs every one of them (the camera stops in front of a wall), then closes.
  - *Drink machines (1.31.0)* are six Tripo models, `assets/fps/drink_<key>.glb`, made with `tools/blender/fit_thing.py` (size 1.92 high, 60k triangles,
    `tex=4096`, `most=0.92,0.98`; Ginger Boom: `cut=1.578 top=topper.glb top_size=0.46 top_at=0.059,-0.004,1.566` swaps the bomb on top). Each one's
    name is written on its own blank plate: `HordeShop.PLATES` holds where the plate is, measured on the model (front picture + rays), never guessed.
  - *The Gun Forge (1.31.0)* takes the place of the workbench (still `HordePlan.BENCH`, 4000): you give it your gun, it is gone from your hands, the forge hammers
    it (`FORGE_WORK` s) and holds it out for `FORGE_WAIT` s; take it or the forge keeps it. Synced as `HordeShop.forge` = [whose, gun, 0 at work / 1 done];
    `_run_forge` shows it on every screen. Model: `assets/fps/forge.glb` (`fit_thing.py size=1.8 axis=x tris=80000 tex=4096 most=1.8,0.9
    part=Press:-0.19,0.31,-0.05,0.25,0.815,1.10`: the hammer is its own node). `FORGE_SLOT`, `FORGE_FRONT`, `FORGE_PLATE`, `FORGE_ORBS` are measured on it;
    `FORGE_HITS` are the three blows in `forge_in.ogg` (change the sound, measure them again). Bots use it too (`FORGE_PATIENCE`).
  - *Forged guns* wear the map's skin (`Weapons.SKINS`, `Weapons.skin` = map number): one shader, `Weapons.FORGE_SHADER`, moving and glowing (molten cracks,
    circuits, ghost smoke, prism chrome, acid, a nebula with lightning), on the view gun, the body's gun and the crate. They have their own names
    (`Arsenal.FORGED`, orange on the HUD) and crackle (`forged_zap`, at most every 140 ms). `--forged=N` in `tools/view_preview.gd` shows skin N.
  - *The dark* (`HordeGloom`) changes exposure, a few stuttering lamps and the strongest lamps of small rooms (`LAMP_MOST`), never anything that belongs to
    one quality level, so that Low, Medium and High show the same. It puts everything back when the mode ends; a new map starts from its own light.
  - *No safe spots:* whoever stands where no way leads (a rack, a container, a car) gets jumped at (`LEAP`: `_out_of_reach`, `_leap`, `_fly`; which jumps work says
    `HordePlan.way_up`). Where no jump leads either, they dig in and climb out behind you (`DIG`, after `DIG_WAIT` s; `HordePlan.beside`). Gaps between furniture a person
    fits through and the baked floor does not are links in `HordePlan.GAPS`. `godot --headless --path . -s tools/perch_check.gd -- [--maps=0,5] [--list] [--ways]` finds every
    place left over. Run it after a change to a map. A beast off the floor has `perch` > 0 and is left alone by the floor snap and the pushing.
  - *Never empty-handed:* after each wave and after getting up the pistol has at least `PISTOL_LEAST` rounds.
- **Springs** that move bodies (`HunterBody._spring`) take long frames in small steps. A plain `v += ...` explodes when a far body is only stepped every few frames.
- **Test switches:** `--mode=tdm|ffa|room|bomb|zombies`, `--goal=N`, `--fight-time=S`, `--ready-time=S`, `--side=red|blue`, `--spawn-pair=N`, `--wave=N`, `--cash=N`, `--doors=255`,
  `--horde-trace` (frame times every 4 s; on a server where every zombie and person is), `--gloom-trace`, `--start-at=X,Y,Z` (Zombies: everybody begins there),
  `--bot-stands` (Zombies bot: shoots but never walks), `--open-help=PAGE`, `--ask-practice`.

### Rules of the 1.31.0 features
- **Hats** (`Hats.MODELS`: id -> [glb, sink, yaw, y-scale]) are Tripo models in `assets/hats/hat_<name>.glb`, fitted with
  `tools/blender/fit_thing.py` (`floor=H` cuts what hangs under the brim, `tip=DEG` stands a flat one up). Only the propeller cap (5) and the halo (10) are still
  built in code. `Hats.FX` gives some a glow of their own (one additive shader, `FX_SHADER`: sparkles, embers, flames), the same on every quality.
  Look at them: `godot --path . --resolution 1200x800 -s tools/hat_preview.gd -- --out=DIR --hats=1,2,18` (five views each).
- **Gun paints** 8 to 15 are moving ones in `Weapons.PAINT_SHADER`. All of them on one sheet: `tools/gun_preview.gd -- --out=X.png --view=paints`.
  `Progress.HATS`, `PAINTS` and `UNLOCKS` only ever grow; the level 50 one is the Inferno crown.
- **Levels and ranks:** `Progress.RANKS` (Rookie 1, Veteran 10, Elite 20, Master 30, Legend 40, Mythic 50), each with an emblem (`LevelBadge`). The shooter
  modes pay `Progress.fight_worth(kills, assists)`, Zombies `wave_worth(waves)`; `XpBar._worth` must count the same as the server or the bar lies.
  Test: `--xp=N` turns levels on in a test run and starts at N.
- **Classes** (`Loadouts`) are the standard of Team Deathmatch, Free for All and Hold the Room. The server keeps each one's pick (`Firefight._roles`,
  `ask_role`) and gives the kit in `_kit`; `p.role` is synced (-1 = no class). Speed and aiming read `Loadouts.speed/aim(p.role)` on every screen.
  1.31.0: **custom classes**, three of one's own on the keys 6-8 (`Settings.fight_role` 5..7, `Loadouts.slot`), made in the Locker
  (`Locker._classes`) and saved in `Settings.custom_classes` as [name, main gun, sidearm, knack]. The owner sends one with `Firefight.ask_custom`;
  the server checks it with `Loadouts.custom_ok` (only `CUSTOM_GUNS`, `SIDEARMS`, a knack 0..4) and stores [knack, gun, sidearm, name] in `_roles`.
  `p.role` is the knack (the class whose knack it is), so every knack works the same as in that class. Bots keep to the five.
- **The buy menu** (`BuyMenu`, Bomb with "guns" = Buy menu): the server owns `p.cash`, `p.armor`, `p.gear`; `BombFight.may_buy` decides (the countdown and
  `BUY_TIME` s into the round, within `BUY_REACH` of where one started). Who lives keeps what they carry (`BombFight._kept`), who fell has a pistol;
  money starts again at round 1 and at the side swap. The vest takes `SOAK` of a body hit in `Firefight.hurt` (the head only with the helmet).
  Test: `--buy=ak,helmet` buys at each round's start, `--buy-look` opens the menu (`--buy-look=pdw` points at that item).
- **Six guns more for the custom classes (1.31.0, later):** Bullpup rifle (11, a red dot), Battle rifle (12), PDW (13, a holographic sight),
  Double barrel (14), Machine pistol (15) and Hand cannon (16), made like the others (`gun_refs.py` draws them; Tripo; `fit_tripo_gun.py`).
  The number keys pick from `Arsenal.SLOTS` (ten keys; the same key again gives the slot's next gun), the crate and "everybody chooses"
  still know `PRIMARY` (every gun but the pistol). `Arsenal.SIDEARMS` (pistol, magnum, machine pistol, hand cannon) go in the other hand.
  - *Optic sights:* `Weapons.OPTICS` (gun -> [middle of the window, size, "dot" or "holo"]) puts a pane of glass with a lit mark in the
    first-person gun only (`add_optic`, `make(kind, false)`); the mark sits on the sight line, so `ViewGun.AIM.y` = minus its height.
  - *The double barrel* breaks open: `Weapons.hinge(gun, open, full)` turns the `Barrels` node about `BREAK_PIN`, `break_open(s)` says how far
    `s` s into a reload (the AK's clock). Both views load it with `HunterBody.load_break` (two shells, `Weapons.make_pair`), first person
    with the keyed moves `ViewGun.RELOAD_BREAK`; the empties fly up and back (`game.own_casing(..., up)`). Firing throws out no case.
  - The slide guns (pistol, machine pistol, hand cannon) share the pistol's slide code; the hand cannon's slide goes back further (meta "slide").
  - *Hands on them:* `fit_grips.py` as for the others. The bullpup's magazine sits right behind its grip, so its right hand is fitted to
    `bullpupbody` (the gun without `Mag`, `load(..., skip=)`): against the magazine the palm stopped short and the fingers lay flat.
    The battle rifle and the double barrel take the left hand round the handguard (`forend2`).
  - *Their aim:* the battle rifle's eye sits over the end of its stock (`ViewGun.AIM` z -0.33; further back the stock filled the bottom of the
    sight picture). The double barrel's eye is above its hammers and looks down the rib to the bead (`AIM_ROT` 2 degrees up), the way the other
    shotguns are only brought to the shoulder.
  - *Loading the double barrel:* `HunterBody.break_grip()` is the pump's shell grip turned `BREAK_ROLL` (3/8 of a turn) round the shells, so the
    hand feeds them from behind and below the open breech; with the plain shell grip the wrist rose high over it and the forearm filled the view.
  - Holds in third person: `tools/people_preview.gd -- --out=DIR --shots=g:tee:290:1.3:1.6:Main_hall --gun=N` (a hunter in a real map).
  - `fit_tripo_gun.py INSIDE` fills now go with the moving part their name starts with (`Barrels_breech` with `Barrels`), not always `Mag`.
- **Hats on props (1.31.0):** `Hats.for_prop` lifts a model hat by how far it sinks onto a head (`MODELS[id][1]`) when the prop's top is
  as wide as the hat's opening, so on a barrel or a box the brim rests on the top; on a chair's back it hangs as before.
- **Locker:** a locked hat, paint or taunt reads "Viking helmet - level 14". `tools/ui_preview.gd --locker` pictures the page.

### Rules of the 1.29.0 features
- **The taunt fuse (`TauntClock`, node `TauntClock` of the game).** The server keeps one moment per quiet prop. They are spread out and in a random order
  (never the order of the player list: hunters would learn it) and at least `TAUNT_GAP` apart where there is room.
  - *Only the prop concerned is told* (`_burns`, `_out` go to one peer). Nothing about a fuse may reach anybody else, not as a sound, a light or a log line.
  - *Whatever makes a prop heard puts the fuse out*, because it changes `last_taunt_ms`: own taunts, thrown voices, whistles, talking near a hunter. New noises
    have to set it too.
  - *Last call:* `LAST_CALL_TIME` before the end the interval is `LAST_CALL_INTERVAL`, only in hunts of `LAST_CALL_LEAST` and more, never in a Last Stand.
  - *The arrow* (`HeardMarks`) belongs to every "?" that goes through `Mischief.mark`, for living hunters within `EAR_RANGE`. It points to the mark, never to the prop.
- **Careful mode (`player._be_careful`).** The aim key (`spectate_prev`) held by a living prop. Own screen only, but for the facing, which goes out with
  `sync_model_yaw` as always. The steps count from the walls (world axes), not from where the prop stood. The close view goes through `PropView`
  (`careful_distance`, `careful_drop`): a new camera rule for props belongs there. No sticking to walls and no snapping to places: that was decided against.
- **Hit while frozen:** the hit never ends the freeze by itself. `CRACK_TIME` long a movement key does, and a burst that was given waits `BURST_WAIT` for that step.
- **The lobby (`LobbyDesk`, node `Lobby` of the game).** The server counts in `tick()`; `board` is synced with the phase and is all the screens know.
  - *Ready:* one key (`start_round`, Enter) for everybody, in the lobby and from the end of a round on; again = not yet (during the play of the round,
    when no tick is on the screen, it can only say yes). Everybody here ready: the round starts after `LOBBY_READY_COUNTDOWN`, with or without
    `--autostart`. For whoever runs the match the second press in the lobby starts at once. Somebody away never blocks it; somebody still loading does
    for `LOBBY_READY_WAIT` (5 s after the server has its map), or until they are there if only one other is ready. Practice bots are always ready,
    dumb `--bot` clients never (unless `--bot-ready`), and bots alone start nothing. Pressed by everybody on the round-over screen it ends early (and
    gets its time back when somebody takes it back), but never before the play of the round is over and the votes were up for `ROUND_VOTE_LEAST`
    (`game._seen_enough`).
  - *A press shows at once* (`_echo`) and stands until the server has answered. While it builds its map it cannot: `board.why` is `BUILD` then, and
    what the board says about others is old. Players usually finish first, so every line must be true for somebody who already walks around.
  - *Countdown:* 25 s before a match (starts over when somebody joins), `LOBBY_NEXT_COUNTDOWN` between rounds, counted from when the maps
    are there. It waits for slow PCs up to `LOBBY_LOAD_WAIT` after the server is done; who is later plays when their map is there. A newcomer between
    rounds gives everybody a fresh 10 s, and the 20 s are for the whole countdown, not for each newcomer. It holds while whoever runs the match has
    Esc > Match open (`menu_open`), `LOBBY_HOLD` seconds for one countdown at most; time with the menu open while nothing counts down is free.
  - *Who hunts* is chosen by `pick()` when the lobby opens (`RoundRules.pick_hunters`: fewest turns first, then the lot - whoever just hunted draws after the others, so nobody hunts twice in a row - and whoever touched
    nothing since the last round began only when there are not enough others), again only when somebody joins, leaves or goes away. A
    newcomer draws after the others, so a join hardly ever changes what was shown. `start_round()` uses exactly this list: never choose hunters anywhere else.
- **Everybody builds the map at the same time.** A new `map_id` or `night` only sets `_rebuild_pending`; `game._rebuild_tick` builds once, two
  frames later, with whatever both are by then. The server first waits until every client has answered `_heard` (`word_is_out`, at most
  `LOBBY_WORD_WAIT`), because it cannot send anything while it builds. Never call `_build_map()` for a map change, and never assume
  that the map of `map_id` is there: ask `map_is_built()`. Client and server may finish in either order; each client says `_built`. The player
  stands still until its own map is there. A joining client builds nothing until it has heard which map is on (`waits_for_map`).
- **Words on the hunters' waiting board** have their own places under the tools (`Hud._place_texts`): chat left, loudspeaker and notices in the
  middle, messages (or a vote to kick) right, each the newest lines that fit; who talks goes into the top left corner. Anything new that
  can come up while the props hide needs a place there too: the board itself fills the rest of the screen. Its photos, and the one on the
  loading card, are day pictures: `MapPhotos.at_night` turns them into moonlight for a night round.
- **The duel (`LastStand`, node of the game on every peer, `game.duel`).** The server runs it; `hold` (s left of the head start), `spare` and `coming` are synced.
  - *Head start* (`LAST_STAND_HEAD_START` 5 s, `_MORE` 2 s for every hunter after the first, `_MOST` 9 s): whatever arms the last prop goes through `game._start_last_stand`, and that starts it. `duel.holding()` is true meanwhile:
    `server_damage`, shots, grenades and the kit refuse, the hunt clock stands still. Anything new that can hurt somebody must ask it too. A
    hunter coming back for the second life is not a new Last Stand, so there is no new head start.
  - *Clock:* 60 to 90 s; a round that began with one prop keeps its 45 (`LAST_STAND_SOLO_MIN`) and is never cut.
  - *Room calls* (`PH.CALL_*`): `LastStand.room_call()` gives the room, or a place within 8 m of the sniper when the room is big, long or outdoors. Never the player, never
    on the loudspeaker (that is the map's voice). None after a shot until it was quiet again, none with an empty rifle, in an infection or when a found prop hunts.
  - *The rifle's cone* is one sum for everybody (`player.rifle_spread`): the shot, the crosshair, the bots, whoever looks through the sniper's eyes. Through the scope it is 0.
  - *The glint* is only drawn for whoever the scope points at, in clear sight, and is equally big on Low, Medium and High, by day and by night
    (`PIXELS`, no light of its own). The bots ask the same function (`ScopeGlint.points_at`).
  - *For bots too:* they go to the called room like a player would; they are told nothing a player is not. Whatever they see has to be in front of their eyes
    (`BotBrain._in_view`), not only in a clear line; the sniper bot too, once it has the rifle. A bot sniper never stays in one place for more than 9 s, leaves it after a shot,
    does not go straight back, and looks at the corner or door somebody has to come through, not at the wall in between (`_lane_to`): found props look through its eyes.
    Hunter bots hold still and listen for 1.5 to 5.5 s when the fight begins and when a team mate goes down (`_wary`).
  - *On the screen (`DuelHud`):* where a rifle shot came from is a paper tag over that spot (`shot()`), gone while the sniper stands near the crosshair; out of the picture it is
    at the edge with an arrow, clear of the panels (`_place_of`, the room pin uses it too). It stays where the shot was fired: it must not follow the sniper. **While a duel is on
    no text stands round the crosshair:** notices go down over the tips (`Hud._place_texts`).
  - *Second life:* `game._far_from` takes the furthest starting place the sniper cannot see.
- **Watching (`Spectator`).** V goes round: the sniper's eyes, behind them, free camera. **The eyes are for found props only:** `eyes_allowed()` is false for
  hunters who are out (`restricted_view`) and wherever found props come back as hunters. A found prop who hunts in a moment (`comes_back`, set by the server's
  message, `returns_in`) sees
  the hunters only, like an out hunter. What the sniper sees is put together from what is synced (look, zoom,
  rounds, crouch), smoothed a little behind the newest look (`--smooth-log`: below 0.02 degrees of trembling).
- **What a film of a kill may show:** `SnipedFilm` gives a hunter with a second life no more than the marker of the shot did, and is over before they are back.
  The title of the Last Stand waits for the own film only on the screen of whoever was just found.
- **Read sounds ahead** (`Sfx.soon`) when they first play in the middle of a fight: reading one takes 5 to 60 ms of a picture.
- **Nothing is drawn for the first time in mid-play.** A new kind of surface (another shader or material setting, a skinned or painted version, **something that turns
  see-through** by `transparency`) stops the picture for 5 to 1800 ms until the graphics card knows it. `WarmUp` draws one of each in a tiny picture below the map while the
  loading card is up: people and guns once, what may go see-through for each map. Add yours there, and look at `--spikes` ("new pipelines: 1 draw" is the bad kind).
  Two traps when you measure: the engine and the driver each keep what they learned. Like a friend's first start after an update: delete `vulkan` and `shader_cache`
  in the (throwaway!) profile and set `__GL_SHADER_DISK_CACHE=0`. `--no-warm-up` shows the difference.
- **No subsurface scattering** anywhere (`ViewArms` had it on the skin): the first picture with it makes the engine compile every material of the
  map again, a frozen screen of 4 s the first time somebody hunted. `--spikes` shows such a stop since it reads the real clock (the frame time
  the engine reports never goes over 133 ms).
- **Name tags:** the name lies over its paper by `sorting_offset`, not by `render_priority`. Window glass writes depth, so whatever is drawn after
  a pane in front of it is gone.
- **Walking (`HunterBody._stride`, `_stand_feet`, `_legs`).** A foot on the floor stays on its spot in the world (`_carry_feet`) until it is lifted;
  where it comes down is chosen a little ahead of the hips. The legs run on one clock (`_phase`, each foot down for `_duty` of it), so a faster or
  a sideways way only changes how long and how quick the steps are. Going sideways the hips turn into the way they go and the chest
  stays on the aim (people did the splits before: 1.24 m between the ankles at 6 m/s, now 0.75); backwards the legs walk backwards.
  Looks only: hit boxes and speed know nothing of it.
  - After any change to it: `godot --headless --path . -s tools/walk_preview.gd` (68 ways to go, stairs and kerbs among them, and 30 sudden changes for each person; ends with
    "walk check: OK", also part of HB), then look at sheets and film strips (`--out=DIR --sheets=r6,fr9 --strips="r6>l6"`). Fix the steps, not the `LIMITS`.
  - **Other players come over the net in jerks** (a steady 9.5 m/s reads 5, 18, 14, 10 on a slow PC): `_evened` takes them out before the steps are planned.
    Always look at the cases ending in `n` (as the others see them) and `s` (on a slow PC) too: what is right for our own body alone fell apart there.
    `PH.remote_glide`: a remote player who stops no longer runs on for half a metre and slides back; it goes by how far apart that player's
    places really come (`PH.remote_gap`), so a slow sender is not pulled back between two of them.
  - **Stairs are not a jump.** Somebody else's speed up or down does not say whether they fly: ask `HunterBody.flying` (is there a floor close below?).
    The feet follow the slope (`_grade`). Cases with `u`, `d`, `k` in the walk check; its limits are a little wider there.
  - **The floor one sees lies 2-5 cm over the one people walk on** (coloured floors and rugs are sheets on top). `MapBuilder.floor_over(at)` knows by how much, read from
    the sheets of the map that stands, and `body.floor_over` lifts the drawn person. Whoever draws a person standing somewhere sets it. Crouched only the feet come up.
  - A creeping person's head stays where the crouched shape is that shots are tested against (`CREEP_UP`, `CREEP_LEAN`; `LIMITS["head"]`).
  - The models do not stand flat: `SOLES` says for each foot how to lay its sole on the floor. A changed or new model needs its own row.
- **Clothes (`tools/bake_cloth.py`).** Every person has two maps made by us: `assets/hunters/cloth_<who>_n.png` (folds, seams, stitches, creases)
  and `cloth_<who>.png` (red: roughness; green: how open the spot is to the light; blue: what it is, `KIND`: shirt 1.0, trousers 0.45, tie 0.26, canvas shoes 0.21,
  nothing 0; only the shirt is over 0.5; alpha: how much weave shows). `cloth_weave.png` is the thread pattern for all. The folds are not painted: the tool takes the model's own cloth, makes it a
  little longer than the body under it and lets it buckle, so they lie where elbows, waist, knees and ankles push them.
  - Faces, skin, hair colour, logos and the colour pictures are not touched, apart from the hips, which had no place of their own on the picture
    (`tools/paint_hips.py`; it stops when a texel of face, hands, shoes or tie changed). These are the owner's friends: keep it that way.
  - Order after a change to a body's GLB: `rig_hunters.py` ... `mend_shoulders.py`, `bake_faces.py`, `paint_hips.py`, then
    `godot --headless --path . -s tools/people_mesh.gd -- --out=WORK`, `python tools/bake_cloth.py WORK [who...] [--again]` (some minutes a person),
    `--import`, `python tools/fix_texture_imports.py`, `--import`.
  - A dyed shirt (lobby, infected) is the cloth map's blue channel, not the model's corner colours: clean hems. From afar the GPU averages that map: every empty texel carries on
    the nearest patch (`carry_on`), the shader never reads the mask coarser than a quarter, and `tools/fix_texture_imports.py` turns Godot's `fix_alpha_border` off for these
    maps (it overwrote the channels wherever alpha is 0). Leave one out and dyed shirts get black holes from 6 m on: look at 3, 6, 10 and 20 m after any change.
  - The same on Low, Medium and High; a headless game does not load the maps. Only the folds and edges of near-black cloth get lighter, or a person in black is a
    flat cut-out indoors; how far people stand out from the room was held to 1.28.0 within 3 % (they are 8 % brighter, nearly all of it those folds). After a change to `PERSON_SHADER` measure it again:
    `godot --path . -s tools/people_preview.gd -- --out=DIR --shots=a:tie:20:0.95:3.4:Rec_room --map=0 [--night] --measure` prints both for every shot
    (a shot is name:who:side:height:metres:room), then run `tools/fair_check.gd`.
- **Props that break (`PropBreak`, `tools/bake_breaks.py`).** Every prop was cut beforehand into 4 to 32 closed pieces with the right stuff inside (splinters and raw wood, bent sheet with
  bare edges, shards, foam, soil, a circuit board ...): `assets/breaks/<name>.res`, 25 MB (`break_check` stops at 25.5). What a prop is made of and how it parts is one line in `tools/blender/break_recipes.py`.
  - **New or changed prop** (model, size, picture): give it a recipe, then `python tools/bake_breaks.py "Its Name"` (needs Blender; no name = all 161, about a minute; ends with "break check: OK"), then LOOK:
    `godot --path . --fixed-fps 60 --resolution 480x400 -s tools/break_preview.gd -- --out=DIR --only="Its Name"` (0.0, 0.1, 0.3 and 0.7 s from the side; `--how=shot|blast`, `--person`, `--whole`).
    Without any of that it still breaks, into rougher pieces cut in the background when somebody turns into it (`--fallback` shows them). `break_check` (HB) fails when pieces are missing or no longer fit their prop.
    Hollow things of sheet or card are cut twice: the walls fall off as panels (`at=HALF` halves them), and `core=[...]` cuts the box that is left inside, or a smaller fridge stands there. Sheet metal inside is the prop's own paint, darker (`coat`), with bare edges.
  - All pieces of a prop are one mesh and one draw call per material: the shader moves them, `PropBreak._fly` is a small simulation of our own, because films run at `HunterBody.pace`.
    Pieces touch nobody and are gone after `PH.BREAK_TIME`: nothing may lie about that could be taken for a prop. Where the shot hit (`at`) and what it was (`bullet`, `shot`, `blast`) decides how they fly.
    The server tests a shot where the shooter saw the prop, so it sends the hole moved to where the prop is now (`game._hit_now`); without that a running prop breaks from the wrong side.
  - **They stay in the room.** Every piece asks for the floor under its middle, ends and sides and for walls in its way and beside the prop (`_ask_floors`, `_ask_walls`): all once at the start, then two or three rays a piece and step. Boxes fall open
    (`PH.BREAK_OPEN`) and nothing may stay upright (`PH.BREAK_FALL`), against a wall neither: a board that stands there looks like a prop and hides the person.
  - The one who tumbles out stays in sight: `keep_off(body)` pushes pieces sideways out of the picture of their head and body (`_make_room`, at most `PH.BREAK_ASIDE`). Call it wherever a prop breaks with somebody in it.
    For the same reason the dust is thin, low and gone in half a second (`Fx.BREAK_DUST`, one colour a material), and the health number goes when it reaches 0.
  - The same pieces on Low, Medium and High; only crumbs and shadows depend on the setting. `PropAnim` holds the pieces of its prop from the moment somebody turns into it, so nothing loads when it breaks.
  - Nothing may be loaded or compiled for the first time in the moment a prop is found: `Fx.warm` draws every look that moment needs once while the map loads (the pieces, the person, also half see-through:
    compiling that took about a second in a test without a match), `Sfx.SUDDEN` lists the sounds. Put new ones there.

- **Memory of the graphics card.** Prop pictures are imported VRAM compressed as BC7 (`tools/fix_texture_imports.py`, run it and `--import` after adding a picture): uncompressed, the 162 of them took
  1.5 GB. `reflections/reflection_atlas/reflection_count` in `project.godot` is 16 (a map has at most `MapLight.PROBE_MAX` = 14 probes and the pond): the engine's 64 reserve 370 MB for nothing. Raise both together.
  `--mem-report` prints the video, picture and mesh memory after every map.

### Rules of the 1.28.0 features
- **Update button (`Updater`, `UpdateCard`).** A finished program with a window asks GitHub once when the menu opens (and again after
  10 minutes back in it, or when the server turns out to be newer; without any answer up to eight times, 12 s apart). Test runs (`--name`), headless runs and the editor never ask.
  Nothing is fetched or replaced without a press. It takes only our own release (`FILES`), over https, and only when GitHub lists
  a SHA-256 for it; what came is compared with that, and once more right before the swap. Never loosen any of that.
  - **A release must have its program attached as `PropHunt.exe` under a tag like `v1.28.0`**, newer than the last: that is all the button
    reads, plus the first four lines of the release text that start with "- " (so put the best news there).
  - The part that has come so far lies beside the program as `PropHunt-<version>-<hash>.part`, so a broken download goes on, also
    tomorrow. (Godot's `HTTPRequest` deletes the file when a connection breaks, hence the loop of our own in `_fetch`.)
  - Windows lets a running program be renamed but not removed: ours becomes `<name>.old.exe`, and the new one clears it away.
- **The game is three files (1.31.1): `PropHunt.exe` and the data packs `PropHunt_guns.pck` (`assets/guns`) and `PropHunt_props.pck`
  (`assets/props`).** GitHub takes under 2 GiB a release file (1.31.0 came to 2.02 GB in one). All three go on every release.
  - `data_packs.gd` is the FIRST autoload (`Packs`): it opens the packs beside the program before any other script runs, so no other code
    knows they are separate. Keep it first, and keep `preload()` of anything in a pack folder out of every script (load() it).
  - `res://packs.json` (written by `tools/build.ps1` just before it exports the program; in .gitignore) names each pack with its size and
    SHA-256. A pack is opened only when those match and `<name>.sha256` beside it says so (written once it was checked). Runs from the
    project folder and the Linux server have those files inside: `Packs` sees the first file of each folder there and does nothing.
  - Missing or different packs: `PackScreen` (main.gd, before the menu) fetches them from this version's release (`vX.Y.Z/<name>`) with the
    `Updater`'s downloader, checks them and opens them, then the menu comes up as usual. Players updating from 1.31.0 or older get the
    new program from the old button and then this; so does anybody who downloads only `PropHunt.exe`.
  - A pack's resource IDs live in the pack's own `.godot/uid_cache.bin`, which the program's copy hides: `Packs._add_ids` reads them out
    of the pack file. Without that every model warns "invalid UID" (the build's first-start test fails on that line).
  - An unchanged pack exports byte for byte the same, so it is not fetched again. A folder that grows towards 2 GiB gets a pack of its
    own: a preset in `export_presets.cfg` (copy "Pack guns": its exclude list is everything but its folder), a line in `$packs` in
    `tools/build.ps1`, and its folder added to the "Windows Desktop" preset's exclude list. The build stops on a file of 2 GiB or more.
  - `tools/build.ps1` tests a first start: the program alone in an empty folder fetches both packs from `tools/release_server.gd --dir`,
    and `--pack-check` loads every file in them.

- **Loading takes as long as it takes.** A game that builds a map says nothing until it is done, and ENet drops whoever is silent for 5 s:
  players with slow PCs were thrown out while loading, and everybody when the server was slow. Both ends now wait 45 s while a map may be
  loading (`NetPeer.loading`, called round every build and for every newcomer) and 10 s otherwise. Anything new that freezes the game for
  seconds must call `Net.map_loading()` first. `--slow-build=S` (test) makes every map take S seconds longer.
- **Fair graphics (`tools/fair_check.gd`).** Low, Medium and High must show a player the same things. The build looks at every room of
  every map by day and by night on all three, with people and a small prop at the same places, and stops when (1) something stands on one
  setting only, (2) a room or a whole map is brighter on one, (3) people stand out or show more on one. Fix the cause, not the limits.
  - What made it fair, measured (54 findings before, none now): Low's flat walls are toned like the pictures they stand for
    (`WallLooks.TONES`, as `Materials.TONES` for the rest); lamps and air per setting (`MapLight.EVEN_LAMPS`, `EVEN_AIR`, most in small rooms,
    nothing on the Playground); on High the lamps with shadows stop at walls that the same lamps shine through on Low and Medium, so the
    lamps of the rooms behind burn that much brighter (`MapLight.Leaks`; an extra lamp for every room cost 12 % of the frame rate); High's corner shadows (SSAO) are softer.
  - What hides people must be equally thick for everyone: rain, snow (`MapWeather.RAIN_DROPS`, `SNOW_FLAKES`) and smoke (`Fx.emit`) no longer
    depend on the setting. Sparks, chips, splashes and grass blades may.
  - Allowed to be missing on Low (`DECORATION` in the check): grass blades, leaves round the hedges, dirt along the walls. Mirrors are live only
    from Medium on (a second picture of the room is too much for a weak PC); the check does not look at rain, snow, smoke or mirrors.

### Rules of the 1.27.0 features
- **Real shapes (`HitShape`).** To walking every prop is still one plain block. A bullet (and a grenade) that enters the block goes
  on through a fine grid of what is really there, and flies on if it meets nothing. Fakes, look-alikes, copies and players use the
  same grid, so a shot never tells them apart: keep it that way. **After adding or changing a prop:**
  `godot --headless --path . -s tools/hit_shape_build.gd` (writes `assets/hit_grids.res`), then `tools/hit_shape_check.gd`.
- **Weight:** `PropFeel.heft(id)` (0 a mug, 1 a piano) comes from `PropFeel.KILOS`, else from size and material; it sets start, stop,
  jump and knockback (`PH.PROP_START` ...). A new prop whose guess is off gets a line in `KILOS`.
- **Fakes that fall over (`Tumble`):** only things a hunter shot himself fall; a blast throws those about and only rocks everything
  else, real or fake. Never let something fall that nobody shot: what stays standing would be a player. The server lets a
  body fall and tells everybody where it is; they stand up again for the next round. Late joiners get the list.
- **Limp bodies (`Ragdoll`)** are looks only and differ a little per screen: nothing may depend on where a body lies.
- **Lone hunter:** a round that started with one hunter gives that hunter one more life (`PH.SECOND_LIFE_*`). The rifle still kills
  with one shot. **Match length:** `RoundRules.even_rounds` moves the host's number to the nearest one where everybody hunts equally often.
- **Points for daring, side jobs (`PropJobs`)** go into a jar and are paid when the player is found or the round ends. Never show or
  pay one earlier: a score that moves tells a hunter where somebody is.
- **Hunter tools (`HunterKit`, `KitBoard`):** one each, picked with 1-4 while the props hide (the keys pick the tool then, not the gun),
  remembered in the settings; the clone key uses it. The vest and the grenade count at once. The whistle makes the nearest prop in range answer with a small taunt that scores nothing; a sensor
  sticks to the map only (never to a thing: it could be a player) and notices only props that move. New tools: append, the number goes over the network.
- **`HouseRules`:** vote to kick, remove (host, admins), away players. Somebody away counts as out; a round whose hunters are all away
  is void. Bots and the host cannot be voted out. Names and addresses of who was removed live in memory for `PH.KICK_BAR` s only.
- **Mirrors (`Mirrors`):** one real mirror at a time, the nearest, Medium and High only. The panes of a Floor Mirror are the same on a
  player in disguise and on a fake, and only distance decides which one is real: never let it depend on anything else. Our own body is drawn for the mirror only (`Mirrors.SELF`). `--no-mirrors` turns them off.
- **Moonlight** is the same on every quality on purpose (`PH.MOONLIGHT`): nobody may see more at night than the others.
- **Scenery (`Scenery`):** a map asks for a shape with the material name `"look:<name>"` (van, skip, screen, boards, lamp, lantern,
  mailbox, stall, fan, switch, junction) on a block, a solid or a wall panel. Collision stays the plain box. `"look:hidden"` = collision only.
- **Materials:** `Materials.finish` / `toned` keep metal and paint calm; the pictures come from `tools/bake_surfaces.py`.
- **Faces:** `python tools/bake_faces.py` draws blink, grin and shock for the three people into `assets/hunters/face_*.png` and marks the
  face in their GLBs. **Run it again after `rig_hunters.py` or `add_hands.py`**, which write those GLBs afresh, then `--import`. `HunterBody` mixes the
  pictures (`PERSON_SHADER`, `_make_face`, `show_face`). Look: `godot --path . -s tools/face_preview.gd -- --out=DIR --faces=calm,blink,grin,shock`.
- **Sounds:** bounce, whistle, sensor and topple sounds are cut by `C:\PropHuntBoss\elevenlabs\process_tools.py` (raw takes in `tools_1.27`).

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

### Prop models (Tripo / any GLB)
- Drop `assets/props/<prop name lower, spaces -> _>.glb` (e.g. `office_chair.glb`) and that prop
  uses the model instead of its primitive `parts`. `PropLibrary.make_visual` fits the model into the
  prop's `size` box (floor at y = 0, centred, each axis scaled), so collision, decoys and hiding spots
  never change. If it lies/faces wrong, add `"model_rot": Vector3(x, y, z)` (degrees, before fitting)
  to the PROPS entry; the game's front is +Z.
- Tripo GLBs use EXT_meshopt_compression, which Godot cannot read: re-save them with
  `blender -b --python tools/blender/decompress_glb.py -- in.glb assets/props/name.glb`, then `--import`.
- HD v3.1 Tripo models usually face -Z in Godot: most props need `"model_rot": Vector3(0, 180, 0)`
  (some +X ones need 270). Check every new model with `--yaw=30` and `--yaw=210` renders. Look-alike
  props share a model by copying the GLB under the other name (Small Box/Archive Box = cardboard_box,
  Potted Flower = flower_pot, Lawn Gnome = garden_gnome, Barbecue = park_grill).
- Compare old vs new: `godot --path . -s tools/prop_preview.gd -- --out=X.png [--ids=0,2]` (back row =
  model, front row = primitive), or run the game with `--no-prop-models`.

### Adding a player setting
- Add a `var` with a default in `settings.gd`, one `cfg.get_value` line in `_ready` (clamp/validate it) and one
  `cfg.set_value` line in `save()`. If it changes the window/renderer, apply it in `apply_display()`.
- Add ONE control in the right tab of `main.gd` `_build_pause_menu` with `_slider`, `_check` or `_option`; they
  play the click sound and save (never during `--name` test runs). Use a new tab only for a new topic.
- Read the value where it is used (`Settings.x`). Screenshot the tab with `--host --open-menu=N`.

## Adding content
- **New prop** (then also its real shape, 1.27.0, and its pieces, 1.29.0: see the rules above): append to `PropLibrary.PROPS` with `shape`/`size` (collision) and `parts` (look), then add
  its index to some map rooms/blocks. Give it a unique display name. In map defs, refer to props added in
  the same pass with `PropLibrary.id_of("Name")` instead of a raw number, so two branches appending props
  do not collide at merge. Check it with a `--camera` screenshot.
- Every prop's look and collision live only in `PropLibrary` (`parts` + `size`/`shape`); maps place props
  by id and never build their own prop meshes. A prop model is therefore swappable in one place (for
  example a Tripo GLB replacing `make_visual` for that id) without touching maps. The warehouse props
  added in 0.8 (ids 47-55: Cardboard Box, Pallet Stack, Metal Crate, Toolbox, Arcade Cabinet, Folding
  Chair, Coffee Maker, Fire Extinguisher, Vending Machine), the office props added in 0.9 (ids 56-59:
  Coffee Table, Copier, Flipchart, Archive Box) and the playground props added in 1.0 (Park Grill,
  Picnic Basket, Planter Box, Bird Bath, Garden Gnome, Flower Pot, Dumpster, Spring Rider, Sand Pail,
  Cooler, Park Lamp, Wheelbarrow, Rubber Duck) and the school props added in 1.1 (ids 60-70: School
  Chair, Textbook Stack, Pencil Cup, Book Bag, Trophy Cabinet, Gym Mat, Hurdle, Water Fountain, Art
  Easel, Upright Piano, Bike Rack) follow that rule, so their models can be swapped for Tripo GLBs by
  editing only their `parts` entry. The House pass added Dining Table, Wardrobe, Nightstand, Armchair,
  Stove, Kitchen Sink, Potted Flower, Lawn Gnome, Barbecue and Car the same way (renamed from Flower Pot /
  Garden Gnome at merge, which the Playground pass had already used).
- When several agents append props in parallel, refer to your own additions by name with
  `PropLibrary.id_of("Prop Name")` in map definitions, never by a numeric index.
- **Non-interactive shelf dressing:** a map def can list `shelf_dressing` entries
  `[prop id, Vector3 pos, yaw]`; `MapBuilder.build` adds only `PropLibrary.make_visual` for them (no
  body, no "decoy" group, shadow casting off), so they are look-alike shelf stock that does not change
  the decoy count. The supermarket uses this for its packed shelves. (Since then they count as fakes for shots, and
  since 1.26.0 a prop can copy them too, see "Picking a disguise".)
- **Round shrubs and decoy blockers:** a map def can list `bushes` entries `[Vector3 base, radius]`
  (three overlapping grass-material spheres, no collision) and `scatter_blockers` entries
  `[Vector2 centre, radius]` (invisible circles the floor scatter must avoid, e.g. tree trunks).
- **Wall clutter (map quality pass):** a map def can list `wall_clutter` entries
  `[Rect2, count, ids, floor_y?]`; `MapBuilder._wall_scatter` stands those decoys with their backs
  to a real wall (walls/solids/blocks/outer shell, found by `_solid_boxes` + `_blocked`), facing
  into the room, never within 1 m of a gap or doorway and with 1.3 m clear in front, so they raise
  density without blocking paths. The build prints `[PH] wall clutter: X of Y placed`. Open outdoor
  areas (Playground lawns) have no walls, so their extra props go in `rooms` instead. `extra_top`
  ids are offered on every block top (Office: desk fans, pencil cups). Map defs name props with
  `_ids(["Hand Truck", ...])`. Smoke checks expect 200-330 decoys per map.
- **New map:** copy `scripts/maps/office.gd` to `scripts/maps/<name>.gd`, change its `def()`, add its path at the end of
  `MapBuilder.MAP_FILES` (append only: the place is the map's number). Map-only helpers live in the map's file.
  Moving map data around: `tools/data_dump.gd` before and after must give the same file (it writes every map's layout).
  Rooms place decoys on the floor; blocks with `top`/`n` place decoys on furniture.
  Check with `--map=N --camera=...` screenshots from above and inside; keep paths between rooms open.
- **Open windows and outside views:** a map def can set `"open_windows": true`; every window listed
  within 1 m of an outer boundary then gets a real hole in the shell (the sill/header keep collision),
  so the window glass shows the actual sky. Add the outside scene as visual-only `wall_panels` beyond
  `half` (ground/aprons, distant buildings) plus `shelf_dressing` props (cars, bins), because that area
  is not playable. Keep window sills above player height so nobody can walk or jump out.

- **Real window openings:** `_wall_with_openings(walls, solids, panels, axis, fixed, a, b, thick, base,
  top, holes, color, kind, inward, wain, trim, to_walls)` slices a straight wall into pieces around
  `[along, width, y0, y1]` holes (stacked upper/ground holes work), and `_window_row(windows, axis, fixed,
  holes)` adds matching double-sided window planes (`_window`'s 4th value = 2). Put ground-anchored,
  trimmed pieces in `walls` (`to_walls = true`) and low garage/shed walls in `solids`; the holes show the
  real outside, so dress the exterior. `floor_marks` takes an optional 4th mat kind.

- **Real windows:** `_wall_openings(walls, solids, axis, fixed, a, b, thick, base, top, holes, color,
  kind)` slices a straight wall around `[along_center, width, y0, y1]` holes (full-height slices stay in
  `walls` and keep the wainscot; sills/headers become `solids`), and `_glass_row(windows, axis, fixed,
  holes)` adds the matching double-sided glazed frames. `windows` entries accept a 4th `sides` value
  (2 = frame and sill visible inside and outside) and every window gets a thin solid collision pane, so
  players cannot jump through a real opening. `barriers: [[center, size]]` adds invisible collision
  boxes (no mesh) - the Supermarket uses four to seal its deliberately low boundary wall while the
  street stays visible above it.
- **Rendering and materials:** every map/prop surface goes through `Materials.surface(kind, color)`
  (`scripts/materials.gd`), which caches one `StandardMaterial3D` per kind+colour+quality and shares a
  generated 128 px texture per kind (256 px for the floor kinds tile, wood_floor and vinyl - `HI_RES`). Kinds: concrete, plaster, wood_floor (planks), wood, tile (grout),
  vinyl (matte large-format shop floor), carpet, grass, asphalt, metal, painted_metal, painted, glass,
  fabric, dirt. Map surfaces use world-space triplanar UVs (boxes of any size tile correctly); props use
  object-space triplanar so the texture moves with them. Colours are still the map's albedo tint, so the
  maps keep their look.
- **Gameplay audit (2026-12):** after changing walls, doors or furniture run
  `godot --headless --path . -s res://tools/hunt_audit.gd -- [--maps=0,2] [--out=FILE] [--ascii=x0,z0,x1,z1]`.
  Every room must have hunter walkable area, no decoy should be "out of reach" except top-shelf
  stock, and pockets (prop-reachable, unseen by hunters within 9 m) should be 1-4 cells. `--ascii`
  draws a top-down H (hunter) / p (prop only) map of a rect to find what blocks a passage.
- **Look-alike twins (1.15.0):** after the furniture and wall passes, `map.gd _twin_pass` gives a lone
  small decoy (not on `TWIN_SKIP`, not wall-facing, under 1.5 m tall and 1.6 m2, in a room of 9 m2+) a
  copy that touches it or leaves a full hunter lane (`TWIN_LANE` 1.1 m) to every other prop and wall,
  never near a door, tree or bush. Check with `tools/lookalike_audit.gd [--maps=] [--rooms] [--r=8]`
  and `hunt_audit.gd` (pockets must not jump; the first version doubled Office pockets by blocking
  the records room, hence the lane rules). Hunters step up 0.32 m (`HUNTER_STEP_HEIGHT`), so small
  floor clutter does not snag them; props do not step.
- **Load warm-up (1.15.0):** the main menu warms the material textures one per frame
  (`Materials.warm_step`) and requests every prop model on a loader thread (`PropLibrary.warm_models`;
  skipped headless, where threaded loads race the dummy renderer). `Sfx.quit_clean` collects them all
  (`finish_warm`) or the exit leak check fails. The "built map" log line ends with "in N ms".
- **Audio buses (1.15.0):** Settings makes Effects, Voice and Music buses at start-up. `Sfx.play_at` /
  `play_ui` use Effects, `play_voice` (announcer) uses Voice, the game's music players use Music.
  New players must set a bus (`Sfx.bus("Effects")`), or they ignore the Effects volume.
- **Shots and look-alikes (2026-12):** set dressing and shelf stock are `StaticBody3D`s on
  `PH.LAYER_SHOTS` in group `lookalike` (no movement collision). Shots and grenades use
  WORLD|PLAYERS|SHOTS and treat a look-alike like a decoy (penalty). Keep new decorative props on
  that path, or hunters can spray them for free.
- **Generated textures need mipmaps:** `Materials` calls `generate_mipmaps()` on every generated
  albedo/normal image; without them fine patterns shimmer into checkerboards at a distance.
- **Gunplay (1.10.0):** AK spread is rolled on the shooter's client before the shot is sent
  (`player.spread_deg()`: base + bloom + movement/air, x crouch, x ADS); the first shot after a pause
  goes exactly where you aim. Recoil follows `PH.AK_RECOIL_UP` plus a sine drift and partly recovers
  after a burst. Bots skip both (their aim model is `BOT_AIM_*`). Damage, fire rate and the decoy
  penalty were deliberately left unchanged - ask before touching them. The view model's position is
  owned by `_view_bob` (rest + `_kick` + `_reload_off`); tween those vars, not the gun node, or the
  next frame overwrites it.
- **Surfaces:** `MapBuilder.surface_kind(map, collider, point)` = the collider's `mat_<kind>` material
  unless a floor tint/checker lies on top there. Footsteps (`PH.STEP_SURFACE`) and bullet impacts
  (`PH.IMPACT_SURFACE`) both map kinds to sound groups; a new floor kind needs an entry in each.
- **Ambience:** two looping beds (`amb_indoor_loop` / `amb_outdoor_loop`) crossfade on a roof ray from
  the camera (`game._update_ambience`). Not created on headless peers.
- **UI sound + motion (1.12.0):** buttons wired through `main._click()` play `ui_click` (+ a rate-limited
  `ui_hover`); settings/help/controls cards play `ui_open`/`ui_close` and `UiTheme.slap_in(card)`; tab clicks
  play `ui_tab`; HUD cards (scoreboard, recap, awards, results) slap in via `hud._slap_edges()` with `ui_card`.
  `slap_in` only tweens scale/rotation/alpha (containers own position) and is a no-op headless.
- **Name tags (1.12.0):** `player.name_label` is a fixed-size Label3D (marker font, INK; spectators see
  RED hunters / GREEN props) with a `Sprite3D` paper tag child (`UiTheme.name_tag_tex`, sized to the text in
  16 px buckets; windowed only). Alpha fades over `PH.NAME_TAG_FADE` (spectators `..._SPECTATOR`).
  `game._layout_name_tags()` stacks overlapping tags upward each frame (closest keeps its spot).
- **Results screen (1.12.0):** at MATCH_OVER the server sends `game._match_results.rpc(_match_results_data())`
  (MVP, best-of rows, top-8 scores); `hud.set_match_results()` builds the kraft board. `status_text` still
  holds the plain-text summary (logs, smoke checks, and the recap fallback for peers without the data).
- **Map changes (1.12.0):** the `map_id`/`night` setters call `game._rebuild_with_card()`: windowed peers
  drop the old map, show the HUD's "Setting up..." card for two frames (so it is on screen during the
  build freeze), then build; it fades after `PH.LOADING_CARD_MIN`. Headless peers build synchronously, so
  servers, bots and smoke timing are unchanged. `main._quit` disables the game before `Net.leave()`:
  offline, a client counts as its own server and would otherwise run the round state machine.
- **Polish pass 8 (1.13.0):** counts in player-facing text go through `PH.plural(n, "hunter")` ("1 hunter vs
  2 props", "sniped 1 hunter", badges, MVP stats, scanner notice) - never write "hunter(s)" again; the smoke
  checks match the plural wording. Snow weather plays `snow_loop` (cold wind, ElevenLabs) on the same
  `WeatherAudio` player as rain; the log says ", snow sound" (smoke W checks it). Outdoor maps whose boundary is
  low must cap it with `barriers` (House, Supermarket, Playground): `tools/_tmp`-style audits found hunters
  walking the House fence top via a garden bed and divider. Every map now sets its own `night_lamps` (the
  generic grid put poles in the Playground's paths). The scoreboard says LOBBY (not SPECTATOR) before the
  first round.
- **UI look (1.11.0, owner's pick "garage sale"):** cardboard, paper, masking tape, price tags,
  label-maker strips and marker pen - never go back to dark rounded glass boxes with a gold title.
  Build new panels from `UiTheme` (`card`, `tape_box`, `dymo_label`, `marker_settings`); text on paper
  or cardboard is INK with no outline (`hud._ink_label`), text floating over the 3D view keeps an
  outline. Body font Barlow Condensed, titles Permanent Marker (tilted via `main._marker_title`;
  containers reset rotation, so the label sits in a plain Control). StyleBoxTexture cards need the
  control to be at least the corner sizes (taped 2 x 40 px, plain 2 x 20 px, x2 for big cards), and
  buttons/drop-downs at least 38 px tall for the tag shape.
  Every generator returns a blank texture on headless peers (`UiTheme._headless`); keep that for new ones,
  or bots and smoke clients pay the pixel loops at startup.
- **Map edges:** `boundary_style` (`timber` fence / `railing`) swaps a map's plain boundary wall for
  something you can see over while keeping full-height invisible collision. Check edges from
  player height in each corner after changing a map's surroundings.
- **Prop facing (2026-12):** every prop's front is local +z at yaw 0. Check a new model straight-on
  at yaw 0/90/180/270 before trusting `model_rot` (seven models were 90 degrees off and looked "fine"
  from a corner). Wall-type props listed in `MapDressing.WALL_FACING` are turned round automatically
  when their front is against a wall.
- **Map density and placement reference (2026-12-10):** before any map or prop-placement work read
  `docs/MAP_PROP_REFERENCE.md` - measured problems per room (rooms 3-10x too big, even scatter, too few
  small props and copies), room sizes to build to, density targets, cluster/vacancy rules, a recipe
  per room type and the doorway-screenshot checklist. Where it disagrees with the older rules below
  (for example yaw jitter for chairs and boxes), it is the newer guidance.
- **Room rework conventions (School, 2026-12-10):** each room sets its own `rj.seed` (5121x-5123x)
  before its jitter, so editing one room never reshuffles the others. Rooms that are reworked by hand
  drop their `rooms`/`wall_clutter` scatter entries. A block with `"table": true` is dressed by
  `map_detail.gd` as a table (legs and apron) instead of a desk with drawers. `hunt_audit.gd`'s
  per10m2 uses walkable area, so densely furnished small rooms read 20-30 (compare gross area against
  the reference). Check fixed decoys for overlaps against walls, blocks, doorway zones and each other
  before the screenshots; items standing on a table or bench top are expected to touch it.
  `hunt_audit.gd`'s hidden-pocket count samples 40 random hunter points within 9 m, which overcounts
  badly once a map is many small rooms (House 87 clusters, School 55 cells); a nearest-first sampler
  finds 0 on both. Read it as a pointer to look, not a pass/fail number.
  Its "prop climbs above 3.8 m" lines print during a map's audit, before that map's `===` header
  (the header carries the timing), so in an all-maps run they sit under the previous map's section.
  Run `--maps=N` alone when in doubt. On the House they are the upper floor's furniture tops.
- **Z-fighting (1.19.1):** two box faces that face the same way in one plane flicker. `MapBuilder.build`
  runs `_zguard_pass` before `MapDetail.dress`: every map BoxMesh (not decoys or look-alikes) and every
  `MapDetail.Batch` box gets a growth of N x 1.2 mm per face, picked so no two boxes whose faces share a
  plane (or touch edge to edge in one) end up within 1.1 mm, and parallel faces up to 3 cm apart keep
  their order. Structure (boxes under a collision body) starts at 0; decoration (visual-only boxes,
  Batch details) at 4 and in front of the face it sits flush with, except undersides (a wall cap
  flush with the ceiling stays hidden). Floor planes and sign text are held fixed. Collision shapes keep
  their exact sizes. Look-alike stock visuals get a 1.2 mm offset pattern. The build log prints
  "z-fighting guard: N boxes, R relaxed, U unresolved"; check new geometry with
  `tools/zfight_check.gd` (`-- MAP`, `props` for the prop models). So: no need to hand-offset trims by
  a millimetre; just build boxes where they belong.
- **Looks (1.22.0) - fair play first.** A prop that stands still or is frozen is drawn exactly like a fake
  one: every movement in `PropAnim.step` scales with speed and ends on a snap to the resting pose. Anything
  that does move a still object (a blast rocking it, a duck on the pond, snow, wet ground) goes by place and
  treats fakes and players alike. The disguise puff is no louder or longer than its sound; cracks on a hurt
  prop fade after `PH.CRACK_TIME` so it can hide again. Brightness (ambient, lamps, exposure), snow and wet
  ground are the same on Low, Medium and High: quality may add detail, never sight.
- **Looks (1.23.0)** - the rules of 1.22.0 above still hold. What was added, and what to keep to:
  - *Only scenery moves by itself.* `MapRooms` (`scripts/map_rooms.gd`, node `Life/Rooms`) swings lamps and signs
    on rods, stirs the House curtains, floats dust in sunbeams (clear days only), steam and cold air, and runs one
    tired lamp. Papers on notice boards lift only for a running *hunter* (`MapRooms.passing`) or a blast
    (`MapRooms.blast`): a prop that slips by must never be given away. Never animate a thing players can turn into
    unless the disguise moves the same way.
  - *Boards:* `MapBoards` (`scripts/map_boards.gd`) lists every notice board, whiteboard, menu and screen by the
    centre of its panel in the map; move the panel and the row together. Pictures come from `tools/bake_boards.py`
    (`assets/art/boards.png`, `notes.png`, `screens.png`). Keep drawings clear of a cell's edge: far away the
    neighbour cell bleeds in. `MapArt._spots` gets every board, so no framed picture is hung over one.
  - *Tins:* `can_stack.glb` is our own (`tools/bake_tins.py`, then `blender -b -P tools/blender/make_tins.py`). Its
    surface named "label" holds six labels. Fakes get one by place (`PropLibrary.label_at`), players by peer and
    round (`game.tin_label`); both are mixed evenly, so a label tells nothing. Anything that draws a player's
    disguise must pass the label on (`make_visual(id, label)`), or the copy gives itself away.
  - *Falls:* `HunterBody.fall_copy(game, dir, fade_at, power)` picks knees, stumble, spin or thrown; `_room` keeps
    the body out of walls and off ledges. `HunterBody.pace` slows falls and loose pieces for the last find of a
    round (`RoundMoments._last_fall`): looks only, never `Engine.time_scale`, and always put back to 1.
  - *A prop's own view:* `PropView` (`scripts/prop_view.gd`), on the owner's screen only. Never through or over walls.
  - *Trees:* leaf pictures from `tools/bake_leaves.py`, bark from `tools/bake_bark.py` (`Foliage.TRUNK`); Low draws
    fewer, larger leaves with the same outline. SSAO blackens whatever is within a metre or two of the camera, so leaves
    and bark get a little light of their own there (`fill`, set in `MapLife.weather`; none on Low, which has no SSAO).
  - *Pond, snow and wet:* prints and drifts are looks; props leave no tracks. Visible ground lies up to 6 cm above
    the collision ground, so anything laid on it needs a decal or a lift. MultiMesh custom data holds about 11
    bits a number: do not put world positions in it.
  - *Surfaces:* `Materials.for_box` picks the grain direction (`wood_up`) and the matte `ceiling` kind.
  - *Flicker:* after adding panels or models look for shared planes: `tools/zfight_check.gd` for map boxes,
    `python tools/fix_model_flicker.py` for prop models (run it on the untouched model: it moves faces apart and
    drags their neighbours along so that no crack opens). Double-sided shaders need
    `if (!FRONT_FACING) NORMAL = -NORMAL;`.
- **Effects:** start every burst with `Fx.emit()` (a CPUParticles3D is already emitting when `add_child`
  runs, so a node placed afterwards bursts at the parent's origin). Loose pieces go in `FxBits`: no
  collision bodies, capped per quality, gone within seconds. Make shared textures, meshes and materials
  once (`Fx.warm`, `WarmUp`) - never a new material per shot. Particles go in the group "drifts" (the Last Stand holds them still for a moment). Nothing visual runs on headless peers (`Fx.off()`) or
  practice-bot processes (`MapLife.quiet()`).
- **People:** `assets/hunters/*.glb` are one skinned mesh with 16 bones, written by
  `tools/blender/rig_hunters.py` from the 1.21.0 models (the look is unchanged). Hands (1.23.0): five fingers with
  bones, `hand_shape.py` -> `build_hand.py` -> `fit_grips.py` (closes the fingers round each gun) -> `add_hands.py`
  -> `write_poses.py` (writes `scripts/hand_poses.gd`), then `tools/mend_shoulders.py` (shoulder and sleeve holes,
  the inside-out cap Tripo left in the hips), then the clothes ("Rules of the 1.29.0 features"). A new gun needs `fit_grips.py` and `write_poses.py` again. Hunters and guns are on
  visual layer 2 as well (`MapWeather.dry`), so snow and puddle decals skip them. The hitbox never follows
  the pose.
- **Walls, pictures, light:** a room's wall covering is a row in `WallLooks` by room name; its lighting is
  the map's row in `MapLight.look`. New `panels` kinds `clock` and `washing`; new map keys `films` (a screen
  that plays) and `arts` (pictures at fixed places). Textures are our own: `tools/bake_surfaces.py`,
  `tools/bake_art.py`, then `--import`, `python tools/fix_texture_imports.py`, `--import` again.
- **Lamp shadows (High only):** at most `MapLight.SHADOW_MAX` lamps per map, all in shadow places of one size
  (`MapLight._shadow_places`). With Godot's mixed sizes the lamps kept taking each other's place and every shadow
  was redrawn on every frame (House on High: 150 -> 70 fps). Anything that sways all the time and casts a shadow
  goes on visual layer `MapLight.SWAYING`, which lamp shadows skip, and every ground/wall decal uses
  `MapLight.DECALS_ON`. Check: the draw count must be the same with lamp shadows on and off once the view is still.
- **Round moments** are looks only and run on each screen by themselves: the server's clock, votes and
  scores carry on underneath. They fit inside `ROUND_OVER_TIME` and `MATCH_SUMMARY_TIME` (smoke A and M time
  their runs around those). "Best hiding place" (`RoundMoments.worth`: survived first, then time hidden and
  seconds a hunter stood within 3 m) gives no points. HUD parts that must wait ask `moments.show_*()`.
- **Map photos:** after a big change to a map, take its five photos again (how: top of `map_photos.gd`).
- **Map checker (1.21.0):** `tools/map_check.gd` builds each map as the game does and fails on: `door` (a
  hunter cannot walk through an opening, or straight in from either side), `blocked` (anything standing or
  hanging in an opening), `reach` (floor in a named room no walk reaches), `hidden` (a spot a small prop
  fits where no hunter can see it or get near), `wall` / `overlap` / `float` (props in walls, in each other,
  in the air or over an edge), `window` / `sign` (covered, crossed, or text wider than its board), `through` /
  `loose` (decoration running out of a wall, or touching nothing). Openings are found from the gaps between
  walls plus the map's `doorways` and `gaps`: an opening in a hedge, fence or stall front needs a `gaps` row
  (`[Vector2 centre, width, "x"|"z", name, floor y?]`) or it is not checked. `--list` prints them and the
  fake-prop count. Fix the map, not the checker; a deliberate exception goes in its `ALLOW` list with a reason
  (one so far: the Playground's closed meadow). It cannot judge taste: wrong prop for the room, repeated
  layouts, bare areas, ugly colours, text that says the wrong thing. Look at pictures for those.
- **Map building helpers (1.21.0):** `_shelf_unit` (open shelves instead of a solid block; returns the board
  heights) + `_stock_shelf` (fills the boards: every fifth thing a real decoy), `_pallet_load`, `_vary_racks`,
  `_dairy_pack`, `_wall_sill_trim` (panel and skirting under a window in a `_wall_openings` wall). Block key
  `"plain": true` = no automatic drawer fronts. `bushes` and `wall_panels` have no collision: anything a player
  would expect to bump into belongs in `solids` or `blocks`. Fake-prop limits stay: Warehouse 800, Office 850,
  House 880, Supermarket 600, Playground 500, School 1100.
- **Practice bots (1.20.0):** `BotBrain` may only act on what a player could see or hear. The client
  knows every position, so each new use of one needs a sight or hearing test first (props: `_note_hunters`
  -> `_known_hunters`; team mates are the one exception), and decoys, clones and real props must get the
  same treatment until one bleeds or moves. Hunters: rooms from `MapBuilder.room_at` over open-floor navmesh points
  (furniture tops are islands: never goals), searched least-recently first with a look-around at each
  stop (not the room another hunter is in); suspicion = a capped "looks odd" level from `_oddness`
  (alone of its kind, off-square, in the open, floating, a kind the room has none of - the same test for
  decoys and disguised players) plus clues that add up (movement, "not where it stood", "stands where
  the floor was bare", taunts, footsteps within ~11 m, scanner glow); test-shoots the most suspicious
  object in a room within a health budget (bolder in the last minute), up to two test rounds, then it is
  furniture until it moves. Aim = a skill-scaled flick then a smooth settle, leading by the target's
  velocity relative to the bot (other players' velocity: `_rs_vel`, the remote smoothing estimate -
  their own `velocity` is zero on a client); AK with sights and crouch at range, shotgun under 5.5 m
  (back to the AK past 9 m). Last Stand: a visible sniper is a known target - strafe, stop, burst; a
  sniper shot sends hunters there; grenade a sniper that ducked into cover. Props: a floor-level spot in
  line with a matching decoy (same facing, a hand beside it, wall behind) that a full path reaches in
  time; freeze; flee when shot, stared at or when the hunter tests objects right beside them, to a room
  the hunters already searched, dropping a clone; taunt only unseen and far from hunters. Bot sniper:
  view cone (turns only to footsteps or the last sighting), reaction time `SNIPER_REACT`, holds Shift
  when nearly lined up, ducks into cover after each shot, backs off under 8 m, moves to an overwatch
  spot when the hunter stays hidden. Navmesh: cell 0.2, agent radius 0.4 (the player capsule - a fatter
  agent seals real doorways), climb 0.4. Paths: `_plan` never returns a partial path and starts from a
  floor point next to the bot when the closest point is an island. Bot-only tuning lives in
  `bot_brain.gd`; never change game rules (sniper damage, penalties) to balance bots. Measure with
  bots-only rounds (a dedicated server plus N `--practice-bot` clients, `--bot-trace`), not one run.
- **Practice bots act like people (1.26.0):** the same rules as above, and:
  - *Character:* `_nerve`, `_chatty`, `_pace`, `_trigger` come from the bot's name, so "Biscuit" is always Biscuit.
  - *Looking:* the view turns on a spring (`_turn_to`), never snaps. A hunter enters a room, goes to the spot that shows most of
    it (`_views_of`) and looks from thing to thing (`_next_gaze`); being looked at straight counts more than the corner of the eye.
    Something odd is walked up to (`_inspect`) before a bullet is spent; what stays odd (`_doubt`) brings it back later.
  - *Hearing shots:* `game.shot_log` is kept only on practice-bot clients. A mate's shots that hit a prop call the others; a
    sniper's place is heard with an error.
  - *Props:* shots near by are noticed, a walking prop stands still when a hunter looks its way, a chased one zigzags and hops, and
    it hides again if its spot looks odd once it stands there (`_oddness_at`). Big disguises are swapped for a small one to travel.
  - *Waiting:* in the lobby and after a round they stroll, walk up to people and hop hello (`_loiter`).
  - *Walking:* `_steer` feels half a metre ahead with the bot's own body. `--bot-trace` prints "bot hops at ..." where one had to
    jump free: the same place again and again means the map or the navmesh has a snag there.
- **Seats and tables (1.19.0):** a decoy's collision is its whole box, so a bench (0.9 m) or picnic
  table box swallows anything placed at seat (0.49) or top (0.79) height. `MapBuilder._off_seats(fixed)`
  at the end of a def moves table things up onto the box top and bench things to the ground in front
  (Playground, House, School call it). Place new seat/table clutter at y 0 or on the box top (0.9).
  A lone decoy gets an automatic twin near it (`_twin_pass`); if a twin lands somewhere bad, place
  the companion yourself (a second copy within 8 m stops the twin).
- **Prop placement rules (2026-12):** floor decoys go through `MapBuilder._room_scatter` (anchored to a
  wall/furniture face, back to it, square yaw +-7 degrees, doorways clear) - never back to random spots and
  spins. Each room's floor props come from `MapDressing.FLOOR_PROPS` by room name; when you add a room or
  a prop, add it to the right room's list there, and only props that would really be in that room.
  Hand-placed decoys that do not suit the room are swapped in `MapDressing.FIXED_SWAP`.
- **Map pass 3 look rules (2026-12):** real-world scales - tiles about 40 cm, floor boards about 19 cm
  wide, vinyl about 60 cm; floors stay matte (tile roughness 0.42). Chequered floors (`checker`) are ONE
  plane with a generated 2x2-cell texture (`Materials.checker`), cells capped at 0.6 m, never a mesh per
  cell. Day ambient light mixes a neutral warm colour (`ambient_color`, default (0.8, 0.77, 0.72)) with
  the sky (`sky_ambient`, default 0.4) because a pure blue-sky ambient turned grey floors navy indoors;
  night/storms keep 0.75 sky. High quality adds SSIL (bounce light). Outdoor maps set `haze` (clear-day
  fog density, sky unaffected). Plan room layouts with `tools/map_plan.gd` (top-down PNG with grid,
  walls, blocks, decoys, doorways, spawns; `--upper` for the House upper floor).
  A map def can name `floor_mat`/`wall_mat`, and blocks/platforms/ramps accept a `"mat"` key; `solids`,
  `wall_panels` and tint entries accept an optional trailing mat (tints: `[rect, color, "tile"]` or
  `[rect, color, y, thickness, "tile"]`; checker: a 5th mat). Without a mat the block kind is guessed
  from the colour (brown = wood, grey = metal/painted metal) and floors from the tint (green = grass,
  brown = wood, pink/red = carpet, neutral bright = tile, neutral dark = concrete). Props can add an
  optional `"mat"` to any part; the default prop look is a light noise/painted surface. Do not change a
  prop's collision or part layout when adding a mat - Tripo GLBs will replace the look later.
  The map environment uses ACES tone mapping with tuned exposure, SSAO, subtle additive glow, colour
  grading, a sky/ambient balance and soft 4-split sun shadows. Esc > Video > Graphics quality:
  Low = flat colours, no SSAO/glow, one cheap shadow split; Medium = textures + 55%-strength normal
  maps (default); High = full normal maps, stronger SSAO and more glow levels. All three must be equally fair
  ("Rules of the 1.28.0 features"). Quality is per player,
  never synced. It applies immediately when changed in the lobby (the local map rebuilds) and otherwise
  on the next map build; dedicated servers always use Low so they generate no textures. Check with
  `--graphics=low|medium|high` and `--map=N --camera=... --screenshot=...`, day, night and rain.
- **Hunter character models** (2026-12, Tripo): `assets/hunters/hunter_tee.glb`, `hunter_tie.glb` and
  `laststand.glb` are Tripo HD v3.5 multiview models (front/back/right crops of the owner's turntable
  frames, 4K textures), rigged by Tripo (mixamo bones) and converted with
  `blender -b --python tools/blender/tripo_character.py -- rigged.glb out.glb [preview.png]`: it scales to
  1.8 m, turns Tripo's +X front to +Y, drops the hands-on-hips arms straight down, bakes that pose and
  splits the mesh by strongest bone into Torso/Hips/Neck/Head plus ArmL/ArmR/LegL/LegR meshes under pivots
  at the real shoulder/hip joints (no skin exported). Clothing a resting hand touched stays on the body
  (weight purity + skin-colour checks; sleeve cuffs up to the wrist stay on the arm), stretched hand faces are
  dropped, the holes the hands leave in the hips are closed with a flat cloth-coloured patch (UV seams are
  welded first so only real openings count) and materials are double-sided.
  Hunters are converted with `hold=ak` and the Last Stand character with `hold=sniper`: a baked
  two-handed aiming pose (torso turned 30 degrees, head kept forward, IK-bent elbows, right hand on the
  grip, left on the handguard) plus a `GunMount` node; `PropLibrary._mount_gun` puts the gun there
  (third-person guns are scaled to real size: AK 0.72, sniper 0.8) and player.gd only swings the legs
  for such models. Grip/handguard/butt points per gun live in GUNS at the top of the converter.
  Source images, Tripo task ids and raw GLBs live outside the repo in `C:\PropHuntBoss\players` and
  `C:\PropHuntBoss\tripo` (jobs_hd.txt). The older code-built boxes came from
  `tools/blender/build_hunters.py`, kept for reference.
- **Gun models** (remade for 1.23.0, 42k triangles, real 4K textures with normal, shine and metal maps):
  `assets/guns/ak47.glb`, `sniper.glb`, `shotgun.glb`, used by `Weapons._build` (`--no-gun-models` forces the simple
  look). How they are made: `tools/blender/gun_refs.py` draws each gun from four sides in the game's own measures;
  Tripo turns the four pictures into a model (multiview, HD v3.5, detailed geometry, 4K texture, PBR, delight, a
  million faces; about 70 credits each, ask the owner first); `decompress_glb.py`; `fit_tripo_gun.py -- raw.glb
  ref.blend GUN OUT [mirror=1]` lines it up with the drawing, cuts the moving parts loose and bakes a light copy
  (`mirror=1` when Tripo built it left-handed: look where the port and the bolt are); `--import`,
  `tools/fix_texture_imports.py`, `--import`. Moving nodes: `Mag` and `Handle` (AK), `Pump` (shotgun), `Bolt` (sniper).
  **Six more in 1.31.0** (carbine, marksman rifle, machine gun, magnum, auto shotgun, ray gun), made the same way. **And six more later in 1.31.0** (bullpup rifle, battle rifle, PDW, double barrel, machine pistol, hand cannon: gun numbers 11-16). For another one: a drawing in `gun_refs.py`; its rows in the tables at the top of
  `fit_tripo_gun.py` (`SCALE`, `MOVING`, `FILL`, `INSIDE`, `WELL`); its grips in `fit_grips.py`; a row in `Arsenal.GUNS` and one at the same place in every list by gun number in
  `weapons.gd`, `view_gun.gd` and `hunter_body.gd`; its sounds in `Sfx.CATALOG`; its picture with `tools/gun_icons.gd`. Keep an eye on the size: about 40 MB a gun. GitHub takes under 2 GiB a release file, so since 1.31.1 the guns are a data pack of their own (`PropHunt_guns.pck`, see "The game is three files"); the build stops on a file that is too big. (1.31.0 imported the guns' bump maps at 3K to fit in one file; they stay so.)
  Last step for a new one (1.26.0): `python tools/blender/gun_steel.py ak47` takes the white blots off the steel and fills the
  black gaps between the pieces of the texture (they showed as dotted lines along the seams), then `--import`.
  The raw models are in `C:\PropHuntBoss\tripo`. The guns before these had 12k triangles and 2K textures without
  normal maps (older notes say 4K: that was the order, not the result). `fit_gun.py` is kept for reference.
- The Rug uses `assets/props/rug.glb`, a flat box with a code-drawn texture (C:\PropHuntBoss\rug).
- (old notes) Hunter character models used to be built by `tools/blender/build_hunters.py`
  (`blender --background --python tools/blender/build_hunters.py -- C:/PropHunt/assets/hunters [preview_dir]`).
  Textures come from `tools/blender/prep_hunter_textures.py <frames_dir> <tex_dir>` (the owner's reference
  frames and the cut textures live outside the repo in `C:\PropHuntBoss\hunters`; the GLBs embed them).
  Each GLB must keep the top-level nodes `Torso`, `Hips`, `Neck`, `Head` and the limb pivots `ArmL`/`ArmR`
  (shoulder, y 1.4) and `LegL`/`LegR` (hip, y 0.86): the walk cycle swings them and the AK goes on `ArmR`.
  Front = Blender +Y (= Godot -Z). Register a new one by **appending** to `PropLibrary.HUNTER_MODELS`
  (the index is synced as player `look`; the server picks looks per round in `start_round` so two hunters
  differ). Check with `godot --path . -s tools/gun_preview.gd -- --out=X.png --view=hunters`.
- **Sound (ElevenLabs) slots:** every sound name lives in `Sfx.CATALOG` (`scripts/sfx.gd`) with its
  purpose, rough length and whether it loops. A file `assets/sfx/<name>.ogg` (lookup order ogg, wav,
  mp3) or variations `<name>_1.ogg` ... `_8` (a fresh random pick on every play; loops keep one take)
  replaces the synthesized sound with no code change; `*_loop` files are looped. `Sfx.stream` caches the loaded streams, and the log says
  `[PH] sfx file: <name> <- <path>` or `[PH] sfx synth: <name>` (fallback), so an owner/test can see
  which one was used. `assets/sfx/README.md` is the owner's checklist; `godot --headless --path . -s
  tools/sfx_list.gd` prints every slot and override, `-- --check` fails when a sound played in
  `scripts/` is missing from the catalog (smoke runs it), and `-- --write-readme` regenerates the
  README. `--sfx-dir=DIR` points the lookup at another folder (smoke A's generated `.wav`, never
  committed). A new sound needs an entry in `CATALOG`, a `match` case in `stream()` (unless it is
  file-only) and a play call through `Sfx.play_at` / `play_ui` / `play_voice` / `stream`.
- **ElevenLabs audio (1.5):** every slot except the legacy `shot` and the `taunt` alias now has a real
  ElevenLabs file in `assets/sfx/` (Sound Effects v2 for SFX and the seamless `heartbeat_loop`/`rain_loop`,
  Eleven Music for the three music loops, announcer: see below). Variations: ak x3,
  shotgun x2, hit x2, die x2, step x4, scrape x3, land x2. Files are trimmed, mono (music/rain stereo),
  SFX peak -1 dBFS with variations matched by RMS, music at about -17 dB RMS with a 4 s equal-power
  crossfade seam (`PH.MUSIC_BASE_DB` sets the level; the Last Stand loop follows the music slider too).
  New slots: `reload` (3D, on the synced `reloading` setter), `dry` (empty AK/rifle), `morph` (3D, a
  prop's disguise swap), `flashlight` (L toggle) and the announcer `vo_*` lines played through
  `Sfx.play_voice` (hide, hunt, Last Stand, winner, 60 s, 30 s; logged as `[PH] announcer: <name>`),
  which Esc > Audio > Announcer voice (`Settings.announcer`) turns off. `vo_*` without a file stay
  silent. `sfx.gd` must not name the `Settings` autoload directly (tools/sfx_list.gd runs without
  autoloads), so `play_voice` looks it up by path. The generator/processing scripts and raw takes live
  outside the repo in `C:\PropHuntBoss\elevenlabs` (never put the API key in the repo).
- **Announcer (12 Dec 2026):** a character, not a plain reader: ElevenLabs voice "Medraut" (dry theatrical villain),
  model eleven_v4 with acting directions. Seven moments with three lines each, `vo_<moment>_1..3.ogg` (_1 short,
  _2 and _3 joke that the props are furniture). `Sfx._speak` picks one, never the same twice in a row, and a new
  line cuts off the one before it: lines run up to 4.9 s, so "Hunters win!" can start during the Last Stand line.
  Takes in `C:\PropHuntBoss\elevenlabs\raw_announcer`, cut and levelled by `process_announcer.py` there (whispered
  lines sit 3 dB lower). Use the same voice and script for new lines.
- **Menu music (12 Dec 2026):** `menu_loop.ogg`, 62 bars at 112 BPM (2:13): the props sing that they are only
  furniture, then the band plays a round. Two ElevenLabs Music v2.5 takes joined on the bar line by
  `C:\PropHuntBoss\elevenlabs\process_menu.py` (raw takes in `raw_menu/`: C2 is the song, E3 the band). The file opens
  on the band's last hit, so it starts without a fade. `main.gd` starts it with the menu scene, so it never plays on
  headless runs or with `--host` / `--join`, and fades it out once a game has been built. It follows the Music volume slider.
- **Closing from the menu:** `MenuScene._exit_tree` calls `Fx.shutdown()`, as the game does. Anything that uses
  `PropAnim` outside a game must do the same, or the engine crashes while closing (smoke MN checks it in a window).
- **Break sounds (1.22.0):** `break_<material>` (wood, cloth, paper, glass, ceramic, plant, plastic, metal;
  the names come from `PropFeel.MATERIALS`) plays with `die` when a disguised prop goes down
  (`game._death_fx`), and `impact_water` when a shot hits the pond. Three takes each, made with the
  ElevenLabs MCP plugin (`sfx` nodes on a canvas, model `eleven_text_to_sound_v3`; a run spends the owner's credits,
  so never repeat one to retry). The owner wants MCP used for this, not a key file. The files are capped at
  -24 dB RMS so `die` (-20) stays the louder one, and each is cut so its hit lands in the first few hundredths
  of a second. Raw takes and `process_breaks.py` are in `C:\PropHuntBoss\elevenlabs`.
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

## Roadmap
Work top to bottom inside each phase; finish Phase 1 before Phase 2, and so on (skip `[~]` items).
Each item says what "done" means. Build the smallest version that meets it, then move on - polish
comes in later phases. Put every tuning number in `ph.gd`. Add a smoke-test check (a `[PH]` log line +
a `Check` in `tools/smoke_test.ps1`) for every gameplay rule you add, where bots can exercise it.

### Done so far
- [x] 1.24.0: infection mode, the play of the round, ghosts, thrown voices, levels with a locker (owner: "do the 5
  cool features"), the first player on a dedicated server runs the match, voice chat by distance that counts as a
  taunt, and a server that opens again when its socket fails. Rules: "Rules of the 1.24.0 features".
- [x] 1.23.0: five-fingered hands, remade guns, flicker fixes, Last Stand no longer acts like a prop, Back to main
  menu, and the second picture review's ten ideas (rules: "Looks (1.23.0)").
- [x] Rounds (lobby -> hiding -> hunting -> round over), fair hunter rotation, scores by name, recap.
- [x] Smoothing, hit/kill markers, damage flash, confetti, prop health by size, hunter heal on hit.
- [x] Disguise with room check, unstuck (U), rotation lock (R), 6 taunts + "?" marker, auto-taunt.
- [x] 1.17.0: taunt wheel (+1/+2/+3), first-time tips per team, lag compensation, grenade falloff retune,
  dedicated-server model cache trimmed per map.
- [x] 1.18.0: dedicated lobby countdown + join/leave lines + void rounds, 30 Hz input sync with a
  velocity glide (4.5x less traffic), out hunters watch hunters only, auto reload + reload cancel,
  3-4 spawn pairs per map (30 m+ apart), "found props join the hunters" host option (`/foundjoin`),
  per-map automatic hunt time (`/hunt auto`), per-round MVP, muffled hiding music + last-30-s layer +
  footstep/taunt occlusion, brightness setting.
- [x] 1.19.0: map pass (placement and density only, all six maps): bare floors filled with grouped
  props, clutter moved off bench seats and out of table boxes (`MapBuilder._off_seats`), items moved
  2 m+ off spawn points, door lanes cleared, the House car made solid scenery (not a disguise),
  Classroom B re-laid in groups. Decoys: Warehouse 775, Office 824, House 841, Supermarket 587,
  Playground 476, School 1031. Per-map `hunt_time` values unchanged.
- [x] 1.22.0: looks pass in twelve areas (owner: "Send all 12"): props and hunters that really move, explosions,
  prop break-ups and tracers, guns and arms, hit feedback, light, sky, moving scenery, walls and pictures, weather
  and night, round-end / found / Last Stand moments, menu, loading, vote and results. Models, guns, map layouts
  and the cardboard style stayed. Rules: "Looks (1.22.0)".
- [x] 1.27.0: fifteen improvements (owner: "Send it all to Opus", "Yes"): shots against real shapes, bouncing grenade, second life for a
  lone hunter, even hunter turns, points for daring and side jobs, hunter tools, vote to kick and away players, weight, fakes that fall
  over, limp bodies, mirrors, moonlit nights, calmer materials, shaped scenery, moving faces. Rules: "Rules of the 1.27.0 features".
- [x] 1.26.0: our own arms, hands and gunplay redone ("Our own hands (1.26.0)"), practice bots that look, hear, hide and
  walk more like people ("Practice bots act like people (1.26.0)"), pump and bolt sounds, live crosshair on the HUD tab.
- [x] 1.21.0: map mistakes fixed on all six maps (303 found by the new checker, plus an outside picture
  review), and the checker itself in the smoke suite (MC), `tools/build.ps1` and `server/deploy.sh`. Decoys:
  Warehouse 787, Office 837, House 866, Supermarket 586, Playground 496, School 1078.
- [x] 1.20.0: practice bots rewritten (see "Practice bots (1.20.0)"): room search, odd-one-out and memory
  suspicion, hearing, test shots, flick aim with relative lead, weapon choice, Last Stand tactics on both
  sides, props that line up with matching decoys and flee to searched rooms; many bot bugs fixed (see
  WORKLOG). Smoke L's test hunter got `--bot-seek`. Open: Normal and Hard hunters search about equally well;
  smoke C still passes only about half the time (its `--bot` hunter wanders at random).
- [x] 1.19.1: z-fighting fix: MapBuilder's z-fighting guard (`MapDetail.ZGuard`) grows every map box a few
  millimetres so no two share a face plane (visible fighting faces 784 m2 -> about 1 m2 on all six maps);
  `tools/zfight_check.gd` audits it.
- [x] Spectator follow-cam, chat (Y) + host commands, dedicated server, host match settings (Esc).
- [x] 23 multi-part props; maps Warehouse Block and Office; footsteps.
- [x] Guns (`weapons.gd`): hunters carry a detailed **AK-47** (curved mag, wood furniture, sights, gas
  tube) with automatic fire (hold left click, `FIRE_COOLDOWN` 0.12 s, 10 damage per bullet), recoil kick,
  view-model bob, muzzle flash + light. Others see hunters holding it.
- [x] **Last Stand** (owner's idea): when one prop is left in a round that started with 2+ props, it
  gets a detailed one-shot sniper rifle (`armed`, synced in StateSync), full health, first-person
  view, and the clock is set to `LAST_STAND_MIN_TIME`..`LAST_STAND_MAX_TIME` (1.29.0: after a head start, see "The duel" in the 1.29.0 rules). Hold right click to scope in: smooth zoom,
  full scope overlay (black ring, reticle, mil dots, red dot - shader in `hud.gd`), slower aim while
  scoped. Hunters see the rifle on the prop. Smoke scenario C checks it.
  Since 1.14.0 the sniper always fights at `PLAYER_HEALTH` (100/100, not its prop size), cannot change
  disguise or drop a clone while armed (server refuses both; smoke S `--armed-hack`), the kill feed no
  longer names its disguise, and `SNIPER_EMPTY_DISARM` (1 s) after the last round
  (`game._disarm_empty_sniper`) it drops the empty rifle and is a prop again in its old disguise, health
  scaled back to that prop's size (`player.server_set_max_health`); `last_stand_id` stays set, so the
  recap and music still count it and it never re-arms.

- [x] **Hunter character models** (owner's request): two characters modelled on the owner's friends, with
  photo-textured heads cut from their turntable videos (real face, hair and ears from front/back/side) and
  modelled clothes in sampled colours, incl. the real shirt print (`hunter_tie`: short brown hair, black dress shirt, red tie, slacks; `hunter_tee`: blond
  hair, glasses, red "Haymaker Basketball" tee, joggers, sneakers), built in Blender from code. The server
  picks a random look per hunter each round (synced `look`); smoke A checks "hunter look". A realistic
  Tripo 3D version can replace the GLBs later (same node layout).
- [x] **Last Stand character** (owner's request): when the lone prop is armed it drops its disguise and
  becomes `assets/hunters/laststand.glb` (a third friend: photo head, 3D over-ear headphones, black slogan
  tee) holding the sniper in the raised right hand. In `player._apply_form`, `armed` forces the human
  body form (visual, capsule collision so hunters can hit what they see, head height, walk cycle) while
  team/prop logic is unchanged. `PropLibrary.make_laststand_visual()`; smoke C checks "Last Stand character".

- [x] **Rendering and materials upgrade** (owner's request): shared procedural material library
  (`materials.gd`) with 14 surface kinds, cached per kind+colour, world-space triplanar UVs for maps and
  object-space for props, plus ACES tone mapping, SSAO, subtle glow, colour grading and soft 4-split sun
  shadows. All six maps use map defaults and colour-guessed kinds without a re-layout (concrete/plaster/
  wood/tile/carpet/grass/asphalt), props have an optional per-part `mat`, and Esc > Video > Graphics
  quality (Low/Medium/High, default Medium) controls textures/normals/SSAO/glow/shadows. Checked
  before/after screenshots on all six maps, day/night/rain, and 120 FPS (vsync cap) at Medium and High.

### Phase 1 - Last Stand polish (the owner's favourite feature - make it great)
- [x] Scope sway: the scoped view drifts slowly (small sine on the camera); holding Shift steadies it for 3 s.
  `ph.gd` `SCOPE_SWAY_*`; the 3 s budget refills each time you scope in. Smoke C's bots use `--bot-zoom` and check the log.
- [x] Sniper ammo: 5 rounds, shown on the HUD ("Rifle N/5"); no more shots at 0. `PH.SNIPER_AMMO`,
  synced as player `ammo` in StateSync, enforced in `game.handle_shot`. Smoke C checks 5/5 and first shot.
- [x] Hunters get a red marker on the HUD for 2 s each time the sniper fires (counterplay: shooting
  reveals you). `hud.show_sniper_reveal` projects the shot position (also for dead hunters); `game.handle_shot`
  broadcasts it. Smoke C checks the hunter log; screenshot verified (red "SNIPER! 8 m").
- [x] Last Stand music sting: a short tense looping synth pattern in `sfx.gd` ("laststand_loop", 4 s loop)
  that plays only during the Last Stand and stops at round end. `game._update_last_stand_music` follows the
  synced `last_stand_id` + phase; the reliable `_notify("laststand")` starts it immediately too, so even an
  instant Last Stand gets its sting. Smoke C checks start + stop logs.
- [x] Recap line: "Last Stand: <name> sniped N hunters" (uses `_snipes`; always shown when a Last Stand
  happened, even with N = 0). Added in `game._end_round`; also printed as `[PH] Last Stand: ...`. Smoke C checks the line.
- [x] Optional host setting "Last Stand on/off" (Esc menu + `/laststand on|off` chat command + `--last-stand=0` arg).
  `last_stand_on` (synced, saved as `Settings.host_last_stand`); turning it off mid-round disarms the current sniper.
  Smoke A checks the chat command, L checks the CLI flag.
- [x] Also arm the single prop in 1-prop rounds when 30 s are left (`LAST_STAND_SOLO_TIME`), so 2-3 player
  games get the feature too. Host setting toggles it with the main switch. Server `_process` HUNTING checks
  `_round_props_start == 1`; logs "SOLO LAST STAND". Smoke S covers it.
- [x] Kill-feed colors: sniper kills in red, finds in yellow (per-label modulate in `hud.add_feed`).
  `game._feed` takes an optional kind ("find"/"snipe"); everything else stays white. Screenshots verified both colors.

### Phase 2 - core fun for a group of friends
- [x] Round timer warnings: beep at 60 s, 30 s, and every second for the last 10 s; timer text turns red.
  Client-side in `hud._timer_warnings` (Sfx "timer"/"tick"); smoke A checks last-10, T checks the 30 s beep.
- [x] Hunter scanner (Q): 2 uses per round; for 1.5 s, real props within 12 m glow faintly through walls
  for that hunter only. `PH.SCANNER_*`, synced `scanner_uses` (StateSync), server `game.handle_scanner`
  sends ids to that hunter only; `player.show_scanner_glow` draws a no-depth-test sphere. Bots scan at
  random plus a `--bot-scan` test hook. Smoke C checks the server use and the hunter's result.
- [x] Hunter grenade (G): 1 per round, thrown arc (RigidBody3D owned by the server), explodes after 2 s,
  damages props in 4 m (falloff), small self-penalty if it hits only decoys. Visible explosion particles + sound.
  `PH.GRENADE_*`, synced `grenades_left`; server spawner `Game/GrenadeSpawner` + frozen client bodies with a
  position sync. Bots throw at random with a `--bot-grenade` test hook; smoke C checks throw + explosion.
- [x] Shotgun as a second hunter weapon (1/2 to switch): 8 pellets with spread, short range, slower fire.
  Server does the pellet rays (`game._fire_shotgun`, pooled damage per prop). `PH.SHOTGUN_*`; owner-synced
  `weapon` in InputSync; detailed `Weapons.make_shotgun` (preview `--view=shotgun`). Bots swap with a
  `--bot-shotgun` hook; smoke G checks the server log.
- [x] AK magazine: 30 rounds, R to reload (1.8 s, mag drops/re-inserts animation on the view model),
  ammo on the HUD. Make sure R still locks rotation for props. `PH.AK_MAG`/`AK_RELOAD_TIME`; synced
  `ak_ammo`/`reloading`, server `start_reload`, AK `Mag` node group animated in `player._animate_reload`.
  Bots auto-reload; `--bot-reload` test hook; smoke C checks start + finish.
- [x] Props: "decoy clone" ability (F, once per round) drops a frozen copy of your current disguise
  where you stand (spawned by the server, group `decoy`, removed at round end). `PH.CLONE_USES`; synced
  `clones_left`; server `use_clone` broadcasts `_clone_fx` and every peer builds the same StaticBody3D
  (also in group `clone`, cleared on ROUND_OVER/LOBBY; collision exception so the owner can walk out).
  Bots drop at random plus a `--bot-clone` hook; smoke C checks the server log.
- [x] Props: short speed burst when hit (1 s, once per 10 s) so a found prop can try to escape.
  `PH.SPEED_BURST_*`; server `_maybe_boost` (rate-limited, after surviving AK/shotgun/grenade damage) sends
  a "boost" notify; the owner gets 1.6x speed for 1 s, a notice, a sound and an "Adrenaline!" HUD line.
  Smoke C checks the server log.
- [x] Dead chat: players who are out only chat with other spectators (tag lines "[DEAD]"); the living
  still see everyone who is alive. Server `_chat_request` checks the sender's alive flag and `_chat.rpc_id`
  only to dead players. Smoke E kills a prop with `--kill-player` and checks its `--dead-chat` token
  reaches the dead prop but not the living hunter.
- [x] Map vote: after a round, players vote with 1-6 keys for the next map during ROUND_OVER (one per map,
  up to six); most votes wins (ties random), host can still force with `/map`. Server `_vote_request` (one
  vote per player) publishes synced `vote_counts`; `_return_to_lobby` applies the winner unless a host
  `_pending_map` is set. HUD shows counts and your vote; smoke A votes both bots to Office and checks the switch.
- [x] Kill cam (camera changed in 1.22.0): for 2.5 s after a prop dies its camera films it breaking apart from
  close by, then turns to whoever found it.
  `PH.KILL_CAM_TIME`; server `_send_kill_cam` on AK/shotgun/grenade kills sends `_kill_cam` to the victim
  only. The victim's camera duplicates the killer's eye and aims at the death spot; the killer's model is
  hidden locally so the view isn't inside it. HUD notice/help. Smoke C checks the server + client logs.
- [x] Spectators see hunters' names and props' disguise names above them. `player._process` shows the
  player name to living teammates but switches props to `PropLibrary.prop_name(current_form())` for a dead
  local player; the text updates when the disguise changes and logs `spectator label:` for smoke C.
- [x] Hunters' hits on a prop leave a brief "puff" particle so teammates notice the spot.
  `game._hit_puff` (short white dust CPUParticles3D, server prints "[PH] hit puff") is broadcast at the
  AK hit point and at the first pellet hit per prop for the shotgun. Smoke C checks the log.
- [x] Spray-paint decal on decoys a hunter already shot (only visible to hunters) so teams don't re-shoot.
  The server marks the decoy meta once and sends `_spray_tag` only to hunter peers; their clients attach a
  cyan billboard "X" Label3D at the local hit point. Test hook `--bot-spray` aims at a decoy until the
  server confirms; smoke C checks the server + client logs.
- [x] End-of-match: after N rounds (host setting, default 6) show a match summary screen with an MVP and
  fun stats (most taunts, most finds, longest survivor, most fake props shot). Then reset scores.
  New `PH.Phase.MATCH_OVER` + `MATCH_SUMMARY_TIME`; `match_rounds` is synced/saved/settable in the Esc menu,
  `/rounds N`, or `--rounds=N`. Stats are kept server-side by display name in `_match_*`; the final round
  skips ROUND_OVER and shows the summary for 12 s, then `_return_to_lobby` resets scores/round_num/stats.
  Smoke M runs a 1-round match and checks the summary + reset.

### Phase 3 - maps (biggest visible improvement; each map is a separate commit)
Follow "Adding content". Every map: 120-180 decoys, 6+ distinct rooms or areas, several props that
appear ONLY on that map, a hunter spawn room, clear paths, screenshots from above and from inside.
- [x] **House**: two floors with stairs (ramps or step blocks), kitchen, living room, bedrooms, bathroom,
  garage, garden with a fence. Needs new props: bed, bathtub, toilet, sink, TV, bookshelf, lamp, rug.
  New MapBuilder keys `platforms`/`ramps`/`upper_rooms`/`fixed_decoys`; 8 new props (ids 23-30, appended);
  127 decoys; 3 screenshots from above/inside. Smoke H checks the map on all peers and a round.
- [x] **Supermarket**: long shelf aisles with goods on the shelves, checkout lanes, freezers, storage
  room, carts. New props: shopping cart, cereal box, can stack, watermelon, freezer, cash register.
  Map 3: 4 long shelved aisles (3 board levels + fixed goods), 3 checkout lanes with registers, 4
  freezers, storage room + hunter spawn, produce/bakery corners, 4 carts; new props ids
  31-36 appended. Screenshots from above/inside/checkout/freezers/storage/cart. Smoke I covers it.
  Polish (Claude review): each shelf unit now has a solid 2.25 m back panel and a top board, so the
  aisles are separate corridors instead of see-through rails, and goods sit on both faces (8 slots per
  shelf, 173 decoys).
  Quality/density pass (0.9): 173 -> 219 decoys and a drop ceiling with a bright panel grid, vents and
  23 hanging lamps. The whole store is finished with wainscot/baseboards, department floor tints
  (the old overlapping tints that z-fought are gone), wall-colour bands, high strip windows, storefront
  windows + sign + awning, door frames, floor markings and 15+ signs. Dressed areas: grocery aisles
  (108 shelf goods on both faces, price strips, SALE endcaps, hanging aisle signs), checkout (belts,
  counter fronts with deal posters, baskets, three queue lanes and LANE signs), entrance (trolley bay,
  basket stacks, promotion table, chequer tiles, mat), produce (two display tables, a low bin, scale,
  crates/watermelons, green table fronts and sign), bakery/deli (glass service counter with menu board,
  bread island, two racks, stool), freezer aisle (6 wall freezers, a glass chest freezer, chiller band
  and FROZEN sign), storage (wall shelving with boards, packing table, lockers, pallets, mop bucket,
  wet-floor sign, painted H), dairy wall (long chiller with goods, promotion island, bench, bin) and
  customer service (desk with monitor/printer, flower display, bench, vending machine). New props
  56-63: Wet Floor Sign, Produce Crate, Soda Crate, Shopping Basket, Bakery Rack, Mop Bucket, Produce
  Scale, Bread Loaf. They are appended to `PropLibrary.PROPS` and placed by NAME with
  `PropLibrary.id_of("Name")` (so parallel branches can append props without colliding ids); their
  look/collision still live only in PropLibrary, so each model stays swappable per id. New optional map
  key `night_lamps` lets a map replace the generic night lamp grid; the supermarket passes `[]` and
  relies on its own 23 hanging lamps, so the night store has no floor-lamp posts in the walkways.
  Checked with before/after screenshots of every area, the storefront, day and night, plus smoke I and
  the full suite.
  Shelf-fill follow-up (review of 2e53ac6): every grocery shelf face and level is now filled end to end
  with ~660 static, non-interactive look-alike goods built from the same `PropLibrary.make_visual`
  models as the real goods (no collision, no decoy group, no shadow casting). Rows use grouped
  3-facings per section - cereal/bread on one gondola, cans on the next, drinks/crates on the third,
  cleaning buckets/cans on the fourth - and skip the real decoy slots. The dairy chillers get the same
  fill. Decoy count stays 219; the new `shelf_dressing` map key and `[PH] shelf stock: N look-alike
  goods` log let smoke I check 300+ stock on the server and a client.
- [x] **Supermarket pass 2 (1.2)** (owner's quality review): still 219 decoys and the same layout, now
  polished like a real store. The old fake strip windows were replaced with real openings cut by
  `_wall_openings`/`_glass_row` (14 double-sided framed window bays around the storefront, dairy, bakery,
  stock room and freezer aisle, each with a solid collision pane) looking onto a parked-up forecourt,
  service alleys, street lamps, a road with markings, a far pavement, trees and a row of neighbour
  shops/offices. The low boundary wall is dressed with concrete planters/hedges and a railing and sealed
  by four invisible `barriers` so it cannot be jumped in low gravity. Inside: real ceiling soffit with
  downlight plates, HVAC duct, sprinkler main, vents, cameras, crown line and a material palette of
  matte concrete aisles, a new matte `vinyl` shop-floor kind (produce/bakery/customer service), tiled
  storefront bulkheads and cream plaster walls with teal pilasters. Checkout counters got end caps, bag
  stacks, card readers, printers and magazine racks; the bakery got a framed glass display with shelves
  and bread, a bread island and pendants; produce tables got stone tops, slatted skirts, posts, signs and
  a mist line; the dairy chiller got framed glass doors, handles and a header; storage got pegboard,
  tools, stock on the shelves, a first-aid box and a strip curtain; customer service got desk joinery,
  a parcel shelf, clock and flower display. Lived-in detail is non-colliding: department posters,
  noticeboard, community board, sale cards, plants, flowers, baskets and trolleys. Exterior: stone
  plinth, teal fascia, parapet cap, downpipes, louvre vents, sconces, department posters, goods-in roller
  door/canopy, dumpsters, pallets, condensers, hedges and a delivery van. FPS on Medium (VSync off,
  2560x1440): 120 fps at every checked view before and after (the monitor cap); draw calls roughly
  doubled (995->1950 central aisle, 1756->3820 outside) while primitives only rose ~3%. Smoke I passes;
  the full suite passed after rerunning the known bot-luck Last Stand scenario C.
- [x] **Playground / park** (outdoor): slide, swings, sandbox, benches, trees, bins, picnic tables,
  a small toilet block. New props: bench, tree stump, picnic table, traffic sign, hydrant.
  Map 4: hedge boundary, cross paths, layered block trees, slide tower+ramp, swing frame with hanging
  benches, sandbox border/toys, picnic lawn, toilet block (hunter spawn, roof+light); 137 decoys; new
  props ids 37-41 appended. Screenshots from above/playground/picnic/path; smoke J covers it.
- [x] **School**: classrooms with desks and chairs, hallway with lockers, gym with mats and balls,
  cafeteria. New props: locker, school desk, globe, basketball, lunch tray.
  Map 5: 2 classrooms + staff room (hunter spawn), long hallway with 35 lockers, cafeteria with picnic
  tables/trays/counter, gym with blue/red mats and balls, yard; 152 decoys; new props ids 42-46 appended.
  Screenshots from above/hall/classroom/gym/cafeteria/staff; smoke K covers it.
- [x] **School quality/density pass** (1.1): 218 decoys (from 152) over nine dressed areas -
  Classroom A (three desk rows with chairs, teacher desk, cubby wall, built-in bookcase, reading nook),
  Classroom B (six desks, easels, piano, art/teal feature wall, reading couch), Staff room (kitchen
  run with upper cabinets, pantry, six-seat dining set, lounge with TV/couch/coffee table, small
  meeting table, lockers, copier), Hallway (six locker banks with noticeboards/papers, trophy cabinet,
  water fountain, posted art, painted blue guide line and thresholds), Cafeteria (eight picnic tables
  with trays/food, detailed serving counter with menu boards and kitchen corner, vending machine,
  checker floor and queue line), Gym (two-tier bleachers with painted risers, two hoops, court lines,
  wall padding, banners, scoreboard, balls/hurdles/rolled mats and equipment crates), School yard
  (leafy round-crown trees, picnic tables, benches, planters, bike rack, entrance canopy sign, painted
  hopscotch/four-square, south apron and a new cafeteria back door into the yard). Added wainscot,
  baseboards, door frames, whiteboards, cubbies, furniture fronts, colour accents and accent lights;
  fixed the interior-wall trim direction so baseboards are visible instead of buried (all maps), fixed
  mat/tint z-fighting with per-tint layer heights, removed lamp-shade floor discs, and added generic
  `hoops` and `trees` map keys. New props appended ids 60-70, all placed through `PropLibrary.id_of`
  and swappable per id. Smoke K guarded the 150-220 decoy range at the time (now 900-1100, after the 2026-12 rework); screenshots checked every area day and
  night before/after.
- [x] **School quality pass 2** (1.2): 218 decoys (unchanged). The school is now a real building: a
  ceiling liner over every room with acoustic grid seams, pendant lights and flush lamps, three framed
  clear skylights over the gym, rooftop AC units/vents/seams, and real window openings cut into the
  school's own north/south/east/west walls (`_holed_wall`; the sill and header keep collision) so the
  glass shows sky, nearby trees and the yard. Added crown moulding; a room-by-room material pass
  (wood classrooms and gym, carpet staff room, tile hallway/cafeteria, painted counters, a metal serving
  line, fabric rugs/mats); classroom projectors and cable trays, clocks in every area, alphabet cards,
  student-art and map boards, a Classroom B sink/mirror counter, staff menu/recipe boards, kitchen
  utensil rail and mugs, hallway benches and a class-photo strip, a serving sneeze guard and condiment
  station, gym padding/rails/scoreboard trim, an entrance canopy with doors and lights, and a walled
  yard with paths, hedges, garden beds, lamps, a flagpole, a painted south facade and an outdoor hoop.
  Outside the boundary: a street with parked cars, two-storey houses with window bands, pavements, a
  grass surround and tall trees (visual only); the outer boundary face also gets buttresses, high
  windows, a sign and hedges so no map edge is blank. `_wall_clock` and `_holed_wall` are reusable
  builder helpers. New loose detail is `wall_panels` / `shelf_dressing` (18 look-alike goods), so the
  decoy count stays 218. Day/night screenshots of every room, ceiling, window view and the yard;
  `--import` clean, full smoke passed; the Medium gym view kept the same vsync-capped frame time
  (~16.7 ms) as before the pass.
- [x] **School room rework** (map prop rework, 2026-12-10, `docs/MAP_PROP_REFERENCE.md`): 997 decoys
  (from ~330) in 33 named rooms instead of 6 big halls. Right-sized and furnished in clusters: Classroom
  A is now the mirror of Classroom B (`_mx`/`_mxv` mirror x about -8); the A wing gained a computer lab,
  lost property, book store, supply room and corridor; the hallway strip gained girls'/boys' toilets
  (4 stalls), nurse, head teacher, janitor, school office and an entrance lobby (prop spawn); the staff
  room split into staff room (hunter spawn), copy room, meeting room, resource store and staff
  workroom; the cafeteria gained a kitchen and pantry behind a serving counter, with block tables and
  school chairs in the dining hall; the gym gained a PE store and changing room (20 m court); the yard
  got activity zones (picnic spots, bike parking, bin stores, garden, play and games corners) instead
  of random scatter. New props ids 145-150 (Lunchbox, Pencil Case, Water Bottle, Binders, Music Stand,
  Snare Drum; Tripo GLBs). Smoke K range moved to 900-1100. Server process frame time in play stays
  under 16 ms with 12 bots (`smoke_test.ps1 -Only D -Map 5`).
- [x] **House room rework** (map prop rework, 2026-12-10): 704 decoys (from 323) in 44 named areas.
  Each floor's four big rooms became 19 real-sized rooms on shared 0.2 m partitions whose 1.4 m doors
  stack on both floors (trims drawn by `_house_door_trim`; doorway rows with a 4th `false` get no
  automatic frame). Ground: kitchen, dining, utility, pantry, WC, back passage, bathroom, playroom,
  kids' bedroom, snug, home office, den, living, music, storage, mudroom, guest bedroom + en-suite.
  Upper: study, library, teen bedroom, linen cupboard, WC, corridor, shower room, home cinema,
  nursery, box room, craft room, spare bedroom, family room, games room, laundry, main bedroom with
  walk-in wardrobe and en-suite, kids' bedroom 2. Garden and lawns got activity zones. A back door
  joins the hall to the back lawn, where the props' lobby now is (0, 1, -13.5). Hand-placed tables
  per room (`MapBuilder._put`); no scatter rooms. New props ids 151-160 (Mug, Book Pile, Cushion,
  Shoe Pair, Towel Stack, Toaster, Kettle, Cooking Pot, Fruit Bowl, Vase; Tripo v3.1). Smoke H range
  moved to 600-800.
- [x] **Office room rework** (map prop rework, 2026-12-10): 782 decoys (from 314) in 34 named areas.
  A 28 x 26 m cubicle farm (three double rows of 2.4 m cubicles, 48 desks, a spine of printers,
  coolers and recycling) is ringed by real rooms on 0.2 m partitions with 1.4 m doors: reception
  (props' lobby, prop spawn (0, 1, -20)), HR, interview, accounts, director, manager and IT helpdesk
  offices on the south band behind a 2 m corridor; storage, archive, copy, stationery, training, mail,
  cleaner's store, break room and toilets in the west column; meeting, small meeting, print, records,
  two phone booths, IT office and server room in the east column; lounge, games room, library, locker
  room (hunter spawn (-10, 1, 19.5)), bike store, wellness and first aid on the north band.
  Hand-placed tables per room (`MapBuilder._put`); no scatter, no FLOOR_PROPS/FIXED_SWAP entries for
  map 1. Smoke A range moved to 650-850.
- [x] **Supermarket room rework** (map prop rework, 2026-12-10): 495 decoys (from 304) in 13 areas.
  Five gondolas (x -8.4/-4.2/0/4.2/8.4) in two 7 m runs with end caps, a cross aisle between; dairy
  chiller on the west wall, freezers on the back wall, produce, bakery & deli, customer service and
  checkout lanes as before but stocked in clusters. The stock room (goods door on x=-12 at z -15.5,
  racks on two walls, pallets, hunter spawn (-17, 1, -14)) and the old stock corner split into a staff
  room and a manager's office (0.2 m partitions, doors at x 14.5 / 19.6). Props spawn in the car park
  (0, 1, 21.8); the middle front planter is gone. Car park and service alley are hand-placed; no
  wall_clutter or FLOOR_PROPS for map 3. Smoke I range moved to 420-600.
- [x] **Warehouse room rework** (map prop rework, 2026-12-10): 656 decoys (from 324) in 22 named areas.
  Main hall: three double racks per half (x -5/0/5, bays z 12-17.6 / 22.4-28 mirrored; boards at
  0.85/1.55/2.25, only the lower three levels carry decoys, the top board is look-alike stock), a cross
  aisle at z +-20 lined up with the cell doors, four painted floor-stock bays beside the props' lobby
  (prop spawn (0, 1, 2) kept clear), aisle columns at x +-9.45. Storage room (SW): four racks with
  3.6 m aisles. Loading dock (E): two staging rows of loaded pallets (two pairs per row with a 1.2 m lane),
  leveler, forklift. Packing bay (W):
  packing tables, parcel shelf, outgoing pallets, dispatch desk. Hunter staging (SE, hunter spawn
  (20, 1, -20)) stays open with lockers, a kit table on the south wall and the forklift charging corner
  on the east wall: keep the straight line from the hunter spawn to the props' lobby clear, the smoke
  bots walk it (scenario C failed half its runs when a table and solid pallet rows sat across it). The NE and NW cells
  are split on 0.2 m partitions (1.4 m doors, trims) around a T corridor: break room, kitchenette,
  shift office, locker room, men's/women's toilets, first aid, drivers' room (own door from the dock),
  meeting room; rec room, security office, parts store, tool crib, cleaner's store, PPE store. Cell
  doors are 2.2 m framed. `map_dressing._warehouse` keeps one whiteboard; no FLOOR_PROPS/FIXED_SWAP for
  map 0. Smoke A Warehouse range moved to 600-800.
- [x] **Playground rework** (map prop rework, 2026-12-10): 384 decoys (from 296), all hand-placed in
  groups (the 19 random lawn scatter lists are gone; `"rooms": []`). Zones: play area toys, parents'
  bench row (south of the play area), picnic lawn, family picnic (west lawn), rose garden (hedged, north
  lawn), garden beds, south lawn sunbathing towels, sports court kit, duck pond edge, maintenance yard,
  bike park by the entrance, bench + bin groups every 6-8 m on the cross paths, two planted beds on the
  east lawn. The north meadow (z < -21) is closed scenery behind a 3 m hedge and a locked gate; the
  yard's west hedge is 3 m too. `barriers` cap the 2.6 m boundary hedge and the yard's east hedge (the
  shed roof let a hunter walk the map edge). Nothing near the 3 m hedges may be tall enough to step
  onto them (the audit stands on any top). `map_dressing._playground` keeps the haze, a stroller, cable
  spool and gas bottle; no FLOOR_PROPS for map 4. Smoke J range moved to 340-430.
- [x] **Playground quality/density pass** (1.0): 215 decoys (from 137) over nine dressed areas -
  Playground (slide tower planks, swings with chains, seesaw, climbing frame, sandbox toys, spring-rider
  row, benches/bins), Picnic lawn (gazebo with four chairs, grills, coolers, baskets, snack kiosk with
  counter snacks), Garden beds (hedged veg beds, flower pots, planter-box row, bird bath, gnomes,
  wheelbarrow, tools), Duck pond (water, ducks, rocks, reeds, bench/table), Sports court (painted lines,
  hoop, benches, balls), Maintenance yard (hedge fence and gate, tool shed, dumpster, pallets and crates),
  Toilet block (inside stalls, sinks, tiles/mirrors, outside sign/windows/tile trim), Park entrance
  (stone gate, welcome sign, noticeboard, flower beds, crosswalk) and the north lawn/meadow. Floor tints
  were split so they no longer overlap (z-fighting), paths/woodchips/court/pier all sit at different
  layers, street lamps + interior lights cover the map, and signs have posts. New props appended:
  Park Grill, Picnic Basket, Planter Box, Bird Bath, Garden Gnome, Flower Pot, Dumpster, Spring Rider,
  Sand Pail, Cooler, Park Lamp, Wheelbarrow, Rubber Duck (models swappable in PropLibrary per id).
  Smoke J guards the 150-220 decoy range; screenshots checked every area day and night.
- [x] **Playground quality pass 2** (1.3): a heavy visual pass with the decoy count held at 215. The old stacked
  block canopies on every tree were replaced with the round-crowned `_tree` helper and a new
  `bushes` key (leafy three-sphere shrubs, visual only); tree/bush footprints are registered through
  the new `scatter_blockers` key so floor decoys never spawn inside a trunk. The toilet block got a
  lined plaster ceiling with two warm fixtures, a roof cap/plant, a tiled dado, stall rails, paper,
  hand dryer, mirror, drain, window boxes and real window holes in the front wall (the existing framed
  glass now shows the park). The snack kiosk got a tiled checker floor, ceiling lamp, counter
  joinery, glazed display, back shelves with 11 look-alike goods and menu boards. The gazebo got a
  raised timber deck (its table/chairs raised onto it), solid railings and flower boxes, ceiling planks
  and lanterns. The shed got a lined ceiling, timber cladding, tool wall, high shelf and work light.
  The slide tower got a wooden deck, four posts, a roof, railings, ladder rungs and murals; the swings
  got A-frame legs and the seesaw a base plate. The sports court got a real fence with posts/rails,
  two floodlights, a readable scoreboard, painted centre circle and sideline benches. The duck pond got
  a darker stone rim, a proper inner water surface, lily pads, reeds and a timber jetty; the garden got
  timber bed rims, soil tops, crop rows, trellis, water butt, compost bin and stepping stones; the picnic
  lawn got a patio, BBQ pad, string lights, blankets and a prep table; the maintenance yard got wheelie
  bins, pallets, tyres, a work light, a hose reel, gate leaves and service fittings. Paved spurs now
  connect the main path to the toilets, yard gate, garden, picnic lawn and court (all >= 1.4 m wide).
  Outside the 2.6 m hedge there is now a grass apron, street/sidewalks/lane marks, seven near and five
  far houses with windows/doors/roofs, east/west neighbours, a works depot with a water tower, 22
  outside trees, giant soft hills and street furniture (park lamps, three cars, bins/dumpster), all
  visual-only beyond the play boundary. Indoors/night use new warm/cool ceiling and area lights; the
  map keeps 120 FPS (vsync) at Medium from inside and overhead, and smoke J still guards 150-220
  decoys. Screenshots checked every area day and night, the toilet interior/window view, the ceiling,
  the gazebo inside, pond, court, yard, entrance and an overhead view from the north-east.
- [x] Map previews: in the Esc map list and vote screen, show a one-line description of each map.
  Each map def has `desc`; `MapBuilder.desc(id)`. The Esc menu shows the selected map's description under
  the picker; the ROUND_OVER vote screen lists every map + description. Screenshots checked both.
- [x] Night variant option for any map: host setting "Night" (Esc check box, `/night on|off`, `--night=1`),
  synced `night` in Game PhaseSync. `MapBuilder.build(root, map_id, night)` swaps in a dark navy sky, dim
  moon light, thin blue fog, brighter lamp glow + a grid of lamp posts/indoor lamps, and every living hunter
  gets a `SpotLight3D` flashlight on the camera. Toggling mid-round waits for the lobby (rebuilding would
  wipe decoys). Smoke H runs the House at night and checks the flashlight; screenshots from above and in
  first person at night.
- [x] **Warehouse Block quality/density pass** (0.8): 219 decoys (from 139) and a full dressing pass over
  seven named areas - Break room (chequered floor, kitchen counter/appliances, pantry wall, dining set and
  island), Rec room (couch set, TV wall, card table, arcade cabinets), Storage room (three loaded pallet
  racks, workbench, stacked crates), Hunter staging (spawn "H" floor mark, staging table, lockers, supply
  shelf), West bay (dispatch desk, packing table), Loading bay (roller door, workbench, parking markings)
  and the Central aisle (cargo stack, pallet rows, columns, hanging lamps). New generic map keys:
  `checker`, `floor_marks`, `wall_panels`, `windows`, `beams`, `hang_lights`, `signs`, `doorways`,
  `wainscot_color`/`trim_color` (baseboards, wainscot, wall caps, door frames, high windows, roof trusses).
  New props 47-55 appended to `PropLibrary`; all placed by id. Smoke A guards the 150-220 decoy range.
  Screenshots checked all areas, above view, day and night before/after.
- [x] **Warehouse Block quality pass 2** (1.2): the warehouse is now a real building instead of an
  open-topped box. A solid liner roof at 4.0 m (17 `platforms` pieces) carries ten clear skylights with
  steel frames (four over the central aisle, six over the corner rooms/bays), roof seams, trusses,
  sprinkler mains, a supply duct and flush ceiling lamps; the hanging lamps were moved onto solid roof
  bands so no chain hangs into the sky. The outer walls now cut real window holes (`open_windows`) so
  the glass shows sky, trees and the yard; a cleaner dedicated window material keeps the view readable.
  Added a roof/yard backdrop (asphalt aprons, grass, twelve distant warehouses, parking bays, a fence,
  six trees, five cars, dumpsters, park lamps) and a furnished wall treatment: crown trim, pilasters,
  column plinths/hazard caps, conduit/junction boxes, thresholds and 20+ wall signs. Room dressing:
  checkered break room with a tiled kitchen run (sink, faucet, upper cabinets, dishwasher, pantry
  caps/handles, dining tables with legs, clock, noticeboard, coat hooks, first aid, rug), warm
  wood-floor rec room (panelled accent wall, media unit, games shelf, dartboard, rugs, plants), cool
  storage room (filled rack boards, rack labels, pegboard, fire hose, workbench clutter, mop station),
  red hunter staging (briefing board, equipment racks), loading bay
  (roller-door tracks/bumpers/leveler, workbench tools, dock clutter) and west bay (desk, parcel
  shelves, cork board, packing clutter). All new loose detail is non-colliding `wall_panels` /
  `shelf_dressing` (83 look-alike goods), so decoys stay at 219. Block mats are explicit (concrete,
  painted metal, wood, tile, fabric, steel); floors are distinct per area and ceilings/lights are
  attached. Checked with day and night screenshots of every room, the ceiling, a window view, the
  overhead roof and the outside yard; `--import` clean, full smoke suite passed, Medium quality holds
  the 120 FPS vsync cap in all views.
- [x] **Office quality/density pass** (0.9): 219 decoys (from 153) across ten areas - Reception (feature
  wall, main/second desk, waiting area, copiers), Cubicle farm (12 desks with chairs, printer station,
  filing cabinets), Conference room (chairs around the table, credenza, coffee station, whiteboard,
  flipcharts), Storage room (three-level shelf goods, pallet row, workbench, hazard lines), Break room
  (kitchen cabinets/backsplash, island, dining set, sofa, vending machine), Server room (two rack rows,
  cooling units, console, cable trays, coloured lights), Lounge (two seating groups, TV wall, arcades,
  bookshelves), plus new Mail room and Copy room wings and the central corridor planters. Added
  wainscot/baseboards, framed high windows, door frames, framed art, noticeboards, floor markings and
  pendants; tones live in `tints`/`checker` and floor marks sit above them at 0.034/0.04 so nothing
  z-fights. New props 56-59 (Coffee Table, Copier, Flipchart, Archive Box) appended to `PropLibrary`,
  placed by id only. Smoke A guards the 150-220 decoy range; screenshots checked every room day and night
  before/after.
- [x] **Office quality pass 2** (2026-12): the floor is now a real interior. A solid plaster
  ceiling with a painted drop-grid, structural beams, crown strips, HVAC grilles, sprinkler mains and
  flush lamps (warm reception/lounge/break, cool office/copy, blue server) sits on the existing walls;
  the high windows got real openings in the outer shell (new `boundary_openings` key) so they show a
  city skyline instead of a blank wall. Outside the shell: ground aprons, pavement ring, a street with
  kerbs and lane dashes, a parking apron with five parked cars, hedge/rail fencing, ten trees, park
  lamps and a 16-tower lit skyline. Interior dressing is visual only through the new `set_dressing`
  (prop looks, no body/decoy/test-hit) and `lit_panels` (emissive screens/LED/city windows) keys:
  clocks, pinboards, floor map, framed prints, door number plaques, staff safety signs, rugs, potted
  flowers, cables, a storage tool rail/ladder, kitchen clutter, table-top overhangs and cubicle
  partition caps/toe-kicks. Materials: fabric cubicle partitions, wood desks/tables, metal shelving,
  painted-metal counters, concrete storage, wood lounge floor, tile reception/mail/copy, checker
  break/server floors. Decoy count stays 219 (150-220 guard), 60 FPS at Medium and High, day/night
  screenshots checked in every room plus all four window sides. New optional map keys: `boundary_openings`,
  `set_dressing`, `lit_panels`, `windows`' 4th `clear` flag and an optional mat on `floor_marks`.
- [x] **House quality/density pass** (0.9): 208 decoys (from 127). Checkered kitchen and bathroom floors,
  sage/rose/teal room accents, wainscot and baseboards throughout, framed windows inside and out, door
  frames/trims, a solid house roof with flush ceiling lamps, and a single-storey garage with a wide bay,
  car and workbench. Kitchen: L counter with sink/stove/upper cabinets, island with stools, pantry, dining
  set. Living: TV wall, three-piece seating, fireplace, reading nook. Bedroom: bed/nightstands, wardrobe,
  desk, dresser. Bathroom: tub, toilet, basin, shower corner, washer pair. Upstairs: furnished study and
  bedroom, landing/catwalk with runners and solid rails; the hall stair moved to the west wall so both
  floors have >=1.4 m routes. Garden: shed with tools, raised beds, patio set, barbecue, flower bed, gate,
  two trees and a lower 2.6 m boundary wall. Ten new props (looked up by name; Dining Table, Wardrobe, Nightstand,
  Armchair, Stove, Kitchen Sink, Flower Pot, Garden Gnome, Barbecue, Car), looked up by name with
  `PropLibrary.id_of`. New generic map keys: `boundary_h`, `ceiling_lights`, `solids`, `railings`, an
  optional floor-mark height and an optional light night scale. Smoke H passes.
- [x] **House pass 2 (1.2)** (owner's quality review): 214 decoys, same layout. Real window openings cut by
  the new `_wall_with_openings`/`_window_row` helpers (walls are sliced around ground **and** stacked upper
  holes; the double-sided `_window(..., sides=2)` frame/sill is visible from inside and outside), a shallow
  pitched roof with ridge, gutters, downpipes and stepped gable ends, a continuous exterior plinth hiding
  the per-slice baseboards, and exterior shutters/window boxes. Every room got a painted ceiling panel,
  crown moulding and beams (the old platform undersides read as dark wood), per-room floor materials/tints
  and rugs (oak living, warm carpet bedrooms, matte checker kitchen, pale checker bathroom, concrete
  garage, asphalt drive), and stronger warm/cool lighting (a kitchen pendant, reading/desk/bedside
  lamps, five garage lamps, wall lanterns, path lamps, custom `night_lamps` list instead of the tall
  generic grid). Outside: 2.6 m boundary hedges, picket fence/gate, mailbox, garden/street lamp posts,
  a "No. 12" sign, flower boxes, a bench/wheelbarrow, 20+ yard and horizon trees, a far tree line, an
  asphalt road with markings/sidewalks and seven simple neighbour houses beyond the boundary, plus a
  neighbour car on a distant drive (`shelf_dressing`). Lived-in detail is all non-colliding
  `wall_panels`/`shelf_dressing`: gallery walls/clocks/mirror/towels/pegboard, books and jars on desks,
  shelves and sills, a stone fireplace surround and logs, and an upstairs reading nook (armchair, floor
  lamp, coffee table). Furniture materials: Wardrobe/Nightstand/Dining Table/Wooden Chair/Stool/Armchair
  now use the shared wood/fabric/metal kinds (same collision and part layout). `floor_marks` accepts a
  mat kind as its 4th entry. FPS on Medium (VSync off, same views): 545/441/298/462 vs 810/688/556/604
  before (the extra lights and dressing cost some uncapped headroom, but every view stays far above the
  120 Hz cap); smoke H now guards the House decoy count (150-220) and passes.

### Phase 4 - feel and presentation
- [x] Main menu: big gold title over a camera that slowly orbits the Warehouse Block, remembered
  name/host address/port (`Settings.last_ip`/`last_port`), and a "How to play" panel with the rules and
  controls. Press Esc there to close it; `--open-help` is the screenshot hook. The Esc menu is now
  scrollable so it fits short screens. Screenshots checked the menu and the help panel.
- [x] Hunter player model: `PropLibrary.make_human_visual` is now articulated boxes (head, torso, hips,
  neck, arms, legs, shoes, visor for hunters / eyes in the lobby) instead of one capsule. Hunters carry the
  AK in a raised right hand; `player._animate_walk` swings the legs and free arm based on measured speed
  (works for remote players too, smoothed). Screenshot from a fixed camera at the Warehouse hunter spawn
  showed the idle pose, the gun and mid-stride legs.
- [x] Prop movement wobble: every moving prop tilts (roll 4.5°, tiny pitch rock) and squashes up to
  3.5% at walking speed, settling back when it stops (replaced by `PropAnim` in 1.22.0; was `PH.PROP_WOBBLE_*`, `player._animate_prop_wobble`
  driven by measured horizontal speed, remote players included). Screenshots of a moving barrel showed
  the tilted bands clearly.
- [x] Better sounds in `sfx.gd`: layered gunshot, distinct sniper crack, landing thud, UI clicks,
  round start horn, win/lose jingles. Volume balance pass.
  Added `land` (owner lands after a fall; props scrape) and menu `ui_click` on buttons/pickers, a two-note
  `horn` when the hunt starts, and `win`/`lose` jingles via the `_round_jingle` RPC (picked from the local
  team vs the winner). Existing layered AK/sniper/shotgun cracks kept; smoke A checks the jingle log.
- [x] Background music per phase: `Sfx` synthesizes a calm 8 s `lobby_loop` (soft chords + plucked melody)
  and a tense 8 s `hunt_loop` (low pulse, ticks, quiet motif); Game `_update_music` picks by phase, stops
  for the Last Stand loop, and follows `Settings.music_volume` (Esc "Music volume" slider, saved under
  `audio/music_volume`). Smoke A checks the lobby loop and C checks the hunt loop.
- [x] Hit feedback: the shooter's camera gets a short kick (AK 0.25°, shotgun 0.9°, sniper 1.2°) and the
  victim gets a shake plus the existing red flash; a hit prop is pushed 3.2 m/s away from the shot with a
  decaying velocity (`_hit_knockback` RPC, `PH.HIT_*`). Smoke C checks the victim log.
- [x] Settings: key rebinding screen (Esc "Change keys": 16 actions, click + press a key, reset button,
  saved in `Settings.bindings` and applied by `Net` at startup), invert-Y, fullscreen toggle, V-Sync and
  a 0.5-1.25 3D render-scale slider (`Settings.apply_display`). Screenshots checked the controls panel and
  the taller scrollable Esc menu.
- [x] Scoreboard and end-of-round awards: holding Tab shows a proper table (team colour bar, alive/dead
  marker, name, team, score, finds, deaths, taunts, ping), the local row highlighted, HOST/YOU tags and
  score sorting; it fits both 2 and 12 players. `deaths` is a server-owned synced match stat (incremented
  in `server_damage` and the kill test hook). At ROUND_OVER the server picks up to four award cards from
  per-round stats - Best hider (`_round_survival`), Sharpshooter (`_round_finds`), Loudmouth
  (`_round_taunts`) and Decoy master (`_round_clone_fooled`, set when a hunter shoots a prop's clone) -
  skips empty categories and syncs them with the `_round_awards` RPC; the HUD draws them as cards above
  the recap/map vote. Kill-feed weapon prefixes are now coloured tags (AK, shotgun, sniper, grenade, fake)
  in the HUD. Smoke A checks the client's awards log; screenshots checked the 2- and 12-player boards and
  the award cards.
- [x] Death screen: a big red "FOUND BY <killer>" / "with the <weapon>" overlay during the 2.5 s kill cam
  (weapon sent with `_kill_cam`: AK-47, shotgun or grenade), then normal spectating. `--hold-death` shows a
  sample for screenshots; smoke C checks the logged killer weapon.
- [x] Hunters' blindfold screen during hiding: a full black screen with "HUNTERS - GET READY", a big
  countdown number and a rotating tip (7 tips, one every 4 s); the normal HUD timer/help stays on top.
  Screenshots at 12 s and 8 s left showed the countdown and two different tips.

### Phase 5 - robustness and online
- [x] Movement sanity check on the server: remote `sync_pos` samples are compared at least 50 ms apart;
  three consecutive jumps above `PH.MAX_SPEED_CHECK` (25 m/s, above sprint + speed burst) snap the player
  back to the last valid position with `reset_to` and log it. The host's own player is trusted. Smoke Q uses
  `--teleport-hack` and checks the server + client logs.
- [x] Ping display in the scoreboard (ENet round-trip time per peer). The server sees every peer; a client
  sees itself ("local") and the server, showing "-" for other clients it has no direct peer for.
- [x] Late joiners during a round become spectators until the next round: `_sync_players` spawns them with
  team NONE and `alive = false` (ignored by `_check_win`), the HUD says "Spectating - you will join the next
  round", and the next round includes them. Server + client log the late join; smoke R checks it and round 2.
- [x] Host leaves -> clients go back to the menu with a clear message: `server_disconnected` calls
  `_back_to_menu("Lost connection to the host.")`, which logs the message and shows it on the menu; the host's
  `--quit-after` now closes the peer cleanly first. Smoke U checks the client's menu message.
- [x] Performance: dedicated server with 12 bot clients for two rounds, `--perf-log` samples every 5 s
  (frame interval, max, process and physics CPU time). Worst process frame time was 9.2 ms (12 players,
  Warehouse, hunting), under the 16 ms target, so no fixes were needed. Optional smoke D (`-Only D`),
  not part of the default run; it fails above 16 ms.
- [x] Internet play guide in README: port forwarding (UDP, firewall, public IP), virtual LAN options
  (Tailscale, ZeroTier, Radmin VPN), CGNAT note, dedicated server sharing, and the host-leave message.
- [x] Export check: `--export-release "Windows Desktop" builds/PropHunt.exe` succeeds with the 4.7.2
  templates; the exported exe runs a dedicated server (`--headless -- --dedicated --quit-after=4`) and logs
  the map/quit lines. `builds/` stays gitignored.
- [x] LAN game discovery: while hosting, the server (listen or dedicated) broadcasts a small JSON UDP
  beacon every 1 s on `PH.DISCOVERY_PORT` (default port + 1) with the host name, map, player count/max,
  phase, the real game port and version; it stops in `Net.leave()` and when the process ends. The main menu
  binds that port and shows a live **Games on your network** list (host, map, players, phase, Join
  button); entries expire after 4 s and the manual address/port join stays for internet play. A busy
  discovery port logs one line and is handled gracefully. `--discover-join[=NAME]` waits for a beacon and
  joins through the list (the beacon carries the game port, so random `--port` values work); smoke N
  checks "LAN found game" + "LAN join" + a real connection. Screenshot checked the menu with a live host.

### Agent ideas (add your own here when the phases above are done)
- [~] Props can stick to walls (hold Ctrl near a wall) - skipped: it would fight CharacterBody3D collision,
  the server movement check and remote smoothing for little gain; the freeze mode covers the "stay still"
  idea without new physics.
- [~] Custom round modifiers voted in the lobby: deferred (needs a lobby vote UI and synced modifier state);
  the host already controls map/times/Last Stand/night, which covers most of the variety.
- [x] Round intro card for props: "YOU ARE A PROP / Press E on an object to disguise" for 2.5 s at the start
  of hiding, fading out; hunters already get the blindfold screen. Logs "intro (prop)"; smoke A checks it.
- [x] Crouch for hunters (Ctrl, rebindable): holds only on the floor, drops the collision capsule from 1.8
  to 1.1 m, lowers the head/camera and squashes the human model, moves at 55% speed and quieter footsteps.
  `crouching` is synced in InputSync; the HUD shows "Crouching - smaller and quieter". `--bot-crouch` is the
  test hook; smoke G checks the crouch log.
- [x] Kill-feed weapon prefixes: finds/kills read "[AK]", "[shotgun]", "[grenade]" or "[sniper]", fake-prop
  penalties "[fake]", and non-lethal grenade hits "[grenade]". Existing feed colors unchanged; smoke C checks
  a weapon prefix.
- [x] Recent-hit health readout above a prop for the hunter who hit it: the server sends `_health_tag` to
  the shooter on AK, shotgun and grenade hits; the victim's local copy gets a billboard Label3D "hp/max"
  (yellow above half health, red below) for 2 s, refreshed by each hit. Smoke C checks the tag log;
  screenshot showed "30/90" above a barrel while firing.
- [x] Random map rotation when nobody votes in ROUND_OVER: if no host map is pending and no votes were
  cast, the server switches to a different random map for the next round and feeds "No map votes - next
  map: X". A real vote (or `/map`) still wins. Smoke R checks the rotation.
- [x] F1 HUD hide toggle for clean screenshots and videos: F1 (rebindable) toggles the HUD CanvasLayer
  and logs "HUD hidden/shown"; `--hide-hud` starts hidden for screenshots. The Esc menu stays available.
- [x] Last Stand heartbeat for hunters while the sniper is scoped: a 1 s two-thump loop plays to living
  hunters while the armed prop is scoped; volume/pitch rise as the sniper's forward direction gets within
  25° and 70 m of them. `zoomed` is synced in InputSync, the audio is a local AudioStreamPlayer, and the
  start/stop is logged; smoke C checks "heartbeat on".
- [x] Low-gravity host modifier: synced `low_gravity` (Esc "Low gravity (moon jumps)" checkbox,
  `/gravity on|off`, `--low-gravity=1`); player gravity is scaled to 45% and new grenades get
  `gravity_scale = 0.45`. Smoke A checks the server flag. The full lobby modifier vote is still deferred.
- [x] Night flashlight battery: hunters' flashlights drain at 1.2%/s while on (~83 s), recharge at
  2%/s while off, and an empty light switches off until it reaches 12% (then it comes back by itself;
  L, rebindable, also toggles it to save battery). `flashlight_on` is synced in InputSync so everyone
  sees the beam go dark; the HUD shows a small bottom-right battery bar plus "Flashlight: on/off N% (L)".
  `--bot-flashlight` drains the bot's battery 60x faster; smoke H checks "flashlight empty" on the
  hunter and "flashlight beam off" on the server.
- [x] Crosshair colour and size in the Esc player settings: presets white, green, red, cyan, yellow,
  magenta plus a 0.5-2x size slider (the defaults are white at 1x). Saved under `[hud]` in
  `user://settings.cfg` like the other options; the HUD crosshair (hunters and the armed Last Stand prop)
  restyles live when the preset changes. `--crosshair=red,1.5` is the screenshot hook (never saves);
  smoke A checks the preset reaches the client HUD. Screenshots checked red 1.5x in game and the Esc menu.
- [x] Spectator free camera (V, rebindable; since 1.29.0 V goes round through three views, see "Watching"): a dead player toggles between following someone and flying
  the camera. WASD flies, Space/Ctrl rise/sink, mouse looks and holding Shift flies 3x faster
  (`PH.FREE_CAM_SPEED`/`FREE_CAM_FAST_MULT`); purely local, no new synced state. The HUD shows
  "Free cam - N m/s (Shift: fast)" and the controls; respawning next round switches back to follow-cam.
  `--bot-freecam` makes a dead bot toggle it and climb; smoke E checks on, fast flight and respawn reset.
- [x] Weather host option: off / rain / snow (Esc host settings, `/weather off|rain|snow`, `--weather=rain|snow`),
  synced as Game `weather` in PhaseSync and saved as `Settings.host_weather`. Unlike night it applies live in
  any phase: only the map's sky/sun/fog are restyled (`MapBuilder.apply_weather`) and each non-dedicated peer
  gets its own GPUParticles3D drum (1600 rain streaks with a synthesized `rain_loop`, or 1800 snowflakes)
  that follows the local camera, so no decoys are wiped. Indoor maps show it too (no ceilings). Smoke W checks
  the rain CLI view + sound on a client and the `/weather snow` command switching a client live; screenshots
  checked rain and snow on the Playground.
- [x] Lobby welcome/MOTD line and a "How to play" reminder for new players. The host sets it in the Esc
  host settings (text field), with `/motd <text>` or `--motd=TEXT` (`_` = spaces); saved as
  `Settings.host_motd`. Synced as Game `motd` in PhaseSync and shown in gold under the lobby title; every
  joining player gets one "Welcome! <motd>" chat line from the server. The lobby also shows
  "New here? Press Esc > How to play" for the first 2 rounds the local player is in (HUD counts HIDING
  phases). Smoke A checks the `--motd` flag, the client's sync, the welcome chat and the hint log;
  screenshots checked the host and client lobbies (MOTD + chat + hint).
- [x] Room name labels on the HUD from map data: each map def has `room_names` (rect, name, y range) and
  an `outside_name`; `MapBuilder.room_at(map_id, pos)` names the local player's room, printed on changes and
  shown as the first line of the bottom status ("Room: Kitchen"). Smoke A checks the room log; screenshot
  showed "Room: East yard".
- [x] Prop "freeze" mode: hold C (rebindable) to become perfectly still; movement input is zero, the
  movement wobble stops and the server skips auto-taunt while `freezing` is set. The flag rides in the player
  InputSync; the HUD shows "Freezing - perfectly still (hold C)". `--bot-freeze` keeps a prop bot frozen for
  screenshots. Screenshot checked the HUD line and still pose.
  Update: freeze is now a toggle by default (`Settings.freeze_toggle`, Esc > Controls; off = old hold mode). While
  `freezing` the prop cannot move, jump or turn its model (the camera still looks around) and ignores knockback;
  it clears on death and in `reset_to`. Smoke T checks it with `--bot-freeze-toggle` (moved 0.00 m).
- [x] Hunter stamina for sprinting; big props sprint slower: hunters have a 5 s sprint bar (drains while
  Shift is held and not frozen, refills after 0.6 s at 0.9/s, needs 30% to sprint again) shown as
  "Stamina: N%" on the HUD; heavy props multiply sprint speed down to 72% by footprint (`PH.STAMINA_*`,
  `PH.BIG_PROP_SPRINT`). `--bot-sprint` is the test hook; smoke G checks the empty-stamina log.
- [x] Achievements/badges in the recap: Round MVP (always), Ghost (a surviving prop never hit this round),
  Taunt master (most player taunts this round) and Decoy magnet (most fake props shot this round). Round
  stats are server-side (`_round_hits`/`_round_taunts`/`_round_decoys`), printed as `[PH] badge: ...` and
  appended to the round recap. Smoke A checks the Round MVP badge.
- [x] ElevenLabs sound slots: every sound is a named slot that can be replaced by `assets/sfx/<name>.ogg`
  (or `.wav`/`.mp3`, or `_1`..`_8` variations picked at random) without code changes; imported music
  loops. `Sfx.CATALOG` + `tools/sfx_list.gd` (list/check/regenerate) drive `assets/sfx/README.md`, the
  owner's checklist. Smoke A loads a generated `.wav` through `--sfx-dir` and checks the other sounds
  still use the synthesized fallback.

## Known limitations (now)
- Client-authoritative movement (fine for friends, trivially cheatable).
- Remote smoothing is a follow with a short velocity glide (1.18.0, up to 50 ms of extrapolation at
  30 Hz updates), not a buffered interpolation; on high ping players lag ~1 frame of the network behind.
- Sound occlusion is one ray from the camera (walls/floors count, decoys and stock do not), up to 2
  walls; no reflections or path finding around doors.
- The server's hit check rewinds targets to the shooter's ping (lag compensation, 1.17.0: AK and shotgun,
  capped at 300 ms); grenades and the sniper still use where targets are now. The rewound position is
  the server's (smoothed) copy, so it can still be a few ms off what the shooter saw.
- Props are built from primitive shapes and procedural 128 px materials (no imported models/PBR textures yet);
  the House (pitched roof, painted ceilings, crown moulding), Office (interior ceiling grid, distant
  skyline) and Warehouse Block, Supermarket and School have solid roofs/ceilings and ceiling lights; the other maps are still
  open to the sky.
- LAN discovery relies on UDP broadcast, which some routers/subnets and virtual LANs (Tailscale, ZeroTier)
  do not carry; the manual address/port join still works there, and both PCs must open the discovery port.
