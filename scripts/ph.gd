class_name PH
extends RefCounted
## Shared enums and tuning numbers. Change gameplay balance here first.

enum Team { NONE, HUNTER, PROP }
enum Phase { LOBBY, HIDING, HUNTING, ROUND_OVER, MATCH_OVER }
## What is played (1.30.0). Only append: it is synced and saved as a number. In the shooter modes (all but the first)
## everybody is Team.HUNTER and `side` says with whom; HIDING is the countdown, HUNTING the fight.
enum Mode { PROP_HUNT, TDM, FFA, ROOM, BOMB, ZOMBIES }
const MODE_NAMES := ["Prop Hunt", "Team Deathmatch", "Free for All", "Hold the Room", "Bomb", "Zombies"]
## What somebody typed ("tdm", "zombies", "Team Death", "2") as a mode, or -1.
static func mode_from_name(t: String) -> int:
	t = t.strip_edges().to_lower().replace("_", " ")
	if t.is_empty():
		return -1
	if t.is_valid_int():
		return int(t) if int(t) >= 0 and int(t) < MODE_NAMES.size() else -1
	for i in MODE_NAMES.size():
		if str(MODE_KEYS[i]) == t.replace(" ", "") or str(MODE_NAMES[i]).to_lower().begins_with(t):
			return i
	return -1


const MODE_KEYS := ["prophunt", "tdm", "ffa", "room", "bomb", "zombies"]
const MODE_LINES := ["Hide as a thing, or find who did", "Red against Blue, first team to the kill limit", "Everyone for themselves",
	"Stand in the marked room to score. It moves.", "Plant the bomb or stop it. One life a round", "Survive the rounds together. Best with 1 to 4 players"]
const MODE_LEAST := [2, 2, 2, 2, 2, 1] # players a round needs
## (1.32.0) Party Mix: a whole evening in one press, these five games in a row: [mode, night, its own rules, what it is called].
## The best in each game get party points (PARTY_POINTS); the most of them at the end is the champion.
const PARTY := [
	[Mode.PROP_HUNT, false, {}, "Prop Hunt"],
	[Mode.ROOM, false, {"goal": 120, "time": 6.0}, "Hold the Room"],
	[Mode.PROP_HUNT, true, {}, "Prop Hunt at night"],
	[Mode.BOMB, false, {"goal": 3, "swap": 2}, "Bomb"],
	[Mode.ZOMBIES, false, {"last": 5}, "Zombies: five rounds"],
]
const PARTY_ROUNDS := 2 # rounds of Prop Hunt in it
const PARTY_POINTS := [5, 3, 2, 1] # first, second, third and fourth of each game
const MODE_MOST := [16, 12, 12, 12, 12, 4] # ...and how many it is made for (practice bots stop there; friends are never turned away)
const RED := 1
const BLUE := 2
const SIDE_NAMES := ["", "Red", "Blue"]
const SIDE_COLORS := [Color(0.9, 0.9, 0.9), Color(0.86, 0.18, 0.13), Color(0.16, 0.42, 0.88)]
const SIDE_SHIRTS := [Color(0.5, 0.5, 0.5), Color(0.62, 0.06, 0.05), Color(0.05, 0.16, 0.56)]

# --- The shooter modes (Firefight, Gunner; the guns themselves are in Arsenal) ---
const FIGHT_WALK := 5.4 # m/s
const FIGHT_SPRINT := 8.2
const FIGHT_START := 0.10 # s from a stand to a run...
const FIGHT_STOP := 0.08 # ...back...
const FIGHT_AIR := 0.55 # ...and in the air
const SLIDE_TIME := 0.75
const SLIDE_SPEED := 10.2
const SLIDE_WAIT := 0.45 # s between two slides
# (1.35.1) How people move in the shooter modes but Bomb: like the old round-based shooters (Gunner.old_moves()).
# Their numbers, put into metres for this game's 1.6 m eye: walk 5 m/s, sprint half as fast again, only for a while.
const OLD_WALK := 5.0
const OLD_SPRINT := 7.5
const OLD_BACK := 0.7 # backwards...
const OLD_SIDE := 0.8 # ...and sideways the legs are slower
const OLD_CROUCH := 0.65
const OLD_PRONE := 0.15 # (a crawl, about 0.75 m/s)
const OLD_ADS := 0.55 # at the eye (scoped: OLD_ADS_SCOPE)
const OLD_ADS_SCOPE := 0.42
const OLD_SPRINT_TIME := 4.0 # s of sprint in a full breath (Runner's Fizz: twice)
const OLD_SPRINT_PAUSE := 0.3 # s before the breath comes back...
const OLD_SPRINT_REFILL := 2.6 # ...and from empty to full
const OLD_SPRINT_AGAIN := 1.0 # s of breath it takes to sprint again after running dry
const OLD_LAND := 0.4 # s the legs take to get going again after a landing...
const OLD_LAND_SLOW := 0.5 # ...from this part of the speed
const OLD_HOP := 0.9 # s after a landing a jump is lower...
const OLD_HOP_LOW := 0.55 # ...this part of the height (no bunny hops)
const OLD_LEGS := 1.07 # Runner's Fizz: this much faster
const DIVE_SPEED := 7.2 # m/s: sprint, then crouch: a dive forward onto the belly
const DIVE_UP := 2.5 # m/s up (about 0.3 m high, 3.6 m far)
const DIVE_SKID := 0.28 # s it slides on after the landing
const PRONE_HOLD := 0.35 # s of holding crouch that lays one down
const PRONE_DOWN := 0.42 # s down onto the belly, the gun out of action...
const PRONE_UP := 0.5 # ...and up again
const PRONE_EYE := 0.42
const PRONE_HEIGHT := 0.8 # the collision capsule lying down
const MANTLE_LOW := 0.45 # m: jump at a ledge this high (to MANTLE_HIGH) and climb up onto it or over it
const MANTLE_HIGH := 1.55
const MANTLE_TOP := 1.75 # (from a jump: at most this high over the floor it left: the dead climb 1.9)
const FIGHT_READY := 5.0 # s of countdown before a fight
const FIGHT_RESPAWN := 3.5 # s out
const FIGHT_SHIELD := 1.4 # s nobody can hurt a player who just came back (until it shoots)
const FIGHT_HEALTH := 100 # (prop hunt's people have PLAYER_HEALTH)
const FIGHT_HEAL_WAIT := 4.5 # s without a hit until the health comes back...
const FIGHT_HEAL := 45.0 # ...a second
const FIGHT_ASSIST := 25 # health taken from somebody within FIGHT_ASSIST_TIME s of their end makes an assist
const FIGHT_ASSIST_TIME := 8.0
const FIGHT_MULTI := 4.0 # s between two kills that count as a double
const FIGHT_OVER_TIME := 22.0 # the results of a fight
## Kills a side needs: more people, more kills, so that a match lasts about as long.
static func tdm_goal(players: int) -> int:
	return clampi(roundi((20 + players * 5) / 5.0) * 5, 30, 75)


