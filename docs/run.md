# Running the game
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2, as it was.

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
    (show the first-time tips even if already seen; bots never get them otherwise). `--taunt-near=M` (1.32.0, server: a taunt pays in full
    with a living hunter within M m instead of `PH.TAUNT_NEAR`; smoke X uses 999).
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
