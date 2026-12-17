class_name Sfx
extends RefCounted
## Sound effects and music. Every name is a "sound slot" that the owner can replace with a file:
## `assets/sfx/<name>.ogg` (or .wav / .mp3), or variations `<name>_1.ogg`, `<name>_2.ogg`, ...
## (one is picked at random). Without a file the sound is synthesized at runtime, so the game
## always has audio. Music loops (`<name>_loop`) loop imported/loaded files automatically.
## The ElevenLabs checklist lives in assets/sfx/README.md; tools/sfx_list.gd prints and checks it.

const RATE := 22050
const SFX_DIR := "res://assets/sfx"
const FILE_EXTS := ["ogg", "wav", "mp3"] # lookup order for the plain <name>.<ext> file
const MAX_VARIATIONS := 8 # probe <name>_1 .. <name>_8

## Every sound the game can play: name -> [what it is for, rough length in seconds, loops].
## tools/sfx_list.gd --check fails when a sound is played in the code but missing here, and
## --write-readme regenerates assets/sfx/README.md from this table.
const CATALOG := {
	# guns / explosions
	"ak": ["AK-47 shot (each hunter bullet)", 0.11, false],
	"shotgun": ["Shotgun blast", 0.25, false],
	"sniper": ["Last Stand sniper crack", 0.35, false],
	"shot": ["Generic gunshot (legacy, not played by any code)", 0.12, false],
	"grenade": ["Grenade explosion", 0.70, false],
	# hit / kill feedback
	"hit": ["Bullet or pellet hit confirm", 0.07, false],
	"kill": ["Hunter kill confirm jingle", 0.21, false],
	"hurt": ["Local player hurt buzz", 0.12, false],
	"die": ["Player death sound (played at the body)", 0.40, false],
	# a disguised prop goes down: what it was made of breaks (with "die"; names = PropFeel.MATERIALS)
	"break_wood": ["Prop breaking: wood (crack, splinters, planks)", 0.75, false],
	"break_cloth": ["Prop breaking: cloth (rip, soft thump)", 0.4, false],
	"break_paper": ["Prop breaking: cardboard or paper (crunch, rip)", 0.45, false],
	"break_glass": ["Prop breaking: glass (shatter, tinkle)", 0.8, false],
	"break_ceramic": ["Prop breaking: clay or ceramic (crack, pieces)", 0.6, false],
	"break_plant": ["Prop breaking: plant or fruit (wet crunch)", 0.55, false],
	"break_plastic": ["Prop breaking: plastic (snap, hollow pieces)", 0.6, false],
	"break_metal": ["Prop breaking: metal (clang, loose parts)", 0.7, false],
	"boost": ["Prop adrenaline speed-burst whoosh", 0.28, false],
	"scan": ["Hunter scanner ping", 0.22, false],
	"scope": ["Sniper scope in/out click", 0.04, false],
	"penalty": ["Hunter shot a fake prop: soft wrong-answer buzz (not the hurt thud)", 0.4, false],
	"weapon_switch": ["Hunter swaps weapon (sling rattle, gun handling clack)", 0.3, false],
	"grenade_pin": ["Grenade pin pulled before the throw (metal ping)", 0.3, false],
	"laststand": ["Last Stand start alarm", 0.66, false],
	"duel_go": ["Last Stand: the head start is over, the fight is on (bolt pushed home, one deep drum)", 1.15, false],
	"radio_call": ["Last Stand: the hunters' radio names the sniper's room (key click, two quick tones in hiss, squelch)", 0.98, false],
	"fuse_loop": ["Taunt fuse: your own cord burns (soft fizz with crackles; only you hear it)", 3.0, true],
	"fuse_out": ["Taunt fuse: put out in time (short falling hiss)", 0.5, false],
	"turn_step": ["Careful mode: the prop turns one step (light thing set down)", 0.11, false],
	"bullet_crack": ["A rifle bullet goes past your head (sharp crack, then the whizz)", 0.42, false],
	"ghost_lamp": ["A ghost makes a lamp flicker (electric buzz, crackle, relay clicks)", 2.6, false],
	"ghost_rattle": ["A ghost rattles a fake prop (loose object shaking on the floor)", 0.9, false],
	"ghost_door": ["A ghost rattles a door (handle and latch shaken hard)", 1.2, false],
	"ghost_knock": ["A ghost knocks on a wall (three hollow knocks)", 0.9, false],
	"level_up": ["A new level: a military rank-up sting (snare roll, a big brass chord, timpani; 1.31.0)", 4.6, false],
	"replay": ["The play of the round starts (tape rewinds, then a punchy hit)", 1.6, false],
	"lured": ["A hunter fell for your thrown voice or haunting (sneaky plucked run up)", 0.8, false],
	"infected": ["Infection mode: a found prop turns into a hunter (sick gurgle, rising sting)", 0.9, false],
	"reload": ["AK-47 reload (magazine out/in, bolt)", 1.8, false],
	"dry": ["Empty gun dry-fire click", 0.1, false],
	"morph": ["Prop disguise change poof", 0.4, false],
	"flashlight": ["Flashlight switch click", 0.05, false],
	# movement
	"step": ["Hunter footstep", 0.07, false],
	"scrape": ["Prop dragging/scraping footstep", 0.14, false],
	"mag_out": ["AK reload: magazine released and pulled out", 0.35, false],
	"mag_in": ["AK reload: magazine pushed in and clicking home", 0.3, false],
	"bolt": ["AK reload: charging handle racked back and released", 0.35, false],
	"pump": ["Shotgun: the slide racked after a shot (back, home)", 0.42, false],
	"rifle_bolt": ["Last Stand rifle: the bolt worked after a shot (up, back, home, down)", 0.95, false],
	"ads": ["Raising a rifle to the shoulder (cloth and gear rustle)", 0.25, false],
	"grenade_bounce": ["Thrown grenade hitting a floor, wall or thing (heavy metal clunk, short)", 0.3, false],
	"topple": ["A shot prop falls over: something hard hits the floor (wood, metal, plastic; one thud with a short clatter)", 0.6, false],
	"topple_soft": ["A shot prop falls over: something soft hits the floor (cushion, cardboard, bag; dull thump)", 0.45, false],
	"whistle": ["A hunter blows a whistle: the nearest prop has to answer (referee pea whistle, one sharp blow)", 0.8, false],
	"sensor_place": ["A motion sensor is stuck to a surface (small plastic puck, adhesive pat, switch click)", 0.35, false],
	"sensor_beep": ["A motion sensor notices a prop (two quick electronic chirps)", 0.45, false],
	"casing": ["Spent brass casing bouncing on the floor", 0.35, false],
	"ak_distant": ["AK-47 shot heard from far away (thin crack and boom)", 0.9, false],
	"shotgun_distant": ["Shotgun blast heard from far away", 1.0, false],
	"sniper_distant": ["Rifle shot heard from far away (sharp crack, long echo)", 1.3, false],
	"gun_tail_indoor": ["Indoor gunshot room slap/reverb tail", 0.6, false],
	"gun_tail_outdoor": ["Outdoor gunshot echo rolling off buildings", 1.2, false],
	"impact_concrete": ["Bullet hitting concrete or plaster", 0.25, false],
	"impact_wood": ["Bullet hitting wood (thunk, splinter)", 0.25, false],
	"impact_metal": ["Bullet hitting metal (ping, ricochet)", 0.35, false],
	"impact_grass": ["Bullet hitting dirt or grass (soft thud)", 0.2, false],
	"impact_tile": ["Bullet hitting ceramic tile", 0.25, false],
	"impact_carpet": ["Bullet hitting carpet or fabric (muffled)", 0.18, false],
	"impact_glass": ["Bullet hitting glass (crack, tinkle)", 0.4, false],
	"impact_water": ["Bullet hitting water (plop, short splash)", 0.35, false],
	"impact_prop": ["Bullet hitting a plastic or cardboard object", 0.22, false],
	"step_grass": ["Hunter footstep on grass or dirt", 0.12, false],
	"step_wood": ["Hunter footstep on a wooden floor", 0.10, false],
	"step_tile": ["Hunter footstep on tile, vinyl or a hard painted floor", 0.09, false],
	"step_carpet": ["Hunter footstep on carpet or a rug (soft)", 0.10, false],
	"step_metal": ["Hunter footstep on metal (decks, plates, racks)", 0.14, false],
	"scrape_soft": ["Prop shuffling over grass or carpet", 0.16, false],
	"land": ["Landing thud after a fall or jump", 0.14, false],
	# taunts (T)
	"taunt": ["Taunt alias for taunt0 (kept for compatibility)", 0.55, false],
	"taunt0": ["Taunt 1: happy jingle", 0.55, false],
	"taunt1": ["Taunt 2: cartoon boing", 0.45, false],
	"taunt2": ["Taunt 3: duck quack", 0.46, false],
	"taunt3": ["Taunt 4: air horn", 0.70, false],
	"taunt4": ["Taunt 5: wolf whistle", 0.70, false],
	"taunt5": ["Taunt 6: ba-dum-tss", 0.77, false],
	"taunt6": ["Taunt 7 (locker): rubber chicken screams", 0.8, false],
	"taunt7": ["Taunt 8 (locker): cuckoo clock", 1.5, false],
	"taunt8": ["Taunt 9 (locker): sad trombone", 1.9, false],
	"taunt9": ["Taunt 10 (locker): evil laugh", 1.6, false],
	"taunt10": ["Taunt 11 (locker, 1.32.0): kazoo ta-da", 0.95, false],
	"taunt11": ["Taunt 12 (locker, 1.32.0): slide whistle", 0.87, false],
	"taunt12": ["Taunt 13 (locker, 1.32.0): screaming goat", 1.30, false],
	"taunt13": ["Taunt 14 (locker, 1.32.0): gong", 1.45, false],
	"taunt14": ["Taunt 15 (locker, 1.32.0): grumpy cat", 1.00, false],
	"taunt15": ["Taunt 16 (locker, 1.32.0): banjo lick", 0.62, false],
	# UI / round flow
	"ui_click": ["Menu or button click (tap on a cardboard tag)", 0.12, false],
	"ui_hover": ["Pointer moves onto a menu button (paper brush)", 0.14, false],
	"ui_open": ["Settings/help card opens (masking tape rip)", 0.44, false],
	"ui_close": ["Settings/help card closes (cardboard laid down)", 0.35, false],
	"ui_tab": ["Settings tab change (paper flick)", 0.25, false],
	"ui_card": ["Scoreboard/recap/results card slides onto the table", 0.27, false],
	"vote": ["Map vote cast (rubber stamp on a card)", 0.15, false],
	"timer": ["Round timer warning beep (60 s and 30 s)", 0.14, false],
	"tick": ["Tick for each of the last 10 seconds", 0.05, false],
	"horn": ["Hunt start horn", 0.50, false],
	"win": ["Round/match win jingle", 0.60, false],
	"lose": ["Round/match loss jingle", 0.76, false],
	# announcer voice lines (Esc > Audio > Announcer voice turns them off)
	# one character, three different lines each (_1 short and plain, _2 and _3 with a joke)
	"vo_hide": ["Announcer, hiding starts: \"Props... go hide!\"", 2.9, false],
	"vo_hunt": ["Announcer, hunters released: \"The hunt is on!\"", 2.5, false],
	"vo_laststand": ["Announcer: \"Last stand!\"", 3.5, false],
	"vo_hunters_win": ["Announcer: \"Hunters win!\"", 2.9, false],
	"vo_props_win": ["Announcer: \"Props win!\"", 2.8, false],
	"vo_one_minute": ["Announcer: \"One minute left!\"", 2.1, false],
	"vo_thirty": ["Announcer: \"Thirty seconds!\"", 2.2, false],
	# the voice of a map (Esc > Audio > Map announcements). _1 to _7 are fixed lines: MapSounds.LINES holds their words
	"pa_0": ["Warehouse tannoy (a bored worker, seven lines)", 8.8, false],
	"pa_1": ["Office front desk (calm, pleasant, seven lines)", 8.1, false],
	"pa_2": ["House smart speaker (polite, deadpan, seven lines)", 6.1, false],
	"pa_3": ["Supermarket store announcement (very cheerful, seven lines)", 8.2, false],
	"pa_4": ["Park keeper on a megaphone (weary, kind, seven lines)", 7.3, false],
	"pa_5": ["Head teacher on the school loudspeaker (dry, seven lines)", 8.8, false],
	# things on the walls that a shot sets off (MapSounds.shot)
	"toy_bell": ["Shot: brass bell struck once", 2.0, false],
	"toy_gong": ["Shot: bronze gong struck once", 3.2, false],
	"toy_alarm": ["Shot: fire alarm bell rattles", 1.7, false],
	"toy_fish": ["Shot: singing fish plaque flaps and dies", 2.1, false],
	"toy_cuckoo": ["Shot: cuckoo clock falls apart (spring, gears)", 1.5, false],
	"toy_chime": ["Shot: wind chimes knocked", 2.2, false],
	"toy_phone": ["Shot: wall telephone rings and rattles", 1.2, false],
	"toy_horn": ["Shot: tannoy horn hit (clank, feedback)", 0.8, false],
	# quiet hums of single rooms (FlavorLists "hums")
	"hum_fridge_loop": ["Cold aisle: fridges humming", 7.2, true],
	"hum_server_loop": ["Server room: fans", 7.2, true],
	"hum_water_loop": ["Water lapping and trickling (pond)", 9.2, true],
	"hum_boiler_loop": ["Boiler and warm pipes", 9.2, true],
	"hum_vent_loop": ["Kitchen extractor fan", 7.2, true],
	"hum_clock_loop": ["Wall clock ticking, one tick a second", 6.0, true],
	# the FPS modes (1.30.0): guns
	"pistol": ["Pistol shot", 0.42, false],
	"pistol_distant": ["Pistol shot far away (low, through walls)", 0.95, false],
	"smg": ["SMG shot (13 a second)", 0.27, false],
	"smg_distant": ["SMG shot far away (low, through walls)", 0.95, false],
	"shell_in": ["One shell pushed into the shotgun", 0.4, false],
	"slide": ["Pistol slide snapping forward", 0.26, false],
	"smg_rack": ["SMG handle pulled back and let go", 0.26, false],
	"headshot": ["Your bullet hit a head (short bright ping)", 0.3, false],
	"headshot_kill": ["Your bullet killed with a headshot", 1.16, false],
	"flesh": ["A bullet hits a body close by (wet thump)", 0.38, false],
	# six more guns (1.31.0)
	"carbine": ["Carbine shot (11 a second, light and sharp)", 0.40, false],
	"marksman": ["Marksman rifle shot (heavy, dry)", 0.80, false],
	"lmg": ["Machine gun shot (10 a second, deep, belt rattling)", 0.45, false],
	"magnum": ["Magnum revolver shot (huge)", 0.95, false],
	"autoshot": ["Automatic shotgun shot (4 a second)", 0.60, false],
	"raygun": ["Ray gun shot (1950s science fiction zap)", 0.70, false],
	"carbine_distant": ["Carbine shot far away (low, through walls)", 0.95, false],
	"marksman_distant": ["Marksman rifle shot far away (low, through walls)", 1.3, false],
	"lmg_distant": ["Machine gun shot far away (low, through walls)", 0.95, false],
	"magnum_distant": ["Magnum shot far away (low, through walls)", 1.2, false],
	"autoshot_distant": ["Automatic shotgun far away (low, through walls)", 1.0, false],
	"raygun_distant": ["Ray gun far away (low, through walls)", 0.95, false],
	"coil": ["Zombies (1.33.0): Stormcaller Coil shot (thunder crack, tesla crackle)", 1.90, false],
	"coil_distant": ["Zombies (1.33.0): Stormcaller Coil far away", 1.80, false],
	"coil_hit": ["Zombies (1.33.0): the Coil's lightning strikes one of them", 1.25, false],
	"cryo": ["Zombies (1.33.0): Cryo-Blaster pulse (icy hiss, frost shimmer)", 0.63, false],
	"cryo_distant": ["Zombies (1.33.0): Cryo-Blaster far away", 0.78, false],
	"frost_hit": ["Zombies (1.33.0): one of them freezes over (Cryo-Blaster)", 1.25, false],
	"frost_shatter": ["Zombies (1.33.0): a frozen one breaks like glass", 2.40, false],
	"tide": ["Zombies (1.33.0): Tidebreaker Cannon blast (sea water whoomp)", 1.80, false],
	"tide_distant": ["Zombies (1.33.0): Tidebreaker Cannon far away", 1.60, false],
	"tide_hit": ["Zombies (1.33.0): the Tidebreaker's wave hits", 1.50, false],
	"ray_hit": ["The ray gun's light bursts where it hits", 0.90, false],
	"bolt_catch": ["Carbine: a slap on the catch, the bolt flies home", 0.30, false],
	"dmr_rack": ["Marksman rifle: heavy handle pulled back and let go", 0.45, false],
	"box_out": ["Machine gun: the ammunition box comes off, belt rattles", 0.70, false],
	"box_in": ["Machine gun: a full box clicks on, belt laid in", 0.80, false],
	"lmg_rack": ["Machine gun: handle pulled back and pushed home", 0.50, false],
	"wheel_open": ["Magnum: the cylinder swings out", 0.30, false],
	"wheel_cases": ["Magnum: six empty cases fall out", 0.90, false],
	"wheel_load": ["Magnum: six rounds go in at once", 0.40, false],
	"wheel_close": ["Magnum: the cylinder snaps shut", 0.30, false],
	"drum_out": ["Automatic shotgun: the drum comes off", 0.45, false],
	"drum_in": ["Automatic shotgun: a full drum locks in", 0.50, false],
	"shot_rack": ["Automatic shotgun: handle pulled back and let go", 0.45, false],
	"cell_out": ["Ray gun: the glass cell comes out, power runs down", 0.60, false],
	"cell_in": ["Ray gun: a new cell twists in", 0.45, false],
	"ray_charge": ["Ray gun: it charges up again (rising hum)", 0.90, false],
	# six guns more for the custom classes (1.31.0)
	"bullpup": ["Bullpup rifle shot (13 a second, tight and punchy)", 0.60, false],
	"battle": ["Battle rifle shot (heavy, 7 a second)", 0.90, false],
	"pdw": ["PDW shot (16 a second, light and snappy)", 0.42, false],
	"double": ["Double barrel shot (deep boom)", 1.15, false],
	"mpistol": ["Machine pistol shot (17 a second, sharp crack)", 0.42, false],
	"cannon": ["Hand cannon shot (huge, ringing)", 1.05, false],
	"bullpup_distant": ["Bullpup rifle far away (low, through walls)", 1.0, false],
	"battle_distant": ["Battle rifle far away (low, through walls)", 1.0, false],
	"pdw_distant": ["PDW far away (low, through walls)", 1.0, false],
	"double_distant": ["Double barrel far away (low, through walls)", 1.3, false],
	"mpistol_distant": ["Machine pistol far away (low, through walls)", 1.0, false],
	"cannon_distant": ["Hand cannon far away (low, through walls)", 1.3, false],
	"battle_rack": ["Battle rifle: heavy handle pulled back and slammed home", 0.75, false],
	"cannon_rack": ["Hand cannon: the heavy slide snaps forward", 0.45, false],
	"break_open": ["Double barrel: the lever clicks, it falls open, the empties fly", 1.40, false],
	"break_load": ["Double barrel: two shells go in, it snaps shut", 1.30, false],
	# the FPS modes: the bomb, the moving room
	"bomb_beep": ["The planted bomb beeps (faster and faster)", 0.34, false],
	"keypad": ["One key on the bomb's keypad while it is being armed", 0.18, false],
	"defusing": ["One wire snipped while the bomb is being defused (heard only close by, 1.32.0)", 0.28, false],
	"defuse": ["The bomb is cut dead (snip, power runs down)", 1.36, false],
	"blast": ["The planted bomb goes off", 3.79, false],
	"objective": ["Your team took the room / planted / defused", 1.3, false],
	"objective_moved": ["The room that counts has moved, or the other team scored", 1.3, false],
	# Zombies
	"z_groan": ["Zombie wandering: groans and moans", 3.8, false],
	"z_snarl": ["Zombie attacking", 1.72, false],
	"z_die": ["Zombie dying", 3.17, false],
	"z_scream": ["Runner screaming as it starts to sprint", 2.85, false],
	"z_roar": ["The brute roars when it arrives", 4.78, false],
	"z_claw": ["Zombie claws swing through the air", 0.36, false],
	"z_stomp": ["The brute's footsteps", 1.4, false],
	"planks": ["Barricade planks torn away", 2.72, false],
	"buy": ["Something bought (cash register)", 1.43, false],
	"denied": ["Not enough points", 0.58, false],
	"chest": ["Weapon crate: lid creaks open, music box plays while the guns roll", 4.55, false],
	"drink": ["Drinking a can from the machine", 2.48, false],
	"burp": ["A burp after a drink from a machine, heard by the one who drank (1.33.1, 3 takes)", 0.79, false],
	"upgrade": ["Workbench improving a gun (before the forge, 1.31.0)", 3.67, false],
	"forge_in": ["The forge takes a gun in and hammers it (three blows: 2.0, 2.39, 2.97 s)", 4.56, false],
	"forge_out": ["The forge gives the gun back, glowing", 2.0, false],
	"forge_tune": ["The forge's tune while it works", 6.0, false],
	"hum_forge_loop": ["The forge humming", 7.0, true],
	"forged_zap": ["Crackle with the shots of a gun out of the forge", 0.48, false],
	"xp_tick": ["Experience earned in the middle of a round (soft crystal ding with a sparkle)", 0.48, false],
	"class_pick": ["A class picked for the next life (gear rattle, magazine slapped in, strap pulled)", 0.8, false],
	"buy_open": ["Bomb's buy menu opens (weapon case latches snap open)", 0.6, false],
	"buy_gun": ["A gun bought (cash register, then the rifle taken off the rack and racked)", 1.6, false],
	"buy_gear": ["Vest, helmet, grenade or kit bought (velcro straps, plates shifting)", 0.8, false],
	"buy_denied": ["Can't buy that (two low muted buzzes)", 0.48, false],
	"slide_boom": ["Ginger Boom: a slide into the dead goes off (deep purple blast)", 2.0, false],
	"jingle_tea": ["Song of the Tough Tea machine (sung, plays from the machine now and then)", 25.0, false],
	"jingle_cola": ["Song of the Quick Cola machine", 25.0, false],
	"jingle_fizz": ["Song of the Runner's Fizz machine", 25.0, false],
	"jingle_juice": ["Song of the Buddy Juice machine", 25.0, false],
	"jingle_shot": ["Song of the Double Shot machine", 25.0, false],
	"jingle_boom": ["Song of the Ginger Boom machine", 25.0, false],
	"sting_tea": ["Last line of the Tough Tea song (after buying one)", 5.0, false],
	"sting_cola": ["Last line of the Quick Cola song", 5.0, false],
	"sting_fizz": ["Last line of the Runner's Fizz song", 5.0, false],
	"sting_juice": ["Last line of the Buddy Juice song", 5.0, false],
	"sting_shot": ["Last line of the Double Shot song", 5.0, false],
	"sting_boom": ["Last line of the Ginger Boom song", 5.0, false],
	"jingle_tonic": ["Song of the Third Hand Tonic machine (1.33.0)", 27.00, false],
	"jingle_static": ["Song of the Static Soda machine (1.33.0)", 27.00, false],
	"sting_tonic": ["Last line of the Third Hand Tonic song (after buying one)", 4.54, false],
	"sting_static": ["Last line of the Static Soda song (after buying one)", 4.50, false],
	"zombies_over": ["Zombies (1.33.0): music box sting when the game is lost", 12.00, false],
	"powerup": ["A power-up was picked up", 0.8, false],
	"wave_start": ["Zombies: a new wave begins", 4.6, false],
	"wave_end": ["Zombies: the wave was survived", 4.2, false],
	# announcer, the FPS modes
	"vo_tdm": ["Announcer: \"Two teams. One room full of bullets. Begin!\"", 3.9, false],
	"vo_ffa": ["Announcer: \"No friends in here. Everyone for themselves!\"", 3.11, false],
	"vo_red_wins": ["Announcer: \"Red takes it!\"", 1.13, false],
	"vo_blue_wins": ["Announcer: \"Blue takes it!\"", 1.04, false],
	"vo_draw": ["Announcer: \"A draw. How very dull.\"", 2.64, false],
	"vo_moved": ["Announcer: \"The room has moved. Run!\"", 1.53, false],
	"vo_contested": ["Announcer: \"Contested!\"", 0.77, false],
	"body_slide": ["A player sliding on the floor: shoes squeak, clothes rub (1.32.0)", 0.59, false],
	"breaker": ["Zombies: the power breaker thrown, the lights hum on (1.32.0)", 2.95, false],
	"flash_ring": ["Ears ringing after a flashbang close by (only the one it blinded, 1.32.0)", 2.26, false],
	"flashbang": ["A flashbang goes off (1.32.0)", 1.60, false],
	"glass_door": ["Supermarket: the sliding glass doors open, with a chime (1.32.0)", 1.46, false],
	"gym_buzzer": ["School: the gym's scoreboard buzzer (1.32.0)", 1.25, false],
	"light_switch": ["A wall light switch flicked (1.32.0)", 0.25, false],
	"ping": ["A team ping: someone marked a spot (1.32.0)", 0.42, false],
	"shutter": ["Warehouse: the loading bay's roller shutter going up or down (1.32.0)", 3.70, false],
	"smoke_pop": ["A smoke grenade pops and hisses (1.32.0)", 2.95, false],
	"vo_champion": ["Announcer, Party Mix ends: \"And your party champion is...\" (1.32.0)", 2.09, false],
	"vo_escaped": ["Announcer, Zombies: the squad got out: \"You made it out!\" (1.32.0)", 1.19, false],
	"vo_exfil": ["Announcer, Zombies: \"Exfil is open. Get to the pickup!\" (1.32.0)", 2.15, false],
	"vo_frenzy": ["Announcer, Zombies: \"Frenzy wave! Here they come!\" (1.32.0)", 1.83, false],
	"vo_party": ["Announcer, Party Mix: \"Party mix! Next game coming up!\" (1.32.0)", 2.32, false],
	"vo_power": ["Announcer, Zombies: \"Power's on!\" (1.32.0)", 0.97, false],
	"vo_room": ["Announcer, Hold the Room starts: \"Hold the room!\" (1.32.0)", 0.83, false],
	"vo_bomb_attack": ["Announcer, a Bomb round starts on the attacking side: \"Attackers... plant the bomb!\" (1.32.0)", 3.07, false],
	"vo_bomb_defend": ["Announcer, on the defending side: \"Defenders... hold A and B!\" (1.32.0)", 3.24, false],
	"vo_nearly": ["Announcer: \"Nearly there. Finish it.\"", 1.67, false],
	"vo_planted": ["Announcer: \"The bomb is down. Tick, tock.\"", 3.02, false],
	"vo_defused": ["Announcer: \"The bomb is dead. Shame.\"", 2.17, false],
	"vo_boom": ["Announcer: \"Boom!\"", 0.82, false],
	"vo_attackers": ["Announcer: \"Attackers win the round.\"", 1.55, false],
	"vo_defenders": ["Announcer: \"Defenders win the round.\"", 1.54, false],
	"vo_switch": ["Announcer: \"Switch sides!\"", 0.93, false],
	"vo_alone": ["Announcer: \"You alone are left. Do try to make it interesting.\"", 3.72, false],
	"vo_z_start": ["Announcer: \"They are waking up. Stay together.\"", 2.68, false],
	"vo_z_wave": ["Announcer, a new wave: \"Here they come.\" / \"Another wave. Another helping.\"", 1.16, false],
	"vo_z_boss": ["Announcer: \"Something big is coming.\"", 2.48, false],
	"vo_z_alive": ["Announcer, wave survived: \"Still alive? Remarkable.\"", 2.12, false],
	"vo_z_down": ["Announcer: \"One of you is down!\"", 1.47, false],
	"vo_z_over": ["Announcer: \"And then, there was silence.\"", 2.45, false],
	"vo_z_ammo": ["Announcer, power-up: \"Full pockets!\"", 1.33, false],
	"vo_z_kill": ["Announcer, power-up: \"One shot, one corpse!\"", 1.91, false],
	"vo_z_points": ["Announcer, power-up: \"Double pay!\"", 1.22, false],
	"vo_z_nuke": ["Announcer, power-up: \"Lights out!\"", 1.04, false],
	"vo_z_fix": ["Announcer, power-up: \"Good as new!\"", 1.1, false],
	"vo_zz_ammo": ["Zombies announcer (1.33.0), power-up: \"Full ammo!\"", 4.10, false],
	"vo_zz_kill": ["Zombies announcer (1.33.0), power-up: \"One shot kills!\"", 4.10, false],
	"vo_zz_points": ["Zombies announcer (1.33.0), power-up: \"Double points!\"", 3.41, false],
	"vo_zz_nuke": ["Zombies announcer (1.33.0), power-up: \"Boom!\"", 2.86, false],
	"vo_zz_fix": ["Zombies announcer (1.33.0), power-up: \"All well again!\"", 3.37, false],
	"vo_zz_sale": ["Zombies announcer (1.33.0), power-up, the crate everywhere and cheap: \"Clearance sale!\"", 3.28, false],
	"vo_zz_boards": ["Zombies announcer (1.33.0), power-up, every window boarded: \"Boarded up!\"", 2.96, false],
	"vo_zz_tip": ["Zombies announcer (1.33.0), power-up, points for everyone: \"Tip jar!\"", 2.93, false],
	"vo_zz_start": ["Zombies announcer (1.33.0), a game starts: \"They are coming... stay together.\"", 5.00, false],
	"vo_zz_special_manor": ["Zombies announcer (1.33.0), Blackhollow Manor's special round: \"The crypt... opens.\"", 4.60, false],
	"vo_zz_special_metro": ["Zombies announcer (1.33.0), Station 9 Metro's special round: \"The line... is live.\"", 4.70, false],
	"vo_zz_special_harbor": ["Zombies announcer (1.33.0), Harborlight Pier's special round: \"The fog... has teeth.\"", 4.90, false],
	"vo_zz_boss_manor": ["Zombies announcer (1.33.0), Blackhollow Manor's boss comes: \"The Gravekeeper... walks.\"", 4.80, false],
	"vo_zz_boss_metro": ["Zombies announcer (1.33.0), Station 9 Metro's boss comes: \"The Juggernaut... is loose.\"", 4.70, false],
	"vo_zz_boss_harbor": ["Zombies announcer (1.33.0), Harborlight Pier's boss comes: \"The Diver... rises.\"", 4.50, false],
	"vo_zz_boss": ["Zombies announcer (1.33.0), a boss comes: \"Something wicked... comes this way.\"", 5.40, false],
	"vo_zz_boss_dead": ["Zombies announcer (1.33.0), a boss dies: \"It falls.\"", 3.24, false],
	"vo_zz_power": ["Zombies announcer (1.33.0), the power is turned on: \"The power... returns.\"", 4.50, false],
	"vo_zz_forge": ["Zombies announcer (1.33.0), the Gun Forge wakes: \"The forge... awakens.\"", 4.60, false],
	"vo_zz_quest": ["Zombies announcer (1.33.0), the map's main quest is done: \"Well done... take everything.\"", 4.80, false],
	"vo_zz_exfil": ["Zombies announcer (1.33.0), exfil can be called: \"Your way out is ready. Leave... if you can.\"", 6.50, false],
	"vo_zz_exfil_go": ["Zombies announcer (1.33.0), exfil called: \"Run.\"", 2.71, false],
	"vo_zz_escaped": ["Zombies announcer (1.33.0), exfil made: \"You live... for now.\"", 4.50, false],
	"vo_zz_exfil_fail": ["Zombies announcer (1.33.0), exfil failed: \"Nobody leaves.\"", 3.77, false],
	"vo_zz_down": ["Zombies announcer (1.33.0), a player is down: \"One of you... has fallen.\"", 4.40, false],
	"vo_zz_lock": ["Zombies announcer (1.33.0), a boss locked a machine: \"Pay... or go without.\"", 4.40, false],
	"vo_zz_over": ["Zombies announcer (1.33.0), the game is lost: \"Game over.\"", 3.43, false],
	"plank_tear": ["Zombies (1.33.0): a zombie rips a plank off a window", 1.20, false],
	"zz_breath_loop": ["Zombies, Classic (1.35.1): heavy, ragged breathing when health is low", 12.54, true],
	"dive_go": ["Shooter modes (1.35.1): a dive forward onto the belly, cloth and gear whoosh", 0.70, false],
	"dive_land": ["Shooter modes (1.35.1): landing on the belly after a dive, thud, gear and a short skid", 0.59, false],
	"prone_down": ["Shooter modes (1.35.1): lying down, knees and elbows to the floor", 0.62, false],
	"prone_up": ["Shooter modes (1.35.1): getting up off the belly", 0.62, false],
	"mantle": ["Shooter modes (1.35.1): hands on a ledge and a climb up onto it or over it", 0.63, false],
	"out_of_breath": ["Shooter modes (1.35.2): you ran out of sprint, three heavy pants and a tired breath out (only you hear it)", 2.0, false],
	"plank_fix": ["Zombies (1.33.0): a plank nailed back across a window", 0.75, false],
	"z_limb": ["Zombies (1.33.0): an arm or the legs blown off a zombie", 1.10, false],
	"z_armour": ["Zombies (1.33.0): a boss's armour breaks off", 2.35, false],
	"boss_warn": ["Zombies (1.33.0): a boss is coming (the warning before it shows)", 6.50, false],
	"crate_tune": ["Zombies (1.33.0): the crate's music box tune as it leaves for another spot", 5.80, false],
	"crate_leave": ["Zombies (1.33.0): the crate laughs and flies off (the Chair joke)", 5.10, false],
	"crate_land": ["Zombies (1.33.0): the crate lands at its new spot", 2.00, false],
	"intro_type": ["Zombies (1.33.0): the map's name and date typed in the corner at the start", 2.75, false],
	"knife_lunge": ["Zombies (1.33.0): knife lunge at a zombie", 1.00, false],
	"machine_lock": ["Zombies (1.33.0): a boss chains up a drink machine, the crate or the forge", 3.60, false],
	"machine_unlock": ["Zombies (1.33.0): somebody paid and the chains come off", 3.55, false],
	"part_pick": ["Zombies (1.33.0): a part for the buildable picked up", 1.00, false],
	"build": ["Zombies (1.33.0): the buildable put together at its bench", 3.50, false],
	"flare": ["Zombies (1.33.0): the exfil flare lit", 5.85, false],
	"zap_reload": ["Zombies (1.33.0): Static Soda's shock when an empty gun is reloaded", 1.22, false],
	"radio_on": ["Zombies (1.33.0): a radio log switched on", 1.20, false],
	"radio_manor_1": ["Zombies (1.33.0): Blackhollow Manor radio log 1, Edmund Blackhollow on the bell and the three lanterns (old recording)", 22.05, false],
	"radio_manor_2": ["Zombies (1.33.0): Blackhollow Manor radio log 2, Agnes the housekeeper on the breaker and the Gravekeeper (old recording)", 19.94, false],
	"radio_manor_3": ["Zombies (1.33.0): Blackhollow Manor radio log 3, Edmund on the Soul Lanterns and the hidden forge (old recording)", 20.08, false],
	"radio_manor_4": ["Zombies (1.33.0): Blackhollow Manor radio log 4, Edmund's last words: ring the three handbells (old recording)", 19.85, false],
	"radio_metro_1": ["Zombies (1.33.0): Station 9 Metro radio log 1, Ray Dunn: two breakers, then the lockdown (old recording)", 23.34, false],
	"radio_metro_2": ["Zombies (1.33.0): Station 9 Metro radio log 2, Lena Kowal: the shuttle and the freight lift (old recording)", 19.00, false],
	"radio_metro_3": ["Zombies (1.33.0): Station 9 Metro radio log 3, Ray Dunn: the Hazmat suit and its visor (old recording)", 19.33, false],
	"radio_metro_4": ["Zombies (1.33.0): Station 9 Metro radio log 4, Lena Kowal: three fuses, two switches, hold the Turbine Hall (old recording)", 19.98, false],
	"shuttle": ["Zombies (1.33.0), Metro: the maintenance shuttle's horn and run along the track", 4.47, false],
	"steam": ["Zombies (1.33.0), Metro: the steam vent trap bursts open", 3.37, false],
	"klaxon": ["Zombies (1.33.0), Metro: the lockdown klaxon", 1.96, false],
	"rail_arc": ["Zombies (1.33.0), Metro: the third rail trap arcing", 4.00, false],
	"lift": ["Zombies (1.33.0), Metro: the freight lift coming down its shaft", 4.48, false],
	"hum_turbine_loop": ["Zombies (1.33.0), Metro: the Turbine Hall's turbine running (once the power is on)", 7.40, true],
	"radio_harbor_1": ["Zombies (1.33.0): Harborlight Pier radio log 1, Angus Reid: the generator, then light the lamp (old recording)", 20.81, false],
	"radio_harbor_2": ["Zombies (1.33.0): Harborlight Pier radio log 2, Mae Calloway: the carousel, the foghorn and the shooting gallery (old recording)", 21.38, false],
	"radio_harbor_3": ["Zombies (1.33.0): Harborlight Pier radio log 3, Angus Reid: the Diver's anchor and the fog (old recording)", 22.29, false],
	"radio_harbor_4": ["Zombies (1.33.0): Harborlight Pier radio log 4, Mae Calloway: three prisms, the lens, hold the tug's radio (old recording)", 17.07, false],
	"foghorn": ["Zombies (1.33.0), Harbor: the foghorn trap's blast", 2.20, false],
	"carousel": ["Zombies (1.33.0), Harbor: the carousel trap's organ and whirl", 4.60, false],
	"generator": ["Zombies (1.33.0), Harbor: the cannery generator cranking into life", 6.00, false],
	"beam_on": ["Zombies (1.33.0), Harbor: the lighthouse lamp lit, the beam swinging out", 2.37, false],
	"zipline": ["Zombies (1.33.0), Harbor: the pulley lift running along its cable", 3.95, false],
	"stall_hit": ["Zombies (1.33.0), Harbor: a tin duck knocked down at the shooting gallery", 0.45, false],
	"hum_generator_loop": ["Zombies (1.33.0), Harbor: the cannery generator running (once the power is on)", 6.40, true],
	"hum_sea_loop": ["Zombies (1.33.0), Harbor: waves under the boards and a buoy bell far out", 8.40, true],
	"amb_dock_loop": ["Outdoor ambience (1.33.0), Cargo Dockyard: water at the quay, gulls, a far ship horn and crane", 26.9, true],
	"amb_plaza_loop": ["Outdoor ambience (1.33.0), Old Town Plaza: the fountain, pigeons, swallows, a far church bell", 26.9, true],
	"amb_roof_loop": ["Outdoor ambience (1.33.0), Skyline Deck: rooftop wind, air conditioning fans, the city far below", 26.9, true],
	"amb_mill_loop": ["Outdoor ambience (1.33.0), Sawmill Crossing: the creek over stones, pines, birds, a far saw", 26.9, true],
	# score streaks (1.34.0: Team Deathmatch, Free for All, Hold the Room)
	"streak_ready": ["Score streaks (1.34.0): a streak is earned (rising three-note chime)", 1.15, false],
	"tablet_beep": ["Score streaks (1.34.0): the field tablet takes a call-in or a mortar mark (two soft beeps)", 0.56, false],
	"sweep_ping": ["Score streaks (1.34.0): a Recon Sweep shows the enemy on the map (radar blip)", 1.25, false],
	"plane_loop": ["Score streaks (1.34.0): the Recon Sweep or Jammer plane circling high overhead", 13.00, true],
	"chute_loop": ["Score streaks (1.34.0): a supply drop's parachute flapping on the way down", 9.00, true],
	"drone_loop": ["Score streaks (1.34.0): the Seeker Drone buzzing", 7.00, true],
	"sentry_hum_loop": ["Score streaks (1.34.0): a Sentry Gun idling (hum, servos)", 7.00, true],
	"rocket_loop": ["Score streaks (1.34.0): the Sky Rocket's motor while it dives", 7.00, true],
	"sentry_deploy": ["Score streaks (1.34.0): a Sentry Gun unfolds and locks", 5.18, false],
	"rocket_boost": ["Score streaks (1.34.0): the Sky Rocket boosts", 2.92, false],
	"rocket_launch": ["Score streaks (1.34.0): the Sky Rocket fires (heard on the steering screen)", 4.44, false],
	"sentry_fire": ["Score streaks (1.34.0): one shot of a Sentry Gun", 0.26, false],
	"drone_beep": ["Score streaks (1.34.0): the Seeker Drone locks on and dives (rising beeps)", 1.00, false],
	"crate_open": ["Score streaks (1.34.0): a supply drop opened (latches, lid, gear)", 3.91, false],
	"streak_pop": ["Score streaks (1.34.0): a drone or sentry shot to pieces (electric pop, sparks)", 3.40, false],
	"streak_blast": ["Score streaks (1.34.0): a Sky Rocket, Seeker Drone or mortar shell goes off", 6.38, false],
	"mortar_whistle": ["Score streaks (1.34.0): a mortar shell whistling down", 1.31, false],
	"vo_st_sweep": ["Announcer (1.34.0), own Recon Sweep: \"Recon sweep online.\"", 1.64, false],
	"vo_st_jam": ["Announcer (1.34.0), own Jammer: \"Jammer up. They're flying blind.\"", 2.85, false],
	"vo_st_drop": ["Announcer (1.34.0), own Supply Drop: \"Supply drop inbound.\"", 1.53, false],
	"vo_st_drone": ["Announcer (1.34.0), own Seeker Drone: \"Seeker drone away.\"", 2.05, false],
	"vo_st_sentry": ["Announcer (1.34.0), own Sentry Gun: \"Sentry gun deployed.\"", 1.42, false],
	"vo_st_rocket": ["Announcer (1.34.0), own Sky Rocket: \"Sky rocket ready. Take the stick.\"", 2.34, false],
	"vo_st_mortar": ["Announcer (1.34.0), own Mortar Strike: \"Mortars standing by. Mark the targets.\"", 2.68, false],
	"vo_st_sweep_foe": ["Announcer (1.34.0), enemy Recon Sweep: \"Enemy recon sweep overhead.\"", 1.79, false],
	"vo_st_jam_foe": ["Announcer (1.34.0), enemy Jammer: \"Our map is jammed!\"", 1.54, false],
	"vo_st_drop_foe": ["Announcer (1.34.0), enemy Supply Drop: \"Enemy supply drop spotted.\"", 1.64, false],
	"vo_st_drone_foe": ["Announcer (1.34.0), enemy Seeker Drone: \"Enemy drone! Keep moving!\"", 1.75, false],
	"vo_st_sentry_foe": ["Announcer (1.34.0), enemy Sentry Gun: \"Enemy sentry gun up.\"", 1.41, false],
	"vo_st_rocket_foe": ["Announcer (1.34.0), enemy Sky Rocket: \"Incoming sky rocket! Take cover!\"", 2.24, false],
	"vo_st_mortar_foe": ["Announcer (1.34.0), enemy Mortar Strike: \"Enemy mortars incoming!\"", 1.65, false],
	"smoke_shell": ["Score streaks (1.35.0): a Smoke Screen canister lands and bursts open", 4.25, false],
	"smoke_hiss_loop": ["Score streaks (1.35.0): a Smoke Screen canister hissing on the ground", 10.00, true],
	"shield_loop": ["Score streaks (1.35.0): the Shield Drone humming at its owner's shoulder", 10.00, true],
	"shield_hit": ["Score streaks (1.35.0): the Shield Drone's shield takes a hit (energy zap)", 0.90, false],
	"shield_break": ["Score streaks (1.35.0): the Shield Drone is shot down (shield shatters)", 3.80, false],
	"gunrun_jet": ["Score streaks (1.35.0): the Gun Run's jet roaring in low and climbing away", 7.00, false],
	"gunrun_cannon": ["Score streaks (1.35.0): the Gun Run's rotary cannon strafing the line", 3.50, false],
	"emp_charge": ["Score streaks (1.35.0): the EMP generator charging up (rising whine)", 1.50, false],
	"emp_blast": ["Score streaks (1.35.0): the EMP goes off (electric boom, crackle, power-down)", 7.00, false],
	"emp_static_loop": ["Score streaks (1.35.0): the static the enemy of an EMP hears", 10.00, true],
	"dog_trot_loop": ["Score streaks (1.35.0): a robot guard dog's metal feet trotting", 8.50, true],
	"dog_bark": ["Score streaks (1.35.0): a robot guard dog barks (it found somebody)", 1.60, false],
	"dog_attack": ["Score streaks (1.35.0): a robot guard dog bites (snarl, servo snap)", 2.40, false],
	"dog_die": ["Score streaks (1.35.0): a robot guard dog is shot down (sparks, whine, clatter)", 5.50, false],
	"vo_st_smoke": ["Announcer (1.35.0), own Smoke Screen: \"Smoke screen deployed.\"", 1.54, false],
	"vo_st_shield": ["Announcer (1.35.0), own Shield Drone: \"Shield drone online. It's got your back.\"", 2.83, false],
	"vo_st_gunrun": ["Announcer (1.35.0), own Gun Run: \"Gun run inbound. Mark the line.\"", 2.42, false],
	"vo_st_emp": ["Announcer (1.35.0), own EMP: \"EMP charging... Lights out.\"", 2.91, false],
	"vo_st_dogs": ["Announcer (1.35.0), own Guard Dogs: \"Guard dogs released. Sic 'em.\"", 2.43, false],
	"vo_st_smoke_foe": ["Announcer (1.35.0), enemy Smoke Screen: \"Enemy smoke on the field.\"", 1.43, false],
	"vo_st_shield_foe": ["Announcer (1.35.0), enemy Shield Drone: \"Enemy shield drone spotted.\"", 1.67, false],
	"vo_st_gunrun_foe": ["Announcer (1.35.0), enemy Gun Run: \"Enemy gun run! Get indoors!\"", 2.07, false],
	"vo_st_emp_foe": ["Announcer (1.35.0), enemy EMP: \"EMP! Our systems are down!\"", 2.13, false],
	"vo_st_dogs_foe": ["Announcer (1.35.0), enemy Guard Dogs: \"Enemy dogs loose! Watch your back!\"", 2.04, false],
	"blast_heavy": ["Score streaks (1.35.0): a Sky Rocket, mortar shell or Seeker Drone goes off close by (boom, fireball, debris raining down)", 7.00, false],
	"blast_far": ["Score streaks (1.35.0): the same blast's deep rolling rumble, heard across the map", 6.00, false],
	"wreck_blast": ["Score streaks (1.35.0): a streak machine is shot down and blows up (pop, blast, metal scattering)", 4.00, false],
	"rocket_wind_loop": ["Score streaks (1.35.0): the wind and motor roar on the Sky Rocket's camera", 10.00, true],
	# music / ambience (looping)
	"boss_manor_loop": ["Zombies (1.33.0): boss music on Blackhollow Manor (organ, choir, drums)", 39.95, true],
	"boss_metro_loop": ["Zombies (1.33.0): boss music on Station 9 Metro (industrial)", 34.52, true],
	"boss_harbor_loop": ["Zombies (1.33.0): boss music on Harborlight Pier (nautical brass and choir)", 45.01, true],
	"special_manor_loop": ["Zombies (1.33.0): special round music on Blackhollow Manor (frantic strings)", 35.40, true],
	"special_metro_loop": ["Zombies (1.33.0): special round music on Station 9 Metro (electric)", 28.73, true],
	"special_harbor_loop": ["Zombies (1.33.0): special round music on Harborlight Pier (siren fog)", 24.50, true],
	"sale_loop": ["Zombies (1.33.0): Clearance sale (Fire Sale) tune played from the crate spots", 18.46, true],
	"song_manor": ["Zombies (1.33.0): Blackhollow Manor song, \"Lantern Light\" (find the 3 gramophones)", 110.00, false],
	"song_metro": ["Zombies (1.33.0): Station 9 Metro song, \"Last Train Out\" (find the 3 payphones)", 110.00, false],
	"song_harbor": ["Zombies (1.33.0): Harborlight Pier song, \"Drown the Light\" (find the 3 ship bells)", 110.00, false],
	"menu_loop": ["Main menu theme: the props sing that they are only furniture, then the band plays", 8.0, true],
	"lobby_loop": ["Calm lobby background music", 8.0, true],
	"hunt_loop": ["Tense hiding/hunting background music (muffled while props hide)", 8.0, true],
	"hide_loop": ["Optional hiding-phase music (without it the hunt track plays muffled)", 8.0, true],
	"hunt_intensity_loop": ["Last 30 s of a hunt: layer under the music (clock ticks, low rumble)", 2.0, true],
	"action_loop": ["Music of the shooter modes (Team Deathmatch, Free for All, Hold the Room, Bomb)", 45.71, true],
	"zombies_loop": ["Music of Zombies while a wave is on", 50.0, true],
	"laststand_loop": ["Last Stand background music", 4.0, true],
	"heartbeat_loop": ["Hunter heartbeat while the sniper is scoped nearby", 1.0, true],
	"rain_loop": ["Rain weather ambience", 2.0, true],
	"snow_loop": ["Snow weather ambience (cold steady wind)", 2.0, true],
	"amb_indoor_loop": ["Indoor room tone (soft air conditioning hum)", 2.0, true],
	"amb_outdoor_loop": ["Outdoor ambience (breeze, birds, distant traffic)", 2.0, true],
}