const TDM_TIME := 480.0
static func ffa_goal(players: int) -> int:
	return clampi(10 + players * 2, 15, 30)


const FFA_TIME := 480.0
const FIGHT_GRENADE_RADIUS := 6.0
const FIGHT_GRENADE_NEAR := 1.6 # m: this close it is the full FIGHT_GRENADE_DAMAGE...
const FIGHT_GRENADE_DAMAGE := 120.0
const FIGHT_GRENADE_EDGE := 18.0 # ...and this much at the edge
const FIGHT_GRENADE_FUSE := 1.7
const FLASH_REACH := 16.0 # m (1.32.0): a flashbang blinds no one further off...
const FLASH_TIME := 3.2 # ...and for at most this long (looking straight at it, close by)
const FIGHT_GRENADE_SPEED := 15.0
const BASH_EVERY := 0.75 # s between two blows with the gun (F)
const BASH_RANGE := 2.1
const BASH_DAMAGE := 55 # two of them, or one after a couple of shots; from behind one is enough
const PERK_QUICK_LOAD := 0.5 # drinks of the zombie mode (Perks)
const PERK_TOUGH := 2.5 # times the health
const PERK_DOUBLE_FIRE := 0.75 # the time between two shots, and every shot is two bullets...
const PERK_DOUBLE_WIDE := 0.45 # ...the second one so many degrees beside the first
const PERK_FRIEND_HEAL := 0.5 # of the wait until the health comes back
const PERK_FRIEND_ALONE := 3 # times it gets somebody up who plays alone; then that machine is empty
const PERK_FRIEND_CHEAP := 500 # what it costs somebody who plays alone
const PERK_BOOM_SPEED := 5.5 # m/s: sliding into the dead faster than that goes off...
const PERK_BOOM_NEAR := 1.45 # ...this close to one...
const PERK_BOOM_RADIUS := 4.6 # ...as far as this...
const PERK_BOOM_WAIT := 2.5 # ...and again after so many seconds
const PERK_BOOM_FADE := 8.0 # m/s each second: how fast the server forgets how fast one slid (1.32.0)
const PERK_LEGS := 1.14
const DOWN_SPEED := 1.1

const DEFAULT_PORT := 24565
const MAX_PLAYERS := 16

# THE OFFICIAL SERVER (the main menu's "Official server" button). If the server moves, change these
# three lines, bump the version and redeploy (docs/server.md). This is only the public
# address players would type anyway; the admin password and SSH details never go in the repo.
const OFFICIAL_SERVER_ADDRESS := "66.179.95.117"
const OFFICIAL_SERVER_PORT := 47197 # the game (ENet, UDP); server/prophunt.service --port
const OFFICIAL_STATUS_PORT := 47198 # the menu's online check (UDP); server/prophunt.service --status-port
const STATUS_QUERY_INTERVAL := 3.0 # s between the menu's status queries
const STATUS_OFFLINE_AFTER := 7.0 # s without a status reply before the menu says "not answering"
const STATUS_PACKET_MIN := 200 # bytes; queries are padded to this, so a reply is never bigger (no amplification)

# LAN discovery: hosts broadcast a small JSON beacon on a fixed UDP port, so friends on the
# same network can click their game in the main menu instead of typing an IP.
const LAN_APP := "prophunt" # beacon "app" tag, so unrelated UDP traffic is ignored
const LAN_PROTOCOL := 1 # bump when the beacon JSON changes shape
const DISCOVERY_PORT := DEFAULT_PORT + 1
const LAN_BEACON_INTERVAL := 1.0 # seconds between beacons
const JOIN_TIMEOUT := 10.0 # s a join may wait for the host before giving up with a clear reason (ENet alone waited ~30 s)
const PING_BROADCAST_INTERVAL := 2.0 # s between the server's ping table broadcasts (clients see everyone's ping)
const LAN_GAME_EXPIRE := 4.0 # a game disappears from the list after this long without a beacon
const LAN_DISCOVERY_TIMEOUT := 20.0 # --discover-join gives up logging after this long

# Round timing (seconds). Can be overridden with --hide-time= / --hunt-time= on the command line.
const SPAWN_MIN_APART := 30.0 # m between a spawn pair's prop and hunter centres (tools/spawn_check.gd)
const BRIGHTNESS_MIN := 0.6 # Settings > Video > Brightness range (1 = as the map is lit)
const BRIGHTNESS_MAX := 1.6
const BRIGHTNESS_NIGHT_MAX := 1.2 # (1.32.0) at night the slider stops here: it may not turn night into day
const HIDE_TIME := 30.0
const HUNT_TIME := 180.0 # fixed hunt time when the host turns automatic off (and the old default)
const HUNT_TIME_FREE_PROPS := 4 # automatic hunt time: the map's own time covers this many props...
const HUNT_TIME_PER_PROP := 10.0 # ...and each prop above that adds this many seconds


const HUNT_TIME_ONE_PROP := 0.7 # (1.32.0) one prop against one hunter: a shorter hunt, so its Last Stand comes before it drags

## Automatic hunt time (1.18.0): the map's default plus HUNT_TIME_PER_PROP for each prop above 4; one prop alone gets less.
static func auto_hunt_time(map_time: float, props: int) -> float:
	if props == 1:
		return roundf(map_time * HUNT_TIME_ONE_PROP)
	return map_time + HUNT_TIME_PER_PROP * maxi(props - HUNT_TIME_FREE_PROPS, 0)
