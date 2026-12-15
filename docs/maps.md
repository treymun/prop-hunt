# Maps
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2 (its map entries of "Adding content" and "Map flavor"), as they were.

## One file per map (1.31.2)
- `scripts/maps/<name>.gd` (warehouse, office, house, supermarket, playground, school): each `extends MapBuilder` and has
  `static func def() -> Dictionary`, the map as data. Map numbers follow `MapBuilder.MAP_FILES` (append only: votes, settings and the
  network use them). `map.gd` keeps the building (`MapBuilder.build`, the helpers), `map_dressing.gd` the pass 3 additions.
- Inside a map file the base class's constants need its name: `MapBuilder.METAL_SHELF`.
- **Moving map data around:** `godot --headless --path . -s tools/data_dump.gd -- --only=maps --out=FILE` before and after must write the
  same file. `tools/map_check.gd` and `tools/dress_check.gd` check the maps; `tools/build.ps1` runs the map check and the fair check.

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

## Adding to and changing maps
- **Non-interactive shelf dressing:** a map def can list `shelf_dressing` entries
  `[prop id, Vector3 pos, yaw]`; `MapBuilder.build` adds only `PropLibrary.make_visual` for them (no
  body, no "decoy" group, shadow casting off), so they are look-alike shelf stock that does not change
  the decoy count. The supermarket uses this for its packed shelves. (Since then they count as fakes for shots, and
  since 1.26.0 a prop can copy them too, see "Picking a disguise" in [networking.md](networking.md).)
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
- **Map edges:** `boundary_style` (`timber` fence / `railing`) swaps a map's plain boundary wall for
  something you can see over while keeping full-height invisible collision. Check edges from
  player height in each corner after changing a map's surroundings.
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
- **Walls, pictures, light:** a room's wall covering is a row in `WallLooks` by room name; its lighting is
  the map's row in `MapLight.look`. New `panels` kinds `clock` and `washing`; new map keys `films` (a screen
  that plays) and `arts` (pictures at fixed places). Textures are our own: `tools/bake_surfaces.py`,
  `tools/bake_art.py`, then `--import`, `python tools/fix_texture_imports.py`, `--import` again.
- **Lamp shadows (High only):** at most `MapLight.SHADOW_MAX` lamps per map, all in shadow places of one size
  (`MapLight._shadow_places`). With Godot's mixed sizes the lamps kept taking each other's place and every shadow
  was redrawn on every frame (House on High: 150 -> 70 fps). Anything that sways all the time and casts a shadow
  goes on visual layer `MapLight.SWAYING`, which lamp shadows skip, and every ground/wall decal uses
  `MapLight.DECALS_ON`. Check: the draw count must be the same with lamp shadows on and off once the view is still.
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