## Heard in the middle of a fight. They are loaded with the map (`ready_for_fight`): their files cost a frame or two when the first prop was found.
const SUDDEN := ["die", "break_wood", "break_cloth", "break_paper", "break_glass", "break_ceramic", "break_plant", "break_plastic", "break_metal",
	"hit", "kill", "hurt", "ui_card", "ak", "ak_distant", "shotgun", "shotgun_distant", "pump", "grenade", "grenade_bounce", "pistol", "pistol_distant", "smg", "smg_distant",
	"shell_in", "slide", "smg_rack", "headshot", "headshot_kill", "flesh", "mag_out", "mag_in", "bolt",
	"sentry_fire", "streak_blast", "streak_pop", "drone_beep", "mortar_whistle", "streak_ready", "shield_hit", "dog_attack", "dog_bark"]
## ...and only where the new guns may turn up (Firefight.guns_about).
const SUDDEN_GUNS := ["carbine", "carbine_distant", "marksman", "marksman_distant", "lmg", "lmg_distant", "magnum", "magnum_distant", "autoshot", "autoshot_distant",
	"raygun", "raygun_distant", "ray_hit", "bolt_catch", "dmr_rack", "box_out", "box_in", "lmg_rack", "wheel_open", "wheel_cases", "wheel_load", "wheel_close",
	"drum_out", "drum_in", "shot_rack", "cell_out", "cell_in", "ray_charge", "bullpup", "bullpup_distant", "battle", "battle_distant", "pdw", "pdw_distant",
	"double", "double_distant", "mpistol", "mpistol_distant", "cannon", "cannon_distant", "battle_rack", "cannon_rack", "break_open", "break_load",
	"coil", "coil_distant", "coil_hit", "cryo", "cryo_distant", "frost_hit", "frost_shatter", "tide", "tide_distant", "tide_hit"]