const ROUND_OVER_TIME := 8.0
const LOADING_CARD_MIN := 0.9 # seconds the map-change card stays up at least (then fades)
const MATCH_ROUNDS := 6 # default rounds per match (host setting)
# Footstep sound set per surface kind (Materials kinds); anything else uses the plain "step"
const STEP_SURFACE := {"grass": "grass", "dirt": "grass", "wood": "wood", "wood_floor": "wood",
	"tile": "tile", "vinyl": "tile", "painted": "tile", "plaster": "tile", "carpet": "carpet",
	"fabric": "carpet", "metal": "metal", "painted_metal": "metal", "water": "grass"}
const REVEAL_SURVIVED := Color(0.45, 1.0, 0.55) # end-of-round hiding spot markers
const REVEAL_FOUND := Color(1.0, 0.45, 0.4)
# Gunplay (quality pass 6). Damage, fire rate and the decoy penalty are unchanged.
const AK_SPREAD_BASE := 0.22 # degrees: a first shot while standing still
const AK_SPREAD_MOVING := 1.4 # extra degrees at sprint speed
const AK_SPREAD_AIR := 2.4 # extra degrees while airborne
const AK_BLOOM_PER_SHOT := 0.3 # each AK shot widens the cone...
const AK_BLOOM_MAX := 2.2
const AK_BLOOM_RECOVER := 6.0 # ...and it closes again at this many degrees per second
const WATCHED_RANGE := 18.0 # a hunter this close aiming at a prop shows it "EYES ON YOU"
const WATCHED_HOLD := 0.4 # ...after holding the aim this long (a sweep past does not count)
## How high a jump lifts the feet, props and hunters alike (1.54 until 1.24.0). Any lower and a hunter no
## longer gets near some objects in a School classroom (`tools/hunt_audit.gd -- --jump=M`, where M is 0.15 under this).
## The map tools read this number too.
const JUMP_HEIGHT := 1.1
const HUNTER_STEP_HEIGHT := 0.32 # hunters step onto low objects up to this height (no snagging)
const AK_CROUCH_SPREAD := 0.6 # spread multipliers
const AK_ADS_SPREAD := 0.4
const AK_ADS_FOV := 0.72 # aim down sights: x the player's field of view
const SHOTGUN_ADS_FOV := 0.84 # the shotgun at the shoulder: a closer look, the same spread
const AK_ADS_MOVE := 0.6 # move speed while aiming (no sprinting)
const AK_ADS_TIME := 0.14 # seconds to raise the sights
const AK_RECOIL_UP := [0.5, 0.55, 0.6, 0.6, 0.55, 0.5, 0.45, 0.4, 0.36, 0.32, 0.3] # degrees per shot
const AK_RECOIL_SIDE := 0.3 # degrees of left/right drift once a spray settles in
const AK_RECOIL_RECOVER := 0.6 # share of the climb pulled back after a burst
const GUN_DISTANT_NEAR := 14.0 # gun audio blends from the close to the distant layer
const GUN_DISTANT_FAR := 42.0
const IMPACT_HOLE_LIFE := 10.0 # seconds a bullet hole stays before fading
const IMPACT_HOLE_MAX := 48
# Bullet impact set per surface kind; anything else is "concrete" (decoys use "prop")
const IMPACT_SURFACE := {"grass": "grass", "dirt": "grass", "wood": "wood", "wood_floor": "wood",
	"tile": "tile", "vinyl": "tile", "carpet": "carpet", "fabric": "carpet", "metal": "metal",
	"painted_metal": "metal", "glass": "glass", "water": "water"}
# Practice bots (BotBrain), indexed by difficulty 0 Easy, 1 Normal, 2 Hard
const BOT_DIFFICULTY_NAMES := ["Easy", "Normal", "Hard"]
const BOT_PRACTICE_DEFAULT := 5 # bots the main menu's "Practice vs bots" starts
const BOT_SEE_MULT := [0.55, 1.0, 1.6] # how fast hunters grow suspicious of what they see
const BOT_AIM_SPEED := [3.0, 5.0, 8.0] # aim follow rate (1/s)
const BOT_AIM_SPREAD := [0.16, 0.09, 0.045] # starting aim error (rad), settles while on target
const BOT_FLEE_WATCH := [2.4, 1.6, 1.1] # props run after a hunter stares this long (s)
const BOT_TAUNT_CHANCE := [0.8, 0.55, 0.35] # chance a prop taunts when its taunt timer comes up
const MATCH_SUMMARY_TIME := 12.0
const LOBBY_AUTOSTART_DELAY := 2.0 # listen host autostart (practice bots), and test runs
const LOBBY_COUNTDOWN := 25.0 # dedicated server lobby: s before a round, restarted on each join (--lobby-countdown=S)
const LOBBY_FULL_COUNTDOWN := 5.0 # ...cut to this once the server is full
const PLAYERS_PER_HUNTER := 3 # default team split: 1 hunter per this many players (host can change)

# Combat
const PLAYER_HEALTH := 100
const HUNTER_DAMAGE := 10 # damage one AK bullet does to a prop player
const HUNTER_HEAL_ON_HIT := 2 # hunters regain this much health per bullet that hits a real prop (was 4)
const DECOY_PENALTY := 3 # damage a hunter takes per AK bullet that hits a fake (world) prop (was 2):
# spraying everything only pays off when more than 3 in 5 bullets find real props
const SHOTGUN_DECOY_PENALTY := 2 # per fake pellet, only when the blast hit no real prop (unchanged)
const FIRE_COOLDOWN := 0.12 # AK-47: automatic fire (hold left click), ~8 shots per second
const SHOT_RANGE := 200.0

# Shotgun (hunter weapon 2): 8 pellets in a cone, slower, short range.
const SHOTGUN_PELLETS := 8
const SHOTGUN_SPREAD_DEG := 6.0
const SHOTGUN_RANGE := 35.0
const SHOTGUN_DAMAGE := 7
const SHOTGUN_HEAL := 1 # health per pellet that hits a real prop
const SHOTGUN_COOLDOWN := 0.8
const AK_MAG := 30
const AK_RELOAD_TIME := 1.8
const MAX_SHOT_ORIGIN_OFFSET := 3.0 # server ignores shot origins further than this from the shooter's eyes

# Hunter scanner (Q): a short faint glow on real props nearby, visible only to the hunter who scanned.
const SCANNER_USES := 2
const SCANNER_RANGE := 12.0
const SCANNER_TIME := 1.5
const SCANNER_SWEEP := 0.45 # seconds the pulse takes to reach SCANNER_RANGE (looks only)

