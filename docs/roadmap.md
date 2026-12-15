# Roadmap and known limitations
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2, as they were. Tick items here.

## Roadmap
Work top to bottom inside each phase; finish Phase 1 before Phase 2, and so on (skip `[~]` items).
Each item says what "done" means. Build the smallest version that meets it, then move on - polish
comes in later phases. Put every tuning number in `ph.gd`. Add a smoke-test check (a `[PH]` log line +
a `Check` in `tools/smoke_test.ps1`) for every gameplay rule you add, where bots can exercise it.

### Done so far
- [x] 1.32.0: the fun review's ideas (owner: "do this then publish and update server"; the list is in WORKLOG):
  Bomb to six with side swaps, a lobby that tells you what you are about to play, Party Mix, clutter that trades
  places each round, real night indoors, light switches and sliding doors, Zombies power, frenzy waves and exfil,
  furniture in the bare rooms and hedges on the Playground's long paths. Left for later: a second forge tier,
  moving crates, spitter/bomber zombies, the Brute's own music, the Warehouse shutter, Zombies gates.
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
- [x] 1.20.0: practice bots rewritten (see "Practice bots (1.20.0)" in [content.md](content.md)): room search, odd-one-out and memory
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
  view, and the clock is set to `LAST_STAND_MIN_TIME`..`LAST_STAND_MAX_TIME` (1.29.0: after a head start, see "The duel" in [feature_rules.md](feature_rules.md) in the 1.29.0 rules). Hold right click to scope in: smooth zoom,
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
- [x] Spectator free camera (V, rebindable; since 1.29.0 V goes round through three views, see "Watching" in [feature_rules.md](feature_rules.md)): a dead player toggles between following someone and flying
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