static var _cache := {}
static var _variants := {} # kind -> [AudioStream, ...] when several variation files exist
static var _dir := "" # override folder (default SFX_DIR, or --sfx-dir=PATH for tests)
static var _dir_parsed := false
static var _quitting := false # set by quit_clean: nothing new may start playing after it
static var _voice: WeakRef = null # the announcer line that is playing now
static var _voice_last := {} # announcer line kind -> the version heard last


## `occlude` (footsteps, taunts): quieter and muffled for each wall or floor between the sound and
## whoever is listening (the camera) - small props and shelf stock do not count.
static func play_at(parent: Node, kind: String, pos: Vector3, volume_db := 0.0, unit_size := 6.0, occlude := false) -> void:
	if _quitting or parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(kind)
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.bus = bus("Effects")
	if occlude:
		var walls := walls_between(parent, pos)
		if walls > 0:
			p.volume_db -= PH.OCCLUSION_DB * walls
			p.bus = muffled_bus(walls)
			if occlusion_log and _occl_logged < 6:
				_occl_logged += 1
				print("[PH] sfx occluded: %s behind %s (-%d dB, muffled): %s" % [kind,
					PH.plural(walls, "wall"), roundi(PH.OCCLUSION_DB * walls), last_wall])
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


static var _occl_logged := 0
static var occlusion_log := false
static var last_wall := "" # game.gd sets it from --occlusion-log (smoke X)


