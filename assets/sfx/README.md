# Sound slots - the ElevenLabs checklist

Every sound the game can play is listed below. To replace one, export your ElevenLabs
sound as **.ogg**, **.wav** or **.mp3** and drop it into this folder (`assets/sfx/`)
with the exact sound name. No code change is needed - the game looks for files first
and falls back to the built-in synthesized sound when none is found.

## How files are found

- Lookup order for the plain file: `<name>.ogg`, then `<name>.wav`, then `<name>.mp3`.
- Variations: `<name>_1.ogg`, `<name>_2.ogg`, ... up to `_8` (any of the three extensions).
  If any variation exists, a fresh one is picked at random every time the sound plays
  (loops keep one take per session) and the plain
  `<name>.ogg` is ignored. Use variations for footsteps, taunts and gunshots.
- Sounds marked **loops** are looped automatically, also when they come from a file.
  Make the file seamless (trim silence, match the start and end).
- Godot must import the file before the game sees it: reopen the project or run
  `godot --headless --path . --import`. Import settings do not matter (mono/stereo and
  loudness are kept as exported); just keep `.wav` uncompressed 16-bit PCM if in doubt.
- The log prints `[PH] sfx file: <name> <- <path>` when a file is used and
  `[PH] sfx synth: <name>` when the built-in fallback is synthesized, so you can verify
  that a file was picked up.

## Checking your folder

```
godot --headless --path . -s tools/sfx_list.gd
godot --headless --path . -s tools/sfx_list.gd -- --sfx-dir=C:/my/elevenlabs/sounds
```

It prints every name, the expected rough length, whether it loops, and whether an
override file exists (also in an external `--sfx-dir` folder).

## The list