# Hunter grenade (G): one per round, thrown by the server, 2 s fuse, falls off to the edge of its radius.
const GRENADE_USES := 1
const GRENADE_FUSE := 2.0
const GRENADE_RADIUS := 4.0
const GRENADE_SHAKE_DEG := 2.2 # camera shake right beside the blast...
const GRENADE_SHAKE_RANGE := 18.0 # ...fading to nothing this far away
# Grenade (retuned 1.17.0, was 70 linear from the centre and a 12 HP miss penalty): full damage only
# within GRENADE_FULL_RADIUS, then linear to 0 at GRENADE_RADIUS - 43 at 1 m, 29 at 2 m, 14 at 3 m.
# A near-direct hit still finishes the smallest props (~12% have 50 HP or less; median 70); a blind
# toss softens and reveals instead of deleting, and a toss that only hits fakes costs 20.
const GRENADE_DAMAGE := 50
const GRENADE_FULL_RADIUS := 0.5
const GRENADE_THROW_SPEED := 10.0
const GRENADE_THROW_UP := 3.0
const GRENADE_DECOY_PENALTY := 20 # damage the hunter takes if the blast only hits fake props (was 12)

# Props
const TAUNT_COOLDOWN := 4.0
const CLONE_USES := 1 # frozen decoy copy of your disguise, once per round
# Voice chat (1.24.0)
const VOICE_RANGE := 26.0 # m a voice carries
const VOICE_UNIT_SIZE := 4.5 # how far off it is still at full loudness
const VOICE_TAUNT_PACKETS := 25 # 40 ms each: a second of talking near a hunter...
const VOICE_TAUNT_COOLDOWN := 7.0 # ...is a small taunt, this often (s)

# Mischief (1.24.0): voices thrown by hiding props, and ghosts (props that have been found).
const THROW_USES := 2 # thrown voices a prop has each round
const THROW_COOLDOWN := 8.0
const THROW_RANGE := 30.0 # m from the camera to the spot
const HAUNT_RANGE := 18.0 # m: how near a ghost has to be
const HAUNT_KEEP_OFF := 2.0 # m: no rattling this near to a prop that still hides
const GHOST_TIP_KEEP_OFF := 3.0 # (1.32.0) m: a ghost tips a fake prop over only this far from any prop that still hides...
const GHOST_TIP_TALLEST := 1.0 # ...and only a light one, no taller than this
const GHOST_TOY_REACH := 1.6 # m from the spot a ghost rattles to a toy that rings
const GHOST_WISP_EVERY := 0.7 # s: how often another ghost's wisp puffs (only ghosts see it)
const HAUNT_LAMP_COOLDOWN := 18.0
const HAUNT_LAMP_TIME := 2.8 # s the lamps flicker
const HAUNT_LAMP_REACH := 8.0 # m from the spot to a lamp
const HAUNT_RATTLE_COOLDOWN := 7.0
const LURE_TIME := 12.0 # s: a fake prop shot this soon...
const LURE_RANGE := 2.5 # ...and this near (m) was shot because of the thrown voice or the ghost
const SCORE_LURE := 1
const CRACK_TIME := 4.0 # cracks show on a hit prop this long, then fade (it may hide again)
# A prop that survives a hit gets a short escape burst, with a cooldown.
const SPEED_BURST_TIME := 1.0
const SPEED_BURST_COOLDOWN := 10.0
const SPEED_BURST_MULT := 1.6
const BURST_WAIT := 1.5 # s: hit while frozen, the burst waits this long for the first step
# Careful mode (1.29.0): a prop holds the aim key.
const CAREFUL_SPEED := 1.2 # m/s
const CAREFUL_TURN := 15.0 # degrees a notch of the wheel
const CAREFUL_VIEW := Vector2(1.75, 0.25) # the camera's distance: this much times the prop's diagonal, and this much more
const CAREFUL_ABOVE := 0.2 # the view turns round a point this much of that distance above the prop's middle
const CAREFUL_HUSH := 9.0 # dB quieter than walking
const KILL_CAM_TIME := 2.5 # a found prop watches itself break apart, then whoever found it
const INFECTION_PLAYERS := 8 # infection mode starts with one hunter for every this many players
# A lone hunter (a round that started with one) comes back once (1.27.0): in three-player games the Last Stand
# rifle ended the round with its first hit. The rifle still kills with one shot.
const SECOND_LIFE_DELAY := 4.0 # s out of the round (after the kill cam)
const SECOND_LIFE_TIME := 40.0 # the hunt clock is topped up to at least this
const SECOND_LIFE_TIRED := 50 # health after shooting one fake too many; 100 after the rifle
const FOUND_JOIN_DELAY := 4.0 # s after being found before a prop joins the hunters (host option; after the kill cam)
# Spectator free camera (V when out): fly speed and the Shift boost.
const FREE_CAM_SPEED := 12.0
const FREE_CAM_FAST_MULT := 3.0
const FREE_CAM_BOT_FLIGHT := 0.8 # --bot-freecam test hook: seconds of fast climbing
const AUTO_TAUNT_INTERVAL := 45.0 # during the hunt, a prop that hasn't taunted this long taunts automatically
# When exactly (1.29.0, TauntClock): one prop after the other, and the prop it is about sees a fuse burn first.
const FIRST_TAUNT := 15.0 # s into the hunt before the first one
const TAUNT_GAP := 8.0 # s between two of them, where the number of quiet props allows it
const FUSE_TIME := 10.0 # s a prop is warned
const FUSE_DB := -21.0 # how loud its own fuse fizzes for it
const LAST_CALL_TIME := 60.0 # the last minute of a hunt...
const LAST_CALL_INTERVAL := 30.0 # ...they come this often...
const LAST_CALL_GAP := 6.0
const LAST_CALL_LEAST := 100.0 # ...but not in a hunt that is shorter than this from the start
const EAR_RANGE := 25.0 # m: a "?" outside the picture gets an arrow at its edge
const TAUNT_KINDS := 6 # taunt sounds everybody has (Sfx "taunt0".."taunt5")
const TAUNT_ALL := 16 # and the ones from the locker (Progress.TAUNTS; 1.32.0: six more)
# The taunt wheel (1.17.0): hold the taunt key, pick a size, release. Bigger taunts are louder and
# longer (more sounds in a row, a longer "?" over the prop for hunters) and score more; the cooldown
# after a taunt follows its size, so big ones score a little faster but give the prop away more.
# A quick tap is a small taunt (as before). Auto-taunts stay small and score nothing.
const TAUNT_TIERS := [
	{"name": "Small", "points": 1, "cooldown": 4.0, "sounds": 1, "db": 2.0, "marker": 1.6},
	{"name": "Medium", "points": 2, "cooldown": 7.0, "sounds": 2, "db": 7.0, "marker": 2.4},
	{"name": "Big", "points": 3, "cooldown": 10.0, "sounds": 3, "db": 12.0, "marker": 3.2},
]
const TAUNT_TAP_TIME := 0.22 # s: a press shorter than this is a quick small taunt (no wheel)
const TAUNT_WHEEL_PICK := 40.0 # px of mouse travel before the wheel picks a direction
# Overhead name tags (1.12.0): fixed on-screen size paper tags, faded by distance, stacked when they overlap.
const NAME_TAG_PIXEL := 0.0011 # Label3D pixel_size with fixed_size (about 0.65 screen px per tag px at 900p)
const NAME_TAG_FONT := 40
const NAME_TAG_FADE := Vector2(16.0, 36.0) # teammates: full until x m, gone at y m
const NAME_TAG_FADE_SPECTATOR := Vector2(35.0, 80.0) # spectators read the whole map
const NAME_TAG_MAX_LIFT := 4 # most tags stacked above one another before they just overlap
const DISGUISE_RANGE := 6.0
const UNSTUCK_COOLDOWN := 3.0
# Prop health = PROP_HEALTH_BASE + PROP_HEALTH_PER_SIZE * cube root of the volume in m^3, clamped (1.32.0; it was
# 40 + 60 * square root, 40 to 150: a bottle took as many bullets as a chair). Crate (1 m^3) = 100, a mug or a bottle
# about 20, a chair about 65, a couch about 115, a car 200. Thin flat things (a rug) a little less again.
const PROP_HEALTH_BASE := 10.0
const PROP_HEALTH_PER_SIZE := 90.0
const PROP_HEALTH_MIN := 20
const PROP_HEALTH_MAX := 200
const PROP_HEALTH_FLAT := 0.8 # for things whose thinnest side is under PROP_FLAT_SIDE
const PROP_FLAT_SIDE := 0.06 # m