## Walls/floors (world colliders that are not decoys or shelf stock) between the camera and `pos`,
## counted up to 2.
static func walls_between(parent: Node, pos: Vector3) -> int:
	var vp := parent.get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	if cam == null or not cam.is_inside_tree():
		return 0
	var space := cam.get_world_3d().direct_space_state
	pos += Vector3.UP * 0.25 # footsteps sit on the floor: test just above it, not into it
	var exclude: Array[RID] = []
	var walls := 0
	for i in 6:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, pos, PH.LAYER_WORLD, exclude))
		if hit.is_empty():
			break
		exclude.append(hit["rid"])
		var c: Object = hit["collider"]
		if c is Node and ((c as Node).is_in_group("decoy") or (c as Node).is_in_group("lookalike")):
			continue
		walls += 1
		last_wall = "%s at %.1f m (listener %.1f m away)" % [str((c as Node).name) if c is Node else "?",
			cam.global_position.distance_to(hit["position"]), cam.global_position.distance_to(pos)]
		if walls >= 2:
			break
	return walls


## An Effects (or voice chat) sub-bus with a low-pass: one wall muffles, two muffle more.
static func muffled_bus(walls: int, of := "Effects") -> StringName:
	var name := "%sMuffled%d" % [of, clampi(walls, 1, 2)]
	if AudioServer.get_bus_index(name) < 0:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, bus(of))
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = PH.OCCLUSION_CUTOFF_HZ * (1.0 if of == "Effects" else 1.6) / clampi(walls, 1, 2) # (words stay clear)
		AudioServer.add_bus_effect(i, lp)
	return StringName(name)