| Sound name | Used for | Rough length | Loops? |
|---|---|---|---|
| `ads` | Raising a rifle to the shoulder (cloth and gear rustle) | 0.25 s | no |
| `ak` | AK-47 shot (each hunter bullet) | 0.11 s | no |
| `ak_distant` | AK-47 shot heard from far away (thin crack and boom) | 0.90 s | no |
| `amb_indoor_loop` | Indoor room tone (soft air conditioning hum) | 2.00 s | **yes** |
| `amb_outdoor_loop` | Outdoor ambience (breeze, birds, distant traffic) | 2.00 s | **yes** |
| `bolt` | AK reload: charging handle racked back and released | 0.35 s | no |
| `boost` | Prop adrenaline speed-burst whoosh | 0.28 s | no |
| `break_ceramic` | Prop breaking: clay or ceramic (crack, pieces) | 0.60 s | no |
| `break_cloth` | Prop breaking: cloth (rip, soft thump) | 0.40 s | no |
| `break_glass` | Prop breaking: glass (shatter, tinkle) | 0.80 s | no |
| `break_metal` | Prop breaking: metal (clang, loose parts) | 0.70 s | no |
| `break_paper` | Prop breaking: cardboard or paper (crunch, rip) | 0.45 s | no |
| `break_plant` | Prop breaking: plant or fruit (wet crunch) | 0.55 s | no |
| `break_plastic` | Prop breaking: plastic (snap, hollow pieces) | 0.60 s | no |
| `break_wood` | Prop breaking: wood (crack, splinters, planks) | 0.75 s | no |
| `bullet_crack` | A rifle bullet goes past your head (sharp crack, then the whizz) | 0.42 s | no |
| `casing` | Spent brass casing bouncing on the floor | 0.35 s | no |
| `die` | Player death sound (played at the body) | 0.40 s | no |
| `dry` | Empty gun dry-fire click | 0.10 s | no |
| `duel_go` | Last Stand: the head start is over, the fight is on (bolt pushed home, one deep drum) | 1.15 s | no |
| `flashlight` | Flashlight switch click | 0.05 s | no |
| `ghost_door` | A ghost rattles a door (handle and latch shaken hard) | 1.20 s | no |
| `fuse_loop` | A quiet prop's own fuse burning down before it is heard (soft fizz, only that player hears it) | loop | **yes** |
| `fuse_out` | The fuse put out by a taunt of your own | short | no |
| `ghost_knock` | A ghost knocks on a wall (three hollow knocks) | 0.90 s | no |
| `ghost_lamp` | A ghost makes a lamp flicker (electric buzz, crackle, relay clicks) | 2.60 s | no |
| `ghost_rattle` | A ghost rattles a fake prop (loose object shaking on the floor) | 0.90 s | no |
| `grenade` | Grenade explosion | 0.70 s | no |
| `grenade_bounce` | Thrown grenade hitting a floor, wall or thing (heavy metal clunk, short) | 0.30 s | no |
| `grenade_pin` | Grenade pin pulled before the throw (metal ping) | 0.30 s | no |
| `gun_tail_indoor` | Indoor gunshot room slap/reverb tail | 0.60 s | no |
| `gun_tail_outdoor` | Outdoor gunshot echo rolling off buildings | 1.20 s | no |
| `heartbeat_loop` | Hunter heartbeat while the sniper is scoped nearby | 1.00 s | **yes** |
| `hide_loop` | Optional hiding-phase music (without it the hunt track plays muffled) | 8.00 s | **yes** |
| `hit` | Bullet or pellet hit confirm | 0.07 s | no |
| `horn` | Hunt start horn | 0.50 s | no |
| `hum_boiler_loop` | Boiler and warm pipes | 9.20 s | **yes** |
| `hum_clock_loop` | Wall clock ticking, one tick a second | 6.00 s | **yes** |
| `hum_fridge_loop` | Cold aisle: fridges humming | 7.20 s | **yes** |
| `hum_server_loop` | Server room: fans | 7.20 s | **yes** |
| `hum_vent_loop` | Kitchen extractor fan | 7.20 s | **yes** |
| `hum_water_loop` | Water lapping and trickling (pond) | 9.20 s | **yes** |
| `hunt_intensity_loop` | Last 30 s of a hunt: layer under the music (clock ticks, low rumble) | 2.00 s | **yes** |
| `hunt_loop` | Tense hiding/hunting background music (muffled while props hide) | 8.00 s | **yes** |
| `hurt` | Local player hurt buzz | 0.12 s | no |
| `impact_carpet` | Bullet hitting carpet or fabric (muffled) | 0.18 s | no |
| `impact_concrete` | Bullet hitting concrete or plaster | 0.25 s | no |
| `impact_glass` | Bullet hitting glass (crack, tinkle) | 0.40 s | no |
| `impact_grass` | Bullet hitting dirt or grass (soft thud) | 0.20 s | no |
| `impact_metal` | Bullet hitting metal (ping, ricochet) | 0.35 s | no |
| `impact_prop` | Bullet hitting a plastic or cardboard object | 0.22 s | no |
| `impact_tile` | Bullet hitting ceramic tile | 0.25 s | no |
| `impact_water` | Bullet hitting water (plop, short splash) | 0.35 s | no |
| `impact_wood` | Bullet hitting wood (thunk, splinter) | 0.25 s | no |
| `infected` | Infection mode: a found prop turns into a hunter (sick gurgle, rising sting) | 0.90 s | no |
| `kill` | Hunter kill confirm jingle | 0.21 s | no |
| `land` | Landing thud after a fall or jump | 0.14 s | no |
| `laststand` | Last Stand start alarm | 0.66 s | no |
| `laststand_loop` | Last Stand background music | 4.00 s | **yes** |
| `level_up` | A new level after a round (bright rising chime) | 1.20 s | no |
| `lobby_loop` | Calm lobby background music | 8.00 s | **yes** |
| `lose` | Round/match loss jingle | 0.76 s | no |
| `lured` | A hunter fell for your thrown voice or haunting (sneaky plucked run up) | 0.80 s | no |
| `mag_in` | AK reload: magazine pushed in and clicking home | 0.30 s | no |
| `mag_out` | AK reload: magazine released and pulled out | 0.35 s | no |
| `menu_loop` | Main menu theme: the props sing that they are only furniture, then the band plays | 8.00 s | **yes** |
| `morph` | Prop disguise change poof | 0.40 s | no |
| `pa_0` | Warehouse tannoy (a bored worker, seven lines) | 8.80 s | no |
| `pa_1` | Office front desk (calm, pleasant, seven lines) | 8.10 s | no |
| `pa_2` | House smart speaker (polite, deadpan, seven lines) | 6.10 s | no |
| `pa_3` | Supermarket store announcement (very cheerful, seven lines) | 8.20 s | no |
| `pa_4` | Park keeper on a megaphone (weary, kind, seven lines) | 7.30 s | no |
| `pa_5` | Head teacher on the school loudspeaker (dry, seven lines) | 8.80 s | no |
| `penalty` | Hunter shot a fake prop: soft wrong-answer buzz (not the hurt thud) | 0.40 s | no |
| `pump` | Shotgun: the slide racked after a shot (back, home) | 0.42 s | no |
| `radio_call` | Last Stand: the hunters' radio names the sniper's room (key click, two quick tones in hiss, squelch) | 0.98 s | no |
| `rain_loop` | Rain weather ambience | 2.00 s | **yes** |
| `reload` | AK-47 reload (magazine out/in, bolt) | 1.80 s | no |
| `replay` | The play of the round starts (tape rewinds, then a punchy hit) | 1.60 s | no |
| `rifle_bolt` | Last Stand rifle: the bolt worked after a shot (up, back, home, down) | 0.95 s | no |
| `scan` | Hunter scanner ping | 0.22 s | no |
| `scope` | Sniper scope in/out click | 0.04 s | no |
| `scrape` | Prop dragging/scraping footstep | 0.14 s | no |
| `scrape_soft` | Prop shuffling over grass or carpet | 0.16 s | no |
| `sensor_beep` | A motion sensor notices a prop (two quick electronic chirps) | 0.45 s | no |
| `sensor_place` | A motion sensor is stuck to a surface (small plastic puck, adhesive pat, switch click) | 0.35 s | no |
| `shot` | Generic gunshot (legacy, not played by any code) | 0.12 s | no |
| `shotgun` | Shotgun blast | 0.25 s | no |
| `shotgun_distant` | Shotgun blast heard from far away | 1.00 s | no |
| `sniper` | Last Stand sniper crack | 0.35 s | no |
| `sniper_distant` | Rifle shot heard from far away (sharp crack, long echo) | 1.30 s | no |
| `snow_loop` | Snow weather ambience (cold steady wind) | 2.00 s | **yes** |
| `step` | Hunter footstep | 0.07 s | no |
| `step_carpet` | Hunter footstep on carpet or a rug (soft) | 0.10 s | no |
| `step_grass` | Hunter footstep on grass or dirt | 0.12 s | no |
| `step_metal` | Hunter footstep on metal (decks, plates, racks) | 0.14 s | no |
| `step_tile` | Hunter footstep on tile, vinyl or a hard painted floor | 0.09 s | no |
| `step_wood` | Hunter footstep on a wooden floor | 0.10 s | no |
| `taunt` | Taunt alias for taunt0 (kept for compatibility) | 0.55 s | no |
| `taunt0` | Taunt 1: happy jingle | 0.55 s | no |
| `taunt1` | Taunt 2: cartoon boing | 0.45 s | no |
| `taunt2` | Taunt 3: duck quack | 0.46 s | no |
| `taunt3` | Taunt 4: air horn | 0.70 s | no |
| `taunt4` | Taunt 5: wolf whistle | 0.70 s | no |
| `taunt5` | Taunt 6: ba-dum-tss | 0.77 s | no |
| `taunt6` | Taunt 7 (locker): rubber chicken screams | 0.80 s | no |
| `taunt7` | Taunt 8 (locker): cuckoo clock | 1.50 s | no |
| `taunt8` | Taunt 9 (locker): sad trombone | 1.90 s | no |
| `taunt9` | Taunt 10 (locker): evil laugh | 1.60 s | no |
| `tick` | Tick for each of the last 10 seconds | 0.05 s | no |
| `timer` | Round timer warning beep (60 s and 30 s) | 0.14 s | no |
| `topple` | A shot prop falls over: something hard hits the floor (wood, metal, plastic; one thud with a short clatter) | 0.60 s | no |
| `topple_soft` | A shot prop falls over: something soft hits the floor (cushion, cardboard, bag; dull thump) | 0.45 s | no |
| `toy_alarm` | Shot: fire alarm bell rattles | 1.70 s | no |
| `toy_bell` | Shot: brass bell struck once | 2.00 s | no |
| `toy_chime` | Shot: wind chimes knocked | 2.20 s | no |
| `toy_cuckoo` | Shot: cuckoo clock falls apart (spring, gears) | 1.50 s | no |
| `toy_fish` | Shot: singing fish plaque flaps and dies | 2.10 s | no |
| `toy_gong` | Shot: bronze gong struck once | 3.20 s | no |
| `toy_horn` | Shot: tannoy horn hit (clank, feedback) | 0.80 s | no |
| `toy_phone` | Shot: wall telephone rings and rattles | 1.20 s | no |
| `turn_step` | Careful mode: a prop turned one small step (dry scrape) | short | no |
| `ui_card` | Scoreboard/recap/results card slides onto the table | 0.27 s | no |
| `ui_click` | Menu or button click (tap on a cardboard tag) | 0.12 s | no |
| `ui_close` | Settings/help card closes (cardboard laid down) | 0.35 s | no |
| `ui_hover` | Pointer moves onto a menu button (paper brush) | 0.14 s | no |
| `ui_open` | Settings/help card opens (masking tape rip) | 0.44 s | no |
| `ui_tab` | Settings tab change (paper flick) | 0.25 s | no |
| `vo_hide` | Announcer, hiding starts: "Props... go hide!" | 2.90 s | no |
| `vo_hunt` | Announcer, hunters released: "The hunt is on!" | 2.50 s | no |
| `vo_hunters_win` | Announcer: "Hunters win!" | 2.90 s | no |
| `vo_laststand` | Announcer: "Last stand!" | 3.50 s | no |
| `vo_one_minute` | Announcer: "One minute left!" | 2.10 s | no |
| `vo_props_win` | Announcer: "Props win!" | 2.80 s | no |
| `vo_thirty` | Announcer: "Thirty seconds!" | 2.20 s | no |
| `vote` | Map vote cast (rubber stamp on a card) | 0.15 s | no |
| `weapon_switch` | Hunter swaps weapon (sling rattle, gun handling clack) | 0.30 s | no |
| `whistle` | A hunter blows a whistle: the nearest prop has to answer (referee pea whistle, one sharp blow) | 0.80 s | no |
| `win` | Round/match win jingle | 0.60 s | no |

Notes:
- `taunt` is a compatibility alias of `taunt0`; `taunt0` .. `taunt5` are the six taunt keys.
- `shot` is a legacy generic gunshot that no code plays at the moment; it is kept so an
  old override still loads.
- Music loops follow the Esc > Audio > Music volume slider; ambient/UI sounds are mixed
  through the game and are not affected by that slider.