# Scoring
const SCORE_FIND := 3 # hunter finds a prop
const SCORE_HUNTERS_WIN := 2 # every hunter, when hunters win
const SCORE_SURVIVE := 3 # every prop still alive at the end
const SCORE_TAUNT := 1 # per small taunt (TAUNT_TIERS has the medium and big scores)
const TAUNT_NEAR := 28.0 # (1.32.0) m: a taunt pays in full only with a living hunter this close; from further away 1 point...
const TAUNT_SCORED_MOST := 5 # ...and only this many taunts score in a round (after that they still put the fuse out)

# Players who walked away, and voting somebody out (1.27.0, HouseRules).
const AWAY_AFTER := 90.0 # s without touching anything: they sit out (a warning comes at two thirds)...
const AWAY_SLOW := 0.35 # ...where the clock runs this fast for a hidden prop, and for somebody watching
const AWAY_LEAVE := 300.0 # a dedicated server gives their place to somebody else after this much more
const KICK_LEAST := 3 # people who have to be here for a vote
const KICK_TIME := 30.0 # s to vote
const KICK_AGAIN := 90.0 # s before the same player may ask again
const KICK_SPARED := 180.0 # s nobody can ask again about somebody the players kept
const KICK_BAR := 600.0 # s before somebody who was thrown out may come back

# One extra tool for each hunter, picked while the props hide (1.27.0, HunterKit).
const VEST_HEALTH := 40
const WHISTLE_USES := 2
const WHISTLE_RANGE := 18.0 # (1.32.0, was 25: it reached half the map through walls)
const WHISTLE_COOLDOWN := 15.0
const SENSOR_USES := 2
const SENSOR_RANGE := 8.0 # (1.32.0, was 5)
const SENSOR_REACH := 3.5 # m: how far a hunter can stick one
const SENSOR_SPEED := 0.3 # m/s: slower than this goes unnoticed (1.32.0, was 0.5: creeping props got by)
const SENSOR_PICKUP := 2.2 # m: a hunter this near to their own sensor takes it back with the same key
const SENSOR_PAUSE := 2.5 # s between two beeps

# How a prop moves by its weight (1.27.0, PropFeel.heft: 0 = a mug, 1 = a piano). [light, heavy]
const PROP_START := [0.05, 0.3] # s to full speed...
const PROP_STOP := [0.05, 0.22] # ...and to a stop
const PROP_COAST := [0.45, 0.85] # s a ball or a thing on wheels runs on when you let go (freezing stops it at once)
const PROP_JUMP := [1.0, 0.75] # part of JUMP_HEIGHT
const PROP_KICKED := [1.45, 0.4] # part of HIT_KNOCKBACK

# Points for daring and side jobs (1.27.0, PropJobs). They are paid out when the player is found or the round
# ends, so the scoreboard never tells a hunter who is near.
const HIDDEN_EVERY := 60.0 # s alive in the hunt
const SCORE_HIDDEN := 1
const CALL_NEAR := 3.0 # m: a hunter this close, in plain view...
const CALL_TIME := 1.5 # ...for this long in all (s)...
const CALL_GONE := 6.0 # ...who then goes this far away without having hit you: a close call
const CALL_COOLDOWN := 12.0
const CALL_MOST := 4 # a round
const SCORE_CALL := 1
const MOVE_FAR := 10.0 # m from the last place you settled in...
const MOVE_SETTLE := 4.0 # ...and still for this long: a new hiding place
const MOVE_MOST := 3 # a round
const SCORE_MOVE := 1
const JOB_FIRST := 6.0 # s into the hunt
const JOB_NEXT := 8.0 # s after the last one
const JOBS_MOST := 3 # a round
const SCORE_JOB := 2
const JOB_WATCH_RANGE := 7.0
const JOB_TAUNT_RANGE := 14.0
const JOB_LEFT_TIME := 20.0 # (1.32.0) s a room counts as one a hunter just left
const JOB_BEHIND := 2.0 # m behind a hunter's back
const JOB_BIG_LIVE := 10.0 # s alive after a big taunt
const JOB_SKIPS := 1 # side jobs a prop may skip a round