## Drop every cached stream (main.gd calls this on exit, so loaded .ogg files are not reported
## as resources still in use when the engine shuts down).
static func clear_cache() -> void:
	_cache.clear()
	_variants.clear()


static var _soon: Array = [] # [sound, its files]: read in the background, see `soon`


## Read these sounds in the background: the first time one plays, reading its files takes 5 to 60 ms of a picture.
## `soon_step` has to be called every picture until it says false.
static func soon(kinds: Array) -> void:
	for kind: String in kinds:
		var files := override_files(kind)
		if _cache.has(kind) or _variants.has(kind) or files.is_empty() or not files[0].begins_with("res://"):
			continue
		for f in files:
			ResourceLoader.load_threaded_request(f)
		_soon.append([kind, files])


static func soon_step() -> bool:
	if _soon.is_empty() or _quitting:
		return false
	for f: String in _soon[0][1]:
		if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
	var read: Array = []
	for f: String in _soon[0][1]: # (kept until `stream` has them)
		read.append(ResourceLoader.load_threaded_get(f))
	stream(_soon.pop_front()[0])
	return true


## Quit the game cleanly: stop every player, drop the cache, then quit a moment later so the
## audio thread can release the .ogg playbacks (quitting mid-playback leaks them at exit).
static func quit_clean(tree: SceneTree, code := 0) -> void:
	if tree == null:
		return
	# A delayed announcer line or round sound can fire inside the 0.2 s quit window and load a
	# fresh .ogg that is still playing at exit (seen as "2 resources still in use" under load).
	_quitting = true
	PropLibrary.finish_warm()
	for t in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for n in tree.root.find_children("*", t, true, false):
			n.stop()
			n.stream = null
	clear_cache()
	tree.create_timer(0.2).timeout.connect(func() -> void: tree.quit(code))


