# Props, people, sounds, looks and the rest
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2 ("Adding content" without its map and gun entries, and "Prop models"), as it was. Maps: [maps.md](maps.md), guns: [guns.md](guns.md).

## Adding content
- **New prop** (then also its real shape, 1.27.0, and its pieces, 1.29.0: see [feature_rules.md](feature_rules.md)): append to `PropLibrary.PROPS` with `shape`/`size` (collision) and `parts` (look), then add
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
- **Rendering and materials:** every map/prop surface goes through `Materials.surface(kind, color)`
  (`scripts/materials.gd`), which caches one `StandardMaterial3D` per kind+colour+quality and shares a
  generated 128 px texture per kind (256 px for the floor kinds tile, wood_floor and vinyl - `HI_RES`). Kinds: concrete, plaster, wood_floor (planks), wood, tile (grout),
  vinyl (matte large-format shop floor), carpet, grass, asphalt, metal, painted_metal, painted, glass,
  fabric, dirt. Map surfaces use world-space triplanar UVs (boxes of any size tile correctly); props use
  object-space triplanar so the texture moves with them. Colours are still the map's albedo tint, so the
  maps keep their look.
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
- **Prop facing (2026-12):** every prop's front is local +z at yaw 0. Check a new model straight-on
  at yaw 0/90/180/270 before trusting `model_rot` (seven models were 90 degrees off and looked "fine"
  from a corner). Wall-type props listed in `MapDressing.WALL_FACING` are turned round automatically
  when their front is against a wall.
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
- **Round moments** are looks only and run on each screen by themselves: the server's clock, votes and
  scores carry on underneath. They fit inside `ROUND_OVER_TIME` and `MATCH_SUMMARY_TIME` (smoke A and M time
  their runs around those). "Best hiding place" (`RoundMoments.worth`: survived first, then time hidden and
  seconds a hunter stood within 3 m) gives no points. HUD parts that must wait ask `moments.show_*()`.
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
