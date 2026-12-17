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
| `action_loop` | Music of the shooter modes (Team Deathmatch, Free for All, Hold the Room, Bomb) | 45.71 s | **yes** |
| `ads` | Raising a rifle to the shoulder (cloth and gear rustle) | 0.25 s | no |
| `ak` | AK-47 shot (each hunter bullet) | 0.11 s | no |
| `ak_distant` | AK-47 shot heard from far away (thin crack and boom) | 0.90 s | no |
| `amb_dock_loop` | Outdoor ambience (1.33.0), Cargo Dockyard: water at the quay, gulls, a far ship horn and crane | 26.90 s | **yes** |
| `amb_indoor_loop` | Indoor room tone (soft air conditioning hum) | 2.00 s | **yes** |
| `amb_mill_loop` | Outdoor ambience (1.33.0), Sawmill Crossing: the creek over stones, pines, birds, a far saw | 26.90 s | **yes** |
| `amb_outdoor_loop` | Outdoor ambience (breeze, birds, distant traffic) | 2.00 s | **yes** |
| `amb_plaza_loop` | Outdoor ambience (1.33.0), Old Town Plaza: the fountain, pigeons, swallows, a far church bell | 26.90 s | **yes** |
| `amb_roof_loop` | Outdoor ambience (1.33.0), Skyline Deck: rooftop wind, air conditioning fans, the city far below | 26.90 s | **yes** |
| `autoshot` | Automatic shotgun shot (4 a second) | 0.60 s | no |
| `autoshot_distant` | Automatic shotgun far away (low, through walls) | 1.00 s | no |
| `battle` | Battle rifle shot (heavy, 7 a second) | 0.90 s | no |
| `battle_distant` | Battle rifle far away (low, through walls) | 1.00 s | no |
| `battle_rack` | Battle rifle: heavy handle pulled back and slammed home | 0.75 s | no |
| `beam_on` | Zombies (1.33.0), Harbor: the lighthouse lamp lit, the beam swinging out | 2.37 s | no |
| `blast` | The planted bomb goes off | 3.79 s | no |
| `blast_far` | Score streaks (1.35.0): the same blast's deep rolling rumble, heard across the map | 6.00 s | no |
| `blast_heavy` | Score streaks (1.35.0): a Sky Rocket, mortar shell or Seeker Drone goes off close by (boom, fireball, debris raining down) | 7.00 s | no |
| `body_slide` | A player sliding on the floor: shoes squeak, clothes rub (1.32.0) | 0.59 s | no |
| `bolt` | AK reload: charging handle racked back and released | 0.35 s | no |
| `bolt_catch` | Carbine: a slap on the catch, the bolt flies home | 0.30 s | no |
| `bomb_beep` | The planted bomb beeps (faster and faster) | 0.34 s | no |
| `boost` | Prop adrenaline speed-burst whoosh | 0.28 s | no |
| `boss_harbor_loop` | Zombies (1.33.0): boss music on Harborlight Pier (nautical brass and choir) | 45.01 s | **yes** |
| `boss_manor_loop` | Zombies (1.33.0): boss music on Blackhollow Manor (organ, choir, drums) | 39.95 s | **yes** |
| `boss_metro_loop` | Zombies (1.33.0): boss music on Station 9 Metro (industrial) | 34.52 s | **yes** |
| `boss_warn` | Zombies (1.33.0): a boss is coming (the warning before it shows) | 6.50 s | no |
| `box_in` | Machine gun: a full box clicks on, belt laid in | 0.80 s | no |
| `box_out` | Machine gun: the ammunition box comes off, belt rattles | 0.70 s | no |
| `break_ceramic` | Prop breaking: clay or ceramic (crack, pieces) | 0.60 s | no |
| `break_cloth` | Prop breaking: cloth (rip, soft thump) | 0.40 s | no |
| `break_glass` | Prop breaking: glass (shatter, tinkle) | 0.80 s | no |
| `break_load` | Double barrel: two shells go in, it snaps shut | 1.30 s | no |
| `break_metal` | Prop breaking: metal (clang, loose parts) | 0.70 s | no |
| `break_open` | Double barrel: the lever clicks, it falls open, the empties fly | 1.40 s | no |
| `break_paper` | Prop breaking: cardboard or paper (crunch, rip) | 0.45 s | no |
| `break_plant` | Prop breaking: plant or fruit (wet crunch) | 0.55 s | no |
| `break_plastic` | Prop breaking: plastic (snap, hollow pieces) | 0.60 s | no |
| `break_wood` | Prop breaking: wood (crack, splinters, planks) | 0.75 s | no |
| `breaker` | Zombies: the power breaker thrown, the lights hum on (1.32.0) | 2.95 s | no |
| `build` | Zombies (1.33.0): the buildable put together at its bench | 3.50 s | no |
| `bullet_crack` | A rifle bullet goes past your head (sharp crack, then the whizz) | 0.42 s | no |
| `bullpup` | Bullpup rifle shot (13 a second, tight and punchy) | 0.60 s | no |
| `bullpup_distant` | Bullpup rifle far away (low, through walls) | 1.00 s | no |
| `burp` | A burp after a drink from a machine, heard by the one who drank (1.33.1, 3 takes) | 0.79 s | no |
| `buy` | Something bought (cash register) | 1.43 s | no |
| `buy_denied` | Can't buy that (two low muted buzzes) | 0.48 s | no |
| `buy_gear` | Vest, helmet, grenade or kit bought (velcro straps, plates shifting) | 0.80 s | no |
| `buy_gun` | A gun bought (cash register, then the rifle taken off the rack and racked) | 1.60 s | no |
| `buy_open` | Bomb's buy menu opens (weapon case latches snap open) | 0.60 s | no |
| `cannon` | Hand cannon shot (huge, ringing) | 1.05 s | no |
| `cannon_distant` | Hand cannon far away (low, through walls) | 1.30 s | no |
| `cannon_rack` | Hand cannon: the heavy slide snaps forward | 0.45 s | no |
| `carbine` | Carbine shot (11 a second, light and sharp) | 0.40 s | no |
| `carbine_distant` | Carbine shot far away (low, through walls) | 0.95 s | no |
| `carousel` | Zombies (1.33.0), Harbor: the carousel trap's organ and whirl | 4.60 s | no |
| `casing` | Spent brass casing bouncing on the floor | 0.35 s | no |
| `cell_in` | Ray gun: a new cell twists in | 0.45 s | no |
| `cell_out` | Ray gun: the glass cell comes out, power runs down | 0.60 s | no |
| `chest` | Weapon crate: lid creaks open, music box plays while the guns roll | 4.55 s | no |
| `chute_loop` | Score streaks (1.34.0): a supply drop's parachute flapping on the way down | 9.00 s | **yes** |
| `class_pick` | A class picked for the next life (gear rattle, magazine slapped in, strap pulled) | 0.80 s | no |
| `coil` | Zombies (1.33.0): Stormcaller Coil shot (thunder crack, tesla crackle) | 1.90 s | no |
| `coil_distant` | Zombies (1.33.0): Stormcaller Coil far away | 1.80 s | no |
| `coil_hit` | Zombies (1.33.0): the Coil's lightning strikes one of them | 1.25 s | no |
| `crate_land` | Zombies (1.33.0): the crate lands at its new spot | 2.00 s | no |
| `crate_leave` | Zombies (1.33.0): the crate laughs and flies off (the Chair joke) | 5.10 s | no |
| `crate_open` | Score streaks (1.34.0): a supply drop opened (latches, lid, gear) | 3.91 s | no |
| `crate_tune` | Zombies (1.33.0): the crate's music box tune as it leaves for another spot | 5.80 s | no |
| `cryo` | Zombies (1.33.0): Cryo-Blaster pulse (icy hiss, frost shimmer) | 0.63 s | no |
| `cryo_distant` | Zombies (1.33.0): Cryo-Blaster far away | 0.78 s | no |
| `defuse` | The bomb is cut dead (snip, power runs down) | 1.36 s | no |
| `defusing` | One wire snipped while the bomb is being defused (heard only close by, 1.32.0) | 0.28 s | no |
| `denied` | Not enough points | 0.58 s | no |
| `die` | Player death sound (played at the body) | 0.40 s | no |
| `dive_go` | Shooter modes (1.35.1): a dive forward onto the belly, cloth and gear whoosh | 0.70 s | no |
| `dive_land` | Shooter modes (1.35.1): landing on the belly after a dive, thud, gear and a short skid | 0.59 s | no |
| `dmr_rack` | Marksman rifle: heavy handle pulled back and let go | 0.45 s | no |
| `dog_attack` | Score streaks (1.35.0): a robot guard dog bites (snarl, servo snap) | 2.40 s | no |
| `dog_bark` | Score streaks (1.35.0): a robot guard dog barks (it found somebody) | 1.60 s | no |
| `dog_die` | Score streaks (1.35.0): a robot guard dog is shot down (sparks, whine, clatter) | 5.50 s | no |
| `dog_trot_loop` | Score streaks (1.35.0): a robot guard dog's metal feet trotting | 8.50 s | **yes** |
| `double` | Double barrel shot (deep boom) | 1.15 s | no |
| `double_distant` | Double barrel far away (low, through walls) | 1.30 s | no |
| `drink` | Drinking a can from the machine | 2.48 s | no |
| `drone_beep` | Score streaks (1.34.0): the Seeker Drone locks on and dives (rising beeps) | 1.00 s | no |
| `drone_loop` | Score streaks (1.34.0): the Seeker Drone buzzing | 7.00 s | **yes** |
| `drum_in` | Automatic shotgun: a full drum locks in | 0.50 s | no |
| `drum_out` | Automatic shotgun: the drum comes off | 0.45 s | no |
| `dry` | Empty gun dry-fire click | 0.10 s | no |
| `duel_go` | Last Stand: the head start is over, the fight is on (bolt pushed home, one deep drum) | 1.15 s | no |
| `emp_blast` | Score streaks (1.35.0): the EMP goes off (electric boom, crackle, power-down) | 7.00 s | no |
| `emp_charge` | Score streaks (1.35.0): the EMP generator charging up (rising whine) | 1.50 s | no |
| `emp_static_loop` | Score streaks (1.35.0): the static the enemy of an EMP hears | 10.00 s | **yes** |
| `flare` | Zombies (1.33.0): the exfil flare lit | 5.85 s | no |
| `flash_ring` | Ears ringing after a flashbang close by (only the one it blinded, 1.32.0) | 2.26 s | no |
| `flashbang` | A flashbang goes off (1.32.0) | 1.60 s | no |
| `flashlight` | Flashlight switch click | 0.05 s | no |
| `flesh` | A bullet hits a body close by (wet thump) | 0.38 s | no |
| `foghorn` | Zombies (1.33.0), Harbor: the foghorn trap's blast | 2.20 s | no |
| `forge_in` | The forge takes a gun in and hammers it (three blows: 2.0, 2.39, 2.97 s) | 4.56 s | no |
| `forge_out` | The forge gives the gun back, glowing | 2.00 s | no |
| `forge_tune` | The forge's tune while it works | 6.00 s | no |
| `forged_zap` | Crackle with the shots of a gun out of the forge | 0.48 s | no |
| `frost_hit` | Zombies (1.33.0): one of them freezes over (Cryo-Blaster) | 1.25 s | no |
| `frost_shatter` | Zombies (1.33.0): a frozen one breaks like glass | 2.40 s | no |
| `fuse_loop` | Taunt fuse: your own cord burns (soft fizz with crackles; only you hear it) | 3.00 s | **yes** |
| `fuse_out` | Taunt fuse: put out in time (short falling hiss) | 0.50 s | no |
| `generator` | Zombies (1.33.0), Harbor: the cannery generator cranking into life | 6.00 s | no |
| `ghost_door` | A ghost rattles a door (handle and latch shaken hard) | 1.20 s | no |
| `ghost_knock` | A ghost knocks on a wall (three hollow knocks) | 0.90 s | no |
| `ghost_lamp` | A ghost makes a lamp flicker (electric buzz, crackle, relay clicks) | 2.60 s | no |
| `ghost_rattle` | A ghost rattles a fake prop (loose object shaking on the floor) | 0.90 s | no |
| `glass_door` | Supermarket: the sliding glass doors open, with a chime (1.32.0) | 1.46 s | no |
| `grenade` | Grenade explosion | 0.70 s | no |
| `grenade_bounce` | Thrown grenade hitting a floor, wall or thing (heavy metal clunk, short) | 0.30 s | no |
| `grenade_pin` | Grenade pin pulled before the throw (metal ping) | 0.30 s | no |
| `gun_tail_indoor` | Indoor gunshot room slap/reverb tail | 0.60 s | no |
| `gun_tail_outdoor` | Outdoor gunshot echo rolling off buildings | 1.20 s | no |
| `gunrun_cannon` | Score streaks (1.35.0): the Gun Run's rotary cannon strafing the line | 3.50 s | no |
| `gunrun_jet` | Score streaks (1.35.0): the Gun Run's jet roaring in low and climbing away | 7.00 s | no |
| `gym_buzzer` | School: the gym's scoreboard buzzer (1.32.0) | 1.25 s | no |
| `headshot` | Your bullet hit a head (short bright ping) | 0.30 s | no |
| `headshot_kill` | Your bullet killed with a headshot | 1.16 s | no |
| `heartbeat_loop` | Hunter heartbeat while the sniper is scoped nearby | 1.00 s | **yes** |
| `hide_loop` | Optional hiding-phase music (without it the hunt track plays muffled) | 8.00 s | **yes** |
| `hit` | Bullet or pellet hit confirm | 0.07 s | no |
| `horn` | Hunt start horn | 0.50 s | no |
| `hum_boiler_loop` | Boiler and warm pipes | 9.20 s | **yes** |
| `hum_clock_loop` | Wall clock ticking, one tick a second | 6.00 s | **yes** |
| `hum_forge_loop` | The forge humming | 7.00 s | **yes** |
| `hum_fridge_loop` | Cold aisle: fridges humming | 7.20 s | **yes** |
| `hum_generator_loop` | Zombies (1.33.0), Harbor: the cannery generator running (once the power is on) | 6.40 s | **yes** |
| `hum_sea_loop` | Zombies (1.33.0), Harbor: waves under the boards and a buoy bell far out | 8.40 s | **yes** |
| `hum_server_loop` | Server room: fans | 7.20 s | **yes** |
| `hum_turbine_loop` | Zombies (1.33.0), Metro: the Turbine Hall's turbine running (once the power is on) | 7.40 s | **yes** |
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
| `intro_type` | Zombies (1.33.0): the map's name and date typed in the corner at the start | 2.75 s | no |
| `jingle_boom` | Song of the Ginger Boom machine | 25.00 s | no |
| `jingle_cola` | Song of the Quick Cola machine | 25.00 s | no |
| `jingle_fizz` | Song of the Runner's Fizz machine | 25.00 s | no |
| `jingle_juice` | Song of the Buddy Juice machine | 25.00 s | no |
| `jingle_shot` | Song of the Double Shot machine | 25.00 s | no |
| `jingle_static` | Song of the Static Soda machine (1.33.0) | 27.00 s | no |
| `jingle_tea` | Song of the Tough Tea machine (sung, plays from the machine now and then) | 25.00 s | no |
| `jingle_tonic` | Song of the Third Hand Tonic machine (1.33.0) | 27.00 s | no |
| `keypad` | One key on the bomb's keypad while it is being armed | 0.18 s | no |
| `kill` | Hunter kill confirm jingle | 0.21 s | no |
| `klaxon` | Zombies (1.33.0), Metro: the lockdown klaxon | 1.96 s | no |
| `knife_lunge` | Zombies (1.33.0): knife lunge at a zombie | 1.00 s | no |
| `land` | Landing thud after a fall or jump | 0.14 s | no |
| `laststand` | Last Stand start alarm | 0.66 s | no |
| `laststand_loop` | Last Stand background music | 4.00 s | **yes** |
| `level_up` | A new level: a military rank-up sting (snare roll, a big brass chord, timpani; 1.31.0) | 4.60 s | no |
| `lift` | Zombies (1.33.0), Metro: the freight lift coming down its shaft | 4.48 s | no |
| `light_switch` | A wall light switch flicked (1.32.0) | 0.25 s | no |
| `lmg` | Machine gun shot (10 a second, deep, belt rattling) | 0.45 s | no |
| `lmg_distant` | Machine gun shot far away (low, through walls) | 0.95 s | no |
| `lmg_rack` | Machine gun: handle pulled back and pushed home | 0.50 s | no |
| `lobby_loop` | Calm lobby background music | 8.00 s | **yes** |
| `lose` | Round/match loss jingle | 0.76 s | no |
| `lured` | A hunter fell for your thrown voice or haunting (sneaky plucked run up) | 0.80 s | no |
| `machine_lock` | Zombies (1.33.0): a boss chains up a drink machine, the crate or the forge | 3.60 s | no |
| `machine_unlock` | Zombies (1.33.0): somebody paid and the chains come off | 3.55 s | no |
| `mag_in` | AK reload: magazine pushed in and clicking home | 0.30 s | no |
| `mag_out` | AK reload: magazine released and pulled out | 0.35 s | no |
| `magnum` | Magnum revolver shot (huge) | 0.95 s | no |
| `magnum_distant` | Magnum shot far away (low, through walls) | 1.20 s | no |
| `mantle` | Shooter modes (1.35.1): hands on a ledge and a climb up onto it or over it | 0.63 s | no |
| `marksman` | Marksman rifle shot (heavy, dry) | 0.80 s | no |
| `marksman_distant` | Marksman rifle shot far away (low, through walls) | 1.30 s | no |
| `menu_loop` | Main menu theme: the props sing that they are only furniture, then the band plays | 8.00 s | **yes** |
| `morph` | Prop disguise change poof | 0.40 s | no |
| `mortar_whistle` | Score streaks (1.34.0): a mortar shell whistling down | 1.31 s | no |
| `mpistol` | Machine pistol shot (17 a second, sharp crack) | 0.42 s | no |
| `mpistol_distant` | Machine pistol far away (low, through walls) | 1.00 s | no |
| `objective` | Your team took the room / planted / defused | 1.30 s | no |
| `objective_moved` | The room that counts has moved, or the other team scored | 1.30 s | no |
| `out_of_breath` | Shooter modes (1.35.2): you ran out of sprint, three heavy pants and a tired breath out (only you hear it) | 2.00 s | no |
| `pa_0` | Warehouse tannoy (a bored worker, seven lines) | 8.80 s | no |
| `pa_1` | Office front desk (calm, pleasant, seven lines) | 8.10 s | no |
| `pa_2` | House smart speaker (polite, deadpan, seven lines) | 6.10 s | no |
| `pa_3` | Supermarket store announcement (very cheerful, seven lines) | 8.20 s | no |
| `pa_4` | Park keeper on a megaphone (weary, kind, seven lines) | 7.30 s | no |
| `pa_5` | Head teacher on the school loudspeaker (dry, seven lines) | 8.80 s | no |
| `part_pick` | Zombies (1.33.0): a part for the buildable picked up | 1.00 s | no |
| `pdw` | PDW shot (16 a second, light and snappy) | 0.42 s | no |
| `pdw_distant` | PDW far away (low, through walls) | 1.00 s | no |
| `penalty` | Hunter shot a fake prop: soft wrong-answer buzz (not the hurt thud) | 0.40 s | no |
| `ping` | A team ping: someone marked a spot (1.32.0) | 0.42 s | no |
| `pistol` | Pistol shot | 0.42 s | no |
| `pistol_distant` | Pistol shot far away (low, through walls) | 0.95 s | no |
| `plane_loop` | Score streaks (1.34.0): the Recon Sweep or Jammer plane circling high overhead | 13.00 s | **yes** |
| `plank_fix` | Zombies (1.33.0): a plank nailed back across a window | 0.75 s | no |
| `plank_tear` | Zombies (1.33.0): a zombie rips a plank off a window | 1.20 s | no |
| `planks` | Barricade planks torn away | 2.72 s | no |
| `powerup` | A power-up was picked up | 0.80 s | no |
| `prone_down` | Shooter modes (1.35.1): lying down, knees and elbows to the floor | 0.62 s | no |
| `prone_up` | Shooter modes (1.35.1): getting up off the belly | 0.62 s | no |
| `pump` | Shotgun: the slide racked after a shot (back, home) | 0.42 s | no |
| `radio_call` | Last Stand: the hunters' radio names the sniper's room (key click, two quick tones in hiss, squelch) | 0.98 s | no |
| `radio_harbor_1` | Zombies (1.33.0): Harborlight Pier radio log 1, Angus Reid: the generator, then light the lamp (old recording) | 20.81 s | no |
| `radio_harbor_2` | Zombies (1.33.0): Harborlight Pier radio log 2, Mae Calloway: the carousel, the foghorn and the shooting gallery (old recording) | 21.38 s | no |
| `radio_harbor_3` | Zombies (1.33.0): Harborlight Pier radio log 3, Angus Reid: the Diver's anchor and the fog (old recording) | 22.29 s | no |
| `radio_harbor_4` | Zombies (1.33.0): Harborlight Pier radio log 4, Mae Calloway: three prisms, the lens, hold the tug's radio (old recording) | 17.07 s | no |
| `radio_manor_1` | Zombies (1.33.0): Blackhollow Manor radio log 1, Edmund Blackhollow on the bell and the three lanterns (old recording) | 22.05 s | no |
| `radio_manor_2` | Zombies (1.33.0): Blackhollow Manor radio log 2, Agnes the housekeeper on the breaker and the Gravekeeper (old recording) | 19.94 s | no |
| `radio_manor_3` | Zombies (1.33.0): Blackhollow Manor radio log 3, Edmund on the Soul Lanterns and the hidden forge (old recording) | 20.08 s | no |
| `radio_manor_4` | Zombies (1.33.0): Blackhollow Manor radio log 4, Edmund's last words: ring the three handbells (old recording) | 19.85 s | no |
| `radio_metro_1` | Zombies (1.33.0): Station 9 Metro radio log 1, Ray Dunn: two breakers, then the lockdown (old recording) | 23.34 s | no |
| `radio_metro_2` | Zombies (1.33.0): Station 9 Metro radio log 2, Lena Kowal: the shuttle and the freight lift (old recording) | 19.00 s | no |
| `radio_metro_3` | Zombies (1.33.0): Station 9 Metro radio log 3, Ray Dunn: the Hazmat suit and its visor (old recording) | 19.33 s | no |
| `radio_metro_4` | Zombies (1.33.0): Station 9 Metro radio log 4, Lena Kowal: three fuses, two switches, hold the Turbine Hall (old recording) | 19.98 s | no |
| `radio_on` | Zombies (1.33.0): a radio log switched on | 1.20 s | no |
| `rail_arc` | Zombies (1.33.0), Metro: the third rail trap arcing | 4.00 s | no |
| `rain_loop` | Rain weather ambience | 2.00 s | **yes** |
| `ray_charge` | Ray gun: it charges up again (rising hum) | 0.90 s | no |
| `ray_hit` | The ray gun's light bursts where it hits | 0.90 s | no |
| `raygun` | Ray gun shot (1950s science fiction zap) | 0.70 s | no |
| `raygun_distant` | Ray gun far away (low, through walls) | 0.95 s | no |
| `reload` | AK-47 reload (magazine out/in, bolt) | 1.80 s | no |
| `replay` | The play of the round starts (tape rewinds, then a punchy hit) | 1.60 s | no |
| `rifle_bolt` | Last Stand rifle: the bolt worked after a shot (up, back, home, down) | 0.95 s | no |
| `rocket_boost` | Score streaks (1.34.0): the Sky Rocket boosts | 2.92 s | no |
| `rocket_launch` | Score streaks (1.34.0): the Sky Rocket fires (heard on the steering screen) | 4.44 s | no |
| `rocket_loop` | Score streaks (1.34.0): the Sky Rocket's motor while it dives | 7.00 s | **yes** |
| `rocket_wind_loop` | Score streaks (1.35.0): the wind and motor roar on the Sky Rocket's camera | 10.00 s | **yes** |
| `sale_loop` | Zombies (1.33.0): Clearance sale (Fire Sale) tune played from the crate spots | 18.46 s | **yes** |
| `scan` | Hunter scanner ping | 0.22 s | no |
| `scope` | Sniper scope in/out click | 0.04 s | no |
| `scrape` | Prop dragging/scraping footstep | 0.14 s | no |
| `scrape_soft` | Prop shuffling over grass or carpet | 0.16 s | no |
| `sensor_beep` | A motion sensor notices a prop (two quick electronic chirps) | 0.45 s | no |
| `sensor_place` | A motion sensor is stuck to a surface (small plastic puck, adhesive pat, switch click) | 0.35 s | no |
| `sentry_deploy` | Score streaks (1.34.0): a Sentry Gun unfolds and locks | 5.18 s | no |
| `sentry_fire` | Score streaks (1.34.0): one shot of a Sentry Gun | 0.26 s | no |
| `sentry_hum_loop` | Score streaks (1.34.0): a Sentry Gun idling (hum, servos) | 7.00 s | **yes** |
| `shell_in` | One shell pushed into the shotgun | 0.40 s | no |
| `shield_break` | Score streaks (1.35.0): the Shield Drone is shot down (shield shatters) | 3.80 s | no |
| `shield_hit` | Score streaks (1.35.0): the Shield Drone's shield takes a hit (energy zap) | 0.90 s | no |
| `shield_loop` | Score streaks (1.35.0): the Shield Drone humming at its owner's shoulder | 10.00 s | **yes** |
| `shot` | Generic gunshot (legacy, not played by any code) | 0.12 s | no |
| `shot_rack` | Automatic shotgun: handle pulled back and let go | 0.45 s | no |
| `shotgun` | Shotgun blast | 0.25 s | no |
| `shotgun_distant` | Shotgun blast heard from far away | 1.00 s | no |
| `shutter` | Warehouse: the loading bay's roller shutter going up or down (1.32.0) | 3.70 s | no |
| `shuttle` | Zombies (1.33.0), Metro: the maintenance shuttle's horn and run along the track | 4.47 s | no |
| `slide` | Pistol slide snapping forward | 0.26 s | no |
| `slide_boom` | Ginger Boom: a slide into the dead goes off (deep purple blast) | 2.00 s | no |
| `smg` | SMG shot (13 a second) | 0.27 s | no |
| `smg_distant` | SMG shot far away (low, through walls) | 0.95 s | no |
| `smg_rack` | SMG handle pulled back and let go | 0.26 s | no |
| `smoke_hiss_loop` | Score streaks (1.35.0): a Smoke Screen canister hissing on the ground | 10.00 s | **yes** |
| `smoke_pop` | A smoke grenade pops and hisses (1.32.0) | 2.95 s | no |
| `smoke_shell` | Score streaks (1.35.0): a Smoke Screen canister lands and bursts open | 4.25 s | no |
| `sniper` | Last Stand sniper crack | 0.35 s | no |
| `sniper_distant` | Rifle shot heard from far away (sharp crack, long echo) | 1.30 s | no |
| `snow_loop` | Snow weather ambience (cold steady wind) | 2.00 s | **yes** |
| `song_harbor` | Zombies (1.33.0): Harborlight Pier song, "Drown the Light" (find the 3 ship bells) | 110.00 s | no |
| `song_manor` | Zombies (1.33.0): Blackhollow Manor song, "Lantern Light" (find the 3 gramophones) | 110.00 s | no |
| `song_metro` | Zombies (1.33.0): Station 9 Metro song, "Last Train Out" (find the 3 payphones) | 110.00 s | no |
| `special_harbor_loop` | Zombies (1.33.0): special round music on Harborlight Pier (siren fog) | 24.50 s | **yes** |
| `special_manor_loop` | Zombies (1.33.0): special round music on Blackhollow Manor (frantic strings) | 35.40 s | **yes** |
| `special_metro_loop` | Zombies (1.33.0): special round music on Station 9 Metro (electric) | 28.73 s | **yes** |
| `stall_hit` | Zombies (1.33.0), Harbor: a tin duck knocked down at the shooting gallery | 0.45 s | no |
| `steam` | Zombies (1.33.0), Metro: the steam vent trap bursts open | 3.37 s | no |
| `step` | Hunter footstep | 0.07 s | no |
| `step_carpet` | Hunter footstep on carpet or a rug (soft) | 0.10 s | no |
| `step_grass` | Hunter footstep on grass or dirt | 0.12 s | no |
| `step_metal` | Hunter footstep on metal (decks, plates, racks) | 0.14 s | no |
| `step_tile` | Hunter footstep on tile, vinyl or a hard painted floor | 0.09 s | no |
| `step_wood` | Hunter footstep on a wooden floor | 0.10 s | no |
| `sting_boom` | Last line of the Ginger Boom song | 5.00 s | no |
| `sting_cola` | Last line of the Quick Cola song | 5.00 s | no |
| `sting_fizz` | Last line of the Runner's Fizz song | 5.00 s | no |
| `sting_juice` | Last line of the Buddy Juice song | 5.00 s | no |
| `sting_shot` | Last line of the Double Shot song | 5.00 s | no |
| `sting_static` | Last line of the Static Soda song (after buying one) | 4.50 s | no |
| `sting_tea` | Last line of the Tough Tea song (after buying one) | 5.00 s | no |
| `sting_tonic` | Last line of the Third Hand Tonic song (after buying one) | 4.54 s | no |
| `streak_blast` | Score streaks (1.34.0): a Sky Rocket, Seeker Drone or mortar shell goes off | 6.38 s | no |
| `streak_pop` | Score streaks (1.34.0): a drone or sentry shot to pieces (electric pop, sparks) | 3.40 s | no |
| `streak_ready` | Score streaks (1.34.0): a streak is earned (rising three-note chime) | 1.15 s | no |
| `sweep_ping` | Score streaks (1.34.0): a Recon Sweep shows the enemy on the map (radar blip) | 1.25 s | no |
| `tablet_beep` | Score streaks (1.34.0): the field tablet takes a call-in or a mortar mark (two soft beeps) | 0.56 s | no |
| `taunt` | Taunt alias for taunt0 (kept for compatibility) | 0.55 s | no |
| `taunt0` | Taunt 1: happy jingle | 0.55 s | no |
| `taunt1` | Taunt 2: cartoon boing | 0.45 s | no |
| `taunt10` | Taunt 11 (locker, 1.32.0): kazoo ta-da | 0.95 s | no |
| `taunt11` | Taunt 12 (locker, 1.32.0): slide whistle | 0.87 s | no |
| `taunt12` | Taunt 13 (locker, 1.32.0): screaming goat | 1.30 s | no |
| `taunt13` | Taunt 14 (locker, 1.32.0): gong | 1.45 s | no |
| `taunt14` | Taunt 15 (locker, 1.32.0): grumpy cat | 1.00 s | no |
| `taunt15` | Taunt 16 (locker, 1.32.0): banjo lick | 0.62 s | no |
| `taunt2` | Taunt 3: duck quack | 0.46 s | no |
| `taunt3` | Taunt 4: air horn | 0.70 s | no |
| `taunt4` | Taunt 5: wolf whistle | 0.70 s | no |
| `taunt5` | Taunt 6: ba-dum-tss | 0.77 s | no |
| `taunt6` | Taunt 7 (locker): rubber chicken screams | 0.80 s | no |
| `taunt7` | Taunt 8 (locker): cuckoo clock | 1.50 s | no |
| `taunt8` | Taunt 9 (locker): sad trombone | 1.90 s | no |
| `taunt9` | Taunt 10 (locker): evil laugh | 1.60 s | no |
| `tick` | Tick for each of the last 10 seconds | 0.05 s | no |
| `tide` | Zombies (1.33.0): Tidebreaker Cannon blast (sea water whoomp) | 1.80 s | no |
| `tide_distant` | Zombies (1.33.0): Tidebreaker Cannon far away | 1.60 s | no |
| `tide_hit` | Zombies (1.33.0): the Tidebreaker's wave hits | 1.50 s | no |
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
| `turn_step` | Careful mode: the prop turns one step (light thing set down) | 0.11 s | no |
| `ui_card` | Scoreboard/recap/results card slides onto the table | 0.27 s | no |
| `ui_click` | Menu or button click (tap on a cardboard tag) | 0.12 s | no |
| `ui_close` | Settings/help card closes (cardboard laid down) | 0.35 s | no |
| `ui_hover` | Pointer moves onto a menu button (paper brush) | 0.14 s | no |
| `ui_open` | Settings/help card opens (masking tape rip) | 0.44 s | no |
| `ui_tab` | Settings tab change (paper flick) | 0.25 s | no |
| `upgrade` | Workbench improving a gun (before the forge, 1.31.0) | 3.67 s | no |
| `vo_alone` | Announcer: "You alone are left. Do try to make it interesting." | 3.72 s | no |
| `vo_attackers` | Announcer: "Attackers win the round." | 1.55 s | no |
| `vo_blue_wins` | Announcer: "Blue takes it!" | 1.04 s | no |
| `vo_bomb_attack` | Announcer, a Bomb round starts on the attacking side: "Attackers... plant the bomb!" (1.32.0) | 3.07 s | no |
| `vo_bomb_defend` | Announcer, on the defending side: "Defenders... hold A and B!" (1.32.0) | 3.24 s | no |
| `vo_boom` | Announcer: "Boom!" | 0.82 s | no |
| `vo_champion` | Announcer, Party Mix ends: "And your party champion is..." (1.32.0) | 2.09 s | no |
| `vo_contested` | Announcer: "Contested!" | 0.77 s | no |
| `vo_defenders` | Announcer: "Defenders win the round." | 1.54 s | no |
| `vo_defused` | Announcer: "The bomb is dead. Shame." | 2.17 s | no |
| `vo_draw` | Announcer: "A draw. How very dull." | 2.64 s | no |
| `vo_escaped` | Announcer, Zombies: the squad got out: "You made it out!" (1.32.0) | 1.19 s | no |
| `vo_exfil` | Announcer, Zombies: "Exfil is open. Get to the pickup!" (1.32.0) | 2.15 s | no |
| `vo_ffa` | Announcer: "No friends in here. Everyone for themselves!" | 3.11 s | no |
| `vo_frenzy` | Announcer, Zombies: "Frenzy wave! Here they come!" (1.32.0) | 1.83 s | no |
| `vo_hide` | Announcer, hiding starts: "Props... go hide!" | 2.90 s | no |
| `vo_hunt` | Announcer, hunters released: "The hunt is on!" | 2.50 s | no |
| `vo_hunters_win` | Announcer: "Hunters win!" | 2.90 s | no |
| `vo_laststand` | Announcer: "Last stand!" | 3.50 s | no |
| `vo_moved` | Announcer: "The room has moved. Run!" | 1.53 s | no |
| `vo_nearly` | Announcer: "Nearly there. Finish it." | 1.67 s | no |
| `vo_one_minute` | Announcer: "One minute left!" | 2.10 s | no |
| `vo_party` | Announcer, Party Mix: "Party mix! Next game coming up!" (1.32.0) | 2.32 s | no |
| `vo_planted` | Announcer: "The bomb is down. Tick, tock." | 3.02 s | no |
| `vo_power` | Announcer, Zombies: "Power's on!" (1.32.0) | 0.97 s | no |
| `vo_props_win` | Announcer: "Props win!" | 2.80 s | no |
| `vo_red_wins` | Announcer: "Red takes it!" | 1.13 s | no |
| `vo_room` | Announcer, Hold the Room starts: "Hold the room!" (1.32.0) | 0.83 s | no |
| `vo_st_dogs` | Announcer (1.35.0), own Guard Dogs: "Guard dogs released. Sic 'em." | 2.43 s | no |
| `vo_st_dogs_foe` | Announcer (1.35.0), enemy Guard Dogs: "Enemy dogs loose! Watch your back!" | 2.04 s | no |
| `vo_st_drone` | Announcer (1.34.0), own Seeker Drone: "Seeker drone away." | 2.05 s | no |
| `vo_st_drone_foe` | Announcer (1.34.0), enemy Seeker Drone: "Enemy drone! Keep moving!" | 1.75 s | no |
| `vo_st_drop` | Announcer (1.34.0), own Supply Drop: "Supply drop inbound." | 1.53 s | no |
| `vo_st_drop_foe` | Announcer (1.34.0), enemy Supply Drop: "Enemy supply drop spotted." | 1.64 s | no |
| `vo_st_emp` | Announcer (1.35.0), own EMP: "EMP charging... Lights out." | 2.91 s | no |
| `vo_st_emp_foe` | Announcer (1.35.0), enemy EMP: "EMP! Our systems are down!" | 2.13 s | no |
| `vo_st_gunrun` | Announcer (1.35.0), own Gun Run: "Gun run inbound. Mark the line." | 2.42 s | no |
| `vo_st_gunrun_foe` | Announcer (1.35.0), enemy Gun Run: "Enemy gun run! Get indoors!" | 2.07 s | no |
| `vo_st_jam` | Announcer (1.34.0), own Jammer: "Jammer up. They're flying blind." | 2.85 s | no |
| `vo_st_jam_foe` | Announcer (1.34.0), enemy Jammer: "Our map is jammed!" | 1.54 s | no |
| `vo_st_mortar` | Announcer (1.34.0), own Mortar Strike: "Mortars standing by. Mark the targets." | 2.68 s | no |
| `vo_st_mortar_foe` | Announcer (1.34.0), enemy Mortar Strike: "Enemy mortars incoming!" | 1.65 s | no |
| `vo_st_rocket` | Announcer (1.34.0), own Sky Rocket: "Sky rocket ready. Take the stick." | 2.34 s | no |
| `vo_st_rocket_foe` | Announcer (1.34.0), enemy Sky Rocket: "Incoming sky rocket! Take cover!" | 2.24 s | no |
| `vo_st_sentry` | Announcer (1.34.0), own Sentry Gun: "Sentry gun deployed." | 1.42 s | no |
| `vo_st_sentry_foe` | Announcer (1.34.0), enemy Sentry Gun: "Enemy sentry gun up." | 1.41 s | no |
| `vo_st_shield` | Announcer (1.35.0), own Shield Drone: "Shield drone online. It's got your back." | 2.83 s | no |
| `vo_st_shield_foe` | Announcer (1.35.0), enemy Shield Drone: "Enemy shield drone spotted." | 1.67 s | no |
| `vo_st_smoke` | Announcer (1.35.0), own Smoke Screen: "Smoke screen deployed." | 1.54 s | no |
| `vo_st_smoke_foe` | Announcer (1.35.0), enemy Smoke Screen: "Enemy smoke on the field." | 1.43 s | no |
| `vo_st_sweep` | Announcer (1.34.0), own Recon Sweep: "Recon sweep online." | 1.64 s | no |
| `vo_st_sweep_foe` | Announcer (1.34.0), enemy Recon Sweep: "Enemy recon sweep overhead." | 1.79 s | no |
| `vo_switch` | Announcer: "Switch sides!" | 0.93 s | no |
| `vo_tdm` | Announcer: "Two teams. One room full of bullets. Begin!" | 3.90 s | no |
| `vo_thirty` | Announcer: "Thirty seconds!" | 2.20 s | no |
| `vo_z_alive` | Announcer, wave survived: "Still alive? Remarkable." | 2.12 s | no |
| `vo_z_ammo` | Announcer, power-up: "Full pockets!" | 1.33 s | no |
| `vo_z_boss` | Announcer: "Something big is coming." | 2.48 s | no |
| `vo_z_down` | Announcer: "One of you is down!" | 1.47 s | no |
| `vo_z_fix` | Announcer, power-up: "Good as new!" | 1.10 s | no |
| `vo_z_kill` | Announcer, power-up: "One shot, one corpse!" | 1.91 s | no |
| `vo_z_nuke` | Announcer, power-up: "Lights out!" | 1.04 s | no |
| `vo_z_over` | Announcer: "And then, there was silence." | 2.45 s | no |
| `vo_z_points` | Announcer, power-up: "Double pay!" | 1.22 s | no |
| `vo_z_start` | Announcer: "They are waking up. Stay together." | 2.68 s | no |
| `vo_z_wave` | Announcer, a new wave: "Here they come." / "Another wave. Another helping." | 1.16 s | no |
| `vo_zz_ammo` | Zombies announcer (1.33.0), power-up: "Full ammo!" | 4.10 s | no |
| `vo_zz_boards` | Zombies announcer (1.33.0), power-up, every window boarded: "Boarded up!" | 2.96 s | no |
| `vo_zz_boss` | Zombies announcer (1.33.0), a boss comes: "Something wicked... comes this way." | 5.40 s | no |
| `vo_zz_boss_dead` | Zombies announcer (1.33.0), a boss dies: "It falls." | 3.24 s | no |
| `vo_zz_boss_harbor` | Zombies announcer (1.33.0), Harborlight Pier's boss comes: "The Diver... rises." | 4.50 s | no |
| `vo_zz_boss_manor` | Zombies announcer (1.33.0), Blackhollow Manor's boss comes: "The Gravekeeper... walks." | 4.80 s | no |
| `vo_zz_boss_metro` | Zombies announcer (1.33.0), Station 9 Metro's boss comes: "The Juggernaut... is loose." | 4.70 s | no |
| `vo_zz_down` | Zombies announcer (1.33.0), a player is down: "One of you... has fallen." | 4.40 s | no |
| `vo_zz_escaped` | Zombies announcer (1.33.0), exfil made: "You live... for now." | 4.50 s | no |
| `vo_zz_exfil` | Zombies announcer (1.33.0), exfil can be called: "Your way out is ready. Leave... if you can." | 6.50 s | no |
| `vo_zz_exfil_fail` | Zombies announcer (1.33.0), exfil failed: "Nobody leaves." | 3.77 s | no |
| `vo_zz_exfil_go` | Zombies announcer (1.33.0), exfil called: "Run." | 2.71 s | no |
| `vo_zz_fix` | Zombies announcer (1.33.0), power-up: "All well again!" | 3.37 s | no |
| `vo_zz_forge` | Zombies announcer (1.33.0), the Gun Forge wakes: "The forge... awakens." | 4.60 s | no |
| `vo_zz_kill` | Zombies announcer (1.33.0), power-up: "One shot kills!" | 4.10 s | no |
| `vo_zz_lock` | Zombies announcer (1.33.0), a boss locked a machine: "Pay... or go without." | 4.40 s | no |
| `vo_zz_nuke` | Zombies announcer (1.33.0), power-up: "Boom!" | 2.86 s | no |
| `vo_zz_over` | Zombies announcer (1.33.0), the game is lost: "Game over." | 3.43 s | no |
| `vo_zz_points` | Zombies announcer (1.33.0), power-up: "Double points!" | 3.41 s | no |
| `vo_zz_power` | Zombies announcer (1.33.0), the power is turned on: "The power... returns." | 4.50 s | no |
| `vo_zz_quest` | Zombies announcer (1.33.0), the map's main quest is done: "Well done... take everything." | 4.80 s | no |
| `vo_zz_sale` | Zombies announcer (1.33.0), power-up, the crate everywhere and cheap: "Clearance sale!" | 3.28 s | no |
| `vo_zz_special_harbor` | Zombies announcer (1.33.0), Harborlight Pier's special round: "The fog... has teeth." | 4.90 s | no |
| `vo_zz_special_manor` | Zombies announcer (1.33.0), Blackhollow Manor's special round: "The crypt... opens." | 4.60 s | no |
| `vo_zz_special_metro` | Zombies announcer (1.33.0), Station 9 Metro's special round: "The line... is live." | 4.70 s | no |
| `vo_zz_start` | Zombies announcer (1.33.0), a game starts: "They are coming... stay together." | 5.00 s | no |
| `vo_zz_tip` | Zombies announcer (1.33.0), power-up, points for everyone: "Tip jar!" | 2.93 s | no |
| `vote` | Map vote cast (rubber stamp on a card) | 0.15 s | no |
| `wave_end` | Zombies: the wave was survived | 4.20 s | no |
| `wave_start` | Zombies: a new wave begins | 4.60 s | no |
| `weapon_switch` | Hunter swaps weapon (sling rattle, gun handling clack) | 0.30 s | no |
| `wheel_cases` | Magnum: six empty cases fall out | 0.90 s | no |
| `wheel_close` | Magnum: the cylinder snaps shut | 0.30 s | no |
| `wheel_load` | Magnum: six rounds go in at once | 0.40 s | no |
| `wheel_open` | Magnum: the cylinder swings out | 0.30 s | no |
| `whistle` | A hunter blows a whistle: the nearest prop has to answer (referee pea whistle, one sharp blow) | 0.80 s | no |
| `win` | Round/match win jingle | 0.60 s | no |
| `wreck_blast` | Score streaks (1.35.0): a streak machine is shot down and blows up (pop, blast, metal scattering) | 4.00 s | no |
| `xp_tick` | Experience earned in the middle of a round (soft crystal ding with a sparkle) | 0.48 s | no |
| `z_armour` | Zombies (1.33.0): a boss's armour breaks off | 2.35 s | no |
| `z_claw` | Zombie claws swing through the air | 0.36 s | no |
| `z_die` | Zombie dying | 3.17 s | no |
| `z_groan` | Zombie wandering: groans and moans | 3.80 s | no |
| `z_limb` | Zombies (1.33.0): an arm or the legs blown off a zombie | 1.10 s | no |
| `z_roar` | The brute roars when it arrives | 4.78 s | no |
| `z_scream` | Runner screaming as it starts to sprint | 2.85 s | no |
| `z_snarl` | Zombie attacking | 1.72 s | no |
| `z_stomp` | The brute's footsteps | 1.40 s | no |
| `zap_reload` | Zombies (1.33.0): Static Soda's shock when an empty gun is reloaded | 1.22 s | no |
| `zipline` | Zombies (1.33.0), Harbor: the pulley lift running along its cable | 3.95 s | no |
| `zombies_loop` | Music of Zombies while a wave is on | 50.00 s | **yes** |
| `zombies_over` | Zombies (1.33.0): music box sting when the game is lost | 12.00 s | no |
| `zz_breath_loop` | Zombies, Classic (1.35.1): heavy, ragged breathing when health is low | 12.54 s | **yes** |

Notes:
- `taunt` is a compatibility alias of `taunt0`; `taunt0` .. `taunt5` are the six taunt keys.
- `shot` is a legacy generic gunshot that no code plays at the moment; it is kept so an
  old override still loads.
- Music loops follow the Esc > Audio > Music volume slider; ambient/UI sounds are mixed
  through the game and are not affected by that slider.