## Announcer voice line (non-positional). Skipped when the player turned the announcer off.
## `delay` lets the line land just after a horn or jingle instead of on top of it.
static func play_voice(parent: Node, kind: String, delay := 0.0, volume_db := 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var settings := parent.get_node_or_null("/root/Settings") # looked up: tools run sfx.gd without autoloads
	if settings and not bool(settings.get("announcer")):
		print("[PH] announcer: %s (muted in settings)" % kind)
		return
	print("[PH] announcer: %s" % kind)
	if delay <= 0.0:
		_speak(parent, kind, volume_db)
		return
	# A weak reference, not the node: if the game is left before the delay ends the node is freed, and a
	# lambda that captured it would log "Lambda capture ... was freed".
	var ref: WeakRef = weakref(parent)
	parent.get_tree().create_timer(delay).timeout.connect(func() -> void:
		var n: Node = ref.get_ref()
		if n:
			_speak(n, kind, volume_db))


## One voice, so one line at a time: a new line cuts off the one before it ("Hunters win!" while the Last
## Stand line is still going). Never the same version of a line twice in a row.
static func _speak(parent: Node, kind: String, volume_db: float) -> void:
	var old: AudioStreamPlayer = _voice.get_ref() if _voice else null
	if old and old.is_inside_tree():
		var t := old.create_tween()
		t.tween_property(old, "volume_db", -60.0, 0.12)
		t.tween_callback(old.queue_free)
	var p := play_ui(parent, kind, volume_db, "Voice")
	if p == null:
		return
	_voice = weakref(p)
	var list: Array = _variants.get(kind, [])
	if list.size() > 1:
		var pick := list.find(p.stream)
		if pick == int(_voice_last.get(kind, -1)):
			pick = (pick + 1 + randi() % (list.size() - 1)) % list.size()
			p.stream = list[pick]
			p.play()
		_voice_last[kind] = pick


## Non-positional sound (UI feedback for the local player).
static func play_ui(parent: Node, kind: String, volume_db := 0.0, bus_name := "Effects") -> AudioStreamPlayer:
	if _quitting or parent == null or not parent.is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream(kind)
	p.volume_db = volume_db
	p.bus = bus(bus_name)
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## A bus by name, or Master when it does not exist (tool scripts run without the Settings
## autoload that makes the Effects / Voice / Music buses).
static func bus(bus_name: String) -> StringName:
	return StringName(bus_name) if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"


## Loads what is heard in the moment a prop is found, while the map loads (Fx.warm).
static func ready_for_fight() -> void:
	for kind: String in SUDDEN:
		stream(kind)


static func ready_for_guns() -> void:
	for kind: String in SUDDEN_GUNS:
		stream(kind)


## A given variation of a sound (0 = the file <name>_1), or null when there is none: lines whose words matter.
static func variant(kind: String, i: int) -> AudioStream:
	stream(kind) # loads all of them
	var list: Array = _variants.get(kind, [])
	return list[i] if i >= 0 and i < list.size() else null


static func stream(kind: String) -> AudioStream:
	if _variants.has(kind): # several files: a fresh random pick for every shot/step
		var list: Array = _variants[kind]
		return list[randi() % list.size()]
	if _cache.has(kind):
		return _cache[kind]
	if not CATALOG.has(kind):
		print("[PH] sfx: unknown sound '%s' - using the default tone (add it to Sfx.CATALOG)" % kind)
	var loaded_list: Array = []
	for file in override_files(kind):
		var loaded := _load_file(file)
		if loaded == null:
			print("[PH] sfx: could not load %s" % file)
			continue
		if kind.ends_with("_loop"):
			_set_loop(loaded) # imported music loops, or the track stops after one pass
		loaded_list.append(loaded)
		print("[PH] sfx file: %s <- %s" % [kind, file])
	if loaded_list.size() > 1 and not kind.ends_with("_loop"):
		_variants[kind] = loaded_list
		return loaded_list[randi() % loaded_list.size()]
	if not loaded_list.is_empty(): # loops keep one random take for the whole process
		var pick: AudioStream = loaded_list[randi() % loaded_list.size()]
		_cache[kind] = pick
		return pick
	var samples := PackedFloat32Array()
	if kind.begins_with("vo_") or kind.begins_with("pa_") or kind.begins_with("toy_") or kind.begins_with("hum_"): # no file: silent, not a beep
		samples = _silence(0.05)
	match kind:
		"shot":
			samples = _noise(0.12, 0.9)
		"ak": # short punchy crack + thump
			samples = _mix([_noise(0.08, 0.85), _sweep(190.0, 55.0, 0.11, 0.75, "sine", 0.0)])
		"scope": # click
			samples = _mix([_tone(2400.0, 0.015, 0.3, true), _noise(0.01, 0.3)])
		"sniper": # big crack + low boom tail
			samples = _mix([_noise(0.35, 1.0), _sweep(140.0, 45.0, 0.35, 0.8, "sine", 0.0)])
		"laststand": # rising alarm
			for i in 3:
				samples.append_array(_sweep(300.0 + i * 120.0, 900.0 + i * 120.0, 0.22, 0.45, "square", 0.0))
		"laststand_loop": # tense 4 s synth loop (8 beats at 120 BPM)
			samples = _last_stand_loop()
		"lobby_loop", "menu_loop": # calm 8 s lounge loop for the lobby
			samples = _lobby_loop()
		"hunt_loop": # tense 8 s pulse while the props hide and the hunt runs
			samples = _hunt_loop()
		"hunt_intensity_loop": # the last 30 s: a clock tick each second over a low swelling rumble
			samples = _intensity_loop()
		"heartbeat_loop": # hunter's heartbeat when the sniper's scope is near
			samples = _heartbeat_loop()
		"amb_indoor_loop":
			samples = _lowpass(_noise(2.0, 0.05), 40)
		"amb_outdoor_loop":
			samples = _lowpass(_noise(2.0, 0.06), 10)
		"rain_loop": # quiet rain hiss while the host's weather is rain
			samples = _rain_loop()
		"snow_loop": # low wind rumble while it snows
			samples = _lowpass(_noise(2.0, 0.08), 60)
		"scan": # hunter scanner ping
			samples = _sweep(420.0, 1400.0, 0.22, 0.25, "sine", 0.0)
		"grenade": # explosion boom
			samples = _mix([_noise(0.7, 1.0), _sweep(110.0, 32.0, 0.7, 0.9, "sine", 0.0)])
		"shotgun": # deep close-range boom
			samples = _mix([_noise(0.22, 1.0), _sweep(150.0, 45.0, 0.25, 0.9, "sine", 0.0)])
		"boost": # adrenaline whoosh
			samples = _sweep(220.0, 900.0, 0.28, 0.3, "sine", 0.0)
		"timer": # round timer threshold beep
			samples = _mix([_tone(1250.0, 0.14, 0.4, true), _tone(1875.0, 0.08, 0.2, true)])
		"tick": # every second in the last 10 s
			samples = _tone(950.0, 0.05, 0.32, true)
		"hit":
			samples = _tone(880.0, 0.07, 0.5, true)
		"kill":
			for f in [660.0, 880.0, 1320.0]:
				samples.append_array(_tone(f, 0.07, 0.4, true))
		"hurt":
			samples = _tone(140.0, 0.12, 0.6, true)
		"penalty": # low two-note buzz
			samples = _tone(220.0, 0.09, 0.35, true)
			samples.append_array(_tone(165.0, 0.12, 0.35, true))
		"weapon_switch": # clack
			samples = _mix([_noise(0.05, 0.5), _tone(700.0, 0.04, 0.25, true)])
		"grenade_pin": # ping
			samples = _sweep(3200.0, 2600.0, 0.12, 0.25, "sine", 0.0)
		"vote": # stamp thump
			samples = _mix([_noise(0.04, 0.4), _sweep(180.0, 90.0, 0.08, 0.6, "sine", 0.0)])
		"die":
			for i in 8:
				samples.append_array(_tone(600.0 - i * 60.0, 0.05, 0.4, true))
		"taunt", "taunt0": # jingle
			for f in [523.0, 659.0, 784.0, 659.0, 1047.0]:
				samples.append_array(_tone(f, 0.11, 0.35, true))
		"taunt1": # boing
			samples = _sweep(180.0, 820.0, 0.45, 0.5, "sine", 14.0)
		"taunt2": # quack quack
			for i in 2:
				samples.append_array(_sweep(620.0, 330.0, 0.16, 0.45, "square", 0.0))
				samples.append_array(_silence(0.07))
		"taunt3": # air horn
			samples = _mix([_tone(220.0, 0.7, 0.3, true), _tone(277.0, 0.7, 0.25, true), _tone(330.0, 0.7, 0.25, true)])
		"taunt4": # wolf whistle
			samples = _sweep(900.0, 1900.0, 0.22, 0.45, "sine", 0.0)
			samples.append_array(_silence(0.06))
			samples.append_array(_sweep(900.0, 1700.0, 0.12, 0.45, "sine", 0.0))
			samples.append_array(_sweep(1700.0, 700.0, 0.3, 0.45, "sine", 0.0))
		"taunt5": # ba-dum-tss
			samples = _sweep(160.0, 60.0, 0.14, 0.8, "sine", 0.0)
			samples.append_array(_silence(0.06))
			samples.append_array(_sweep(140.0, 55.0, 0.14, 0.8, "sine", 0.0))
			samples.append_array(_silence(0.08))
			samples.append_array(_noise(0.35, 0.35))
		"taunt6": # rubber chicken
			samples = _sweep(700.0, 1250.0, 0.3, 0.4, "square", 18.0)
			samples.append_array(_sweep(1250.0, 480.0, 0.5, 0.4, "square", 26.0))
		"taunt7": # cuckoo, cuckoo
			for i in 2:
				samples.append_array(_tone(784.0, 0.14, 0.4, false))
				samples.append_array(_silence(0.04))
				samples.append_array(_tone(622.0, 0.2, 0.4, false))
				samples.append_array(_silence(0.07))
		"taunt8": # wah, wah, wah, waaah
			for f in [311.0, 294.0, 277.0]:
				samples.append_array(_sweep(f, f * 0.97, 0.24, 0.35, "square", 0.0))
				samples.append_array(_silence(0.04))
			samples.append_array(_sweep(262.0, 233.0, 0.5, 0.35, "square", 7.0))
		"taunt9": # ha ha ha haaa
			for i in 4:
				samples.append_array(_sweep(260.0 - i * 22.0, 180.0 - i * 16.0, 0.16 if i < 3 else 0.42, 0.45, "square", 9.0))
				samples.append_array(_silence(0.07))
		"step":
			samples = _mix([_sweep(110.0, 50.0, 0.07, 0.7, "sine", 0.0), _noise(0.05, 0.25)])
		"land": # boots hitting the floor
			samples = _mix([_sweep(120.0, 45.0, 0.14, 0.9, "sine", 0.0), _noise(0.06, 0.45)])
		"scrape":
			samples = _lowpass(_noise(0.14, 0.5), 6)
		"mag_out":
			samples = _mix([_tone(1800.0, 0.02, 0.4, true), _noise(0.12, 0.25)])
		"mag_in":
			samples = _mix([_tone(2300.0, 0.025, 0.55, true), _sweep(300.0, 120.0, 0.05, 0.5, "sine", 0.0)])
		"bolt", "pump", "rifle_bolt":
			samples = _mix([_tone(1500.0, 0.03, 0.5, true), _noise(0.08, 0.3), _tone(2600.0, 0.02, 0.4, true)])
		"ads":
			samples = _lowpass(_noise(0.2, 0.25), 10)
		"grenade_bounce":
			samples = _mix([_tone(1150.0, 0.1, 0.35, true), _sweep(260.0, 120.0, 0.07, 0.6, "sine", 0.0), _noise(0.03, 0.3)])
		"topple":
			samples = _mix([_sweep(190.0, 70.0, 0.16, 0.8, "sine", 0.0), _noise(0.07, 0.35)])
		"topple_soft":
			samples = _lowpass(_mix([_sweep(130.0, 60.0, 0.16, 0.8, "sine", 0.0), _noise(0.1, 0.4)]), 8)
		"whistle":
			samples = _mix([_sweep(2700.0, 2850.0, 0.6, 0.35, "sine", 38.0), _sweep(2950.0, 3050.0, 0.6, 0.25, "sine", 38.0)])
		"sensor_place":
			samples = _mix([_sweep(420.0, 160.0, 0.07, 0.5, "sine", 0.0), _noise(0.04, 0.25)])
		"sensor_beep":
			samples = _tone(2350.0, 0.09, 0.4, false)
			samples.append_array(_silence(0.06))
			samples.append_array(_tone(2350.0, 0.12, 0.4, false))
		"duel_go":
			samples = _mix([_sweep(120.0, 46.0, 0.8, 0.9, "sine", 0.0), _noise(0.03, 0.4)])
		"radio_call":
			samples = _noise(0.1, 0.12)
			samples.append_array(_tone(1180.0, 0.1, 0.35, false))
			samples.append_array(_tone(1560.0, 0.15, 0.35, false))
			samples.append_array(_noise(0.2, 0.2))
		"fuse_loop":
			samples = _noise(1.5, 0.12)
		"fuse_out":
			samples = _noise(0.2, 0.2)
		"turn_step":
			samples = _mix([_sweep(420.0, 260.0, 0.04, 0.4, "sine", 0.0), _noise(0.02, 0.15)])
		"bullet_crack":
			samples = _mix([_noise(0.02, 0.9), _sweep(5200.0, 1100.0, 0.24, 0.25, "sine", 0.0)])
		"casing":
			samples = _mix([_tone(4200.0, 0.12, 0.25, true), _tone(5600.0, 0.08, 0.15, true)])
		"ak_distant":
			samples = _lowpass(_mix([_noise(0.5, 0.6), _sweep(90.0, 40.0, 0.4, 0.5, "sine", 0.0)]), 14)
		"shotgun_distant":
			samples = _lowpass(_mix([_noise(0.6, 0.7), _sweep(70.0, 35.0, 0.5, 0.6, "sine", 0.0)]), 16)
		"sniper_distant":
			samples = _lowpass(_mix([_noise(0.9, 0.6), _sweep(110.0, 40.0, 0.6, 0.5, "sine", 0.0)]), 10)
		"gun_tail_indoor":
			samples = _lowpass(_noise(0.5, 0.25), 8)
		"gun_tail_outdoor":
			samples = _lowpass(_noise(1.1, 0.2), 18)
		"break_wood":
			samples = _mix([_sweep(240.0, 80.0, 0.2, 0.7, "sine", 0.0), _noise(0.25, 0.4)])
		"break_cloth", "break_plant", "break_paper":
			samples = _lowpass(_noise(0.3, 0.6), 5)
		"break_glass", "break_ceramic":
			samples = _mix([_tone(3600.0, 0.4, 0.3, true), _tone(4900.0, 0.3, 0.2, true), _noise(0.15, 0.45)])
		"break_plastic", "break_metal":
			samples = _mix([_sweep(900.0, 300.0, 0.25, 0.4, "sine", 0.0), _noise(0.12, 0.4)])
		"impact_concrete", "impact_tile", "impact_prop":
			samples = _mix([_noise(0.08, 0.5), _sweep(400.0, 150.0, 0.06, 0.4, "sine", 0.0)])
		"impact_wood":
			samples = _mix([_sweep(220.0, 90.0, 0.1, 0.7, "sine", 0.0), _noise(0.05, 0.3)])
		"impact_metal":
			samples = _mix([_tone(2400.0, 0.3, 0.35, true), _sweep(3200.0, 1800.0, 0.25, 0.25, "sine", 0.0)])
		"impact_grass", "impact_carpet":
			samples = _lowpass(_noise(0.12, 0.5), 6)
		"impact_glass":
			samples = _mix([_tone(3800.0, 0.3, 0.3, true), _tone(5200.0, 0.25, 0.2, true), _noise(0.06, 0.4)])
		"impact_water":
			samples = _mix([_sweep(260.0, 620.0, 0.09, 0.5, "sine", 0.0), _lowpass(_noise(0.3, 0.45), 5)])
		"scrape_soft":
			samples = _lowpass(_noise(0.16, 0.35), 12)
		"step_grass":
			samples = _lowpass(_noise(0.12, 0.45), 4)
		"step_wood":
			samples = _mix([_sweep(170.0, 80.0, 0.09, 0.75, "sine", 0.0), _noise(0.03, 0.2)])
		"step_tile":
			samples = _mix([_sweep(240.0, 90.0, 0.06, 0.55, "sine", 0.0), _tone(2100.0, 0.02, 0.12, true)])
		"step_carpet":
			samples = _lowpass(_mix([_sweep(90.0, 45.0, 0.09, 0.5, "sine", 0.0), _noise(0.06, 0.15)]), 8)
		"step_metal":
			samples = _mix([_sweep(130.0, 60.0, 0.08, 0.6, "sine", 0.0), _tone(820.0, 0.14, 0.12, true),
				_tone(1230.0, 0.1, 0.06, true)])
		"ui_click": # menu button
			samples = _mix([_tone(1600.0, 0.025, 0.22, true), _tone(1000.0, 0.04, 0.14, true)])
		"ui_hover":
			samples = _noise(0.03, 0.05)
		"ui_open":
			samples = _noise(0.15, 0.3)
		"ui_close", "ui_card":
			samples = _lowpass(_noise(0.12, 0.35), 6)
		"ui_tab":
			samples = _noise(0.04, 0.25)
		"horn": # round start: short two-note horn
			samples = _mix([_tone(196.0, 0.5, 0.32, true), _tone(294.0, 0.5, 0.22, true),
				_sweep(90.0, 120.0, 0.5, 0.3, "sine", 0.0)])
		"win": # round/match win jingle
			for f in [523.25, 659.25, 783.99, 1046.5]:
				samples.append_array(_tone(f, 0.12, 0.35, true))
				samples.append_array(_silence(0.03))
		"lose": # round/match loss jingle
			for f in [392.0, 349.23, 311.13, 233.08]:
				samples.append_array(_tone(f, 0.16, 0.32, true))
				samples.append_array(_silence(0.03))
		"dry", "flashlight": # small click
			samples = _mix([_tone(1800.0, 0.012, 0.25, true), _noise(0.008, 0.25)])
		"reload": # two clicks: magazine in, bolt
			samples = _mix([_noise(0.03, 0.4)])
			samples.append_array(_silence(0.5))
			samples.append_array(_mix([_noise(0.05, 0.5), _tone(900.0, 0.04, 0.3, true)]))
		"ghost_lamp": # mains buzz that cuts in and out
			samples = _sweep(118.0, 122.0, 1.6, 0.5, "square", 30.0)
			for i in samples.size():
				var t := float(i) / RATE
				samples[i] *= 1.0 if sin(t * 43.0) * sin(t * 19.0) > 0.1 else 0.05
		"ghost_rattle", "ghost_door": # a run of short knocks
			samples = _silence(1.0)
			for i in 11:
				_add_at(samples, _lowpass(_noise(0.05, 0.9), 3 if kind == "ghost_door" else 6), int((0.04 + i * 0.078 + randf() * 0.02) * RATE))
		"ghost_knock":
			samples = _silence(0.9)
			for i in 3:
				_add_at(samples, _mix([_sweep(190.0, 80.0, 0.12, 0.9, "sine", 0.0), _lowpass(_noise(0.06, 0.5), 5)]), int((0.05 + i * 0.26) * RATE))
		"level_up":
			for f in [523.0, 659.0, 784.0, 1047.0]:
				samples.append_array(_tone(f, 0.1 if f < 1000.0 else 0.3, 0.3, false))
		"replay":
			samples = _silence(0.9)
			_add_at(samples, _sweep(300.0, 2400.0, 0.5, 0.25, "square", 34.0), 0)
			_add_at(samples, _mix([_sweep(160.0, 50.0, 0.34, 0.9, "sine", 0.0), _lowpass(_noise(0.2, 0.5), 5)]), int(0.5 * RATE))
		"lured":
			samples = _silence(0.4)
			_add_at(samples, _sweep(520.0, 700.0, 0.14, 0.4, "sine", 0.0), 0)
			_add_at(samples, _sweep(640.0, 980.0, 0.2, 0.4, "sine", 0.0), int(0.15 * RATE))
		"infected": # a wobbling gurgle that rises
			samples = _mix([_sweep(70.0, 240.0, 0.9, 0.5, "square", 14.0), _lowpass(_noise(0.9, 0.5), 8), _sweep(180.0, 660.0, 0.9, 0.25, "sine", 9.0)])
		"morph": # quick rising puff
			samples = _mix([_noise(0.25, 0.35), _sweep(300.0, 900.0, 0.25, 0.3, "sine", 0.0)])
		_:
			samples = _tone(440.0, 0.1, 0.4, false)
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if kind.ends_with("_loop"):
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	_cache[kind] = wav
	print("[PH] sfx synth: %s" % kind) # fallback path: no file override was found
	return wav


## Folder searched for file overrides. `--sfx-dir=PATH` replaces res://assets/sfx, so a test
## run can use generated .wav files without committing any audio (see tools/smoke_test.ps1).
static func sfx_dir() -> String:
	if _dir_parsed:
		return _dir
	_dir_parsed = true
	_dir = SFX_DIR
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sfx-dir="):
			var d := a.substr(10).strip_edges().trim_suffix("/").trim_suffix("\\")
			if not d.is_empty():
				_dir = d
			break
	return _dir


## Used by tools/sfx_list.gd to report overrides in another folder.
static func set_sfx_dir(path: String) -> void:
	_dir = path.strip_edges().trim_suffix("/").trim_suffix("\\")
	_dir_parsed = true


## The file that replaces `kind`, or "" to use the synthesized sound.
## Variations `<name>_1.<ext>`..`<name>_8.<ext>` win over the plain file and are picked randomly.
static func override_path(kind: String) -> String:
	var files := override_files(kind)
	return "" if files.is_empty() else files[randi() % files.size()]


## Every file for `kind`: all variations if any exist, else the plain file, else nothing.
static func override_files(kind: String) -> Array[String]:
	var dir := sfx_dir()
	var variants: Array[String] = []
	for ext in FILE_EXTS:
		for i in range(1, MAX_VARIATIONS + 1):
			var p := "%s/%s_%d.%s" % [dir, kind, i, ext]
			if _file_present(p):
				variants.append(p)
	if not variants.is_empty():
		return variants
	for ext in FILE_EXTS:
		var p := "%s/%s.%s" % [dir, kind, ext]
		if _file_present(p):
			return [p] as Array[String]
	return [] as Array[String]


static func _file_present(path: String) -> bool:
	if path.begins_with("res://"):
		return ResourceLoader.exists(path)
	return FileAccess.file_exists(path)


static func _load_file(path: String) -> AudioStream:
	if path.begins_with("res://"):
		return load(path) as AudioStream
	var lower := path.to_lower()
	if lower.ends_with(".wav"):
		return AudioStreamWAV.load_from_file(path)
	if lower.ends_with(".ogg"):
		return AudioStreamOggVorbis.load_from_file(path)
	if lower.ends_with(".mp3"):
		return AudioStreamMP3.load_from_file(path)
	return null


## Music loops must loop; imported files default to one-shot.
static func _set_loop(s: AudioStream) -> void:
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true


## A short minor-key pulse for the Last Stand. Ends on the beat grid with fades, so it loops cleanly.
static func _last_stand_loop() -> PackedFloat32Array:
	var beat := 0.5 # 120 BPM
	var out := PackedFloat32Array()
	out.resize(int(beat * 8.0 * RATE))
	var bass := [73.42, 73.42, 87.31, 82.41, 73.42, 73.42, 98.0, 87.31] # D2 D2 F2 E2 D2 D2 G2 F2
	var lead := [293.66, 349.23, 440.0, 349.23, 293.66, 349.23, 392.0, 349.23] # D4 F4 A4 F4 ...
	for i in 8:
		var at := int(i * beat * RATE)
		_add_at(out, _sweep(bass[i] * 0.98, bass[i], beat * 0.8, 0.24, "square", 0.0), at)
		_add_at(out, _noise(0.02, 0.18), at)
		if i % 2 == 1:
			_add_at(out, _tone(lead[i], beat * 0.35, 0.1, true), at + int(beat * 0.5 * RATE))
	return out


## Calm lobby loop: four soft chords over eight slow beats with a quiet plucked melody.
static func _lobby_loop() -> PackedFloat32Array:
	var beat := 1.0 # 60 BPM, 8 beats = 8 s
	var out := PackedFloat32Array()
	out.resize(int(beat * 8.0 * RATE))
	var chords := [
		[146.83, 174.61, 220.0], # D minor
		[116.54, 146.83, 174.61], # B flat major
		[87.31, 110.0, 130.81], # F major
		[98.0, 123.47, 146.83], # G major
	]
	var melody := [293.66, 349.23, 440.0, 392.0, 349.23, 440.0, 523.25, 440.0]
	for i in 4:
		var at := int(i * 2.0 * beat * RATE)
		for f in chords[i]:
			_add_at(out, _sweep(f * 0.997, f, beat * 1.9, 0.08, "sine", 0.0), at)
		for j in 2:
			var f: float = melody[i * 2 + j]
			_add_at(out, _sweep(f, f, beat * 0.45, 0.035, "sine", 0.0), at + int(j * beat * RATE))
	return out


## Tense hunting loop: 16 fast beats of low pulse, ticks and a quiet two-note motif.
static func _hunt_loop() -> PackedFloat32Array:
	var beat := 0.5 # 120 BPM, 16 beats = 8 s
	var out := PackedFloat32Array()
	out.resize(int(beat * 16.0 * RATE))
	var bass := [73.42, 73.42, 87.31, 73.42, 98.0, 87.31, 73.42, 110.0] # D2 D2 F2 D2 G2 F2 D2 A2
	for i in 8:
		var at := int(i * 2.0 * beat * RATE)
		_add_at(out, _sweep(bass[i], bass[i] * 0.985, beat * 0.42, 0.15, "sine", 0.0), at)
		_add_at(out, _noise(0.025, 0.06), at)
		_add_at(out, _noise(0.02, 0.035), at + int(beat * RATE))
	for i in 16: # ticking hi-hat
		_add_at(out, _tone(1900.0, 0.02, 0.025, false), int(i * beat * RATE))
	var lead := [293.66, 349.23, 440.0, 349.23] # D4 F4 A4 F4
	for i in 4:
		_add_at(out, _sweep(lead[i], lead[i], beat * 0.35, 0.03, "sine", 0.0), int((6 + i * 3) * beat * RATE))
	return out


## The hunt's last 30 s: tick / tock a second apart (in step with the round clock) over filtered
## noise that swells and settles once per loop, so the seam never clicks.
static func _intensity_loop() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(2.0 * RATE))
	var rumble := _lowpass(_noise(2.0, 0.16), 70)
	for i in out.size():
		var t := float(i) / out.size()
		out[i] = rumble[i] * (0.55 + 0.45 * sin(t * TAU - PI * 0.5) * 0.5 + 0.225)
	_add_at(out, _mix([_tone(2300.0, 0.018, 0.16, true), _noise(0.01, 0.06)]), 0)
	_add_at(out, _mix([_tone(1650.0, 0.02, 0.13, true), _noise(0.01, 0.05)]), int(1.0 * RATE))
	_add_at(out, _sweep(70.0, 45.0, 0.18, 0.22, "sine", 0.0), 0)
	_add_at(out, _sweep(66.0, 42.0, 0.16, 0.16, "sine", 0.0), int(1.0 * RATE))
	return out