# Footsteps: metres walked per step sound
const HUNTER_STRIDE := 2.0
const PROP_STRIDE := 1.4

const CHAT_MAX_LENGTH := 120
const MOTD_MAX_LENGTH := 120 # host's lobby welcome message, also sent once in chat on join

# Crosshair (hunters and the armed Last Stand prop): Esc menu presets, saved in Settings.
const CROSSHAIR_BASE_SIZE := 30 # font size at 1x
const HUD_HEALTH_BAR_WIDTH := 260.0 # px, bottom-left status panel
const HUD_LOW_HEALTH := 0.35 # below this share of max health the screen edge pulses red
const KEYS_SHOWN := 25.0 # s the line of keys stays under the clock (Settings.key_hints)
const CROSSHAIR_SIZE_MIN := 0.5
const CROSSHAIR_SIZE_MAX := 2.0
const CROSSHAIR_COLORS := {
	"white": Color(1.0, 1.0, 1.0),
	"green": Color(0.35, 1.0, 0.4),
	"red": Color(1.0, 0.25, 0.22),
	"cyan": Color(0.35, 0.95, 1.0),
	"yellow": Color(1.0, 0.9, 0.3),
	"magenta": Color(1.0, 0.45, 0.95),
}

# Networking smoothing: higher = remote players follow their real position more tightly.
const REMOTE_SMOOTHING := 18.0
const OCCLUSION_DB := 7.0 # footsteps/taunts lose this much per wall or floor in the way (up to 2)
const OCCLUSION_CUTOFF_HZ := 1600.0 # ...and are low-passed here (one wall; two walls: half)
const MUSIC_INTENSITY_TIME := 30.0 # s: the last stretch of a hunt adds the intensity layer
const MUSIC_INTENSITY_DB := -3.0 # the intensity layer, relative to MUSIC_BASE_DB
const HIDE_MUSIC_CUTOFF_HZ := 650.0 # the muffled hunt track while props hide
const REMOTE_EXTRAPOLATE := 0.05 # s: remote players glide on along their velocity this long between updates
const REMOTE_MAX_UPDATE_HZ := 60.0 # velocity from two updates never assumes them closer than this
const INPUT_SYNC_HZ := 30.0 # position/look syncs per second (0 = every physics frame). 30 + the glide above: 4.5x less
# traffic than every frame and smoother remote players (WORKLOG 1.18.0); the glide is tuned for 30.
# Lag compensation (1.17.0): the server keeps ~1 s of every player's position and checks each shot
# against where the targets were when the shooter saw them (the shooter's round trip earlier).
const LAG_COMP_HISTORY_MS := 1000 # position history kept per player
const LAG_COMP_MAX_MS := 300 # most a shot is rewound: a bigger ping (or a faked one) gets no more
const LAG_COMP_EXTRA_MS := 17 # one physics tick: history is sampled before players move each tick
const REMOTE_SNAP_DISTANCE := 6.0

# Physics layers (bit values)
const LAYER_WORLD := 1
const LAYER_PLAYERS := 2
const LAYER_SHOTS := 4 # look-alike shelf stock / set dressing: shots stop on it, movement ignores it


static func phase_name(p: int) -> String:
	match p:
		Phase.LOBBY:
			return "Lobby"
		Phase.HIDING:
			return "Hiding"
		Phase.HUNTING:
			return "Hunting"
		Phase.ROUND_OVER:
			return "Round over"
		Phase.MATCH_OVER:
			return "Match over"
	return "?"


## Weather name for a synced weather id ("off", "rain" or "snow").
static func weather_name(id: int) -> String:
	if id >= 0 and id < WEATHER_NAMES.size():
		return WEATHER_NAMES[id]
	return "off"


## Weather id for a chat/CLI word; -1 when the word is unknown ("off", "rain", "snow").
static func weather_from_name(word: String) -> int:
	var w := word.strip_edges().to_lower()
	if w in ["off", "none", "clear", "0", "false", "no"]:
		return WEATHER_OFF
	if w in ["rain", "rainy", "1"]:
		return WEATHER_RAIN
	if w in ["snow", "snowy", "2"]:
		return WEATHER_SNOW
	return -1


## Grenade damage at `dist` m from the blast (0 outside GRENADE_RADIUS).
static func grenade_damage(dist: float) -> int:
	if dist >= GRENADE_RADIUS:
		return 0
	var f := clampf((dist - GRENADE_FULL_RADIUS) / (GRENADE_RADIUS - GRENADE_FULL_RADIUS), 0.0, 1.0)
	return roundi(GRENADE_DAMAGE * (1.0 - f))


const REMOTE_GAP := 1.0 / 30.0 # s between two places of a player whose PC and line keep up

## How far (s) a remote player is carried on along its velocity, `age` s after its last new place came; `gap` = how far apart (s)
## their places usually come. When the next one is overdue they have stopped: then back to that place, or they would slide half a
## metre on and back after every run (1.29.0).
static func remote_glide(age: float, gap := REMOTE_GAP) -> float:
	return minf(age, REMOTE_EXTRAPOLATE) * (1.0 - smoothstep(1.5 * gap, 3.3 * gap, age))


## That gap, evened out, after another place came `dt` s after the one before.
static func remote_gap(was: float, dt: float) -> float:
	return lerpf(was, clampf(dt, REMOTE_GAP, 0.1), 0.25)


## How far back (ms) a shot from a player with this round trip (ms) is checked, capped.
static func lag_rewind_ms(rtt_ms: int) -> int:
	return clampi(rtt_ms + LAG_COMP_EXTRA_MS, 0, LAG_COMP_MAX_MS)


static func prop_max_health(prop_id: int) -> int:
	var s := PropLibrary.size(prop_id)
	var volume := s.x * s.y * s.z
	var flat := PROP_HEALTH_FLAT if minf(s.x, minf(s.y, s.z)) < PROP_FLAT_SIDE else 1.0
	return clampi(roundi((PROP_HEALTH_BASE + PROP_HEALTH_PER_SIZE * pow(volume, 1.0 / 3.0)) * flat), PROP_HEALTH_MIN, PROP_HEALTH_MAX)


