# Rules of each version's features
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2, as they were (newest is not always first: 1.35, 1.34, 1.24, 1.30, 1.31, 1.29, 1.28, 1.27).

### Rules of the 1.35.0 features (five more score streaks, the shooter maps laid out again)
- **The new streaks** (appended to `Streaks` lists, ids 7-11): Smoke Screen 450 (five canisters land in a wall across the way one
  faces; `SmokeCloud` on every peer, the server too, so bots and shots see the same smoke), Shield Drone 700 (follows its owner's
  shoulder and takes half of every hit until its 260 health is gone; one each; pops when the owner dies; `Streaks.soak` from
  `Firefight.hurt`), Gun Run 1100 (mark a line the way one faces; a jet strafes it: 30 rounds laid down the line, each blast cast
  down from the sky so roofs stop it), EMP 1300 (a generator charges 2.2 s, then knocks out every enemy streak in the world but
  crates, wipes their marks and shells, and for 20 s blanks the enemy's corner map and streak cards and stops them calling any in),
  Guard Dogs 1000 (two robot dogs on the navmesh that keep near their owner and bite enemies within 16 m; 140 health each; 45 s).
- **Fair:** the EMP stops the enemy's streaks only, never guns or the HUD's health and ammo; the smoke is the same on Low, Medium and
  High (`"exact"` counts). Dog bites and gun-run rounds are streak kills (they do not fill the bar).
- New rpcs are on the Streaks node only (`_can`, `_shielded`, `_bite`, `_emped`, `_strafe`); none in net.gd. `--bot` behaviour is
  unchanged; practice bots call the new ones in like the old ones (the gun run and mortar marks go on the nearest foes).
- **Tools:** `tools/run_tool.gd` runs a tool that needs the game's autoloads (`-s` scripts compile before them): `godot --path .
  -s tools/run_tool.gd -- --tool=res://tools/streak_preview.gd`; `streak_preview`, `streak_icons` (`--only=7,8`) and `streak_reel`
  go through it. Smoke scenario ST also calls in all five new ones.
- **Shooter maps** (Old Town Plaza, Cargo Dockyard: Bomb, Counter-Strike flow; Skyline Deck, Sawmill Crossing: team fights, CoD flow):
  each site has three ways in (its main, a short or connector from mid, the defenders' own), chokes are doors and gaps with
  corners, not long straight streets; defenders still reach both sites first (`tools/bomb_sites.gd`). Room names that overlap
  go most specific first (`MapBuilder.room_at` takes the first that holds a spot).

### Rules of the 1.34.0 features (score streaks)
- **Where:** Team Deathmatch, Free for All and Hold the Room only (`Streaks.on_in`), and only while the match rule `streaks` is on (in the
  `fight` list of `MatchRules`, so the three modes share it). Never in Bomb (owner: it plays like Counter-Strike, money and the buy menu),
  Prop Hunt or Zombies. Bomb has no rule for it either.
- **Points:** the bar is the score earned since the last spawn (`Streaks.life`, from `Firefight.stand`). Each of the three picks is earned once
  a life at `Streaks.COST`; earned and unused ones are kept through death. Points a streak itself makes never fill the bar (`_by_streak`).
  New picks from the Locker count from the next life (`_wanted`), so changing them mid-life earns nothing extra.
- **Keys:** 3, 4, 5 call the picks in, 6 the streak a supply drop gave (`Gunner.number`, only alive and not choosing a class; while choosing,
  6 to 8 still pick one's own classes).
- **The server runs everything** (`scripts/streaks.gd`, node `Fight/Streaks`): the things in the world are "actors" sent 15 times a second as
  one unreliable `PackedFloat32Array` (10 numbers each); events are reliable RPCs on the Streaks node. No new rpc in net.gd. Drones,
  sentries and crates are server-only bodies on `PH.LAYER_SHOTS` with the meta `streak`: `Firefight.shot` and `Firefight.blast` hurt them.
  One's own side's are safe. Destroying one is worth 50.
- **Fair:** the corner map (`StreakMap`) shows the enemy only for a moment when they fire, or while one's own side's Recon Sweep is up; an
  enemy Jammer blanks it. Everything is drawn the same on Low, Medium and High (the streak effects use `"exact"` particle counts).
- **Looks:** models in `assets/streaks/` (Tripo, fitted by `tools/blender/fit_thing.py`; front to -Z), icons from `tools/streak_icons.gd`
  (`assets/art/streak_N.png` colour, `_w` white). A missing model falls back to plain shapes (`StreakLook._stand_in`).
- **Effects** use `"exact"` particle counts (the same on every setting). The mortar's warning ring and beam are depth-tested (only
  the one's own aiming ring shows through walls). `tools/streak_preview.gd` films every effect close up after a change.
- **Test hooks:** `--streak-cheap` (server: a tenth of the price) and `--streak-picks=2,5,6` (a bot's picks); practice bots call streaks in
  (`Streaks._bot`), plain `--bot` bots do not. Smoke scenario ST.
- Scripts the tools compile (anything `Sfx`, `PH`, `ViewGun` reach) must not name `Net` or `Settings`: `streaks.gd` looks them up
  (`_net()`, `_settings()`), and `view_gun.gd` loads `streak_look.gd` when the tablet is first needed.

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
    and `--pack-check` loads every file in them. Since 1.31.2 that folder also holds an old loose copy of the first files the program
    asks for (as the owner's Desktop folder did): it must not pass for an open pack (`Packs._inside`).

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