## Hunter heartbeat: two quick thumps in a one-second loop, pitch/volume driven by the scope proximity.
static func _heartbeat_loop() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(1.0 * RATE))
	_add_at(out, _sweep(95.0, 45.0, 0.14, 0.55, "sine", 0.0), 0)
	_add_at(out, _sweep(85.0, 40.0, 0.12, 0.4, "sine", 0.0), int(0.28 * RATE))
	return out


## Quiet 2 s rain loop: filtered noise with a slow swell, crossfaded at the seam so it never clicks.
static func _rain_loop() -> PackedFloat32Array:
	var fade := int(0.15 * RATE)
	var n := int(2.0 * RATE) + fade
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var mid := 0.0
	for i in n:
		var white := randf_range(-1.0, 1.0)
		low = low * 0.94 + white * 0.06
		mid = mid * 0.6 + white * 0.4
		var t := float(i) / RATE
		var swell := 0.9 + 0.1 * sin(TAU * 0.5 * t)
		out[i] = clampf((low * 3.0 + mid * 0.16) * 0.4 * swell, -1.0, 1.0)
	for i in fade:
		var a := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], a)
	out.resize(n - fade)
	return out


## Mixes `src` into `dst` at `start` (in samples), clamping the sum.
static func _add_at(dst: PackedFloat32Array, src: PackedFloat32Array, start: int) -> void:
	for i in src.size():
		var j := start + i
		if j >= 0 and j < dst.size():
			dst[j] = clampf(dst[j] + src[i], -1.0, 1.0)