## "1 hunter", "3 hunters": counts in player-facing text (no "hunter(s)").
static func plural(n: int, word: String) -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


static func team_name(t: int) -> String:
	match t:
		Team.HUNTER:
			return "Hunter"
		Team.PROP:
			return "Prop"
	return "Lobby"

# Sprint stamina (hunters) and heavy props: a couch cannot sprint as fast as a paint bucket.
const MIN_ROUND_PLAYERS := 2 # a round needs a hunter and a prop (solo hosts add practice bots)
const STAMINA_MAX := 5.0
const STAMINA_DRAIN := 1.0 # per second while sprinting
const STAMINA_REGEN := 0.9 # per second while not sprinting
const STAMINA_REGEN_DELAY := 0.6 # seconds after sprinting before regen starts
const STAMINA_RECOVER_AT := 0.3 # fraction of the bar needed to sprint again after emptying
const BIG_PROP_SPRINT := 0.72 # sprint multiplier for the biggest props

# Hit feedback: a short camera shake for the shooter and a small knockback for a hit prop.
const SHOOT_SHAKE_DEG := 0.25 # AK shot
const SHOOT_SHAKE_SHOTGUN := 0.9
const SHOOT_SHAKE_SNIPER := 1.2
const HIT_SHAKE_DEG := 1.0 # the victim's camera
const HIT_KNOCKBACK := 3.2 # metres/second pushed away from the shooter

# Anti-cheat: repeated impossible jumps in a client's reported position get it snapped back.
const MAX_SPEED_CHECK := 25.0 # m/s; sprint + speed burst is ~15, so only real teleports trip this
const MAX_SPEED_VIOLATIONS := 3 # consecutive fast checks before a snap
const MAX_SPEED_MIN_INTERVAL := 0.05 # seconds between position samples (avoids burst false positives)
# Server checks on owner-synced actions (1.14.0). Timed actions may reach the server a little early
# because of network jitter, so each check allows a short slack, but never more than one action per
# cooldown on average (the next allowed time moves on from the later of "now" and the last slot).
const SHOT_JITTER_SLACK := 0.06 # s: how early a shot may arrive (capped at half the weapon cooldown)
const DISGUISE_COOLDOWN := 1.0 # s between disguise changes (owner); the server allows 0.25 s jitter
const DISGUISE_JITTER_SLACK := 0.25
const DISGUISE_SERVER_SLACK := 2.5 # m the server allows over DISGUISE_RANGE + the prop camera distance
const ADMIN_LOGIN_TRIES := 5 # wrong /login attempts per player before the server stops listening

# Last Stand: when one prop is left (in a round that started with 2+), it gets a sniper rifle.
const LAST_STAND_MIN_TIME := 60.0 # the hunt clock is topped up to at least this, so the fight can happen...
const LAST_STAND_MAX_TIME := 90.0 # ...and cut to this, so it does not drag
const LAST_STAND_SOLO_MIN := 45.0 # a round that began with one prop: topped up to this, never cut
const LAST_STAND_SOLO_TIME := 30.0 # in a round that started with 1 prop, arm it when this much hunt time is left
const SNIPER_DAMAGE := 100 # one shot takes down a full-health hunter
const SNIPER_COOLDOWN := 1.5
const SNIPER_ZOOM_FOV := 25.0
const SNIPER_AMMO := 5 # rounds in the Last Stand rifle; no reload
const SNIPER_EMPTY_DISARM := 1.0 # s after the last round: the empty rifle is dropped, back to a prop
const SNIPER_EMPTY_BURST := 1.5 # s of escape burst when it is (1.32.0: it used to stand on the spot it gave away)
const SNIPER_REVEAL_TIME := 2.0 # hunters see where a sniper shot came from, for this long
const CLOSE_CALL_LEAST := 2.0 # s a hunter stood right next to a prop that lived, for the Closest call card
const LONG_SNIPE_LEAST := 12 # m, for the Longest snipe card
const MEDIC_CREDIT := 25 # (1.32.0) points for a medic...
const MEDIC_CREDIT_HP := 50 # ...for each this much health a friend got back near them
const SCORE_SNIPE := 4 # (1.32.0, was 2: less than one big taunt)

# Night mode: dark sky, lit lamps, and a flashlight for every hunter.
const FLASHLIGHT_RANGE := 26.0
const FLASHLIGHT_ENERGY := 1.45
const FLASHLIGHT_ANGLE := 33.0
const MAX_FPS_CHOICES := [0, 30, 60, 120, 144, 240] # Esc menu frame caps (0 = unlimited)
const FLASHLIGHT_DRAIN := 0.012 # battery fraction per second while on (~83 s)
const FLASHLIGHT_RECHARGE := 0.02 # battery fraction per second while off
const FLASHLIGHT_MIN_RESTART := 0.12 # an empty light comes back on at this charge (or a manual toggle)
const NIGHT_LIGHT_ENERGY := 2.1 # (was 2.6) extra brightness for the map's own lamps at night

# Graphics quality (Esc > Video): Low = flat colours, no SSAO/glow; Medium = textures, soft normal
# maps, SSAO/glow; High = full-strength normal maps and stronger SSAO/glow. Rendering only, never synced.
const GRAPHICS_QUALITY_NAMES := ["Low", "Medium", "High"]
const GRAPHICS_EXPOSURE_DAY := 0.75
const MOONLIGHT := 0.62 # the same on every quality: nobody may see more at night than the others (was 0.16)
const GRAPHICS_EXPOSURE_NIGHT := 0.92 # (was 1.05)
const GRAPHICS_EXPOSURE_WEATHER_DAY := 0.76
const GRAPHICS_EXPOSURE_WEATHER_NIGHT := 0.9 # (was 1.0)
const GRAPHICS_GLOW_DAY := 0.28
const GRAPHICS_GLOW_NIGHT := 0.5
const GRAPHICS_LAMP_DAY_SCALE := 0.75 # daytime point lamps are fill only, so they don't blow out ceilings

# Weather (host setting): rain/snow falls around the local camera, with a grey sky and a dimmer sun.
const WEATHER_OFF := 0
const WEATHER_RAIN := 1
const WEATHER_SNOW := 2
const WEATHER_NAMES := ["off", "rain", "snow"]
const SKY_NIGHT_CHANCE := 0.45 # (1.32.0) the sky by itself: after a day round; never two nights, so about a third of them
const SKY_WEATHER_CHANCE := 0.2 # rain or snow (never in the first round: the draw is made after a round)
const RAIN_INDOORS_DB := 11.0 # (1.32.0) the rain and the wind this much quieter under a roof
const WEATHER_SKY_GREY := Color(0.42, 0.47, 0.55) # map sky colours fade into this
const WEATHER_SKY_BLEND := 0.85 # how far the sky moves towards the grey
const WEATHER_SUN_DAY := 0.52 # directional light energy on a rainy day (clear day maps use 1.1)
const WEATHER_SUN_NIGHT := 0.34 # the moon behind the clouds (was 0.1)
const WEATHER_FOG_COLOR := Color(0.52, 0.57, 0.64)
const WEATHER_FOG_NIGHT := Color(0.13, 0.155, 0.21)
const WEATHER_FOG_DENSITY := 0.006 # light haze, thinner than night fog
const WEATHER_RADIUS := 13.0 # particles are emitted in this drum around the local camera
const WEATHER_RAIN_HEIGHT := 8.0 # rain is emitted this far above the camera
const WEATHER_SNOW_HEIGHT := 6.0
const RAIN_LIFETIME := 1.1
const RAIN_SPEED_MIN := 15.0
const RAIN_SPEED_MAX := 20.0
const RAIN_STREAK := Vector3(0.007, 0.6, 0.007) # half width and length of a streak (see MapWeather)
const RAIN_COLOR := Color(0.78, 0.84, 0.93, 0.42)
const RAIN_VOLUME_DB := -14.0
const AMBIENCE_DB := -12.0 # indoor room tone / outdoor birds-and-breeze beds (files at about -26 dB RMS)
const MUSIC_BASE_DB := -9.0 # phase music level before the Music volume slider (files mastered at about -17 dB RMS)
const SNOW_LIFETIME := 5.5
const SNOW_SPEED_MIN := 1.0
const SNOW_SPEED_MAX := 2.2
const SNOW_FLAKE := 0.02 # flake radius
const SNOW_COLOR := Color(1.0, 1.0, 1.0, 0.9)

# Scope sway: while scoped in, the view drifts slowly. Hold Shift to steady it for a limited time.
const SCOPE_SWAY_DEG := 0.9 # maximum drift amplitude at the scope edge
const SCOPE_SWAY_SPEED := 1.1 # how fast the drift wanders
const SCOPE_STEADY_TIME := 3.0 # seconds of steady aim available per time scoping in
const SCOPE_STEADY_SCALE := 0.05 # residual drift while steadying (not fully still)

# A found prop coming apart (1.29.0, PropBreak). Speeds in m/s at the moment it breaks; looks only, never synced.
const BREAK_TIME := 2.0 # s until the last piece is gone: nothing may lie around that could be taken for a prop
const BREAK_FADE := 0.3 # s a piece takes to shrink away
const BREAK_BEND := 0.12 # s until metal, cardboard and the like are buckled
const BREAK_BURST := 1.7 # every piece, away from the middle
const BREAK_LIFT := 1.9 # ...and up
const BREAK_HIGH := 3.8 # none much faster upwards than this, so that all have landed before they go
const BREAK_SPIN := 5.0 # rad/s
const BREAK_OPEN := 2.8 # rad/s: the sides of a box fall open
const BREAK_FALL := 9.0 # rad/s each second: a sheet standing on its edge falls over
const BREAK_ASIDE := 3.2 # at most this fast a piece makes room for the one who falls out
const BREAK_BULLET := 1.9 # one bullet: the pieces round the hole, along the shot
const BREAK_SHOT := 4.5 # a load of pellets: everything, along the shot
const BREAK_BLAST := 5.0 # a grenade: everything, away from it

# Between the rounds (1.29.0, LobbyDesk). The 25 s of LOBBY_COUNTDOWN are only for the first round of a match.
const LOBBY_READY_COUNTDOWN := 3.0 # s from "everybody is ready" to the round
const LOBBY_NEXT_COUNTDOWN := 10.0 # s before the other rounds of a match, once everybody's map is there
const LOBBY_LOAD_WAIT := 20.0 # a slow PC that still builds its map holds the countdown this long, not longer
const LOBBY_READY_WAIT := 5.0 # ...and this long when everybody else is ready
const LOBBY_HOLD := 30.0 # the one who runs the match has the Match menu open: the countdown waits this long at most
const LOBBY_WORD_WAIT := 0.6 # the server builds its map once every PC has heard which one it is, or after this long
const ROUND_OVER_AFTER_FILM := 6.4 # the round-over screen next to the play of the round (ROUND_OVER_TIME without one)
const ROUND_VOTE_LEAST := 3.0 # everybody ready on the round-over screen: the vote cards stay up this long all the same
const MATCH_RESULTS_LEAST := 6.0 # ...and the match results this long

# The duel (1.29.0, LastStand, DuelHud)
const LAST_STAND_HEAD_START := 5.0 # s at its start: nobody can shoot or be hurt, the clock stands still...
const LAST_STAND_HEAD_MORE := 2.0 # ...longer for every hunter after the first...
const LAST_STAND_HEAD_MOST := 9.0 # ...up to this
const HEAD_START_SPEED := 1.15 # the sniper runs this much faster in that time, and does not get tired
const CALL_QUIET := 20.0 # s without a shot from the sniper before the hunters are told the room
const CALL_SHOWN := 5.0 # s the mark on that room stays
const CALL_BIG_ROOM := 120.0 # m2: in a bigger one (and outdoors) they are told a place near the sniper instead...
const CALL_LONG_ROOM := 16.0 # ...the same in long corridors...
const CALL_AREA := 8.0 # ...not further away from the sniper than this
const SNIPER_HIP_SPREAD := 3.0 # degrees without the scope, standing still (through the scope: none)
const SNIPER_HIP_MOVING := 2.5 # more at sprint speed...
const SNIPER_HIP_AIR := 2.5 # ...or in the air
const SNIPER_HIP_MOST := 5.5
const SNIPER_SCOPE_IN := 60.0 # (field of view) while the scope comes up the cone closes, from here on
const BULLET_CRACK := 3.0 # m: a hunter hears the rifle bullet that goes past this close
const SCOPED_MOVE := 0.5 # walking speed with the eye at the scope