static func _tone(freq: float, dur: float, vol: float, square: bool) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * freq * t)
		if square:
			s = signf(s) * 0.6
		var env := minf(1.0, (n - i) / (RATE * 0.02)) # short fade-out, no click
		out[i] = s * vol * env
	return out


static func _sweep(f0: float, f1: float, dur: float, vol: float, wave: String, vibrato: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t) * (1.0 + 0.06 * sin(TAU * vibrato * t * dur))
		phase += TAU * f / RATE
		var s := sin(phase)
		if wave == "square":
			s = signf(s) * 0.6
		var env := minf(1.0, (n - i) / (RATE * 0.02)) * minf(1.0, i / (RATE * 0.005))
		out[i] = s * vol * env
	return out


static func _silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


## Adds several sample arrays together (length of the longest).
static func _mix(parts: Array) -> PackedFloat32Array:
	var n := 0
	for p: PackedFloat32Array in parts:
		n = maxi(n, p.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for p: PackedFloat32Array in parts:
		for i in p.size():
			out[i] += p[i]
	return out


static func _lowpass(src: PackedFloat32Array, width: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(src.size())
	var acc := 0.0
	for i in src.size():
		acc += src[i]
		if i >= width:
			acc -= src[i - width]
		out[i] = acc / width * 1.8
	return out


static func _noise(dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var env := pow(1.0 - float(i) / n, 3.0)
		out[i] = randf_range(-1.0, 1.0) * vol * env
	return out
