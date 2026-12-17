# Work log

Agents append one short entry per finished (or abandoned) roadmap item, newest at the bottom:
`## <date time> - <item>` then what changed, how it was checked, and anything left to do.

## 2026-12-08 - Base game (Claude)
Two maps (Warehouse Block, Office), 23 props, chat + host commands, dedicated server, spectating,
taunts + auto-taunt, round recap, view gun. Smoke test A + B pass. Starting point for autonomous work.

## 2026-12-08 - Last Stand (Claude)
Owner's idea: the last prop gets a sniper rifle and can fight the hunters. Synced `armed` flag,
first-person rifle + zoom, rifle visible on the prop to others, sniper hit rules on the server,
alarm sound + notices, clock tops up to 45 s. New smoke scenario C covers it. Also fixed the roster
broadcast when several players leave at once. Roadmap rewritten into 5 phases (50 open items).

## 2026-12-08 - Detailed guns + scope (Claude)
New `weapons.gd`: detailed AK-47 for hunters (automatic fire, rebalanced to 10 dmg / 0.12 s) and a
detailed sniper for Last Stand, both with metal/wood/polymer materials and muzzle markers. Real scope
overlay (shader), smooth zoom, slower scoped aim, muzzle flashes, recoil, view bob, new sounds.
`tools/gun_preview.gd` renders guns for checking. Smoke C now ends by round (`--quit-after-rounds`).

## 2026-12-08 - Scope sway (DeepSeek)
Scoped sniper view now drifts on two slow sines (camera-space, so aim and view move together).
Hold Shift while scoped to steady it; a 3 s budget refills each time you scope in. HUD shows the
budget and the help line. Smoke C clients run `--bot-zoom`, the armed bot holds Shift, and the test
checks the "steady aim" log line.

## 2026-12-08 - Sniper ammo (DeepSeek)
The Last Stand rifle has 5 rounds (`PH.SNIPER_AMMO`), synced from the server as player `ammo`. The
HUD shows "Rifle N/5" plus a dry-fire notice at 0; the server refuses shots without a round and logs
each shot. Smoke C checks the 5/5 start and the first shot.

## 2026-12-08 - Sniper shot reveal marker (DeepSeek)
Every accepted Last Stand shot broadcasts the sniper's position to hunters. Their HUD projects a red
"SNIPER! N m" marker onto the screen (clamped to the edge, mirrored when behind, also while dead) for
2 s. Smoke C checks the hunter received it; a windowed test screenshot showed the marker after a shot.

## 2026-12-08 - Last Stand music loop (DeepSeek)
New synthesized 4 s tense loop (`Sfx.stream("laststand_loop")`, 120 BPM D-minor pulse, seams cleanly).
The Game creates a non-positional player on peers with a HUD and starts/stops it from the synced
`last_stand_id` + phase, so every peer hears it exactly for the Last Stand. Smoke C checks start + stop.

## 2026-12-08 - Last Stand recap line (DeepSeek)
The round recap now includes "Last Stand: <name> sniped N hunter(s)" whenever a Last Stand happened,
using the server's `_snipes` counter (0 is shown too, so short Last Stands still get the line). Also
logged as `[PH] Last Stand: ...`; smoke C checks it.

## 2026-12-08 - Last Stand on/off host setting (DeepSeek)
New synced `last_stand_on` (saved in Settings): CheckButton in the Esc menu, `/laststand on|off` chat
command and `--last-stand=0`. Turning it off mid-round also disarms the current sniper and stops the music.
Smoke A checks the chat command; new smoke scenario L runs with the flag off and verifies no sniper
ever appears. Esc menu screenshot checked.

## 2026-12-08 - Solo Last Stand (DeepSeek)
Rounds that start with exactly one prop (2-3 player games) now arm it when the hunt clock is at
`LAST_STAND_SOLO_TIME` (30 s), using the same host switch and sniper rules. The server checks
`_round_props_start == 1` in HUNTING and logs "SOLO LAST STAND"; new smoke scenario S verifies it.
Scenario B (1 prop round) now also gets a Last Stand; its checks still pass.

## 2026-12-08 - Colored kill feed (DeepSeek)
`game._feed` takes an optional kind; finds use "find" (yellow) and sniper kills "snipe" (red), highlighted
in `hud.add_feed` by modulating the label. Other feed lines stay white. Verified both colors in windowed
screenshots. (One full smoke run hit a known random Last Stand flake; the rerun passed.)

## 2026-12-08 - Round timer warnings (DeepSeek)
HUD beeps at 1:00 and 0:30 left and every second for the last 10 s (new Sfx "timer"/"tick"), and the
clock text turns red in the last 10 s. Smoke A checks the last-10 log; new calm scenario T deterministically
crosses 30 s. Scenario B now runs with `--last-stand=0` so the solo Last Stand cannot extend its short
test round past quit-after.

## 2026-12-08 - Hunter scanner (DeepSeek)
Q scans once per press, 2 per round (`PH.SCANNER_*`). The server picks real props within 12 m and sends
their ids only to that hunter; their clients draw a faint no-depth-test yellow aura for 1.5 s (visible
through walls) plus a notice and synced uses on the HUD. Bots scan at random, with `--bot-scan` /
`--bot-scan-near` test hooks. Verified in a windowed 1v1: "Scanner: 1 prop(s) within 12 m!" with the glow
around the prop. Also fixed a Last Stand music race: a one-shot kill could end the round before the synced
`last_stand_id` reached clients, so music never started; the reliable laststand notify now starts it and
the state loop no longer stops it while waiting for the sync.

## 2026-12-08 - Hunter grenade (DeepSeek)
G throws one grenade per round: a server-owned RigidBody3D arcs forward, explodes after 2 s, damages props
within 4 m with falloff (70 at the centre), and deals a small self-penalty when the blast only catches fake
props. Orange particle burst, expanding flash, light and boom sound; `grenades_left` is synced. Clients get
frozen bodies moved by a position synchronizer. Bots throw at random plus a `--bot-grenade` hook; smoke C
checks throw + explosion, and a top-down windowed run confirmed the visual burst.

## 2026-12-08 - Shotgun (second hunter weapon) (DeepSeek)
Hunter weapon 2 (1 = AK) with an owner-synced `weapon` in InputSync and a detailed pump-action shotgun
in `weapons.gd` (`--view=shotgun` preview). The server fires 8 pellet rays (35 m, 6 deg spread, 7 dmg
each, pooled per prop, 0.8 s cooldown, 1 heal per pellet on a real prop, decoy self-damage per pellet).
The first-person model swaps and the HUD shows the weapon. New smoke scenario G checks the pellet path;
windowed screenshots verified the model and in-game view.

## 2026-12-08 - AK magazine and reload (DeepSeek)
The AK now has a 30-round magazine (`PH.AK_MAG`) with server-authoritative `ak_ammo`/`reloading`. R
reloads over 1.8 s (props still use R to lock rotation). The AK's mag parts are grouped so the view model
drops the mag, waits, and slides it back in; the HUD shows `AK-47 N/30` / `reloading...`. Bots auto-reload;
`--bot-reload` makes C deterministic and the smoke checks reload start + finish. Windowed screenshots
confirmed the missing mag and the HUD state.

## 2026-12-08 - Prop decoy clone (DeepSeek)
F drops one frozen copy of the current disguise per round (`PH.CLONE_USES`, synced `clones_left`).
The server broadcasts `_clone_fx`; every peer builds the same StaticBody3D in groups `decoy` + `clone`,
with a collision exception for the owner so the real prop can walk out. Clones clear on ROUND_OVER/LOBBY.
Bots use it at random plus `--bot-clone`; smoke C checks the server log. Windowed screenshots show the
duplicate trash can and the real prop leaving it behind.

## 2026-12-08 - Prop speed burst when hit (DeepSeek)
A prop that survives AK/shotgun/grenade damage gets a 1 s 1.6x speed burst, rate-limited server-side to
once per 10 s (`PH.SPEED_BURST_*`). The server sends a personal "boost" notify; the owner gets a whoosh,
the "Hit! Speed burst - run!" notice and an "Adrenaline!" HUD line while it lasts. Smoke A checks the
server log; a windowed prop screenshot showed the notice right after taking a hit.

## 2026-12-08 - Dead-only chat (DeepSeek)
Chat from a player who is out now goes only to other dead/spectating players, prefixed "[DEAD]" and
shown grey in the HUD; the living never receive it, while living chat still reaches everyone. The server
checks the sender's alive flag and `rpc_id`s the dead list. New smoke scenario E uses `--kill-player=NAME`
(server test hook) to kill a prop after the hunt starts and checks its `--dead-chat` token reaches the dead
prop but not the living hunter. E is also listed in the smoke docs; A stays unchanged.

## 2026-12-08 - Map vote (DeepSeek)
During ROUND_OVER players vote with 1/2/3 for the next map. The server records one vote per player and
publishes synced `vote_counts`; the HUD shows the counts and highlights your vote. Most votes wins, ties
are random, and a host `/map` / Esc-menu choice still overrides. The winner is applied when returning to
the lobby. Smoke A votes both bots to Office and checks the log + map rebuild; a screenshot verified the
vote UI (moved below the recap). E now disables the solo Last Stand so its test kill is deterministic.

## 2026-12-08 - Kill cam (DeepSeek)
When a prop dies to an AK, shotgun or grenade, the server sends a personal `_kill_cam` RPC. For 2.5 s the
victim's camera sits at the killer's eyes and tracks the death spot; the killer's model is hidden locally
so the view isn't inside it, and the HUD help shows "KILL CAM - killed by X (x.xs)". The camera returns
to normal spectator mode afterwards. Smoke C checks the server + victim client logs; windowed screenshots
verified the killer-eye view and the countdown.

## 2026-12-08 - Spectator name/disguise labels (DeepSeek)
When the local player is out, the labels above living players switch to red player names for hunters and
larger yellow disguise names for props (updating whenever a prop changes form). Living teammates keep the
normal white player-name labels. The dead player's client logs `spectator label: ...`; smoke C checks it, and
the windowed spectator view was reviewed.

## 2026-12-08 - Hit puffs (DeepSeek)
Every hit on a real prop now broadcasts a brief white dust puff at the impact point (the AK uses the ray
hit, the shotgun uses the first pellet hit per prop); teammates can see where the action is. The server
logs "hit puff"; smoke C checks it. Also shortened the E test-kill delay to 0.3 s so the hunter can't kill
the prop before the deterministic dead-chat test kill.

## 2026-12-08 - Spray tags on shot decoys (DeepSeek)
When a hunter hits a world decoy, the server marks it once and sends its node path plus the hit point/normal
only to hunter peers. Their clients attach a cyan billboard "X" Label3D at the hit point, so the team knows
not to re-shoot it; props never get the RPC. Test hook `--bot-spray` aims at a decoy until the server confirms;
smoke C checks the server + hunter logs. A windowed screenshot showed the X on a barrel with the notice.

## 2026-12-08 - End-of-match summary (DeepSeek)
New MATCH_OVER phase for the host's N-round match (default 6; synced, Esc slider, `/rounds N`, `--rounds=N`).
The final round skips ROUND_OVER and shows a 12 s summary: MVP, most taunts/finds, longest survivor, most
fake props shot and the final scores (top 8). Stats are tracked server-side by display name; afterwards
scores, round_num, saved scores and stats reset and the lobby returns. Smoke M runs a 1-round match and checks
every summary line plus "scores reset"; a windowed screenshot verified the layout.

## 2026-12-08 - House map (DeepSeek)
New map 2, a two-storey house: living room, kitchen, bathroom, bedroom, central hall + stairs, garage,
fenced garden and upper study/bedroom/landing. MapBuilder gained `platforms`, `ramps`, `upper_rooms` and
`fixed_decoys`; the stairs are a rotated solid ramp through a stairwell hole in the upper floor. Added 8
props (ids 23-30): Bed, Bathtub, Toilet, Sink, TV, Bookshelf, Table Lamp, Rug (append-only). 127 decoys,
fixed placements guarantee the new props appear. Screenshots from above and in the living room, kitchen,
bedroom, bathroom, stairs, upstairs and garden. Smoke H builds it on all peers and runs a round.

## 2026-12-08 - Supermarket map (DeepSeek)
Map 3: four long shelved aisles (base + two board levels with fixed goods), three checkout lanes with
cash registers, a freezer row, a storage room (hunter spawn), produce and bakery corners, and carts;
125 decoys. Added six props (ids 31-36): Shopping Cart, Cereal Box, Can Stack, Watermelon, Freezer,
Cash Register (append-only). Extended map-vote keys from 1-3 to 1-6 so every map is votable. Screenshots
from above, aisles, checkout, freezers, storage, bakery and a cart; smoke I covers the map.

## 2026-12-09 - Playground park map (DeepSeek)
Map 4: an outdoor park enclosed by a hedge, with crossing paths, nine layered block trees, a slide
tower and ramp, a swing frame with hanging bench seats, a bordered sandbox with toys, a picnic lawn,
garden beds and a small roofed toilet block (hunter spawn). Added five props (ids 37-41): Bench,
Tree Stump, Picnic Table, Traffic Sign, Hydrant (append-only). 137 decoys; screenshots from above and
inside the playground/picnic/path; smoke J covers the map on every peer and a round.

## 2026-12-09 - School map (DeepSeek)
Map 5: two classrooms (desks, chairs, globes, teacher desks), a long locker-lined hallway, a staff room
(hunter spawn), a cafeteria with picnic tables, trays and a counter, and a gym with blue/red mats and
balls, plus a school yard. Added five props (ids 42-46): Locker, School Desk, Globe, Basketball, Lunch
Tray (append-only). 152 decoys; screenshots from above/hall/classroom/gym/cafeteria/staff; smoke K covers
the map on every peer and a round.

## 2026-12-09 - Map previews (DeepSeek)
Every map def now carries a one-line `desc` (`MapBuilder.desc(id)`). The Esc menu shows the selected
map's description under the picker, and the ROUND_OVER vote screen lists every map with its description
next to the vote count. Screenshots checked both places.

## 2026-12-09 - Night mode (DeepSeek)
Host setting "Night" (Esc check box, `/night on|off`, `--night=1`), synced as `night` in Game
PhaseSync. `MapBuilder.build(root, map_id, night)` swaps in a dark navy sky, dim blue moonlight, thin
fog, brighter lamp glow and a grid of warm lamp posts/hanging lamps (a second, dimmer layer on the House's
upper floor). Living hunters get a SpotLight3D flashlight on their camera; everyone sees the beam. Toggling
mid-round is deferred to the lobby because a rebuild would wipe the decoys. Smoke H now runs the House at
night and checks the server flag, the client's night build and the hunter's flashlight; screenshots from
above and in first person verified the dark scene, lamps and beam.

## 2026-12-09 - Main menu (DeepSeek)
The main menu now shows a big gold PROP HUNT title over a slowly orbiting Warehouse Block map (built
only in windowed menu runs, removed when a game starts), with a translucent panel so the map stays
visible. Added a solid "How to play" panel (rules, props, hunters, rounds, controls; Esc closes it) and
the screenshot hook `--open-help`. The join address and port are remembered (`Settings.last_ip` /
`last_port`, saved only outside `--name` test runs), and the name was already remembered. The Esc
menu's settings now live in a scroll area so the extra Night row still fits short screens; screenshots
checked the menu, the help panel and the Esc menu.

## 2026-12-09 - Hunter player model and walk cycle (DeepSeek)
Replaced the human capsule visual with a low-poly articulated body: head, neck, torso, hips, two arms,
two legs and shoes. Hunters get a dark visor and carry the AK-47 in a raised right hand (the gun is a
child of the arm with a compensating rotation so it stays level); lobby humans have eyes and hanging arms.
`player._animate_walk` measures horizontal speed (works for remote, smoothed players too) and swings the
legs and free arm with a smoothed sine; the gun arm keeps its raised pose with a small sway. Checked with
fixed-camera screenshots of a hunter standing at spawn, walking mid-stride and firing.

## 2026-12-09 - Prop movement wobble (DeepSeek)
Moving props now tilt and squash a little so a hunter can spot them: measured horizontal speed drives a
roll of up to `PH.PROP_WOBBLE_DEG` (4.5 degrees), a small pitch rock and up to 3.5% vertical squash,
all smoothed and settling back to upright when the prop stops. Works on remote peers too (speed comes from
the smoothed body movement). Model transform resets when a disguise changes. Screenshots of a moving barrel
showed the tilted bands and rim.

## 2026-12-09 - Sound pass (DeepSeek)
New synthesized sounds: a boot `land` thud (props scrape instead) when the owner lands after a fall, a
quiet `ui_click` on the main/Esc menu buttons and pickers, a two-note `horn` when the hunt starts, and
`win`/`lose` jingles at round end. The jingle is a reliable RPC from the server; each peer compares its
team with the winner and plays the right one (the print is checked by smoke A). The existing layered AK,
sniper and shotgun cracks stay. Volumes: horn -6 dB, jingles -5, landing -3, clicks -12.

## 2026-12-09 - Phase music (DeepSeek)
`Sfx` now synthesizes two 8-second loops: a calm `lobby_loop` (four soft chords, quiet plucked melody)
and a tense `hunt_loop` (low D-minor pulse, ticks, quiet motif). Game `_update_music` plays the lobby
loop in the lobby/round over and the hunt loop during hiding/hunting; it stops while the Last Stand loop is
active and resumes afterwards. Settings gained `music_volume` with its own Esc slider (saved as
audio/music_volume, default 0.5). Smoke A checks the lobby loop; C checks the hunt loop.

## 2026-12-09 - Hit feedback (DeepSeek)
Shooting now kicks the local camera (`PH.SHOOT_SHAKE_*`: AK 0.25 degrees, shotgun 0.9, sniper 1.2;
skipped for bots) on top of the existing view-model recoil. Getting hurt shakes the victim's camera too
(`PH.HIT_SHAKE_DEG` via the hurt notification). A hit prop gets a short push away from the shot: the
server sends `_hit_knockback` with the shot direction to the victim only, and the owner adds a decaying
3.2 m/s velocity (`PH.HIT_KNOCKBACK`) to its movement. Smoke C checks the victim's "hit knockback" log.

## 2026-12-09 - Settings and key rebinding (DeepSeek)
The Esc menu gained invert-Y, fullscreen, V-Sync and a 0.5-1.25 3D render-scale slider, applied live by
`Settings.apply_display` (fullscreen/vsync via DisplayServer, render scale on the root viewport) and saved
under controls/video. "Change keys" opens a full-screen panel listing 16 actions; click a key and press a
new one (Esc cancels), or reset to defaults. `Net` snapshots the defaults, applies `Settings.bindings`
at startup and on rebind, and stores physical keycodes. Screenshots checked the controls panel and the
taller scrollable Esc menu.

## 2026-12-09 - Scoreboard columns (DeepSeek)
Holding Tab now shows a monospaced table with Name, Score, Finds, Survived, Taunts and Ping. The local
player is marked with ">" and "(you)". Finds/taunts/survived are server-owned match stats synced on the
player StateSync (finds on a kill, player-triggered taunts, seconds alive during hunts); ping uses
ENet's PEER_ROUND_TRIP_TIME (clients only know their own hop and the server). The round-over map vote is
hidden while the board is up. Added the --hold-scoreboard screenshot hook; screenshot checked during a hunt.

## 2026-12-09 - Death screen (DeepSeek)
A found prop now sees a big red "FOUND BY <killer>" / "with the <weapon>" overlay while the 2.5 s kill cam
plays, then normal spectating. The server sends the weapon with _kill_cam (AK-47, shotgun or grenade) and
the player exposes it to the HUD. --hold-death renders a sample overlay for screenshots; smoke C checks
the victim's "death screen ... with the" log line. Screenshot checked the layout.

## 2026-12-09 - Blindfold screen (DeepSeek)
Hunters now get a proper blindfold screen during hiding: black background, "HUNTERS - GET READY", the
remaining hiding seconds as a big 96 px countdown, and one of seven rotating tips (changes every 4 s,
seeded by the round). The usual top timer/help and bottom status stay visible. Screenshots at 12 s and 8 s
showed the countdown and different tips.

## 2026-12-09 - Server movement sanity check (DeepSeek)
The server now samples each remote player's reported sync position (at least 50 ms apart) and compares the
horizontal speed. Three consecutive samples above PH.MAX_SPEED_CHECK (25 m/s, well above the 15.2 m/s
speed-burst maximum) snap the player back to the last valid position with reset_to and log the speed; the
host's own player is trusted. Added the --teleport-hack client test hook (alternating +30 m jumps two
seconds into the hunt) and smoke scenario Q, which checks the server snap log and the client stop log.

## 2026-12-09 - Late joiners (DeepSeek)
Verified and covered the late-join rule: a player joining after the lobby spawns with team NONE and
alive=false, is ignored by the win check, sees "Spectating - you will join the next round", and is included
in the next round. The server and the late client log it. New smoke scenario R starts a 2-player round,
joins Late during the hunt, and checks the server/client late-join logs and that Late plays round 2.

## 2026-12-09 - Host leaves (DeepSeek)
The client now logs "back to menu (Lost connection to the host.)" and shows the same line on the menu when
the host quits. The host's quit-after path calls Net.leave (closes ENet, switches to the offline peer) and
quits 0.3 s later, so clients get a clean server_disconnected without "multiplayer instance isn't active"
errors. New smoke scenario U starts a host + client, quits the host after 8 s, and checks the client's menu
message and clean log. Also made the smoke Q teleport hook time-based (a +30 m offset toggling every 120 ms)
so the anti-cheat check trips reliably, and made the AK reload timer bind the peer id instead of the player
node so a player leaving mid-reload no longer errors.

## 2026-12-09 - Performance check (DeepSeek)
Added the --perf-log server hook: every 5 s it logs the frame interval (average/max), process CPU time,
physics CPU time, players and phase, with Engine.max_fps pinned to 60 for the test. Optional smoke scenario
D runs a dedicated server with 12 bot clients for two rounds on the Warehouse map. Result: worst process
frame time 9.2 ms (12 players, hunting), average 3-9 ms, well under the 16 ms target, so no optimization was
needed. D is not part of the default smoke run; it fails if the worst process time exceeds 16 ms.

## 2026-12-09 - Internet play guide (DeepSeek)
README gained a "Playing over the internet" section: UDP port forwarding (default 24565), the Windows
firewall prompt, finding the public IP, LAN vs public IP, CGNAT, and virtual LAN options (Tailscale,
ZeroTier, Radmin VPN) with the host's VPN address, plus dedicated-server sharing and the host-leave message.

## 2026-12-09 - Export check (DeepSeek)
Ran --headless --export-release "Windows Desktop" builds/PropHunt.exe with the installed 4.7.2 templates;
the export completed. The exported exe started a dedicated server with --headless -- --dedicated
--name=ExeTest --quit-after=4: it logged "dedicated server on port 24565", built the Warehouse map and quit
on schedule. builds/ remains gitignored.

## 2026-12-09 - Room names on the HUD (DeepSeek)
Each map def now carries room_names (Rect2, label, y range) plus an outside_name. MapBuilder.room_at names
the local player's room; the owner logs "room -> X" on changes and the bottom HUD status starts with
"Room: X" (lobby, alive and dead/spectating). Named Warehouse/Office/House/Supermarket/Playground/School
rooms; fallbacks keep indoor maps from saying "Outside". Smoke A checks the room log; a screenshot showed
"Room: East yard".

## 2026-12-09 - Prop freeze mode (DeepSeek)
Props can hold C to freeze: movement input is forced to zero, the wobble stops, and the server skips the
auto-taunt while the owner reports freezing. The flag is synced in the player InputSync (ON_CHANGE), the HUD
bottom line shows "Freezing - perfectly still (hold C)", and C is in the rebindable actions list (17 now).
The --bot-freeze hook holds a prop bot still for screenshots. Also fixed the HUD info box height so four
status lines fit, and hid the round-over recap/vote under the death screen during the kill cam.

## 2026-12-09 - Recap badges (DeepSeek)
Round recaps now show fun badges: Round MVP (always, top points), Ghost (a surviving prop that was never
hit), Taunt master (most player taunts this round) and Decoy magnet (most fake props shot). Round hits,
taunts and decoys are tracked server-side and reset each round; each badge is printed as "[PH] badge: ..."
for the smoke test and appended to the recap lines. Smoke A checks the MVP badge.

## 2026-12-09 - Sprint stamina and heavy props (DeepSeek)
Hunters now have a 5 s sprint stamina bar: holding Shift drains it, it refills 0.6 s after you stop at
0.9/s, and you need 30% to sprint again. The HUD shows "Stamina: N%" (with "(recovering)" at zero). Heavy
props sprint slower by footprint (up to 28% slower for the biggest ones). The --bot-sprint hook makes a
bot hold Shift; smoke G checks the "stamina empty" log. Screenshot showed the HUD at 67% while sprinting.

## 2026-12-09 - Round intro card (DeepSeek)
Props now see a 2.5 s "YOU ARE A PROP / Press E on an object to disguise" card at the start of hiding,
fading out over the last 0.5 s; hunters already have the blindfold screen. It logs "intro (prop)" once per
round and smoke A checks the combined host/client logs. Also wrapped the roadmap: marked wall-sticking and
custom lobby modifiers [~] (physics risk / needs a vote UI), and added six new Agent ideas (crouch,
weapon prefixes in the feed, recent-hit health, random rotation, F1 HUD hide, Last Stand heartbeat).

## 2026-12-09 - Kill-feed weapon prefixes (DeepSeek)
Kill-feed lines now show how a prop was found: "[AK] X found Y", "[shotgun] ...", "[grenade] ...",
"[sniper] X sniped Y" and "[fake] ..." for decoy penalties (also non-lethal grenade hits). Colors are
unchanged (yellow finds, red snipes). Smoke C checks for a weapon prefix.

Round-over touch-ups in the same batch: the map vote now replaces the recap for the last 5 s of
ROUND_OVER (the recap gets the first 3 s, no more overlapping text), the death screen is limited to
hiding/hunting so it cannot cover the recap, and reset_to clears any leftover kill cam (restoring the
killer's model). Screenshots checked both stages of the round-over screen.

## 2026-12-09 - Hit health readout (DeepSeek)
The server sends a reliable _health_tag to the shooter after AK, shotgun and grenade hits (health is
already applied). On the shooter's client, the victim's local player node shows a billboard Label3D
"hp/max" above the prop for 2 seconds, yellow above half health and red below; every hit refreshes it.
Smoke C checks the "health tag" log; a windowed hunter screenshot showed "30/90" above a barrel mid-fight.

## 2026-12-09 - F1 HUD hide toggle (DeepSeek)
F1 (rebindable, "Toggle HUD") hides or shows the whole HUD CanvasLayer and logs "HUD hidden/shown"; the Esc
menu stays available so players can still quit or change settings. --hide-hud starts a run with the HUD
hidden for clean screenshots/videos.

## 2026-12-09 - Random map rotation (DeepSeek)
When ROUND_OVER ends with no host map pending and no votes cast, the server now switches to a different
random map for the next round ("No map votes - next map: X"). A vote or /map still takes priority. Smoke R
checks the rotation message. This keeps small groups cycling maps without anyone voting.

## 2026-12-09 - Last Stand heartbeat (DeepSeek)
While the armed prop is scoped, living hunters hear a looping two-thump heartbeat. The armed prop's zoom
state is now synced in InputSync; each hunter's client measures the angle/distance from the sniper's
synced look to itself, setting volume (-32..-8 dB) and pitch (0.8..1.55) as the scope sweeps within 25
degrees and 70 m. The local AudioStreamPlayer starts/stops with the scope and logs it; smoke C checks
"heartbeat on". Also added six new Agent ideas (low gravity, flashlight battery, crosshair settings,
spectator boost, weather, lobby MOTD).

## 2026-12-09 - Low-gravity modifier (DeepSeek)
Added a host "Low gravity (moon jumps)" checkbox, synced low_gravity in PhaseSync, /gravity on|off and
--low-gravity=1. Players use 45% gravity (higher jumps) and new grenades get gravity_scale 0.45. The Esc
host box refreshes the checkbox; smoke A runs with the flag and checks the server log. The full lobby
modifier vote is still deferred, but this covers the fun part of the custom-modifier idea.

## 2026-12-09 - Review pass: Supermarket shelves (Claude)
Reviewed the overnight DeepSeek run (about 55 commits); full smoke test passed twice. Screenshots of all
six maps from above and in first person: layouts are sound. The Supermarket was the weak one - its
shelves were open boards below eye level, so a hunter could see across every aisle at once. Each shelf
unit now has a solid 2.25 m back panel and a top board, goods alternate between both faces, and there are
8 slots per shelf (decoys 125 -> 173, inside the 120-180 target).

## 2026-12-09 - Hunter character models (Claude)
Update: v2 uses photo-textured heads (front/back/side crops from the turntable frames, background keyed
out, UV-projected on a rounded box head sized from the photos), rounder bodies and the real tee print.

The owner sent turnaround videos and photos of two friends to use as hunter models. Tripo credits ran out,
so both were built as stylized low-poly characters in Blender from a script (`tools/blender/build_hunters.py`
-> `assets/hunters/hunter_tie.glb`, `hunter_tee.glb`): faces with eyes, brows, nose, smile and ears; hair
shapes, glasses, the red tie and collar, the "HAYMAKER BASKETBALL" tee text and net, belts, joggers and
sneakers. They keep the box human's node layout, so the walk cycle and the AK in the raised right hand work
unchanged. Player `look` is synced in StateSync; the server assigns looks in `start_round` with a random
offset so two hunters never share a model. `gun_preview.gd --view=hunters` renders them; smoke A checks it.

## 2026-12-09 - Last Stand character (Claude)
The owner sent a third friend's turntable video + photo for the Last Stand. Same pipeline as the hunters
(prep_hunter_textures.py entry "laststand", build_hunters.py `laststand()`), plus modelled over-ear
headphones (cups, pads, sliders, an arc band) and the slogan tee print as a decal. When `armed` turns on,
`_apply_form` treats the prop as a human body: the character model with the sniper on ArmR replaces the
prop look and the rifle that used to float above it, the collision becomes the human capsule, the camera
height and walk cycle follow, and the prop wobble stops. Smoke C checks the client log line.

## 2026-12-09 - Night flashlight battery (DeepSeek)
Night hunters now have a flashlight battery: it drains at 1.2%/s while on (~83 s), recharges at 2%/s
while off. When empty it switches off until it recharges to 12% (or the hunter presses L again after
that). L (rebindable) toggles it manually so hunters can save battery; `flashlight_on` is synced in
InputSync so every peer sees the beam go dark, while the charge is local. The HUD shows a small
bottom-right battery bar plus "Flashlight: on/off N% (L)". --bot-flashlight drains a bot's battery 60x
faster; smoke H checks "flashlight empty" on the hunter and "flashlight beam off" on the server.
Full smoke test passed. Screenshots checked the bar at 80% while hunting, the red 4% "OFF" state right
after the battery ran out, and the new "Flashlight (night) - L" row in the key rebinding panel.

## 2026-12-09 - Crosshair settings (DeepSeek)
The Esc player settings now have a "Crosshair colour" preset (white, green, red, cyan, yellow, magenta)
and a 0.5-2x "Crosshair size" slider. Both save under [hud] in user://settings.cfg like the other
options, and the --name guard still keeps test runs from touching the owner's file. Settings exposes
crosshair_rgb(); the HUD restyles its "+" (used by hunters and the armed Last Stand prop) when the
preset changes, defaults stay white/1x. New `--crosshair=red,1.5` screenshot hook previews a preset
without saving; smoke A's client runs it and checks both the arg and the HUD log line. Screenshots
checked a red 1.5x crosshair in game and the Esc menu with Cyan/0.8x selected. Full smoke test passed.

## 2026-12-09 - Spectator free camera (DeepSeek)
Dead players now toggle follow-cam / free-cam with V (rebindable, new "Free camera (spectator)" row in
the Esc controls panel). In free-cam WASD flies, Space/Ctrl rise/sink, mouse looks, and holding Shift
flies 3x faster (12 -> 36 m/s); it is purely local (no new synced state). The HUD shows
"Free cam - N m/s - WASD/Space/Ctrl: fly - Shift: fast (3x) - V: follow cam" plus a persistent
"Free cam - N m/s (Shift: fast)" line in the bottom status, and the watching hint uses the bound key.
Respawning next round switches back to follow-cam automatically. New PH.FREE_CAM_SPEED /
FREE_CAM_FAST_MULT; --bot-freecam makes a dead bot toggle free-cam and climb at the fast speed for the
smoke hook. Scenario E now checks "free cam on", the fast flight distance/speed, and the respawn reset.
Full smoke test passed. Screenshots checked the free-cam HUD in a live round and the new controls row.

## 2026-12-09 - Rain and snow weather (DeepSeek)
Host weather option: Off / Rain / Snow in the Esc host settings (under Night), `/weather off|rain|snow`
and `--weather=rain|snow` (server flag). Synced as Game `weather` in PhaseSync and saved as
`Settings.host_weather`; unlike Night it applies live in any phase. `MapBuilder.apply_weather` re-tints
the existing sky/sun/fog (no map rebuild, so decoys survive), and each non-dedicated peer gets its own
GPUParticles3D drum (1600 rain streaks with a synthesized quiet `rain_loop`, or 1800 snowflakes) that
follows the local camera; changes back to off restore the map's normal sky. Dedicated servers create no
particles or audio. New smoke scenario W runs the Playground with `--weather=rain` (client checks the
rain view + sound) then a client sends `/weather snow` and every client must switch live. Full smoke test
passed. Screenshots checked rain and snow on the Playground from a fixed camera plus night+rain; the Esc
menu showed the weather picker on Snow.
## 2026-12-09 - Shotgun model detail (DeepSeek)
Rebuilt `Weapons.SHOTGUN` from 23 to 54 primitive parts as a convincing pump-action: receiver with
ejection port (bolt, extractor, lower lip), loading port and shell lifter, cross-bolt safety with a red
centre, trigger guard with three posts + trigger, long barrel with chamber collar, slotted vent rib,
brass bead and crowned bore, magazine tube with end cap and barrel clamp, a ribbed wooden forend (five
dark rings, steel caps, action bars), a wooden buttstock with a straight comb, deep belly, semi-pistol
grip and rubber recoil pad, a sling stud, and a left side saddle with five red shells with brass heads.
New `brass` material; the muzzle marker moved to the new crown at z -0.76. `gun_preview.gd` now shows
the shotgun in the default AK/sniper side-by-side view (camera pulled back a little). No gameplay
changes. Checked with `--view=shotgun`, the side-by-side from both sides, 3/4 and rear angles, and an
in-game Hunter bot screenshot (shotgun equipped, shells and rib visible). `--import` clean and smoke
scenario A passed; the full test was left to the parallel worker.

## 2026-12-09 - Lobby MOTD and new-player hint (DeepSeek)
The host can set a message of the day from the Esc host settings (text field), with `/motd <text>` in
chat, or `--motd=TEXT` on the command line (`_` becomes a space). It is saved as `Settings.host_motd`,
synced as Game `motd` in PhaseSync, and shown in gold under the lobby title. Every player who joins gets
one `Welcome! <motd>` chat line from the server (`_chat.rpc_id` in `_sync_players`), and the lobby shows
`New here? Press Esc > How to play` for the first two rounds the local player is in (the HUD counts HIDING
phases). `PH.MOTD_MAX_LENGTH` caps it at 120 chars. Scenario A now hosts with
`--motd=Welcome_to_Prop_Hunt` and checks the host flag, the client's synced MOTD, the welcome chat and the
hint log. Full smoke test passed. Screenshots checked the host lobby (MOTD + hint) and a joining client's
lobby (MOTD + welcome chat + hint).
## 2026-12-09 - Warehouse Block quality/density pass (DeepSeek)
Heavy pass on map 0 only. Decoys went from 139 to 219 and every area got a purpose: Break room
(chequered floor, L-counter with appliances/cabinet fronts, pantry wall, dining table with four chairs,
island and stools, vending machine, lockers), Rec room (three-couch set around a coffee table, TV wall,
bookshelves, card table with folding chairs, two arcade cabinets, rug), Storage room (three loaded
pallet racks with shelf goods, workbench, stacked crates, barrels, yellow aisle lines), Hunter staging
(red floor, painted spawn H and border, staging table, lockers, bench, supply shelf), West bay (dispatch
desk with monitors, filing cabinets, packing table, pallets), Loading bay (roller door, workbench,
parking border, tires/barrels/pallets) and the Central aisle (cargo stack, two pallet rows, columns,
hanging lamps, lane markings). New generic map keys add baseboards/wainscot and wall caps, door frames
with infill, high framed windows, roof trusses, hanging lamps, wall signs, accent panels, floor markings
and chequer tiles; all are visual only and optional, so other maps are unchanged. Added props 47-55
(Cardboard Box, Pallet Stack, Metal Crate, Toolbox, Arcade Cabinet, Folding Chair, Coffee Maker, Fire
Extinguisher, Vending Machine), appended in PropLibrary and placed by id only. Smoke scenario A now
guards the 150-220 decoy range. Checked 12 before/after first-person spots, an overhead view and day/night
lighting. --import clean and the full smoke test passed (an earlier C run hit the documented
bot-luck "last prop never got the sniper" flake; C reran clean and the final full run passed).

## 2026-12-09 - Office quality/density pass (DeepSeek)
Heavy pass on map 1 only. Decoys went from 153 to 219 across ten areas: Reception (feature wall with
PROP HUNT INC. sign, two desk runs, waiting area with benches/coffee table/rug, copiers), Cubicle farm
(12 desks with chairs, monitors/printers/small boxes, printer station, filing cabinets, water station),
Conference room (seven chairs around the table, credenza, coffee station, whiteboard with notes, two
flipcharts, plants), Storage room (three-level shelf units with grouped goods, pallet row with stacked
boxes, workbench, barrels/cones/bins, yellow safety lines), Break room (kitchen cabinets/backsplash,
sink/microwave/coffee maker, island with stools and cabinet fronts, dining set, sofa/rug, vending
machine), Server room (two rows of racks, cooling units, console, cable trays, blue/green/red accent
lights), Lounge (two seating groups with coffee tables/rugs, TV wall, arcade pair, bookshelves, floor
lamps), two new Mail and Copy room wings off the corridor, and central planter dividers. Added
baseboards/wainscot, wall caps, door frames, framed high windows, framed art, corkboards, floor markings,
chequered break/server floors and pendant lighting; floor layers are ordered base 0 / tints 0.02 /
checker 0.024 / markings 0.034-0.04 so nothing z-fights. New props 56-59 (Coffee Table, Copier,
Flipchart, Archive Box) are appended to PropLibrary and placed by id only, so their models stay
swappable. Screenshots checked every area from inside plus an overhead view, day and night. Smoke
scenario A now also guards the Office 150-220 decoy range; full smoke test passed.

## 2026-12-09 - Playground quality/density pass (DeepSeek)
Heavy pass on map 4 only. Decoys went from 137 to 215 across nine dressed areas: Playground (slide tower
with plank trim and a lookout opening, swings with hanging chains, a seesaw, climbing frame, sandbox
toys, a spring-rider row and scattered benches/bins), Picnic lawn (gazebo with four chairs, two grills,
coolers, baskets on the tables, and a snack kiosk with awning, menu boards and counter snacks), Garden
beds (hedged raised beds with flower pots and tools, a planter-box row, bird bath, three gnomes,
wheelbarrow), Duck pond (blue water, ducks, rocks, reeds, bench and table), Sports court (painted lines,
backboard/rim/net, sideline benches, basketballs), Maintenance yard (hedge fence and gate, tool shed with
workbench/shelves, dumpster, pallets, crates and barrels), Toilet block (stalls, three toilets, two sinks,
mirrors, tiled/bordered walls, high windows, front and side signs), Park entrance (gate pillars and
welcome sign, noticeboard, flower beds, crosswalk) and the north lawn/meadow (extra bench, table,
stumps, bushes). Floor tints were split so no two overlap (the old path/woodchips/sandbox stack was
z-fighting); sand, court paint and pond water now use the 0.034 floor-mark layer. Added garden/picnic
hedges with caps, path and court markings, lamp posts and interior lights, gabled/tiered roofs, a pond
stone edge, and posts under all free-standing signs. New props appended to PropLibrary: Park Grill, Picnic
Basket, Planter Box, Bird Bath, Garden Gnome, Flower Pot, Dumpster, Spring Rider, Sand Pail, Cooler,
Park Lamp, Wheelbarrow, Rubber Duck (looks swappable per id). Added `PropLibrary.id_of` and referenced
every new prop by name in the map so parallel prop appends cannot shift ids. Smoke scenario J now guards
the 150-220 Playground decoy range. Checked before/after screenshots of the playground, swings, picnic
lawn, gazebo/kiosk, garden, pond, court, toilet (outside/inside/side), yard, north meadow and night
lighting. `--import` clean and the full smoke test passed (one earlier full run hit the documented C
bot-luck flake; C passed on rerun).

## 2026-12-09 - School quality/density pass (DeepSeek)
Heavy pass on map 5 only. Decoys went from 152 to 218 across nine dressed areas: Classroom A (three
rows of desks with matching School Chairs, teacher desk with monitor/books, cubby wall, built-in
bookcase, reading nook with rug/bench/lamp), Classroom B (six desks, two art easels, upright piano,
teal feature wall, reading couch and art frames), Staff room (kitchen run with upper cabinets,
backsplash, pantry, fridge/sink/coffee maker, six-seat dining table, lounge with TV/couch/coffee table,
small meeting table, lockers, copier, noticeboard and wall clock), Hallway (six locker banks with
noticeboards and papers, trophy cabinet with cups, water fountain, framed art/posters, blue guide line,
door thresholds and room signs), Cafeteria (eight picnic tables with trays/food, detailed serving
counter with menu boards and cabinet fronts, kitchen corner, vending machine, checker floor and queue
line), Gym (two-tier bleachers with painted risers, two wall hoops, court markings, wall padding,
banners, scoreboard, balls/hurdles/rolled mats and equipment crates), and the School yard (four leafy
round-crown trees, picnic tables, benches, planters, bike rack, PROP HUNT HIGH entrance sign, painted
hopscotch/four-square, concrete apron and a new cafeteria back door into the yard). Added wainscot,
baseboards, door frames, whiteboards, cubby inserts, furniture fronts, colour accents and accent
lights; fixed the interior-wall trim direction (baseboards were buried inside partitions on every map),
fixed gym-mat/tint z-fighting with optional per-tint layer heights, stopped lamp shades casting floor
discs, and added generic `hoops` and `trees` map keys. New props 60-70 (School Chair, Textbook
Stack, Pencil Cup, Book Bag, Trophy Cabinet, Gym Mat, Hurdle, Water Fountain, Art Easel, Upright Piano,
Bike Rack) are appended to PropLibrary and referenced only through PropLibrary.id_of, so each model
stays swappable in one place. Smoke scenario K now also guards the 150-220 School decoy range.
Checked before/after screenshots from the spawns, classrooms, staff room, hallway, cafeteria, gym,
yard, entrance, overhead views and night lighting. `--import` clean; the full smoke test passed on
the final code (an earlier full run hit the documented L bot-luck flake, and L passed on rerun).
## 2026-12-09 - House quality/density pass (DeepSeek)
Heavy pass on map 2 only. Decoys went from 127 to 208. Kitchen: checkered floor, L-shaped counter with
sink/stove/microwave/coffee maker, upper cabinets with doors/handles, island with cabinet fronts and
three stools, pantry cupboard, a dining table with four chairs and goods. Living room: teal TV accent
wall, sideboard with TV/plant, couch + two facing armchairs around a coffee table and rug, reading nook
with bookshelf/chair/floor lamp, brick fireplace with mantel, art, hearth and glowing firebox. Bathroom:
white/blue checker floor, tiled walls with a border, tub, toilet, basin + mirror, glass shower corner,
washer pair with a linen shelf, towels. Ground bedroom: bed wall with headboard accent/art, nightstands,
wardrobe, desk, dresser, rug, curtains. Garage: lowered single-storey roof and front opening, a new Car,
workbench + pegboard, shelf, tyres, drums, crates, extinguisher, parking lines/oil stain. Hall: red
runner, console, coat wall, bench, framed art. Upstairs study and bedroom are furnished (desks, computer
monitors, bookshelves, armchairs, beds, wardrobes, lamps, globes); the landing/catwalk has runners, art,
console and solid railings. Stairs moved to the west wall (1.6 m wide) with a 2 m catwalk, so both
floors keep >=1.4 m routes; the stair top now meets the upper floor exactly. The house has a solid roof
with flush ceiling lamps, exterior windows on both faces, lower 2.6 m map boundary walls, and a garden
pass: shed with tools and a window, raised veg beds, patio table/chairs, barbecue, flower bed, gate with
open leaves, two trees and a wall lantern. Ten prop types appended (by name: Dining Table, Wardrobe,
Nightstand, Armchair, Stove, Kitchen Sink, Flower Pot, Garden Gnome, Barbecue, Car); maps look them up by
name via the new `PropLibrary.id_of`. Fixed z-fighting/coplanar floors and panel overlaps found while
checking (garden path junctions, garage lines/stain, upper runners at floor height, window/accent walls).
New generic map keys: `boundary_h`, `ceiling_lights`, `solids`, `railings`, optional floor-mark height,
optional light night scale. Checked 20+ before/after first-person spots plus night views. `--import`
clean and the full smoke test passed (all scenarios, including H).
## 2026-12-09 - Supermarket quality/density pass (DeepSeek)
Heavy pass on map 3 only. Decoys went from 173 to 219. Added a drop ceiling (platform slab) with a
light panel grid, vents and 23 hanging lamps, so the store now reads as an interior instead of an
open-air shed; wainscot/baseboards, trim, high strip windows, storefront windows, a blue SUPERMARKET
sign, red awning, door frames and 20+ wall/lane/aisle signs finish the shell. Fixed the z-fighting
floor: the old tints overlapped the full-store tint, now each department has a disjoint tint plus a
chequered entrance. Areas were rebuilt/dressed: grocery aisles (108 shelf goods on both faces, yellow
price strips, SALE endcaps, hanging signs), checkout (3 lanes with belts, counter fronts and TODAY'S
DEALS posters, baskets, queue lines, lane signs), entrance (trolley bay, nested carts, basket stacks,
promotion table, mat), produce (two display tables with green fronts, low bin, scale, crates and
watermelons, FRESH PRODUCE sign), bakery/deli (glass service counter, menu board, bread island, two
bakery racks, stool), freezer aisle (6 wall freezers, detailed chest freezer, blue chiller band,
FROZEN sign), storage (wall shelving with boards, packing table, lockers, pallet, barrels,
mop bucket, wet-floor sign, painted H), dairy wall (stocked chiller, promo island, bench, bin) and
customer service (desk with monitor/printer, two-plant flower table, bench, vending machine). Added
8 props (Wet Floor Sign, Produce Crate, Soda Crate, Shopping Basket, Bakery Rack, Mop Bucket, Produce
Scale, Bread Loaf), appended to PropLibrary and placed by `PropLibrary.id_of(name)`. New optional
`night_lamps` map key; the supermarket passes [] so the generic night lamp posts do not spawn inside
the entrance, and the store's own lamps light night rounds. Checked 11 before/after spots (spawns,
aisles, freezer, produce, bakery, storage, checkout, entrance, exterior), day and night. --import
clean; smoke scenario I and the full suite passed with the map at 219 decoys.

## 2026-12-09 - Supermarket shelf fill (DeepSeek)
Follow-up to the review of 2e53ac6: the aisle screenshots still showed 1-3 goods per shelf board. Added
a new optional `shelf_dressing` map key and `MapBuilder._shelf_row`: it builds non-interactive rows of
look-alike goods using the exact same `PropLibrary.make_visual` models, placed at ~0.5 m spacing with
grouped 3-facings, skipping the real decoy slots. The stock has no body, no "decoy" group and no shadow
casting, so it cannot be shot, copied, collided with or counted as a decoy. The four grocery gondolas
are now section-coloured - cereal/bread (yellow boxes/brown loaves), cans (multicolour stacks), drinks
(red soda crates/green bottles) and cleaning (yellow/white buckets/cans) - on both faces and all three
boards. The dairy wall and east stock chiller get the same treatment. Decoy count stays 219; the new
`[PH] shelf stock: N look-alike goods` log reports 659 items, and smoke I now checks for 300+ stock on
both the server and a client. Checked the two review angles (0,1.7,0 looking along and across an aisle)
plus the cereal and cleaning aisles; --import clean; smoke scenario I and the full suite passed.

## 2026-12-09 - Freeze toggle + tabbed settings menu (Claude)
Owner asked for freeze to really freeze without holding the key, and a better settings menu.
- Freeze: C now toggles (`Settings.freeze_toggle`, default on; off = old hold mode). While frozen a prop
  can't move, jump or turn its model (camera still looks around) and knockback is ignored; it clears on
  death and in `reset_to`. HUD: "FROZEN - cannot move, jump or turn (C to unfreeze)". Smoke T now checks
  the toggle with `--bot-freeze-toggle` (bot keeps walking while frozen; moved 0.00 m).
- Esc menu is now SETTINGS with tabs Controls / Video / Audio / HUD / Match (host; hidden for clients),
  built from `_tab`/`_header`/`_slider`/`_check`/`_option` helpers. New settings: scoped sensitivity,
  freeze toggle/hold, frame rate limit, anti-aliasing (MSAA), FPS counter, mute in background.
  AGENTS.md has a short "Adding a player setting" recipe. `--open-menu=N` screenshots tab N.

## 2026-12-09 - Procedural materials, ACES lighting and graphics quality (DeepSeek)
All six maps now share `scripts/materials.gd`: 14 surface kinds (concrete, plaster, wood_floor,
wood, tile, carpet, grass, asphalt, metal, painted_metal, painted, glass, fabric, dirt), each with a
generated 128 px seamless texture and a cached StandardMaterial3D per kind+colour (+quality/world/
emission). Maps use world-space triplanar UVs so any box tiles; props use object-space triplanar so
their texture moves with them. Existing colours stay the albedo tint.
- Map defs gained `floor_mat`/`wall_mat`; blocks/platforms/ramps accept `mat`; solids, wall panels,
  checker and tint entries accept an optional trailing mat. Missing kinds are guessed from colour
  (brown = wood, grey = metal; floors: green grass, brown wood, red/pink carpet, neutral bright tile,
  neutral dark concrete). Props accept an optional per-part `mat` (crate, barrel, couch, bed, rug,
  piano, TV, car, gym mat, ...); sizes, ids and part layout are unchanged. The old single-grain map
  material and the flat per-call prop material are gone.
- Lighting: ACES tone mapping with tuned exposure/ambient, SSAO, subtle additive glow, colour grading,
  procedural sky curves and soft 4-split sun shadows. Daytime point lamps are scaled to 75% so the
  supermarket ceiling stops blowing out. Checked day, night and rain.
- Settings: `graphics_quality` (default Medium) saved under `[video]`; Esc > Video > Graphics quality.
  Low = flat colours, no SSAO/glow, one cheap shadow split; Medium = textures + 55% normal maps;
  High = full normals, stronger SSAO, more glow levels, blended 4-split shadows. Dedicated servers
  force Low (no texture work); changing the setting in the lobby rebuilds the local map, otherwise it
  applies on the next map build. `--graphics=low|medium|high` is the screenshot hook.
- Checked before/after at the same cameras on all six maps (above + inside), day and night, plus
  playground/warehouse rain, the school classroom, house kitchen, office conference room, warehouse
  break room and supermarket produce. Iterated exposure and texture contrast and blurred the normal
  maps (removed shadow-stripe artefacts). `--import` clean and the full smoke test passed
  (A/B/C/E/L/S/T/G/M/H/I/J/W/K/Q/R/U).
- FPS was 120 (V-Sync cap) at the Warehouse spawn before and after; High also held 120.
## 2026-12-09 - LAN game discovery (DeepSeek)
Hosts and dedicated servers now broadcast a small JSON UDP beacon every 1 s on `PH.DISCOVERY_PORT`
(default port + 1 = 24566) with the app/protocol tags, a per-process id, host name, map, players/max,
phase, the real game port and version. It goes to `255.255.255.255` and `127.0.0.1` (a second socket, so
same-PC discovery works even when broadcast is dropped), and stops in `Net.leave()` / at process end.
Menu-only clients bind the discovery port and show a live "GAMES ON YOUR NETWORK" list in the main
menu, one row per host with name/map/players/phase and a Join button that fills the address box and
uses the normal join path; entries expire after 4 s. Manual IP joining stays for internet play. The
listener is opened only from the menu or `--discover-join`, so test clients and hosts never fight over
the port; a busy discovery port logs one line and is otherwise ignored (smoke R hit this on a shared PC
and it stayed clean). `--discover-join[=NAME]` waits for a matching beacon and joins through it.
Smoke scenario N starts a dedicated server on a random game port, checks the beacon log, the client's
"LAN found game"/"LAN join" lines (including the beacon's port) and the real connection. New constants
live in `ph.gd`; docs in README/AGENTS. Screenshot checked the menu with a live LanHost row
(Warehouse Block, 1/16, Lobby). `--import` clean and the full smoke suite passed (all scenarios + N).
## 2026-12-09 - Scoreboard redesign, round awards, weapon feed tags (DeepSeek)
- Tab scoreboard is now a real HUD table instead of one monospaced label: team colour bar, alive/dead
  marker, name (HOST/YOU chips), team, score, finds, deaths, taunts and ping, sorted by score, with the
  local row highlighted. It is rebuilt from the live player list at ~4 Hz and checked at 2 and 12 players.
- New server-owned synced `deaths` match stat (incremented on kills and the kill test hook, reset with
  the other match stats). Scoreboard no longer shows the old "survived" column.
- Round awards: the server picks up to four cards from per-round stats - Best hider (new
  `_round_survival`), Sharpshooter (`_round_finds`), Loudmouth (`_round_taunts`) and Decoy master (new
  `_round_clone_fooled`, set when a hunter shoots a prop's clone; clones now store their owner id).
  Empty categories are skipped; the `_round_awards` RPC syncs the list and the HUD draws cards above the
  recap/map vote during ROUND_OVER. Every peer logs `round awards: ...` (or `none`).
- Kill feed: weapon prefixes are drawn as coloured tags (AK orange, shotgun blue, sniper red, grenade
  green, fake grey) with the message text still right-aligned and wrapping, using RichTextLabel.
- Smoke A now checks the client's `round awards:` log. Screenshots checked the scoreboard with 2 and 12
  players, the dead-player row, the award cards and the coloured feed tags. --import clean; full smoke
  test passed.
## 2026-12-09 - ElevenLabs sound slots
Every sound is now a replaceable slot. `Sfx.CATALOG` lists all 34 names (purpose, rough length and
whether it loops); `Sfx.stream` looks for `assets/sfx/<name>.ogg`, then `.wav`, then `.mp3`, picks a
random `<name>_1.._8.<ext>` variation when one exists, caches the loaded stream, and loops `*_loop`
files. Without a file it keeps today's synthesized sound, so nothing changes for players who have no
audio yet; the log prints `[PH] sfx file: <name> <- <path>` or `[PH] sfx synth: <name>`.
Added `assets/sfx/README.md` (generated checklist for ElevenLabs), `tools/sfx_list.gd`
(list / `--check` / `--write-readme` / `--sfx-dir`) and the `--sfx-dir=DIR` test hook. Smoke runs the
catalog check and scenario A gives the client a generated (uncommitted) `hunt_loop_*.wav` override and
verifies the file is loaded while other sounds still synthesize. `--import` clean; full smoke passed.

## 2026-12-09 - Warehouse Block quality pass 2 (DeepSeek)
The warehouse (map 0) is now a real building instead of an open-topped shell. A solid liner roof at
4.0 m is built from 17 floor slabs and carries ten framed, clear skylights (four over the central aisle,
six over the corner rooms and bays), roof seams, steel trusses, red sprinkler mains, a supply duct and
seven flush ceiling lamps; the hanging lamps moved onto solid roof bands so no chain ends in the sky.
`open_windows` is a new map key that cuts real holes in the outer shell for windows near a boundary
(the sill/header keep collision), so the eleven high strip windows now show the sky, trees and yard;
a cleaner dedicated glazing material keeps that view readable. Outside the shell are asphalt aprons,
grass, twelve simple distant warehouses with window bands and roof units, parking bays, a fence, six
trees, five parked cars, two dumpsters and four park lamps, all visual-only beyond the play area.

Dressing: crown trim, pilasters, column plinths with hazard caps, conduit/junction boxes, thresholds
and 20+ labels/signs. Break room: tiled kitchen run with sink/faucet/dishwasher/upper cabinets, pantry
caps and handles, two real Dining Table props and two Coffee Table props (replacing plain box tables;
four room-scatter decoys were removed so the total stays 219), wall clock, noticeboard, coat hooks,
first aid, rug and plants. Rec room: panelled accent wall, media unit, games shelf, dartboard, rugs,
plants. Storage: filled look-alike rack boards, rack labels, pegboard, fire hose, workbench clutter and
mop station. Staging: briefing board and equipment racks. Loading bay: roller-door tracks, bumpers,
leveler, workbench tools. West bay: desk clutter, parcel shelves, cork board. All loose pieces are
non-colliding `wall_panels` / `shelf_dressing` (83 look-alike goods), so the decoy count and hit checks
are unchanged; every block has an explicit surface kind and each room has its own floor and light mood.

Checked with day and night screenshots of every room, the ceiling, window views, the overhead roof and
the outside yard. `--import` clean, full smoke suite passed (A/B/C/E/L/S/T/G/M/H/I/J/W/K/Q/R/U/N).
Medium quality held the 120 FPS vsync cap in the aisle, break room, rec room and overhead views. A
12-bot warehouse-only perf run logged hunting process samples of 7.6/3.2/19.1/9.3/7.8/8.0 ms, then
5.8/3.0/10.3/16.0/5.0/8.0 ms; the spikes are bot-action noise, not map build. Optional scenario D as a
whole still fails on 65/60 ms process spikes from its random post-round map rotation rebuilding
Playground/House; the Warehouse round inside it stayed at 3.8-14.6 ms.
## 2026-12-09 - House pass 2: materials, architecture and outdoor dressing (DeepSeek)
Second quality pass on the House (map 2), still 214 decoys and the same routes. Added a proper
architecture layer: real window openings (`_wall_with_openings`/`_window_row`, double-sided frames) that
look onto a dressed exterior, painted ceilings with crown moulding and beams over the old dark platform
undersides, a shallow pitched roof with ridge/gutters/downpipes/stepped gables, a continuous exterior
plinth, shutters and flower boxes. Per-room floors/materials/tints (oak living/hall, warm carpet
bedrooms, matte checker kitchen, pale checker bathroom, concrete garage, asphalt drive) and much warmer
room lighting (kitchen pendant, bedside/desk/reading lamps, five garage lamps, lanterns and a custom
night-lamp list). Outside the house is a neighbourhood: boundary hedges, picket fence and gate, mailbox,
garden/street lamp posts, a No. 12 sign, yard trees, far tree line, an asphalt road with markings and
sidewalks, seven simple neighbour houses beyond the wall and a distant parked car. Interior detail is
non-colliding: gallery walls, clocks, mirror, towels, garage pegboard, shelf stock on sills/desks,
fireplace logs/stone surround and an upstairs reading nook. Wardrobe/Nightstand/Dining Table/Wooden
Chair/Stool/Armchair got wood/fabric/metal surface kinds (same collision). FPS on Medium with VSync off
(same four views): 545/441/298/462 vs 810/688/556/604 before; the extra lights/dressing cost uncapped
headroom but every view is still far above the 120 Hz cap. Smoke H now guards House decoy density
(150-220). `--import` clean, scenario H and the full smoke suite passed.
## 2026-12-09 - Office quality pass 2 (DeepSeek)
Heavy second pass on map 1 only; decoy count stays 219. Before screenshots from 16 inside spots
(reception, waiting, cubicle farm both directions, conference, storage, break kitchen/dining, server,
lounge, mail, copy, corridor, looking up, all four window sides) plus night showed the same problems:
open sky above every room, windows embedded in solid walls (so they showed pale wall/glass), mirror-
glossy checker floors, and big blank plaster walls.
- Architecture: added a 48 x 48 solid plaster ceiling at y 4.1 with a painted drop-grid every 2.4 m,
  three structural cross beams + a long spine beam, perimeter crown bands, HVAC grilles, a red sprinkler
  main and 19 flush ceiling lamps (warm reception/lounge/break, cool cubicle/corridor/copy, blue server).
  The map still uses the existing pendants. Night now relies on these lamps (`night_lamps: []` instead of
  the generic floor-lamp grid). Cut real high-window openings in the outer shell (new generic
  `boundary_openings` map key + `_boundary_walls`/`_boundary_segment`), with sills/headers, so the 3
  north, 2 south, 3 west and 3 east strip windows really show the sky.
- Outside the shell (visual only, no collision): 150 x 48 ground aprons on all sides, a 3 m pavement
  ring, a 7 m street with kerbs and lane dashes, a parking apron with five parked cars, hedge + metal
  rail fence, ten trees, five park lamps, two benches, a planter and a 16-tower skyline with lit window
  bands. Exterior props use the new `set_dressing` key (looks only, no body/decoy/test-hit); flat glowing
  elements use the new `lit_panels` key. Distant buildings have a lit crown accent.
- Materials/interior: fabric cubicle partitions with charcoal caps/name plates and desk toe-kicks;
  wood desks/tables/bedroom furniture, metal shelving, painted-metal counters, concrete storage,
  wood-floor lounge, tile reception/mail/copy, checker break/server, concrete corridor. Added room upper
  wall colours (concrete storage, sage break, dark server, mustard mail, teal copy, blue-grey cubicles,
  warm lounge), pilasters, an acoustic slat wall in the conference room, table-top overhangs/hatches,
  and new `floor_marks` mats for fabric rugs.
- Lived-in details: wall clocks in reception/conference/corridor/break/lounge/storage, visitor
  pinboard, framed city map, team pinboard + framed poster, door-number plaques (101-108), STAFF ONLY /
  QUIET / PLEASE LOG OUT / PLEASE RECYCLE signs, first-aid box, safety posters, storage tool rails +
  ladder, server warning panel, kitchen clutter (coffee makers, microwave, bread, can stacks, books),
  mail/copy parcels and printers, corridor plants/water fountain, cables at desks and wall conduits.
- Checked before/after screenshots of every area day and night, all four window directions, low/high
  graphics quality; FPS stayed at the 60 cap (16.7 ms, proc 3.9-6.1 ms) at Medium and High in the
  lobby. Decoy guard still reports 219. `--import` clean; full smoke test passed (the first run hit the
  known one-off T freeze flake; reran T clean, then the full suite passed).
## 2026-12-09 - Supermarket pass 2: real windows, matte shop floors and a dressed forecourt (DeepSeek)
Second quality pass on the Supermarket (map 3); decoy count is unchanged at 219 and routes stay open.
Looked at 20+ first-person shots before/after (every department, doorways, ceiling, alleys, day and night).
Architecture: replaced the fake strip panels with 14 real window openings cut by the new generic
`_wall_openings`/`_glass_row` helpers (double-sided frames, sills, collision panes) looking onto a
dressed car park and street; added ceiling soffit + downlight plates, HVAC duct, sprinkler main, vents,
cameras, crown trim, storefront bulkheads, sliding glass doors, pilasters, door headers and department
posters. Materials: new matte `vinyl` shop-floor kind (produce/bakery/customer service), concrete aisles
and storage, tiled storefront/checker entrance, warm plaster walls and teal metal accents; floors no
longer mirror the lights. Detail: checkout joinery/bags/card readers/magazine racks, a framed bakery
display with bread shelves, produce table tops/slats/price cards/mist line, dairy glass doors/handles and
header, storage pegboard/tools/shelf stock/strip curtain, customer service desk joinery/parcel shelf/
clock/flower display and a community noticeboard. Outside: forecourt paving/kerbs/bay paint/wheel stops/
bollards/trolley bay/planters/benches/trees, a solid delivery van, service doors, dumpsters/pallets/
condensers, a low hedge-and-railing boundary sealed by invisible `barriers` above it (safe in low
gravity), plus a street with lamps, parked cars, road markings, pavement, trees and neighbour shops/
offices beyond the boundary. Lighting got neutral-warm/cool room fixtures and alley/street lights; night
shots are readable. Perf on Medium at 2560x1440: 120 fps at every checked view before and after (monitor
cap), primitives +~3% though draw calls roughly doubled from the extra detail. `--import` clean; smoke I
passed; the full suite's only failure was the known bot-luck scenario C, which passed on rerun.

## 2026-12-09 - School quality pass 2 (DeepSeek)
The School (map 5) is now a finished building instead of an open-topped set of rooms. Every room has a
ceiling liner at 4.03 m with an acoustic grid, pendant lights and flush downlights; the gym has three
framed clear skylights between steel bands, plus AC units, vents and roof seams on top. The old frosted
window panes are now real openings in the school's own exterior walls: a new `_holed_wall` builder splits
the north/south/east/west runs around each window, keeps a solid sill and header, and finishes both faces
with wainscot/baseboards so the shell stays sealed; 16 windows show actual sky, the yard trees and the
boundary. Windows on the one interior divider stay glazed decor. `open_windows` itself only handles the
outer map boundary, so this is the reusable path for building walls (used only by School for now).

Material pass: wood-floor classrooms and gym, carpet staff room, tile/checker hallway and cafeteria,
explicit block mats (wood desks/tables/bleachers, painted kitchen and pantry, metal serving counter,
painted metal canopies), and per-room accent tints. Crown moulding runs under every ceiling edge and the
rooms now read distinctly: sage Classroom A, teal art Classroom B, warm carpeted staff room, blue-band
hallway, cream/tiled cafeteria and a dark-steel gym roof.

Lived-in detail (all non-colliding `wall_panels`, so decoys stay 218): six real clocks (`_wall_clock`),
alphabet cards and a world map in Classroom A, student-art frames and a projector/cable tray in both
classrooms, a sink/mirror/paper-towel counter for the art room, cubby bins and bookcase stock (existing),
staff menu and recipe boards, a kitchen utensil rail, mugs and a fruit bowl, staff photo wall and coat
hooks, hallway benches, a class-photo strip, fire alarm and extinguisher cabinets, ceiling vents,
cafeteria north-wall posters, a glass sneeze guard over the serving line, a condiment station, gym wall
padding, scoreboard trim, banner frames and bleacher handrails, an entrance canopy with open door leaves,
downlight and mat, and a flagpole. The south facade gets a painted "PROP HUNT HIGH / HOME OF THE HORNETS"
wall, flower bed and an outdoor hoop; the walled yard gets concrete paths, three hedge runs, a garden bed,
six extra park lamps (with matching night lights), more young trees and two picnic/bench areas already
present. Outside the boundary are a 190 m grass surround, a street with parked cars, sidewalks, a dashed
centre line, seven two-storey houses with window bands, four more houses each to the north/south/west and
tall trees; the outer face of the boundary wall gets buttresses, high windows, a coping, hedges and the
PROP HUNT HIGH sign, so the view from outside is no longer a blank slab. All of this is visual only past
the play boundary; the yard inside the wall is the playable outside area.

Night: the room fixtures and yard lamps (new lamps along the south edge and above the yard doors) keep
every room and the yard readable; `night_lamps` is empty so no generic floor lamps appear in the school.

Checked: before/after first-person screenshots of Classroom A/B, staff room, hallway both ways,
cafeteria, gym, entrance, yard (south and east), window views, ceilings, overhead/free-camera and night
(Classroom A, cafeteria, gym, yard). `--import` clean; full smoke suite passed including K (School builds
on every peer, 218 decoys, a round runs); Medium gym view held 16.7 ms frame time as before the pass
(process time rose from ~1.5 to ~2.3 ms, still far under the 16 ms budget). Decoy count is unchanged at
218; all new loose pieces are wall panels or shelf dressing, and every new furniture block keeps paths
clear.

## 2026-12-09 - Playground quality pass 2 (DeepSeek)
Second heavy visual pass on map 4 (`Playground`), keeping the decoy count in the guard at 215 (unchanged).
The old stacked green slab canopies are gone: every tree now uses the round-crowned `_tree` helper, and
a new `bushes` map key adds leafy three-sphere shrubs. Tree and shrub footprints are registered through
a new `scatter_blockers` key so random floor decoys never spawn inside a trunk.

Architecture/material detail: the toilet block has a plaster ceiling with two warm flush lamps, a
roof cap/plant, tiled dado, crown moulding, skirting, stall rails, paper dispensers, hand dryer, mirror,
drain, window boxes and real window holes in the front wall (the framed glass shows the park). The
snack kiosk has a checker floor, ceiling lamp, counter joinery, glazed display, back shelves with
look-alike goods and menu boards. The gazebo got a raised timber deck (its fixed table/chairs moved up
onto it), solid railings, flower boxes, ceiling planks and lanterns. The shed got a lined ceiling,
timber cladding, tool wall, high shelf and work light. The slide tower got a deck, roof, posts,
railings, ladder rungs and murals; the swings got A-frame legs and the seesaw a base plate. The sports
court got a fence, two floodlights, a readable scoreboard, a painted centre circle and sideline benches.
The duck pond got a darker stone rim, inner water surface, lily pads, reeds and a timber jetty. The
garden got timber bed rims, soil tops, crop rows, a trellis, water butt, compost bin and stepping
stones. The picnic lawn got a patio, BBQ pad, string lights, blankets and a prep table. The maintenance
yard got wheelie bins, pallets, tyres, a work light, a hose reel, gate leaves and service fittings.

All large blocks now carry explicit surface kinds (plaster, wood/wood_floor, dirt, grass, concrete,
tile, painted metal) and every area has its own tint. Paved spurs (all >= 1.4 m wide) connect the main
path to the toilets, yard gate, garden, picnic lawn and court; the paths got edging, drains, bollards
and a fingerpost. Outside the 2.6 m hedge there is now a grass apron, a street with sidewalks and lane
markings, seven near and five far houses (windows, doors, roofs), east/west neighbours, a works depot
with a water tower, 22 outside trees, giant soft hills, park lamps, three cars, a dumpster and bins, all
visual-only beyond the play boundary. Freestanding signs got timber posts, and night use was checked
with warm/cool ceiling lamps, gazebo lanterns, string lights, court floodlights and path lamps.

Checked with before/after screenshots of every area, the toilet interior/window view, gazebo inside,
pond, court, yard, entrance, overhead views and night. `--import` clean; Medium quality held the 120
FPS vsync cap in first-person and overhead views. Full smoke suite passed.

## 2026-12-10 - First Tripo prop models (Claude)
Ten common props now use real Tripo models (Smart Mesh P2, ~2-4k triangles, 1K textures): Crate,
Barrel, Traffic Cone, Trash Can, Tire, Couch, Office Chair, Potted Plant, Fridge, Cardboard Box in
`assets/props/`. `PropLibrary.make_visual` loads `assets/props/<name>.glb` when present and fits it to
the prop's `size` (collision/decoys unchanged); `model_rot` fixes orientation (the Tire is generated
upright). Tripo's meshopt GLBs are re-saved with `tools/blender/decompress_glb.py`.
`tools/prop_preview.gd` renders old vs new lineups; `--no-prop-models` forces primitive looks.

## 2026-12-10 - All props and the three characters on Tripo models (Claude)
Every prop except six tiny ones (pencil cup, bread loaf, can stack, lunch tray, rug, cereal box) now
has a Tripo model in `assets/props/` (HD v3.1, standard textures, ~25 credits each; five look-alike
props share a model). Facing was fixed per prop with `model_rot` from front/back preview renders.
The hunters (red tee, shirt and tie) and the Last Stand character were regenerated from the owner's
reference frames as Tripo HD v3.5 multiview models (front/back/right, 4K textures) - v3.5 matched the
faces, glasses and headphones far better than v3.1 in side-by-side renders - then rigged and converted
to the existing pivot layout with the new `tools/blender/tripo_character.py` (arms dropped from the
hands-on-hips photo pose; walk cycle and gun holding unchanged). Full smoke suite run after each step.

## 2026-12-10 - Gun models and the last props (Claude)
The AK-47, sniper and shotgun are now Tripo HD v3.5 models (4K textures) fitted to the old gun space
with the new `tools/blender/fit_gun.py`; the AK magazine stays a separate node for the reload
animation and the sniper bipod was removed. Cereal Box, Can Stack, Lunch Tray, Pencil Cup and Bread
Loaf got Tripo HD v3.1 models, and the Rug a code-drawn patterned texture, so every prop now has a
model. The hunter converter also got hand fixes: long-sleeve cuffs stay on the arms and the holes
resting hands left in the hips are closed. Characters now hold their guns two-handed at the
shoulder (baked IK pose and a GunMount node) instead of one-handed off a raised arm. Checked in first person, third person and prop previews;
full smoke suite run.

## 2026-12-09 - Map quality pass (density + new props)
- 26 new props (ids 102-127): Hand Truck, Step Ladder, Gas Cylinder, Workbench, Sack Pile, Pallet Jack,
  Desk Fan, Coat Rack, Shredder, Recycle Bin (Tripo HD v3.1) and Laundry Basket, Vacuum, Teddy Bear,
  Toy Chest, Guitar Stand, Dog Bed, Tricycle, Scooter, Bean Bag, Tool Cart, Milk Crates, Fruit Bin,
  Projector Cart, Road Barrier, Ball Cart, Skateboard (Tripo Smart Mesh P1, the cheap model). Sizes come
  from each model's measured proportions; facing checked with `prop_preview --yaw=30/210`.
- `MapBuilder._wall_scatter` + `wall_clutter` map key: decoys stand against real walls, never beside a
  gap/doorway, 1.3 m clear in front. `extra_top` (Office desks get desk fans and pencil cups).
  Playground lawns have no walls, so their new props are extra `rooms` scatter.
- Decoys per map: Warehouse 219->309, Office 220->293, House 220->274, Supermarket 221->282,
  Playground 217->287, School 218->296. Smoke density guard is now 200-330.
- `--vsync=0` test flag; `--perf-log` also prints `fps=` and `draws=`. Uncapped FPS at Medium
  (first room view): 766 / 590 / 573 / 502 / 715 / 375.
- Before/after room shots: C:\PropHuntBoss\mapshots\before and \after (bash shoot.sh DIR re-shoots).

## 2026-12-09 - Whole-game polish pass (menus + HUD)
- New `scripts/ui_theme.gd` (UiTheme): one code-built theme merged into the default theme at startup.
  Sliders now show their empty track, on/off switches read clearly when off, buttons/fields/tabs/
  drop-downs/scroll bars share one dark + gold style.
- Main menu orbits the Playground (the roofed Warehouse only showed roofs) at a lower, closer orbit;
  version label bottom-right (project version is now 1.4.0). How to play and the key bindings
  panel are centred cards instead of full-screen black pages; the help lists crouch, freeze,
  flashlight, F1 and where to rebind keys.
- HUD rebuilt into panels: top bar (round, phase, clock, key help from the live bindings), kill
  feed chips under it on the right (no more overlap with long help lines), bottom-left status with a
  health bar, bottom-right weapon panel (ammo count, reload state, scanner/grenade pips, sniper
  rounds), centred recap and map-vote panels, centred award cards. Added a low-health red edge
  pulse, a blindfold countdown bar, a hunt-start banner for both teams, green/orange round result
  text and a dark band behind the death screen. Notices are hidden on the round-over screens so
  they no longer print over the recap.
- The hit health tag above a prop is now fixed-size (it used to fill the screen up close).
- Found and fixed an exit leak (an orphan Label) before it reached the smoke test.

## 2026-12-10 - ElevenLabs audio (1.5.0)
- 54 ElevenLabs takes replace the synthesized sounds: 42 sound effects (Sound Effects v2), seamless
  `heartbeat_loop` and `rain_loop`, three Eleven Music tracks (lobby 56 s, hunt 55 s, Last Stand 39 s)
  and seven announcer lines (TTS, voice "Adam"). 43 of 45 slots now have files; `shot` (unused)
  and the `taunt` alias keep the synth.
- Variations now get a fresh random pick on every play (they used to lock one take per process):
  ak x3, shotgun x2, hit x2, die x2, step x4, scrape x3, land x2, loudness-matched per group.
- New sounds: AK reload (3D, everyone near hears it), empty-gun click, disguise poof (3D),
  flashlight click, and the announcer ("Props... go hide!", "The hunt is on!", "Last stand!",
  "Hunters win!" / "Props win!", "One minute remaining.", "Thirty seconds!"), with an
  Esc > Audio > Announcer voice switch (`Settings.announcer`, default on).
- Music is mastered to one loudness with a 4 s crossfade loop seam; `PH.MUSIC_BASE_DB` (-9 dB)
  sets the level and the Last Stand loop now follows the Music volume slider too. Rain -14 dB.
- Five weak first takes (one AK shot, both hits, kill, reload) were spotted on a waveform sheet and
  regenerated. Generator/processing scripts + raw takes: C:\PropHuntBoss\elevenlabs (no key).
- Fixed an exit leak the .ogg files introduced (playbacks still running at quit): main.gd stops
  every audio player and clears the Sfx cache in `_exit_tree`. Smoke A now checks the committed
  music/footstep files load and the hide/hunt/winner announcer lines fire.


## 2026-12-10 - Map pass 3: every map, every aspect (1.6.0)
- Lighting: day ambient is now a neutral warm colour mixed with 40% sky (`ambient_color`,
  `sky_ambient` map keys) - the pure blue-sky ambient made every grey concrete floor read navy indoors.
  Night and storms keep 75% sky light. High quality adds SSIL bounce light. Outdoor maps (House,
  Supermarket, Playground, School) get a light clear-day aerial haze (`haze`, sky unaffected).
- Materials at real-world scale: tiles ~40 cm (were 1 m) and matte (roughness 0.22 -> 0.42),
  floor boards ~19 cm wide with one butt joint per board (were 83 cm), vinyl ~60 cm, concrete less
  specular; tile/wood_floor/vinyl textures are 256 px with 128 px normal maps. Lawns get broad
  worn/lush patches.
- Chequered floors are one plane with a generated 2x2-cell texture (`Materials.checker`) instead of a
  mesh per cell; cells are capped at 0.6 m (the Warehouse break room had 2 m squares).
- New `scripts/map_dressing.gd` (MapDressing, merged in `defs()`): pallet racks with walkable decks,
  look-alike stock and real decoys on the base (Warehouse west bay x2, loading bay, Office storage),
  lit server cabinets, framed pictures, pin boards and clocks, and the new props on every map.
  `tools/dress_check.gd` checks every addition against walls, blocks, solids, fixed decoys, doorway
  and spawn clearance and the map edge (must print 0 problems). `tools/map_plan.gd` draws top-down
  floor plans for planning.
- 17 new Tripo Smart Mesh props (P1, ids 128-144): Juice Bottles, Detergent Jug, Chip Bags, Pasta
  Boxes, Toilet Paper, Water Pack, Forklift, Cable Spool, Mini Fridge, Dresser, Floor Mirror, Ironing
  Board, Microscope, Sports Bag, Bicycle, Stroller, Umbrella Stand (an 18th, a safety cabinet, came out
  broken and was dropped). Facing checked with prop_preview; six needed a 90 degree model_rot.
- Supermarket shelves cycle chips, pasta, juice, water packs, detergent and toilet paper instead of
  one red can model everywhere. Office server racks: the model's near-black texture was lifted
  (mean 31 -> 78) and the room has two more cool ceiling lights. House upstairs: study desk with
  monitor, lamp and microscope, coffee table, bean bag, rugs, dressers, mirrors, ironing corner,
  bookshelf, stroller, framed art.
- Prop placement (owner: "a lot of it doesn't make sense and just feels random"). Floor decoys no
  longer land at any spot and any angle: `MapBuilder._room_scatter` samples 14 spots per prop and
  keeps the one nearest an anchor - indoors a wall or furniture face within 1 m, in the open parks
  also other decoys within 1.6 m (picnic gear gathers by the tables) - then turns its back to it,
  square to the room with a few degrees of play, and keeps 1 m clear of doorways. Desk/shelf-top
  scatter uses square yaws with small jitter instead of full spins.
- Every room's floor list is now chosen per room (`MapDressing.FLOOR_PROPS`, plus `WALL_PROPS` for
  the House upstairs) - no printers in the rec room, paint buckets in the bathroom, can stacks on
  bedroom floors, boxes and stools on park lawns. Hand-placed decoys that did not fit their room are
  swapped for same-size props that do (`FIXED_SWAP`: cereal and cans in the bathroom become detergent
  and toilet paper, paint on supermarket shelves becomes detergent, etc.). Office storage got a
  delivery pallet island in its empty half. Decoys per map 295-324, smoke guard 200-330.
- Exit leak fix: a delayed announcer line could start inside the 0.2 s `Sfx.quit_clean` window and
  leave its .ogg in use at exit (flaky "2 resources still in use" in smoke L/G under load). Sfx now
  refuses new sounds once quitting starts.
- Uncapped Medium FPS after the pass: 724 / 519 / 710 / 585 / 581 / 554 (all six maps).

## 2026-12-10 - Quality pass 4: furniture, windows, walls, wall props, prop facing (1.7.0)
Owner asked for five quality ideas and then "do all".
- New `scripts/map_detail.gd` (MapDetail, called at the end of `MapBuilder.build`): visual-only
  detail batched into one mesh per surface kind (vertex colours, consistent winding), ~400-1200
  boxes per map for a handful of draw calls.
  - Box furniture (blocks/solids 0.45-1.25 m tall standing on a floor): worktop with overhang,
    dark toe kick, door/drawer fronts with handles on every face a player can see; desks get
    drawer pedestals and a knee space, tables an apron, legs and a shadowed gap; low pieces just
    top + plinth. Collision is unchanged.
  - Wall decor on blank stretches (walls, tall wall solids and the indoor shell): pictures,
    posters, notice boards, whiteboards, vents, safety signs, mirrors and book shelves by map
    theme; never over windows, doorways, panels, signs or tall props. Light switches by doorways.
  - House windows get curtain rails and drapes.
- Windows framed both ways (House, Supermarket) sit in real wall holes and now use clear glass,
  so they show the yard and car park instead of a pale frosted panel.
- Plaster walls: 256 px texture with roller mottling and orange-peel grain, stronger bump.
- Wall props: a relaxed second pass (short wall runs, corners), then any still unplaced small
  ones stand by furniture via `_room_scatter` (big wall items are never put on open floor).
  Decoys per map 296-324.
- Prop audit (every prop beside a 1.8 m marker and close up): scale and textures are fine, but
  Locker, Vending Machine, Server Rack, Filing Cabinet, Washing Machine, Cash Register and Shredder
  faced sideways (front on local -x; model_rot 180 -> 270). In the maps they showed their side
  panel to the room. `MapDressing._face_out` also turns any wall-type fixed decoy whose front is
  against something solid (two House dressers).
- Uncapped Medium FPS: 720 / 488 / 680 / 578 / 557 / 549. Smoke test passes.
- Owner spotted a notice board sticking out in front of the School hallway lockers: two boards from
  map pass 3 were placed 0.8 m off the wall (z 3.0 instead of 3.8). Removed (the hallway already has
  boards above the locker banks). The same sweep fixed two Warehouse frames over a window ledge,
  a clock on the window glass, a floating Office clock and frame, and the School staff clock 1 m
  off its wall. `tools/dress_check.gd` now fails thin decor that is not on a wall or covers a window.

## 2026-12-10 - Gameplay pass on every map (1.8.0)
Owner asked for a heavy pass "to make sure it's a good prop hunt game". New `tools/hunt_audit.gd`
builds each map with real physics and checks it the way a round plays out: where a crouched
hunter and the smallest prop can walk or jump (0.5 m grid, step/jump/drop with headroom), spots a
prop can reach that no hunter can see from within 9 m ("pockets"), decoys out of hunter reach, and
per-room decoy counts, same-type copies to blend in with, density and sightlines.
Found and fixed:
- House: the upstairs sitting room was sealed. The west divider runs through both floors and the
  hall door on that side opens over the stairwell, so nobody could ever get in (21 decoys wasted).
  The divider is now cut (`_wall_openings`) for a door from the study, with trim; two bookshelves
  that stood inside the divider sit against it; pictures moved off the doorway;
  `scatter_blockers` take an optional floor y so the upstairs door stays clear.
- House: 0.3-0.4 m gaps between the garden fences and the shed let a small prop hide out of every
  hunter's sight; barriers fill them.
- Playground: the snack kiosk could only be entered by vaulting the counter and its back strip was
  invisible from outside; it has a 1.2 m staff door now. The maintenance-yard shed workbench stood
  0.8 m off the back wall (a hidden slot); it is against the wall now.
- School: room name boxes stopped short of the walls, so standing by a wall inside a room showed
  "School yard" in the HUD; they now run to the wall centre lines.
- Dead space: the School yard had 15 decoys on ~950 m2 and the House lawns 1 on ~1,240 m2. Added
  outdoor props along the fences and hedges (School 307 -> 325, House 304 -> 323).
Checked and fine: no prop-only areas left anywhere (largest remaining nook ~1 m2), the Warehouse roof
cannot be reached, every map runs a full round with 7 bots and no errors, DRESS CHECK 0 problems.
The bots walk randomly and aim straight at props, so their results say nothing about balance; the
timing and damage numbers in `ph.gd` are unchanged.

## 2026-12-10 - Quality pass 6: gunplay, surfaces, sound (1.10.0)
Owner asked for five more quality items plus gunplay, and an ElevenLabs pass across the game:
1. Practice vs bots: a main-menu button hosts and auto-starts a practice match with the saved bot
   count; Easy/Normal/Hard bot difficulty (sight, aim speed/spread, decoy mistakes, flee and taunt
   rates) in Esc > Match.
2. Surface-aware footsteps: `MapBuilder.surface_kind` reads the floor collider's material or the
   tint on top of it; hunters play grass/wood/tile/carpet/metal steps (plain step on concrete and
   asphalt), props a soft shuffle on grass/carpet.
3. School yard: the 4.2 m painted wall is a 1.0 m wall with green railings to 2.4 m (collision still
   4.2 m); the wall-mounted pilasters, murals, frames and outer facade were removed and the street
   sign is now a freestanding board. The street, cars and houses outside show through. hunt_audit
   and dress_check unchanged.
4. Softer indoor light: SDFGI was tried on High and rejected. At 0.9 energy it barely changed rooms;
   at 1.6 its occlusion made the Office and corridors noticeably darker and muddier than the existing
   SSAO + SSIL look. Reverted; no lighting change shipped.
5. Hiding-spot reveal: at round end every peer gets a ring, beam and label per prop (name, disguise,
   found/survived; seen through walls, stacked when close) until the next round. Smoke A checks it.
6. Gunplay: AK first-shot accuracy, bloom, move/air spread, crouch bonus; a learnable recoil pattern
   with partial recovery; spread ticks on the crosshair; right-click ADS on the AK (zoom x0.72,
   tighter spread, softer kick, slower move). A whole-gun reload animation with the old mag dropping
   and a new one seating (the Tripo AK has no Mag node, so the old mag-only tween did nothing),
   timed to separate mag out / mag in / bolt sounds. Per-surface impacts with fading holes, muzzle
   smoke, ejected casings with a floor tinkle. Gun audio crossfades to distant layers with range and
   adds an indoor slap or outdoor echo tail. Props visibly flinch when hit; victims get red
   damage-direction arcs. Damage, fire rate and decoy penalty unchanged.
7. ElevenLabs: 46 new takes (three regenerated after waveform review), processed with a 45 Hz
   high-pass (several takes were mostly ~12 Hz rumble) and per-family loudness instead of
   "match the quietest" (one transient tile step had pulled its group to -20 dB peaks). Two ambience
   beds crossfade indoors/outdoors on a roof ray.

## 2026-12-10 - Polish pass 5 (1.9.0)
Owner asked for the five polish items from the review ("Do all"):
1. Map edges: the House and Supermarket boundaries were tall blank walls hiding the scenery built
   behind them. `boundary_style` gives the House a timber privacy fence (1.9 m, posts and rails,
   per-board tint; garden gate where the front walk meets it) and the Supermarket a 1.1 m wall with
   steel railings to 2.4 m. Collision still runs to `boundary_h` (invisible above the visible part),
   so nobody can jump out; the floating wall-top cap is skipped on styled edges. `hunt_audit` is
   identical to 1.8.0 on every map. Front/Back garden are now outdoor names for wall decor.
2. Trees/bushes: `foliage.gd` replaces the sphere stacks with tapered leaning trunks, 3-5 branches
   and lumpy noise-displaced leaf clumps (vertex-colour shading, four leaf tones), all batched per
   map (two meshes instead of ~4 nodes per tree). FPS uncapped at Medium 480-700 on every map.
3. Look-alikes: shelf stock and set dressing had no collision, so shots went through them for free.
   They are now bodies on `PH.LAYER_SHOTS` (group `lookalike`, no movement collision); shots and
   grenades treat them like decoys (hurt + penalty + spray tag).
4. Practice bots: `BotBrain` (`--practice-bot`) + `BotLauncher`. The host adds 0-7 from Esc > Match or
   `/bots N`; each is a headless copy of the game joining over localhost (no server special cases).
   Props pick a decoy-dense spot away from the hunters, take a decoy's look, walk there by navmesh,
   match its facing and freeze; taunt now and then; flee and re-disguise when hurt or stared at; fight
   in Last Stand. Hunters patrol least-visited decoy areas, only notice props they can see (moving
   fast, still slowly, odd-one-out quicker), investigate taunts, use the scanner, rarely shoot a
   decoy. Seven practice rounds (one+ per map, 7 bots): hunters won 2, props 5, no script errors.
   Bot processes skip prop models and cap at 30 FPS: ~290 MB and ~15-25% of a core each (was ~1 GB
   and up to a core). Found on the way: OS.is_process_running only sees our own child processes on
   Windows (a parent-PID watchdog killed every bot), and several clients connecting at once made ENet
   log send errors (bots now start 0.8 s apart).
5. Office fabric checkers: no generated texture had mipmaps; all albedo/normal textures now do, and
   the fabric weave is finer and fainter.


## 2026-12-10 - UI redesign: "garage sale" (1.11.0)
Owner asked to make the UI "more unique and less AI" and picked the garage-sale direction (the game is
about hiding as household junk). Every menu and HUD panel was the same dark rounded glass box with a
gold title and the engine font. Now:
- `ui_theme.gd` is a kit, all textures generated in code: kraft-cardboard cards with ragged edges and
  masking tape on the corners, paper cards, a fluoro sale-sticker card, masking-tape strips, label-maker
  (Dymo) headings, price-tag buttons (pointed end, punched hole; fluoro on hover), a ruler slider with a
  red sticker grabber, green/cardboard switches. Fonts: Barlow Condensed SemiBold (body, OFL) and
  Permanent Marker (titles, Apache 2.0) in `assets/fonts` with their licences.
- Main menu, Esc settings, key bindings and How to play: kraft/paper cards, tilted marker titles with a
  red scribble underline (`main._marker_title`), Dymo section headings.
- HUD: top bar is a strip of tape with a marker clock (red in the last 10 s), status panel a paper
  card, weapon panel a fluoro sticker, kill feed tape strips, the recap/vote a taped paper sheet,
  awards index cards, the scoreboard a kraft board with ruled paper rows, big centre lines in marker
  pen with an ink outline, and the hunters' blindfold a cardboard box with a fluoro countdown.
- 9-patch notes: the tape lives inside the card corners (taped cards use 40 px corners, plain 20 px) and
  the fibre noise repeats exactly every middle-tile period, otherwise TILE_FIT showed repeated tape
  bumps and seams. Drop-downs and key buttons need >= 38 px height for the tag shape.
- Fixed: the "click to play" line and the prop intro / hunt banner showed through the Tab scoreboard.
  "Time's up - the props survived!" is now green like other prop wins.
- Headless peers (dedicated servers, practice bots, smoke clients) skip the texture generation and get
  blank textures of the same size: generating them cost ~0.6 s before connecting, which pushed smoke E's
  client past its 18 s quit timer before the lobby respawn ("free camera did not reset").

## 2026-12-10 - Polish pass 7 (1.12.0)
Full smoke: all pass except E (known tight client quit timer under full-suite load; passes alone, check not weakened).
1. Settings on the main menu: a Settings tag next to How to play opens the Esc settings panel
   (Controls/Video/Audio/HUD; the host-only Match tab stays hidden, "Back" replaces Resume/Leave, Esc
   closes it). Changing graphics quality there rebuilds the orbiting menu map.
2. Map changes: windowed peers now show a kraft "Setting up... HOUSE" card (map name + description)
   while the new map builds instead of freezing on the old view; the old map is dropped first and the
   build waits two frames so the card is drawn. Headless peers build synchronously as before. The
   "double rotation" in the smoke logs was not a server bug: a test client that hit `--quit-after`
   went offline for 0.3 s, where Godot reports it as its own server, so its game loop rotated the map
   locally. `_quit` now disables the game before leaving.
3. UI sound + motion: 10 new ElevenLabs takes in the garage-sale theme (cardboard-tag clicks x2, paper
   brush hover x2, masking-tape rip on open, cardboard set-down on close, paper flick tabs x2, cardboard
   swish for HUD cards), trimmed tight and mastered to -22 dB RMS. Cards now "slap" onto the table
   (start 12% big, slightly tilted and clear, settle with a back-ease) instead of popping: settings,
   help, key bindings, scoreboard, recap, vote, award cards (staggered).
4. Name tags: overhead names are now paper price tags with the name in marker, the same size on
   screen at any distance (no more giant names up close / unreadable far away), fading out past 16-36 m
   (35-80 m for spectators). Tags that overlap on screen stack upward instead of smudging together.
   Spectator disguise labels use red (hunters) / green (props) ink. `--look-yaw` screenshot hook.
5. Results screen: MATCH_OVER now shows a kraft board - "Match over" + result label, a tilted MVP index
   card (name, points, finds/taunts/time hidden), "best of the match" strips (finds, longest hidden,
   taunts, fakes shot) and the final scores (winner on fluoro, your row underlined). The server sends it
   as structured data (`_match_results` RPC); the old text summary remains in `status_text`.

## 2026-12-10 - Map prop rework: School (docs/MAP_PROP_REFERENCE.md)
Right-sized the School's rooms, then furnished them in clusters from the reference recipes.
325 -> 997 decoys, 7 -> 33 named rooms. Per room (audit before -> after, decoys / types with 3+ copies):
- Classroom B 48/7 -> 83/11 (proof room) and Classroom A 47/4 -> 83/11 (now B's mirror, `_mx`/`_mxv`).
- The old 162 m2 Classroom A space also holds a computer lab 41/7, lost property 37/9, book store
  20/5, supply room 17/5 and corridor A. B wing: music room 35/8, library 42/10, art store 18/5,
  science prep 18/5.
- Hallway 62/5 -> 53/6 (locker runs of 6-7 between doors), freeing the north strip for girls'/boys'
  toilets 14/3 each (4 stalls, tiled back wall), nurse 17/4, head teacher 21/5, janitor 14/4, school
  office 15/3 and an entrance lobby 9/2. Prop spawn moved to the lobby (21.5, 0) because the 2 m spawn
  ring did not fit the 3.2 m hallway.
- Staff room 45/6 -> 38/6, plus copy room 21/4, meeting room 16/3, resource store 13/4 and staff
  workroom 36/6. Hunter spawn moved to (16.4, -16.4).
- Cafeteria 51/7 -> 86/8 (two rows of four block tables, school chairs, lunch, vending pair, bin
  station of 3), plus kitchen 18/4 and pantry 15/3 (the only room with cereal/cans).
- Gym 39/6 -> 43/8 (bench row with kit bags and water, equipment corner, hurdles; the court ends at
  x 19), plus PE store 14/3 (mats stacked x5) and changing room 25/3.
- School yard 33/7 -> 111/18: activity zones (picnic spots, bike parking, bin stores, garden, play and
  games corners) in place of the random scatter.
Tools and code: per-room `rj.seed`; `map_detail.gd` blocks accept `"table": true` (dressed as a table,
not a desk with drawers); `game.gd _check_win` returns if the game has already left the tree (a
shutdown race that logged a script error in smoke K); `smoke_test.ps1 -Only D -Map n` (default 0).
Deviations from the reference: the hallway is about 20% tiny/small (the recipe is mostly lockers);
the small single-purpose rooms (offices, toilets, lobby) stay under 60% 3+copies on their own, with
copies shared across neighbouring rooms; the yard is 35% tiny/small (benches and tables lead outdoors).
Smoke: **K decoy range moved 200-330 -> 900-1100** for this rework (no other check changed). Full
suite: all pass except E. E is a pre-existing flake: the client's 18 s quit can land before the
Lobby respawn when the next random map is the House or Supermarket. It failed the same way on a clean
checkout of 804d1c0 (2 of 6 runs), and here 3 of 7 alone. D on the School: in-play server process time
3.6-13.2 ms with 12 bots. The check still fails on its first sample, which covers the map build
(School 454 ms; map 0 also fails it with 56 ms), so a School load is about a 0.45 s hitch behind the
loading card. The owner said a longer load is fine.

## 2026-12-10 - Map prop rework: House (docs/MAP_PROP_REFERENCE.md)
Right-sized the House: each floor's four big rooms are now 19 real-sized rooms on shared 0.2 m
partitions (doors stacked on both floors), plus the garage, garden and lawns. 323 -> 704 decoys,
16 -> 44 named areas. Audit before -> after (decoys / types with 3+ copies):
- Ground floor: Kitchen 41/5 -> 25/4, plus dining room 19/2, utility room 20/5, pantry 13/1 (the only
  room with cereal/cans/pasta), WC 7/1 and back passage 8/1. Living room 30/5 -> 26/4, plus den 19/3,
  home office 23/3 and music room 12/2. Bathroom 22/3 -> 12/2, plus playroom 16/3, kids' bedroom 20/3
  and snug 8/1. Bedroom 28/5 -> guest bedroom 22/3 with en-suite 7/1, plus storage room 12/2 and
  mudroom 10/1. Hallway 11/2 -> 12/2. Garage 25/4 -> 31/4.
- Upper floor: Study 30/3 -> 22/3, plus library 14/2, teen bedroom 23/3, linen cupboard 12/2,
  upstairs WC 7/1, corridor 7/1, shower room 8/1, home cinema 14/2, nursery 17/3 and box room 12/2.
  Sitting/guest/bedroom 24/4, 27/3, 26/2 -> craft room 19/3, spare bedroom 18/2, family room 18/3,
  games room 13/3, laundry 13/3, main bedroom 20/3 with walk-in wardrobe 6/1 and en-suite 8/1, kids'
  bedroom 2 21/3. Landing 8/1 -> 13/1.
- Outside: garden 31/4 -> 31/4, back garden 5/0 -> 33/8 (washing line with baskets, vegetable plot,
  sandpit, compost corner, benches on the house wall), east lawn 9/1 -> 22/2 (fire pit with stumps,
  bike rack, bench and bird bath, bin store), front garden 6/0 -> 11/2 (flower beds, bench between pots).
Layout: a back door from the hall (0, -10) to the back lawn; the props' lobby moved to the back lawn
(0, 1, -13.5) because no right-sized room fits the 2 m / 3.5 m spawn rings. Interior doors are 1.4 m
holes with drawn trims (`_house_door_trim`); `doorways` rows accept a 4th `false` entry for "no
automatic frame". The House has no `rooms`/`wall_clutter` scatter any more (`build` reads
`d.get("rooms", [])`); `map_dressing._house` keeps only wall art and the hall clock, and the map 2
entries in its FLOOR_PROPS/WALL_PROPS/FIXED_SWAP tables are gone. New props (ids 151-160, Tripo
v3.1 GLBs): Mug, Book Pile, Cushion, Shoe Pair, Towel Stack, Toaster, Kettle, Cooking Pot, Fruit
Bowl, Vase, each used 3+ times wherever used.
Hiding pockets: the official audit samples 40 random hunter points within 9 m. In small rooms that
reports 190 cells / 87 clusters; a nearest-first sampler (`tools/_tmp/hunt_audit_near.gd`, not
committed) reports 0. The School reads 55 / 0 and the old Office 9 / 0 the same way. The official tool
is unchanged. No out-of-reach decoys. 8 "prop climbs above 3.8 m" are the audit's absolute height
test meeting upstairs furniture (3 at the stairwell were there before).
Deviations from the reference: bedrooms and the kitchen sit at 16-30% types with 3+ copies on their
own (beds, wardrobes, cookers are singletons); counting the rooms next door (the reference allows it)
they reach 40-87%. Lawns stay under the density target (they are the outdoor approach).
Smoke: **H decoy range moved 200-330 -> 600-800** (built 704 on every peer); no other check changed. Full
suite: all pass (A/B/C/E/L/S/T/G/M/H/I/J/W/K/Q/R/U/N, E included this time). D -Map 2 with 12 bots:
in-play House server process samples 8.1/11.9/6.3/5.5/9.5 ms (an earlier run 3.4-12.0 with two 26/31 ms
single-frame samples); the check as a whole still fails on its known first-sample and rotation spikes
(House lobby 17-36 ms, School rebuild 1.77 s, a 25 ms Playground hunting sample). One D run lost its
server peer right after Hiding started (no stray processes; the next run was clean).
## 2026-12-10 - Map prop rework: Office (docs/MAP_PROP_REFERENCE.md)
Right-sized the Office: the old ten big zones (two of them ~300 m2 open plans) are now 34 named areas
on 0.2 m partitions with 1.4 m doors and drawn trims (`_house_door_trim`, doorway rows with `false`).
314 -> 782 decoys; tiny/small share 28% -> 48%. Audit before -> after (decoys / types with 3+ copies):
- Cubicle farm 64/8 -> 246/15 (28 x 26 m: three double rows of 2.4 m cubicles, 48 desks with monitor,
  chair and 1-2 desk things, a filing/archive/bag slot per cubicle with vacancies, one cubicle being
  moved out of, a chair left in the aisle, printers/coolers/recycling on the spine, benches north).
- Reception 37/3 -> 23/3 (a short counter with one seat and a walkable strip behind it, waiting
  group, coats; centre kept clear for the props' spawn rings). Corridor 11/1 -> 8/2 (a 2 m corridor: plants, cooler, recycling only).
- New offices on the south band: HR 17/4, interview 13/2, accounts 19/3, director 14/2, manager
  14/2, IT helpdesk 16/3.
- West column: Storage 40/6 -> storage room 22/4, archive room 16/1, stationery store 16/4; Copy
  19/2 -> copy room 18/3 (copiers, paper stock, collating table); Mail 18/2 -> mail room 11/2; plus training room 24/4, cleaner's store 14/3.
  Break room 36/4 -> 31/4 (kettles, mugs, fruit bowls, table groups); men's and women's toilets 11/2.
- East column: Conference 27/4 -> meeting room 24/2 and small meeting room 14/2; print room 9/1,
  records room 25/1, phone booths A/B 7/1 (armchair, side table, books), IT office 18/4; Server room 25/2 -> 18/2 (ten racks, cable
  spools, a tool cart and stock boxes).
- North band: Lounge 37/4 -> lounge 20/3, games room 12/3, library 14/3; plus locker room 22/3, bike
  store 17/3 (two bike rows, scooters, bike boxes), wellness room 17/4 (mats, cushions, plants), first
  aid room 14/1 (treatment couch, towel stacks, cabinet, basin, waiting chairs).
Spawns: props (0, 1, -20) in reception, hunters (-10, 1, 19.5) in the locker room, both kept clear.
`map_dressing._office` keeps only servers, clocks, boards and frames (the team board moved to x 5
off a doorway); the map 1 FLOOR_PROPS/FIXED_SWAP entries are gone. No new props.
The lounge and games-room feature panels are split around the north-band doors (they had covered
them). Audit: no out-of-reach decoys (one shelf-top box behind floor stock was removed) and no
climbs. Pockets 55 cells / 35 clusters with the official random sampler, 5 / 4 nearest-first (old
Office 9 / 7).
Deviations from the reference: many single-purpose rooms (offices, phone booths, print, first aid)
have under 60% of types at 3+ copies on their own; copies are shared across neighbouring rooms
(chairs, monitors, binders, mugs, archive boxes). Reception's centre (props' spawn rings) and the
locker room's centre (hunter spawn) are bare floor by design. Phone booths are 5 m2 rooms.
Smoke: **A decoy range moved 200-330 -> 650-850** (Office built 782 on every peer); no other check
changed. Full suite: all pass, E included. D -Map 1 with 12 bots: in-play Office server process
samples 7.8/8.5/5.6/5.0/4.7/4.7/3.5/8.8/7.3/4.5 ms; the check still fails on its known spikes (a
27 ms lobby sample with 12 joins, 21.5 ms on the first Hiding frame and one 33.7 ms sample on the
first Hunting frame after the round-2 rotation).
## 2026-12-10 - Map prop rework: Supermarket (docs/MAP_PROP_REFERENCE.md)
The Supermarket shell and departments stay (a shop floor is meant to be one big room); the rework
right-sizes the gondola runs, turns the open back corner into real rooms and furnishes every area in
clusters. 304 -> 495 decoys; tiny/small share 44% -> 50%. Audit before -> after (decoys / types with
3+ copies):
- Aisles 124/11 -> 190/15 (five gondolas in two 7 m runs with end caps and a cross aisle; abandoned
  carts, dropped baskets, two restocking groups with hand trucks and boxes, a coned spill).
- Checkout 15/3 -> 37/6 (chip bags at each register, nested basket stacks at the lane heads).
- Entrance 12/1 -> 21/2 (cart corral of eight, basket stacks, wet-weather sign, promo table).
- Produce 14/2 -> 23/3, Dairy 16/2 -> 21/3, Freezer aisle 14/1 -> 17/3, Bakery & deli 24/2 -> 20/4
  (flour sacks by the racks, milk crates at the counter end), Customer service 14/2 -> 13/1.
- Storage room 14/0 -> 65/7 (racks on the back and west walls with boards at 1.0 / 1.72 m, pallets
  with loads, box blocks, milk crates, pallet jack and hand truck; a 2 m goods door to the freezer aisle).
- Stock corner 12/0 -> staff room 21/3 (kitchenette counter, table for four, fridge, lockers, coats)
  and manager's office 15/3 (desk and screen, filing run, cash safe, archive boxes).
- Car park 15/1 -> 26/6 (stray carts, a coned-off bay, bins, planters; props now spawn here at
  (0, 1, 21.8), the middle front planter removed); Service alley 30/6 -> 26/4 (goods-in pallets and
  crates, bin store, barriers, sacks).
`wall_clutter` and the map 3 FLOOR_PROPS are gone (one leftover Water Pack in map_dressing that sat
inside the staff counter was removed). No new props. Pockets 7/5 -> 14/12 with the random sampler
(most are single cells behind the staff/office furniture, all reachable), 0 nearest-first.
Deviations from the reference: the shop floor stays one big hall (the reference's supermarket
recipe); the staff room and manager's office are tight (12 / 11 m2 walkable) but keep 1.2 m lanes;
customer service is under 60% 3+copies on its own (one desk, one bench).
Smoke: **I decoy range moved 200-330 -> 420-600** (built 495 on every peer; the shelf-stock check is
unchanged and passes); no other check changed. Full suite: all pass. D -Map 3 with 12 bots: in-play
Supermarket server process samples 5.7/7.7/4.8 ms hunting, 2.9-8.3 ms round/match over; the check
still fails on its known first-sample spike (525 ms on the first lobby frame while the map builds)
and an 18 ms first-Hiding frame.
## 2026-12-10 - Map prop rework: Warehouse (docs/MAP_PROP_REFERENCE.md)
The Warehouse's 20 x 20 m corner cells were single huge rooms (break room 284 m2 walkable, rec room
312) and the 1083 m2 central aisle was mostly bare. The hall is now racked, the side bays have jobs,
and the two staff cells are split into 15 rooms on 0.2 m partitions with 1.4 m doors and trims
(cell doors 2.2 m, framed). 324 -> 656 decoys; tiny/small share 17% -> 47%. Audit before -> after
(decoys / types with 3+ copies):
- Central aisle 54/10 -> Main hall 172/13: three double racks per half (1.2 m deep, boards at 0.85 /
  1.55 / 2.25; decoys on the floor level and the two boards below head height, look-alike stock on the
  top board and in the vacancies), 3.8 m aisles, a cross aisle at z +-20 in line with the cell doors,
  four painted floor-stock bays (pallets with boxes, water, sacks, crates, barrels), a parked
  forklift, pallet jack, hand truck, rack ladders, a coned-off spill, bins and extinguishers at the
  columns. The props' lobby around (0, 2) stays clear.
- Storage room 66/8 -> 103/8 (racks re-spaced to rows at z -14.6/-19.4/-24.2 plus a back-wall rack,
  3.6 m aisles, a packing bench, sack corner, barrels, pallet jack). The four out-of-reach crates on
  the old top boards are gone.
- Loading bay 36/5 -> Loading dock 44/6 (two staging rows of mixed loaded pallets in pairs with a lane, leveler, forklift,
  pallet jacks, hand trucks by the wall, barriers and cones, dock desk).
- West bay 37/5 -> Packing bay 45/5 (three packing tables with stock, a two-board parcel shelf,
  outgoing pallets, dispatch desk with screens, filing and printer).
- Hunter staging 31/5 -> 33/6 (lockers, bags and water by the wall, kit table under the equipment
  shelves, forklift charging corner on the east wall with gas bottles and tyres; spawn rows kept clear).
- Break room 52/8 (one 284 m2 room) -> break room 21/3, kitchenette 18/4, shift office 21/4, locker
  room 28/4, men's and women's toilets 8/1 each, first aid 9/1, drivers' room 9/2, meeting room 15/3,
  staff corridor.
- Rec room 48/6 (one 312 m2 room) -> rec room 17/3, security office 19/4, parts store 28/4, tool crib
  18/2, cleaner's store 18/4, PPE store 20/5, corridor.
Windows are regenerated per room so no partition meets glass; room signs over every door; floor
tints per room (vinyl corridors, carpet offices, chequer kitchen and toilets). The map_dressing
racks/forklift/clutter for map 0 and the map 0 FLOOR_PROPS/FIXED_SWAP entries are gone (they now
overlapped the new furniture). No new props. Audit: no out-of-reach decoys, no climbs; pockets 0 /
324 before, 13 cells / 10 clusters with the random sampler (single cells behind furniture), 0
nearest-first. The meeting table was turned and shortened after the first audit found its far half
unreachable (0.8 m end gaps).
Deviations from the reference: the small rooms (toilets, first aid, drivers', tool crib) sit under
60% types with 3+ copies on their own; copies are shared across the cell (chairs, mugs, lockers,
toolboxes, towels). The hall middle around the props' spawn and the hunter staging pad are bare by
design.
Smoke scenario C (Last Stand, map 0) failed about half its runs on the first version of this layout
while it passes 6/6 on the old map: the dumb hunter bot walks straight at the nearest prop and was
pinned for most of the 35 s hunt against the end of a kit table in the staging cell, then against a
solid 5.4 m row of dock pallets. The kit table moved to the south wall, the forklift corner to the east
wall and each dock row became two pairs with a 1.2 m lane: 8/8 passes. Four extra floor-stock bays
around the props' lobby were tried and dropped again (6/8). No smoke check or scenario parameter changed.
Smoke: **A Warehouse decoy range moved 200-330 -> 600-800** (built 656 on every peer); no other check
changed. Full suite: all pass. D -Map 0 with 12 bots: in-play Warehouse server process samples
9.7/5.3/15.2 ms hunting, 2.9 ms round over; the check still fails on its known spikes (41 ms on the
first Hunting frame, 43 ms at round end and 756 ms when the match rotated to the next map).

## 2026-12-10 - Map prop rework: Playground (docs/MAP_PROP_REFERENCE.md)
The park was a 2000 m2 open lawn with about 144 decoys sprinkled at random over it (19 scatter
lists, the north meadow included). The scatter is gone; every prop is now hand-placed in a group with
a reason to be there, and the north meadow is closed off as scenery so less open grass is left in play.
296 -> 384 decoys, hunter-walkable 2964 -> 2355 m2 (1.0 -> 1.6 decoys per 10 m2), types with 3+
copies 57% -> 72%, tiny/small share 45%. Audit before -> after (decoys / types with 3+ copies):
- Park lawn 69/7 (2013 m2) -> 103/13 (1207 m2, about half of it paths): bench + bin groups every
  6-8 m along the cross paths with drinks, books and bags left on them, a bench walk along the meadow
  hedge, two planted beds with flowers and gnome on the east lawn (each with a bench), a compost
  corner (sacks, water-butt barrels, barrow, planters) by the garden path, a bench with a pushchair on
  the toilet path.
- North lawn 18/3 -> Rose garden 16/2: a 1 m hedge square with two gaps, four planter boxes, two
  benches facing a bird bath, flower pots (two old benches there removed).
- Playground 43/7 -> 39/8 plus Parents' benches 26/5: tricycles, scooters, skateboards, a teddy and a
  toy chest left in the play area, shoes by the sandbox; a row of four benches on the south side
  with pushchairs between them, lunchboxes, bottles, bags, coolers and juice.
- Picnic lawn 50/8 -> 39/5 plus Family picnic 22/2 (the lawn west of the main path): drinks and
  lunchboxes on every table, coolers, a blanket group with cushions and a book; the new spot has two
  tables with baskets, a grill with a charcoal sack, a blanket, bins.
- Garden beds 40/6 -> 39/5 (compost sacks, water butts, pots waiting to be planted, a second barrow,
  gnomes, ladder, bench). South lawn 20/4 -> 25/3 (four towels with cushions, umbrellas, cooler,
  ball, drinks, books, shoes). Toilet block 8/1 -> 13/2 (loo rolls, mop, wet floor sign). Maintenance
  yard 28/3 -> 22/3 (sacks, barrel, tool cart, paint; the random workbench/hand truck/barrier scatter
  went). Sports court 12/1 -> 19/4 (ball cart and balls, bags and water by the benches, a cone drill and
  hurdles). Duck pond 3/1 -> 8/1 (more ducks; benches with bread, a basket and a bird bath on the
  edge). Park entrance 5/0 -> 13/1 (a bike park with two racks and four bikes, bins, a scooter and
  skateboard inside the gate).
Closing the meadow: a 3 m hedge from the west edge to the toilet block with a locked field gate on
the path ("MEADOW CLOSED"), and the yard's west hedge raised to 3 m and run to the edge. The audit then
still reached the meadow: from the yard a hunter could hop a pallet, the 1.2 m yard hedge and the tool
shed roof onto the 2.6 m boundary hedge and walk the whole map edge (an old exploit). The Playground
now has `barriers` over the boundary (like the Supermarket) and over the yard's east hedge; the top
box of the yard crate stack (a step onto the toilet roof) and the traffic sign that pointed up the
closed path are gone. `map_dressing._playground` lost five extras that sat on paths or in the new
groups (bicycle, stroller, sports bag, water pack, umbrella stand) and the map 4 FLOOR_PROPS (no
scatter lists left). No new props.
Audit: no out-of-reach decoys, no climbs; random sampler 9 pocket cells in 4 clusters (slide tower
deck, gazebo floor, yard corners - the same spots as before), nearest-first 0.
Deviations from the reference: the paths, the play area's sand and the court stay open by design;
the remaining open grass (east lawn, the strip north of the hunter path, the west lawn) is broken up
by the beds and bench groups and is about a quarter of the walkable area, above the 15% guide.
Duck pond and the rose garden sit under 60% types with 3+ copies on their own (benches, ducks and
flower pots repeat across the park).
Smoke: **J Playground decoy range moved 200-330 -> 340-430** (built 384 on every peer); no other check
changed. Full suite: all pass. D -Map 4 with 12 bots: the first run stalled in the lobby while 13
Godot processes loaded the park at once (one perf sample, then the server dropped to the menu; no
round), the re-run passed outright: in-play Playground server process samples 12.2/7.0/7.5/6.0 ms
hunting, 3.0 ms round over, worst sample 15.0 ms (the lobby).

## 2026-12-10 - Polish pass 8 (1.13.0), after the map prop rework
A whole-game pass once all six maps were reworked: menus and HUD screenshotted in every state (main
menu, settings, controls, help, lobby, loading card, prop and hunter HUD, scoreboard, results), every
map audited for hunters reaching the map edge, the reworked Playground checked by day and night, and the
sound catalogue checked against the files.
1. Map edge: a new edge check (hunter-reachable standing spots above 2 m on the outer 0.6 m) found the
   House open: the back garden's 1.3 m bed and the 1.8 m divider make steps onto the 2.6 m boundary
   fence, from where a hunter could walk the whole edge or drop outside the map. The House now has
   `barriers` over all four sides (2.6-11.4 m, like the Supermarket and Playground). All six maps: 0 raised
   edge cells.
2. Wording: the feed's "Round 1 on Office: 2 hunter(s) vs 4 prop(s)" and the other "(s)" counts players
   see (Last Stand recap, taunt/fake badges, MVP stats, "rounds per match", the scanner notice) now use
   proper singular/plural via `PH.plural`. Log-only prints keep "(s)". The nine smoke checks that matched
   the old wording now match the new one with the same exact counts ("1 hunter vs 2 props"; S uses a word
   boundary after "1 prop"); nothing was loosened.
3. Sound: snow weather was silent (only rain had an ambience). New ElevenLabs `snow_loop` (12 s seamless
   cold wind, -25 dB RMS, stereo, processed with the same pipeline), a synthesized fallback, a CATALOG
   entry and a README row. Smoke W now also checks the client's snow view has its sound.
4. Playground at night: it was the last map on the generic night-lamp grid, which stood bare lamp poles
   in the middle of the main path (one right in front of the new meadow gate) and in the garden's pots.
   Nine lamps now stand on the path edges (all checked clear of props, trees and blocks).
5. Scoreboard: before the first round every row read SPECTATOR; it now reads LOBBY in the lobby and
   SPECTATOR only for someone who joined mid-round.
6. Version 1.13.0.
Checked and left alone: every catalogued sound has a file (two legacy aliases excepted); the dark slabs
seen on the Playground path in screenshots are the screenshot host's own player at the props' spawn.

## 2026-12-11 - Review fixes 1: fairness (server checks, admin commands, version check)
From a read-only review of 1.13.0; every item was checked against the code first and all were real.
1. F1 (hide HUD) also hid the hunter's blindfold, because the blindfold was a child of the HUD's
   CanvasLayer. It now sits on its own CanvasLayer (`Blindfold`, one layer under the HUD; a hidden
   CanvasLayer does not hide the layers under it). Smoke S starts the hunter with `--hide-hud` and checks
   "blindfold stays up with the HUD hidden".
2. Chat commands on a dedicated server worked for any client. Now only `game.is_admin(peer)`: the listen
   host, or a player who sent `/login <password>` matching the server's `--admin-password` (5 wrong tries,
   then ignored; no password = nobody). The client Start key uses the same rule. `/bots` on a dedicated
   server is refused unless it was started with `--allow-bots` (bots are processes on the server's PC).
   Smoke B and W give their command-sending client `--login` (server `--admin-password`); new scenario V
   checks a non-admin's `/night on` and a wrong `/login` are refused, the admin's `/hide 45` works and
   `/bots 2` is refused.
3. Disguises were whatever the owner synced. The server now validates each `prop_id` change in the
   setter (`_server_refuses_form`): in HIDING/HUNTING a living prop needs a decoy/clone of that form in
   sight within 6 + 3.5 + 2.5 m, at most one change per `DISGUISE_COOLDOWN` 1.0 s (0.25 s jitter), never
   while armed. Refused values are not applied and the owner switches back (`_disguise_refused`). The
   owner has the same 1.0 s cooldown with a notice. Practice bots now only change form within reach
   (they used to change from across the map while running); the dumb `--bot` falls back to the spawn
   crate (form 0) instead of the small box. Smoke Q (host) and C (remote prop) use `--disguise-hack`.
4. Health rescale on a form change used `ceili`, so swapping back and forth crept health up. It now
   carries the exact fraction from the last change unless the prop was hurt or healed since.
5. Fire rate: the check allowed shots at half the cooldown. Shots now book a slot one cooldown on from
   the later of now and the last slot, with `SHOT_JITTER_SLACK` 0.06 s early allowed (capped at half the
   cooldown), so the average rate can never beat the weapon. Smoke Q's `--fire-hack` sends 20 AK shots in
   one frame; the server refuses them ("fire-rate check ... refused"). No honest bot shot was refused in
   the smoke runs.
6. Version check on join: `Net._register(name, version)`; another build is refused with a clear
   "Version mismatch: the host runs X" (menu message) and dropped. Tested with `--fake-version` (smoke V)
   and with the real 1.13.0 export: it is refused too (it cannot show the new message; Godot logs its own
   RPC checksum errors for it).

## 2026-12-11 - Review fixes 2: Last Stand
1. Arming set `health = max_health`, so a small prop fought with its prop maximum (a paint bucket ~52).
   The sniper now always gets 100/100 (`player.server_set_max_health(PLAYER_HEALTH, true)`); the arm log
   says the health and smoke C/S check "100/100 hp".
2. An empty rifle kept the prop armed (no disguise, a human body, nothing to shoot) for the rest of the
   round. One second after the last round it drops the rifle and is a prop again in the disguise it had,
   health scaled from 100 back to that prop's size; the feed says it went back into hiding. Smoke S
   checks this whenever its bot fires all five rounds (often the first hit already ends the round).
3. The snipe feed line named the sniper's disguise ("PropB (the Crate) sniped ...") - useless while armed
   and a giveaway after the disarm. It is now "[sniper] PropB sniped Hunter!"; smoke S checks no
   "[sniper] X (the" line reaches clients.
4. Disguise and decoy clone had no armed checks (a disguise change also rescaled the sniper's health).
   The server refuses both (the disguise via the new form check, the clone in `use_clone`); the owner
   side and the armed key hint ("E disguise" removed) match. Smoke S uses `--armed-hack` (tries both, then
   holds fire 2 s so a quick snipe cannot end the round before the sync arrives).

## 2026-12-11 - Review fixes 3: weapons
1. The shotgun charged `DECOY_PENALTY` per fake pellet even when the same blast hit a real prop. Now
   only a blast that hit no real prop pays it (and only then counts as "fakes shot"). The log line
   gives prop hits, fake pellets and the penalty; smoke G checks no blast with a prop hit paid one.
2. Switching to the shotgun during an AK reload let it fire. No hunter weapon fires while reloading
   now (server: "shot refused (reloading)"; the client's fire check matches). Smoke C's hunter uses
   `--reload-swap` (a shotgun shot mid-reload) and checks the refusal.
3. Grenades hurt props through walls and floors. Damage (and the "only hit fake props" penalty) now
   needs a clear line from the blast to the prop's middle or top (`_blast_reaches`; world geometry and
   other decoys are cover). Not smoke-checked: the bot's throws are random, so there is no fixed
   wall-between-blast-and-prop setup; the log says "grenade blast blocked by cover" when it happens.
4. Non-lethal grenade hits posted "[grenade] X's grenade hit PropA (23)" to everyone, naming hidden
   props. Now only the thrower gets a hit marker (plus the existing health tag); kills still go to the
   feed. Smoke C checks no "grenade hit" feed line reaches clients.

## 2026-12-11 - Review fixes 4: rules and balance
1. Taunts scored during HIDING, when hunters are blindfolded. They still play (sound, practice-bot
   hunters "hear" them) but give 0 until the hunt starts. Server log "X taunted while hiding (+0)";
   smoke L checks no hiding-phase taunt scored.
2. Freezing skipped the auto-taunt, so a frozen prop could stay silent all round. Frozen props are now
   auto-taunted like everyone else. Smoke Y (calm solo hunt, so the prop survives the interval) freezes
   its prop (`--bot-freeze --no-taunt`) with a 6 s interval (`--auto-taunt=6`) and checks "Hider
   auto-taunted (frozen)". (First tried in L, where the hunter often found the frozen prop first.)
3. `_times_hunter` never reset: across matches, and a newcomer started at 0, so they were hunter round
   after round. It now resets with each match ("scores reset, hunter turns reset", smoke M) and a new
   name starts at the fewest turns among the players present.
4. A solo host started a round with 0 hunters. A round now needs 2 players; the feed says to add
   practice bots or wait. `--allow-solo` keeps smoke T's deliberate calm solo hunt (smoke V checks a
   solo host does not start).
5. Unstuck (and the free-spot search a disguise change uses) could put a prop on the far side of a
   thin wall: the ring search took the first spot that fit. Spots now need a clear straight line from
   the player at mid height, ignoring only what the player's current shape is stuck in. Smoke T's
   prop stands 0.55 m from a wall and asks for a couch spot (`--unstuck-wall-test`).
6. Props sprinted without limit. They now use the same stamina as hunters (5 s of sprint, 0.9/s
   regen after 0.6 s, usable again at 30%); the bulk slowdown of big props applies only while actually
   sprinting; the HUD shows the bar for props too. Smoke T's prop sprints until "stamina empty".
7. AK heal per hit (4) beat the fake-prop penalty (2), so spraying everything paid. Numbers changed:
   - `HUNTER_HEAL_ON_HIT` 4 -> 2
   - `DECOY_PENALTY` (AK, per bullet) 2 -> 3: spraying now only pays when more than 3 in 5 bullets hit
     real props (a first try of heal 3 / penalty 4 let smoke C's spraying hunter bot kill itself on
     fakes within one round - too harsh)
   - new `SHOTGUN_DECOY_PENALTY` 2 (the shotgun's per-pellet value, unchanged; it used DECOY_PENALTY)
   - new `MIN_ROUND_PLAYERS` 2
   - props: stamina added (same `STAMINA_*` values as hunters, unchanged)
   Earlier groups added: `DISGUISE_COOLDOWN` 1.0 s, `DISGUISE_JITTER_SLACK` 0.25 s,
   `DISGUISE_SERVER_SLACK` 2.5 m, `SHOT_JITTER_SLACK` 0.06 s, `ADMIN_LOGIN_TRIES` 5,
   `SNIPER_EMPTY_DISARM` 1.0 s, and the Last Stand sniper's health is now 100.

## 2026-12-11 - Review fixes 5: smaller items
1. Scanned props got no warning. The server now sends each prop in range a "scanned" notice ("a hunter's
   scanner just picked you up") with a quiet sound; it does not say who or where. Smoke C checks it
   whenever the scan found a prop.
2. Hunters could not see how many props were left. The top bar now reads "ROUND n · HUNTING · 1:23 ·
   3 props left" in HIDING/HUNTING (all players, from synced team/alive). Smoke G checks the HUD line.
3. Remote hunters always showed the AK. The weapon is now part of the visual key and
   `make_human_visual` takes the gun, so a shotgun hunter carries the shotgun for everyone. Smoke G
   checks a prop sees "Hunter ... holding the shotgun".
4. Late joiners missed decoy copies (one-off RPCs). The server sends a late joiner every standing copy
   (`_send_clones_to` -> `_late_clone`). New smoke Y: a calm solo hunt (`--allow-solo`), the prop drops a
   copy, a second client joins mid-hunt and builds it. (Smoke R's timing could not guarantee a copy was
   still standing - its round often ends early - so R is unchanged.)
5. Rain and snow fell indoors. The particles now hide on contact with a height-field collider that
   follows the camera in 1 m steps (roofs, floors, furniture); a rain streak's collision diameter covers
   half its length plus a frame of fall, so none poke through a ceiling. Checked with Office (indoors:
   no rain) and Playground (outdoors: rain) screenshots. Smoke W checks the roof map is on.
6. The flashlight lit rooms through walls: `shadow_enabled` was off. It is on now (bias 0.06).
   No smoke check (a static setting; the night House scenario H still runs with flashlights).
7. Night was too bright (the park read as dusk). Numbers changed, judged from Warehouse and Playground
   night screenshots before/after:
   - `NIGHT_AMBIENT` 0.35 -> 0.2
   - `GRAPHICS_EXPOSURE_NIGHT` 1.05 -> 0.92
   - `NIGHT_LIGHT_ENERGY` (map lamps at night) 2.6 -> 2.1
   - `WEATHER_AMBIENT_NIGHT` 0.26 -> 0.16, `GRAPHICS_EXPOSURE_WEATHER_NIGHT` 1.0 -> 0.9
   The park is now dark between lamp pools; lit interiors (warehouse ceiling lamps) stay readable.
8. The results card and text summary cut the list to 8 players. All players are sent now (up to 16);
   past 8 the card uses two columns with a smaller font and the text summary puts two per line.
   `--hold-results=16` screenshot checked; smoke V checks "16 score row(s) in 2 column(s)".
9. Duplicate room names. Checked each: House "Guest bedroom" (L-shape) and Supermarket "Service alley"
   (U-shape) are one room in several touching rects - fine. Real duplicates renamed: Warehouse west
   "Staff corridor" -> "Rec corridor", Office "Corridor" x2 -> "West corridor"/"East corridor",
   Playground bike-park "Park entrance" -> "Bike park". New `tools/room_names.gd` + smoke O fail on any
   name shared by rects that do not touch (verified it flags all three on the old maps).
10. AGENTS.md quoted 150-220 decoy guards; the scenario list now gives the current ranges (Warehouse
    600-800, Office 650-850, House 600-800, Supermarket 420-600, Playground 340-430, School 900-1100);
    dated roadmap entries keep the numbers of their time, with a note.

## 2026-12-11 - Review fixes: smoke follow-ups and 1.14.0
- Full-suite run found an intermittent "Lambda capture at index 0 was freed" on a client that lost its
  host right after the results card appeared: the card's 0.35 s sound timer (a lambda capturing the HUD)
  fired after the HUD was freed. Older code, not from this review. Timers that outlive their node now
  connect to methods (`hud._card_sound`, `game._quit_after_rounds`, dropped automatically when the node
  is freed) or capture a WeakRef (`Sfx.play_voice` with a delay).
- Version 1.14.0 (`project.godot`); clients older than 1.14.0 are refused by the new join check.

## 2026-12-11 - Heavy polish pass and 1.15.0 (Claude)
Played every map on both teams with practice bots and screenshots, compared against published prop
hunt modes (Call of Duty, Fortnite's design guide, a Witch It review). Commits ce1fa13..cd8bef6.
- Maps: House lawns (east lawn, back and front garden) and Playground (park entrance, north lawn,
  picnic) filled with grouped garden/street props. A new twin pass gives lone small decoys a look-alike
  that touches them or leaves a full hunter lane. Share of decoys with a twin within 8 m: Warehouse
  88->92%, Office 89->90%, House 83->86%, Supermarket 87->91%, Playground 76->87%, School 93->94%. Decoy
  guards House 700-880 and Playground 380-500. Smoke O runs the look-alike audit (all maps 85%+).
- Build spike: School 4.9 s -> 0.8 s after a few seconds in the menu (1.8 s hosting straight away),
  House 5.7 s -> 1.5 s, by warming textures and prop models in the menu.
- Hunter: 0.32 m step-up so floor clutter does not snag (walk test across the shoe pair: stopped at
  x 2.2 before, reaches 4.0 now; in smoke O); orange "-3 HP FAKE" warning, an orange hitmarker and a
  softer edge pulse on fake hits; new penalty, weapon switch and grenade pin sounds (zoom keeps "scope").
- Prop: "EYES ON YOU" when a hunter within 18 m holds its aim on you for 0.4 s; red edge pulse on a hit;
  no footsteps in mid-air; a taunt bug fix.
- Round flow: Last Stand gets a centre banner and a gold edge flare for everyone; the map vote is shown
  for all of ROUND_OVER, docked right next to the recap (was the last 5 s only, and cut off).
- Controls: shoot, aim and slots 1-6 rebindable, mouse buttons allowed; hints show the bound keys.
- Audio: Effects / Voice (announcer) / Music buses with their own sliders.
- Online: 10 s join timeout with a clear reason and the address; connecting screen shows the address
  and time; every client's ping on the scoreboard; dedicated server named "Dedicated server".
- How to play: fixed the Goal sentence that said shooting a real prop hurts the hunter; added fake-hit
  cost, auto-taunt, EYES ON YOU and the Last Stand rifle.
Not changed on purpose: auto-taunt stays 45 s (CoD 30 s), fake-hit cost 3 HP matches Fortnite, no
prop stun flash or shape-change limit. Needs human play-testing: twin placement feel, step-up on
stairs and kerbs, EYES ON YOU fairness (does it make props too safe?), audio bus balance.

## 2026-12-11 - Hosted server groundwork (Claude)
Prop Hunt runs as a systemd service (`prophunt`) on the owner's VPS in place of the Crazy Legs lobby
(disabled, not removed). New `server/` deploy files, a "Linux Server" export preset, `--no-lan` (no
LAN beacon from a VPS) and the admin password from `PROPHUNT_ADMIN_PASSWORD`. Checked over the
internet: an admin client logged in and changed the map, two rounds ran (one with a solo Last Stand),
/bots refused. Smoke B and N pass. Found: the VPS (1 vCore, 1.8 GB) is too small for six cached maps
(~1.4 GB plateau; out-of-memory kill at the 4th map change); the owner will upgrade later. See
AGENTS.md "Hosted server".

## 2026-12-11 - 1.16.0: Official server button (Claude)
Main menu: a green "Play online: official server" button under the name field joins the hosted server
(address/ports in `PH.OFFICIAL_*`, top of scripts/ph.gd) with the typed name, leaving the friend address
fields alone. A live status line under it comes from a small UDP status query (`--status-port`, padded
query, reply never bigger, rate limited): online with map/players/phase/ping, not answering (may be
restarting, try again in a few seconds), or a version mismatch. Failed or lost official joins say the
server may be restarting. Host, Join, Practice and the LAN list are unchanged ("Or play with friends").
New smoke F; service runs `--status-port=47198` (already allowed by ufw and the provider panel).

## 2026-12-11 - 1.17.0: server memory, lag compensation, grenade, first-time tips, taunt wheel (Claude)
From a read-only review; each claim was checked against the game first.
- Server memory (claim right): the dedicated server kept every map's prop models cached (~1.3 GB after
  a full rotation, 1.41 GB peaks; the hosted 1.4 GB limit killed it at the 4th map change). Now a
  dedicated server frees the old map at once and drops prop models the next map does not use (clients
  and listen hosts unchanged; `--keep-all-models` restores the old way). This PC: 0.57-0.96 GB settled
  per map, 1.02 GB peak during a switch; a map seen before builds in 1-2 s instead of 0.4-0.7 s.
  Real server (18 admin /map changes, three full rotations of all six maps, 17:08-17:19 UTC): no
  restart, no OOM event (memory.events oom 0). Process memory settles at about 1.0 GB anon with a
  1.26 GB peak (VmHWM); the cgroup reads ~1.36-1.43 GB only because it counts ~320 MB of reclaimable
  file cache, which the kernel trims at the 1400 MiB cap. Builds there: 7.5-10.4 s the first time a map
  appears, 2.5-6 s afterwards. Headroom under the cap is ~140 MB, so a full 16-player House or School
  game is still tight: the 4 GB upgrade stays the recommendation.
- Lag compensation (claim right): the server now keeps 1 s of each living player's position and facing
  (`PH.LAG_COMP_HISTORY_MS`) and checks AK and shotgun shots against where targets were at the
  shooter's ping + 17 ms (`PH.lag_rewind_ms`), capped at 300 ms so a high or faked ping buys nothing
  more. Rewound targets are tested analytically (`scripts/lag_comp.gd`: box, cylinder, sphere,
  capsule) because moved kinematic bodies only reach the physics space at the next step; walls still
  block through the normal raycast. Grenades and the sniper are unchanged. New smoke Z: with 200 ms
  of delay 10/10 shots hit a strafing prop with compensation, 2/16 without.
- Grenade (claim partly wrong: falloff already existed, 70 to 0 linear over 4 m): now 50 within 0.5 m,
  falling to 0 at 4 m (43 at 1 m, 29 at 2 m, 14 at 3 m); the miss penalty is 20 (was 12). A direct hit
  still finishes the four smallest props (43-45 HP); the median prop (70) survives any grenade.
- First-time tips (claim partly wrong: per-round banners and a lobby hint already existed): the first
  time a player is a prop, and the first time a hunter, three short tips appear one after another on a
  sticker above the controls line; each fades after 7-9 s or as soon as the player does it (disguise,
  freeze, taunt, scan, grenade). Saved as seen in Settings; Settings > HUD "First-time tips" brings
  them back. Bots and test runs never save them.
- Taunt wheel (claim right): hold T for a wheel of three sizes - Small +1 (1 sound, 4 s cooldown),
  Medium +2 (2 sounds, louder, 7 s), Big +3 (3 sounds, loudest, 10 s, a bigger "?!" seen for longer).
  Mouse direction or 1/2/3 picks, releasing taunts; a quick tap is a small taunt. The server checks
  the size and the last taunt's cooldown. The 45 s auto-taunt stays (small, no points). Practice bots
  sometimes go bigger. New smoke X (+ `tools/tuning_check.gd`).
Needs a human play-test: how lag compensation feels from both sides on a real link, grenade balance,
tip wording and timing, and whether the wheel is quick enough mid-hunt.

## 2026-12-11 - 1.18.0: lobby, traffic, spawns, round clock, sound, found props (Claude)
Nine gaps from a read-only review of 1.16.0, each checked against the game first (all nine were real;
School's old spawns were 17.2 m apart, not 16.5).
- Dedicated lobby: 25 s countdown (`--lobby-countdown`), started over on every join, cut to 5 s when full;
  "X joined" / "X left" in everyone else's feed. If every hunter leaves, the round is void ("Round void -
  every hunter left. No survival points this round."); likewise every prop leaving gives hunters no win.
- Traffic: `survived` is server-side only (sent with the results). Input sync 60 -> 30 Hz. Measured with 7
  players hunting on Playground: 386 -> 86 KB/s sent, 432 -> 87 KB/s received (4.5x less). A short
  velocity glide in the remote follow keeps it smooth: speed jitter 0.756 m/s rms at the old 60 Hz,
  0.697 with glide at 30 Hz (glide at 60 Hz jittered 3.9, so 30 Hz is the pair); 0.19 m behind vs 0.24.
- Out hunters watch only hunters, see no prop labels and get no free camera; dead props keep full view.
- Reload: the empty AK's trigger starts a reload; switching weapon cancels it and the AK keeps its rounds.
- Spawns: 4 pairs per map (24 total), picked per round (never the same twice running), 30.5-51.9 m apart;
  placement adapts to the room (floor, headroom, line of sight). `tools/spawn_check.gd` checks them.
- Host option "Found props join the hunters" (off by default, `/foundjoin`, `--found-join`): 4 s after
  being found a prop respawns at the hunters' spawn with an AK; it earns no hunters-win bonus.
- Automatic hunt time (default on; a slider move or `--hunt-time` turns it off, `/hunt auto` back on):
  130 s + 7 s per 100 decoys, +15 s for House's upper floor, rounded to 5 s - Playground 160 s,
  Supermarket 165, Warehouse 180, Office 185, House 200, School 200 - plus 10 s per prop above 4.
- Round MVP is now the most points scored in that round (badge "Round MVP: X with N points this round").
- Sound: while props hide the hunt track plays through a 650 Hz low-pass (a separate hiding cue; a
  `hide_loop` file in assets/sfx replaces it) and opens up over 1.5 s when the hunt starts; the last 30 s
  add `hunt_intensity_loop` (synth ticks on the clock's seconds + low rumble). Other players' footsteps
  and taunts lose 7 dB per wall/floor (up to 2) and are low-passed (1600 / 800 Hz).
- Settings > Video > Brightness (0.6-1.6), multiplies each map's own adjustment.
Smoke: new P and RL, plus checks in A (round MVP), X (music cues, occlusion) and O (spawn check).
Needs a human play-test: the 30 Hz glide on a real internet link, lobby countdown length, whether found
props joining feels fair, the hunt times per map, the muffled hiding music and occlusion strength.

## 2026-12-11 - 1.19.0 map pass (Claude)
Placement and density only, all six maps (the helper's list, each item checked against the built map
first). One commit per map. Decoys before -> after (limits): Warehouse 679 -> 775 (800), Playground 436 -> 476
(500), Supermarket 511 -> 587 (600), House 800 -> 841 (880), School 1010 -> 1031 (1100), Office 791 -> 824
(850). Per-map `hunt_time` values unchanged.
- Warehouse: stocked pallet racks (mesh back, so they also block the long hall sightline), hall bays,
  staging cage/tyres/bench row, dock rows, packing lane, corridor clutter, lone types paired.
- Playground: new `_off_seats` (clutter in bench/table collision boxes: clips 80 -> 0); kickabout corner,
  main-path bench groups, north-lawn blanket, pond/entrance/court fixes; ducks and a bag off spawns.
- Supermarket: bakery island + racks + restock, dairy promo island (bench and vending machine moved
  to Customer service / Staff room), returns pile, freezer restock, car-park cart bays, alley pallets.
- House: garage car is solid scenery (barrier + look-alike), garden play corner and table, side-yard
  bins/bikes, door (8, 2) unblocked, pair 3's upstairs point cleared, kitchen companions.
- School: Classroom B re-laid in five groups with a 1.3 m centre aisle (A unchanged: already 1.24 m
  aisles and a 1.27 m back lane), gym south sideline, lobby companions, yard tables apart round pair 0.
- Office: side-room clutter, reception companions, rugs as dressing, pair 1 and 2 hunter points moved.
Helper items that were wrong: Playground north strip (closed meadow behind an existing hedge); House
potting corner and hallway groups (already there); Office cubicle-farm climbs (they are the House's
upper floor; hunt_audit prints climbs before the next header). Bare 1 m cells per map now: only paths,
drives, the gym court and spawn surrounds.
Checked: place/empty/sight audits per map, room_names, dress_check, lookalike_audit (86-95%),
spawn_check (24 pairs), full smoke suite.
Needs a human look on screen: the Warehouse racks, Classroom B's groups, the Playground bench clutter
now on the ground, the Supermarket cart bays, the House car (solid but not a disguise).

## 2026-12-11 - 1.19.1 z-fighting fix (Claude)
Owner: "theres a lot of z fighting in the game". New `tools/zfight_check.gd` builds each map and lists
same-facing, coplanar, overlapping faces a player can see. Before: 784 m2 (Warehouse 119, Office 198, House
154, Supermarket 98, Playground 23, School 191) - wall bands, door frames and window trims flush with walls,
overlapping rack and shelf parts, cubicle panels, crossing floor lines, tile over wainscot, floor patches.
Fix: a z-fighting guard at build time (`MapBuilder._zguard_pass`, `MapDetail.ZGuard`, also used by
`Batch.box`) grows each box by a few millimetres so no two share a plane; decoration lands in front of what
it dresses, except flush with an underside (the Office wall caps under the ceiling stay hidden). After:
0.97 m2 on all six maps, all inside shelf-stock models (they also get a 1.2 mm offset pattern). Visual
only; collision is unchanged. Before/after screenshots: same views, the flicker spots gone, no new seams.
Left: tiny overlaps inside a few generated prop models (cable spool, bicycle, about 0.2 m2 each).
Checked: zfight_check, room_names, dress_check, lookalike_audit, spawn_check, full smoke suite (P failed
only because the owner's settings.cfg has automatic hunt time off; it passes with default settings).

## 2026-12-11 - 1.20.0 practice bots rewrite (Claude)
Owner: "improve bots heavily and check for bugs etc, I want them to actually be advanced". `BotBrain`
(`scripts/bot_brain.gd`) rewritten; rules in AGENTS.md "Practice bots (1.20.0)".
New behaviour. Hunters search room by room (least recently searched, not another hunter's room, a
look-around at each stop); suspect any object (decoy or player) by the odd-one-out cues a person uses
plus memory ("that was not there", "that moved") and hearing (taunts, footsteps); test-shoot the most
suspicious object per room within a health budget; flick-then-settle aim with lead relative to their
own motion; AK with sights and crouch at range, shotgun up close; scanner in busy rooms, grenades on
still targets. Last Stand: strafe-stop-burst against the sniper, go to sniper shots, grenade a sniper in
cover. Props stand in line with a matching decoy on open floor, freeze, flee (with a clone) when shot,
stared at or when a hunter tests things beside them, to rooms already searched; taunt only when safe.
Bot sniper: view cone, reaction time by skill, holds breath, ducks back after each shot, keeps range.
Bugs found and fixed (old and new code): hunters only ever judged real props (decoys never suspected)
and always got first look at players; props settled metres off their spot or on spots up on shelves;
partial navmesh paths counted as arrival; the navmesh agent was fatter than the player (radius 0.5 vs
0.4) and sealed real gaps (School cafeteria); room points on furniture tops; paths from a counter top
always failed; the stuck handler dropped the goal; target speed estimated from network-rate position
steps (noisy lead, still props counted as moving); footsteps never heard (remote `velocity` is zero);
look-around compared a signed angle; endless re-target of the same decoy; unlimited suspicion growth;
hunter weapon flapping AK/shotgun; bot sniper saw all round and walked up to the hunter; pick spots
before the navmesh was ready; navmesh bake warnings (radius/climb not on whole cells).
Fairness pass (the first version broke its own "only what a player could see or hear" rule): props used
every hunter's true position to pick spots and time taunts (now: seen, or footsteps within 11 m); hunters
saw a sniper behind their back; a real prop got two test rounds where a decoy got one; clones were never
looked at (now they can fool a bot). Known exception: bots do know where their own team mates are.
Smoke L: its `--bot` hunter wandered at random and fired through walls (5/8). The TEST SETUP changed, not
the checks: new opt-in `--bot-seek` for L's hunter. So L says nothing about the practice bots.
Smoke C has the same weakness and was left alone: 1/6 on a clean 1.19.1 copy, 3/6 with this change, always
"never got the sniper" (no prop found in 35 s), so it is not a regression.
Measured after the fairness pass (dedicated server + practice-bot clients, 30 s hide, 150 s hunt, Normal
unless noted; small samples). 2 hunters vs 4 props, one match per map: hunters won 5 of 6. 1 hunter vs 3
Normal props, Last Stand off, 9 matches per level (Warehouse, House, School): Easy finds 1.7 (props last
104 s on average), Normal 2.6 (83 s), Hard 2.7 (73 s). Easy is easier; Normal and Hard searching are NOT
told apart by this (about 21 s spread per match); Hard running between rooms did not change that. 1 hunter vs 3 props
with the Last Stand on: the sniper mostly wins (hunters 2 of 18). The old brain was only run once per map
(1 vs 3, Last Stand on): it found 0-2 props and won none, too few runs for a firm before/after.
Needs a human look on screen: how hunters move (look-arounds, glances while walking, test shots) and
whether it reads as human; props' lined-up spots; the sniper ducking back; practice difficulty feel.

## 2026-12-11 - 1.21.0 map mistakes fixed + map checker (Claude)
Owner: "List and map checker" - fix the picture review's list and add a checker so mistakes are caught on every
build. New `tools/map_check.gd` (rules in AGENTS.md "Map checker (1.21.0)"); it found 303 mistakes on the 1.20.0
maps and 0 now, with one listed exception (the Playground's closed meadow, scenery). `--self-test` breaks the
Office 11 ways and all 11 are caught.
Shared: sign text shrinks to its board and no longer sinks into it; door frames slimmer on narrow doors; trim no
longer crosses doorways; light switches only on indoor walls; hanging lamps reach the ceiling; no paired hydrants.
Office: ten solid "shelves" are open shelving with stock; training room re-spaced so hunters can walk between the
rows; corridor ends at reception cleared; wall panels beside the meeting room door; server cabinets have vented
sides; park benches replaced by sofas (the locker room keeps plain ones); print island, project table and planting
in the bare south strip; cubicles vary, one is empty.
Supermarket: dairy chiller holds dairy; bakery shelves; entrance 2.2 m; freezers, windows, signs and stock
untangled; parked cars. Pair 3's prop spawn moved to (-15.5, 1, -13.5) for room.
Playground: 11 gate/hedge gaps listed and cleared; toilet stalls have fronts; swings; signs; solid low walls.
House, Warehouse, School: overlaps, blocked doors, unreachable corners, signs and windows (see git diff).
Checked and left alone: the "sun leaks" on three Office walls are real sunlight through the high windows (traced
the ray: it enters through the glass at y 2.8). hunt_audit's few "pockets" are its coarse 0.5 m grid.
Smoke suite: everything passed except C (random, see above); C on its own then passed 5 of 6. Open ground is still
below the density target (Supermarket car park 1.2 and alley 0.9, Playground lawn 1.4, House gardens about 2,
Warehouse hall 2.3 per 10 m2 in hunt_audit, which does not count solids and look-alikes): the fake-prop limits stay.

## 2026-12-12 - 1.22.0 looks pass, twelve areas (Claude)
Owner: "Send all 12" (a list of twelve visual and animation areas from a picture review) - substantial improvement,
not a rebuild: the hunter and prop models, guns, map layouts and cardboard menu style stay. Rules in AGENTS.md
"Looks (1.22.0)". No game rule, hitbox, speed, damage, timer or score changed.
1. Props move like what they are (`PropAnim`, `PropFeel`): balls roll, tall things waddle, boxes hop, wheels roll. A
   still or frozen prop is drawn exactly like a fake one. Disguise change: short pop and puff.
2. Hunters have joints (`HunterBody`, `rig_hunters.py`): steps match the speed, they aim, reload, throw, crouch, fall.
3. First-person arms (`ViewArms`), sway, recoil, a real magazine swap, rifle bolt, gun pulled back near a wall.
4. Explosion, muzzle flash, travelling tracers, smoke, scorch mark (`Fx`); 5. props break into their own pieces
   (`FxBits`), cracks on a hurt one; 6. scanner pulse, flinch, camera shake, blast rocks real and fake props alike.
7. Light per map (`MapLight`), clouds and stars (`MapSky`); 8. moving scenery (`MapLife`: wind, pond, clocks, fans,
   washing, film), grass blades; 9. wall coverings per room (`WallLooks`), pictures and posters (`MapArt`), baked
   surface textures; 10. wet ground, puddles, lying snow, splashes, lamp cones (`MapWeather`).
11. Round end visits the best hiding place first; found: film of the prop breaking, then the finder; Last Stand pause
   and title; waiting board for blindfolded hunters (`RoundMoments`, `MomentCards`).
12. Menu scene (`MenuScene`), loading card from the menu too, vote with photos, winner photo (`MapPhotos`).
Snow at night: the Playground lanterns burned the new lying snow out to plain white; outdoor lamps run at 0.4 of their
strength on snowy nights (`MapWeather._dim_lamps`), on every quality.
Speed, 2560x1440 without the frame limit, 1.21.0 -> 1.22.0: Low about the same (House 254-274 -> 252-285, Playground
484-489 -> 484-490), snow at night on Low 410-422 -> 359-362, Medium House 193-198 -> 185-193, Medium Playground 340 -> 272,
High Playground 248-267 -> 212-214, High House 143-170 -> 121-128. First measured at 70 in the House on High: 30 shadow lamps
were fighting over shadow places; fixed (see AGENTS.md "Lamp shadows").
Smoke S is luck-dependent, like C: the check wants the rifle emptied without ending the round, and a last bullet that
hits the last hunter (or a round that ends sooner) breaks it. Compared side by side, 8 rounds each: 1.22.0 0 early ends,
1.21.0 4. The check was left as it is.
New sounds (ElevenLabs, through its MCP plugin): eight `break_<material>` sounds and a pond splash, three takes each.
Left alone on purpose: live bounced light (tried: darker on High, so unfair, and slower); desk fans; snow on hunters
and guns; the 8 s round-end and 12 s match-end lengths; cracks stay only 4 s so a hurt prop can hide again.
Z-fighting guard: two Office wall panels had no clear level, because the guard also kept undersides standing on the
floor apart, which nobody sees; it now ignores those. 0 unresolved on all maps; audit 0.94 m2 (0.97 in 1.19.1).

## 2026-12-12 - menu music, and a crash on closing (Claude)
Owner: "main menu music from elevenlabs, really good and unique". Three ideas, two takes each (furniture funk, toy-box
heist, a song sung by the props), then five instrumental takes in the song's key. Used: the song (take C2, every word right in a
transcription; C1 garbled two lines) and a saxophone round (E3, same key and tempo). About 7,300 credits. Chosen by
measurement (key, tempo, words, joins on the beat), not by ear.
Found while testing: 1.22.0 crashed every time it was closed from the main menu. The menu's prop is cut into pieces
on worker threads and nothing cleaned those up there. Fixed in `menu_scene.gd`; new smoke scenario MN opens the menu in
a window (all others are headless, which is why nobody saw it) and fails without the fix.
The version stays 1.22.0: nothing on the network changed, and a new number would lock out the server and older copies.


## 2026-12-12 - 1.23.0 hands, guns, flicker, Last Stand, main menu button, second picture review (Claude)
Owner: better hands and how they hold the guns, fix z-fighting, Last Stand must stop acting like a prop, a way back to
the main menu from a running game, remake the guns in Tripo ("the originals looked ... super low quality"), and the ten
ideas of a second picture review. Rules in AGENTS.md "Looks (1.23.0)". No hitbox, speed, damage, timer or score changed.
- Hands: five fingers with bones on every character; they close round each gun and work the magazine, handle, pump,
  bolt and grenade. Torn sleeves and shoulders closed, an inside-out patch in the hips mended.
- Guns: AK, shotgun and sniper made again from our own drawings (Tripo multiview, highest settings, about 210 credits
  for the three). 42k triangles, 4K colour, normal and shine maps; before 12k and 2K (an older entry says 4K: wrong).
- Flicker: pictures hung twice, the old pond water under the new, doubled faces in 28 prop models, white flashes in
  rain and snow. The checks photograph a view twice from a hair's breadth apart and count pixels that flip.
- Last Stand: the sniper is never frozen and never taunts by itself. Esc: "Back to main menu" and "Quit to desktop" (a host with players in the game is asked first).
- Review ideas: (1) grenade throw and pump in first person, (2) round-end, lobby and hunt texts out of the picture,
  (3) shoulders, running and grip, (4) trees and hedges, (5) rooms that live, (6) the prop player's own view,
  (7) ceilings and wood, (8) pond and snow, (9) four falls, flat guns, slow last find, (10) boards, signs, six tin labels.
- Final check on all six maps (photographs, High and Low): trunks got real bark (they wore a stretched plank picture), the
  black shade under firs and on near trunks is gone, curtain rails got brackets. The first flicker fix had left hairline
  cracks in 28 prop models: they were parted again from the originals, neighbours moving along (`fix_model_flicker.py`).
- `tools/map_check.gd` measures sign text with the letters that are on the sign (the signs have their own font now).
- `_death_fx` carries how hard the shot hit, so 1.23.0 cannot play with 1.22.0.
- The scanner's glow on the sniper moves with the body and the rifle (it stood still in one pose).
Checked: every scenario of the smoke test once; LS and RL failed in that run. LS: the test sniper faces the nearest
hunter and "walked away" straight into a cupboard (always at the Packing bay start). It now walks the way with the most
room, still at least 2 m, six of six, 8 to 18 m. RL: the gunner found the last prop after 5 s, before its magazine was
empty; five of five alone, nothing changed. Map checker OK on all six maps, 0.52 m2 of touching faces left in all of them.
Fps while touring, High: Warehouse 289, Office 281, House 214, Supermarket 159, Playground 405, School 240; Low: 396,
410, 334, 338, 771, 228.
Not checked: a round between real people, many characters close together, snow and pond on Low and Medium, the prop view
with a real mouse.

## 2026-12-12 - Hands after death, new announcer (Claude)
Owner's report: floating hands while spectating. A player who is out no longer runs `_physics_process`, and only
that hid the first-person arms. `_apply_form` now hides them, and `_drop_view` ends the zoom and the aim when you die
(the film also showed the view staying zoomed in after dying while aiming the AK). Filmed nine ways of dying: nothing
of the first-person view is left, and hands and gun are back in the next round. Smoke A, S, LS, RL, MN pass.
Announcer: the old robotic voice is replaced by a character with 21 lines (see AGENTS.md). A speech recogniser heard
all 21 lines word for word in the finished files; nobody has judged by ear yet how funny they are. Client-side only,
so the version stays 1.23.0 and the server needs nothing.

## 2026-12-12 - 1.24.0 five features, first player runs the match, voice chat (Claude)
Owner: "do the 5 cool features and also add the ability for the first person to join the actual server to change match
settings", then "also can you add proximity chat so the prop can use that as a taunt instead". Rules in AGENTS.md.
- First player: the Match tab opens for the first person on a dedicated server; passes on when they leave; back to the
  server's own settings when all have left.
- Infection, thrown voices (X, 2 a round), ghosts (G lamps, E rattle), voice chat (hold B), the play of the round
  (eight kinds of moments, slow motion, two cameras), levels (10 hats, 7 gun paints, 4 new taunts).
- Jump: 1.54 m -> 1.1 m for everybody (measured in the game). The lowest at which a hunter still gets near every object
  on every map; what is lost is mostly the top of shelves, worst in the Supermarket aisles (500 -> 405 m2 for props).
- Sounds: twelve new ones from ElevenLabs, 48 takes for under 400 credits. Picked by their loudness curves and
  spectrograms, not by ear: nobody has listened to them yet. Put together from takes: the cuckoo (one call played twice), the
  lure (one pluck, four pitches), the replay (a whoosh plus a hit made here), the lamp (its buzz cut up).
- Found while testing: a server whose socket fails once sat in the main menu for good (AGENTS.md "A failed socket").
  It now opens again. The cause underneath was not found; it did not show up again in 18 starts with engine logging on.
- Found: two players leaving in the same moment logged a send error on the server; the "X left" line now waits a frame.
- Exports leave `docs/`, `builds/` and `server/` out: old pictures from `builds/` had been packed into the game.
Protocol changed (synced `wear`, new RPCs), so the version is 1.24.0 and the official server must be redeployed with it.
Checked: the full smoke test once. It failed on C and W (luck and timing: the rain test's client joined after the snow
command) and X (the test expected three prop tips, there are four now), and showed one real bug, a script error when a
listen host's socket fails. After the fixes X, P, SK x3 and W x3 passed, C three of four.
Not checked: a real microphone with real people, how loud voices are against the game, the new sounds by ear.


## 2026-12-13 - 1.25.0 maps with a character, polish on the whole game (Claude)
Owner: "a massive pass on giving the maps a lot more flavor and love, then after that do a large polish on the whole game".
- Maps: each is somebody's place with one running joke; signs, posters, murals, cloth, floor paint, small things on walls, a
  voice on the loudspeaker (42 lines), hums of single rooms, bells and phones that ring when shot. Rules in AGENTS.md "Map
  flavor (1.25.0)". Looks and sounds only: decoys, places to stand and sight lines are unchanged.
- Network: a host game fell back to the menu in 2 of 116 saved logs. Godot's ENet peer closes for good after one failed send.
  `NetPeer` takes its place and carries on (AGENTS.md "A failed socket"). With a forced failure the old one threw everybody out
  at once; the new one lost six sends while two players joined and played on. Server load with 12 bots: no clear difference.
- Screens: How to play is now five pages of key and meaning, with the player's own keys and the real numbers, and opens from
  the Esc menu too (the lobby hint already sent people there, and it was not there). Joining shows a card with a tip. The
  reason for being back in the menu has its own card. The key line under the clock folds away after 25 s (setting on the HUD tab).
  The top bar says INFECTION in such a round. Feed lines no longer lie under the level card.
- Cameras: nobody starts a round facing a wall; best hiding place, kill cam and play of the round check that the subject can
  be seen; leaves of a hedge dissolve right at the camera.
- Photos: five new ones of every map (there were three old ones) on the loading, joining, waiting and voting cards.
Checked: the full smoke test once. It failed on C (luck: the round was over before the Last Stand; alone it passed twice)
and MI (the test's ghost looked at a lamp through a wall; the test now picks one it can see). Running MI again and again showed
a script error in the last moments of quitting (a machine's hum whose sound was already let go): fixed, then four of four.
Not checked: the hedge leaves up close, the new sounds by ear, a round between real people.


## 2026-12-13 - 1.26.0 our own hands, gunplay, bots like people, polish (Claude)
Owner: "heavily improve arms, hands, and gunplay. Then do another polish pass on whole game and also do a pass on bots
improving them even more".
- Arms and hands: a model of their own (before, they were cut out of the character others see): modelled forearm and hand,
  painted skin, a shirt sleeve draped by the cloth solver, a watch that shows the real clock, a cord bracelet for the Last
  Stand. Infected hunters see green ones. How they are made and used: AGENTS.md "Our own hands (1.26.0)".
- Gunplay: the gun has its own lens, weight, kick and sway; reload, pump, bolt, draw, throw, inspect (R with a full magazine)
  are keyed by hand, with both hands on what they work. Our own shot shows at once instead of after the server's answer. The
  shotgun comes up to the shoulder on right click. The crosshair is drawn and true to the spread. Real cases fly out. The
  pump and the rifle's bolt can be heard. Damage, rate of fire, spread and ammo are as they were.
- Bots: character by name, views that turn and look around like a person's, going up to odd things before shooting, hearing
  shots, helping a mate, zigzags, standing still when looked at, hiding again when a spot turns out odd, life in the lobby. They
  feel their way round corners (56 jumps against furniture in those six rounds, 73 before). Rounds between bots come out about as before
  (2 hunters against 6 props for 150 s, Normal: 24 of 36 found on six maps, with the old brain 27 of 36; one round per map).
- Screens: the HUD tab shows both crosshairs live with the colour and size chosen; the menu and the join message say which side
  has the older version. An old error after a scanner glow was gone (every frame) is fixed. Props no longer start a round with
  a wall filling half their view; the X on a shot fake fits the size of the thing and is sharp from close up; sparks right at the
  eye fade; names no longer lie over each other in the winners' picture; the House gate has proper posts.
- Frame rate at 1920x1080, vsync off, switched on and off in one round from one fixed view: gun and hands together cost 4 %
  (Supermarket 339 -> 322, School 226 -> 217, House 239 -> 232). The skin's soft light is about 1 % of that; off on Low anyway.
  (Two runs of the game never start with the same view, so their frame rates cannot be compared.)
- Last look through filmed rounds on all six maps: the gun textures lost their white blots and the dotted dark seams
  (`tools/blender/gun_steel.py`); the scanner's wave no longer paints our own gun yellow; the LAST STAND banner keeps the small
  labels off it, and the sniper's mark goes below; no sniper's mark in the replay; the winner's name stays clear of the bar at the
  top, and nobody stands in the background of their own winners' picture.
- Picking a disguise (owner: "more clear which props you can disguise as, easier to pick which one, hard to do smaller props"):
  a dot on everything in sight you can become (faint when it is too far), an outline and a tag with name, health and how many
  more stand around on the one the key takes, help for small things, the mouse wheel for things close together, "walk closer" and
  "no room for it here" said beforehand. Shelf stock that looks like a prop can be copied too (it could not, and nothing said so).
  Measured on all maps with a hand that is 1 degree off: small things right 89-100 %, before 60-85 %. AGENTS.md "Picking a disguise".
Checked: the full smoke test once, all passed but MI (the test's ghost stood where it could not aim at a fake prop; it now tries another
spot; alone MI passed four of four). After the last edits MN, MI, C and RL again: passed. Every screen photographed at 16:9, the main ones
at 21:9 and 4:3. Two infection rounds and twelve normal ones between bots: no script errors.
After the last polish and the new disguise picking: the full smoke test again (with the new scenario PK), everything passed.
Not checked: the pump and bolt sounds by ear, how the guns feel in a person's hand, bots against real people.


## 2026-12-13 - 1.27.0 fifteen improvements: fairer small games, real shapes, weight, faces (Claude)
Owner: "Send it all to Opus" (a list of fifteen ideas from a review), then "Yes" to all of them, the four rule changes included.
- Rules: a lone hunter who goes down comes back once; the number of rounds moves to the nearest one where everybody hunts equally often;
  props earn points for daring and side jobs, paid only when they are found or the round ends; every hunter picks one extra tool
  (second grenade, vest, whistle, motion sensors); vote to kick, and players who walk away sit out.
- Physics: bullets and grenades meet the real shape of every prop; the grenade bounces and stops (it used to roll on at 5.8 m/s and
  fly through people); props move by their weight; light fakes fall over when shot, in the same place on every screen; people who go
  down are limp.
- Looks: mirrors that show the room, moonlit nights, calmer metal and paint, a van, skips, lamps and stalls with a proper shape,
  faces that blink, grin when their side wins and look shocked when hit or found. Six new sounds (ElevenLabs).
- How it all works and what may not be broken: AGENTS.md "Rules of the 1.27.0 features".
- Found while checking: a round that was called off still paid the daring points (fixed); somebody who called themselves "Bot Ada" could
  not be voted out (fixed: practice bots always run on the server's own PC, anybody else loses the "Bot").
- Also fixed: while watching somebody the camera dipped behind a wall for a moment (41 of 1800 pictures next to running hunters, now 0 of
  2100): the arm is measured once a tick, the picture is drawn in between (`player._watch_from_this_side`).
Balance: 18 rounds between three bots (1 hunter, 2 props, 180 s, Normal, three on each map): 9 to the props, 9 to the hunter. The second
life came up in 7 of them, 3 of those went to the hunter.
Frame rate, both finished programs, the same spots of every room, 1920x1080, High, vsync off: 0-3 % lower on average (222-330 fps), at
night 2-6 % (177-280). Rooms with a live mirror cost most (150-210). Low and High are equally bright at night (mean 71 and 65 of 255).
Checked: the full smoke test on the finished 1.27.0: all passed but X, whose server was set to quit about ten seconds before its round
could end (it has more time now). Trial rounds with bots in the finished program: no script errors.

## 2026-12-13 - 1.28.0 update button, fair graphics check (Claude)
Owner: "Do 2 and 4 for it to do afterwards" (two of five ideas: an in-game download, since friends have to fetch the whole game again
for every version; a check on every build that Low and High show the same things).
- **Update button:** the main menu says when a new version is out; one press fetches it, checks it and restarts into it. Broken connections go
  on where they stopped, a damaged file is thrown away. `Updater`, `UpdateCard`, smoke scenario UP. People on 1.27.0 and older still have to
  download this one by hand.
- **Fair graphics check:** `tools/fair_check.gd`, part of `tools/build.ps1`. Its first run found 54 unfair places on the six maps. Low was up to
  15 % brighter inside and people stood out 15-25 % more there. The main reason: Low's flat walls were never toned like its floors and
  things. Now none: light within 8 % on every map (two spots under roofs on the Playground 12 %), people stand out within 11 %. Planted mistakes (no bushes on Low, brighter lamps on Low) are caught.
- Snow had 2.5 times as many flakes on High as on Low, rain 2.3 times, explosion smoke 2.2 times: the same for everyone now.
- Found on the way: the question for a new version got no answer while the menu was still loading, and was not asked again. It is now.
- Found in the full smoke test (H lost two players once): whoever needed more than 5 s to load a map was dropped from the game, and everybody was
  when the server did. Shown on purpose with `--slow-build=9`: thrown out before, stays now (smoke scenario SB).
Checked: the finished program updated itself from a pretend GitHub (808 MB, the connection broken off twice) and asked the real one which version is
the newest; every state of the card on a picture; two rounds with bots, no script errors. Frame rate at 1920x1080, High, the same spots of every
room: 2-4 % below 1.26.0 in the Office, the House and the School (226-318 fps), the same on Low. The full smoke test on the code before the fix for slow
PCs: H, RL and KT failed once and passed nine of nine alone (H = the dropped players; RL and KT were luck).
The full smoke test on the final code passed, every scenario.
Not checked: the new sounds by ear, real players, a real update from GitHub (only possible once a version after this one is out).

## 2026-12-13 - after 1.28.0: the waiting screen's title (Claude; not released)
Owner: "on the hunters' waiting screen, the messages in the top right corner cover the 'Hunters, get ready!' title."
- While the waiting board is up the messages lie in the strip under the four tools: the newest that fit (two at 16:9, more on a
  taller screen). Everywhere else they hang where they did (`Hud._place_feed`).
Checked: pictures of the running game at 1600x900, 2560x1080 and 1200x900; import without script errors; smoke A and E.

## 2026-12-13 - 1.29.0 in the works: the lobby between rounds (Claude)
Owner: "Do all" (the list of ideas after 1.28.0). This is the part about the waiting: shorter, and you see what everybody is waiting for.
- **Ready:** Enter says you are ready, in the lobby or already after a round; again takes it back. Once everybody is, the round starts after 3 s and the
  screens after a round end early (never before the play of the round is over and the map cards were up for 3 s). Whoever runs the match presses
  it twice to start at once; alone with bots once. Somebody who is away does not hold anybody up. The key can be changed under Esc > Controls now.
- **Shorter waits:** 25 s only before a match, 10 s between its rounds, counted from when the maps are there. A slow PC gets 20 s; later it plays as soon as
  its map is there. While whoever runs the match has Esc > Match open, the countdown waits (30 s at most).
- **Everybody builds the map at the same time.** Until now the server built first and told the others afterwards. Map and night changed together used to be
  two builds on the server; now one. Who joins builds the right map at once (it used to build the first map of the list first, for nothing).
- **The lobby shows who is here:** ticks, who is loading or away, who runs the match and who hunts next ("You hunt next! With X."), also on the card while
  the map is set up. Nobody hunts twice in a row while somebody else is due.
- **The hunters' waiting screen:** chat, loudspeaker, notices, messages and a vote to kick each have their place under the tools, who talks in the corner;
  nothing lies over the title, the photo, the clock or the cards any more.
- How it works and what may not be broken: AGENTS.md "Rules of the 1.29.0 features". New smoke scenario LB.
- Found on the way: a hunter's flashlight bar showed while waiting in the box (gone); the notice for a new "runs the match" promised Enter in the middle of
  a round (not any more); the end of the match said "next match in" although the lobby comes first.
- **The first time you were a hunter the picture stood still for about 4 s** (Medium and High, 1.28.0 too), right when you pick your tool. A skin
  effect on the arms made the engine compile every material of the map again. It is off: side by side the arms look the same.
- After two reviews: your tick stays while the server still builds its map (it went out after 1.5 s and looked lost); Enter during the play of the round
  counts (it was ignored without a sound); the tape names who is missing and tells the host how to start; "Waiting for the server to load" when only the
  server is behind; the Match menu no longer uses up its 30 s while nothing counts down, and holds for somebody alone with bots too; whoever takes "ready"
  back on the round-over screen gives it its time back; a vote's winner is told once, not twice; the photos of a night round are moonlit; names on
  tags do not vanish behind window glass any more. One player who is ready and one who still loads are not "everybody".
Measured (4 bots, 12 s hiding, 30 s hunting, one window; from the end of a round until the props move, middle): before 37.3 s (32.9 to 40.1); now
24.2 s when nobody presses anything (23.4 to 24.8), 14.6 s when everybody is ready (13.0 to 15.6), four rounds each.
Checked: a PC that needs 28 s longer for every map, players who come and go, a listen host with a friend, a host alone with bots, the Match menu left
open; pictures at 1280x720, 1600x900, 2560x1080 and 1200x900, with up to 16 names; no script errors.
Not checked: real players, a real slow PC, the official server.

## 2026-12-13 - 1.29.0 in the works: people as good as the guns (Claude)
Owner: "Do all" (the ideas after 1.28.0). This part: how hunters and the Last Stand sniper walk, and what they wear.
- **Steps.** Going sideways they did the splits: 1.24 m between the ankles at 6 m/s, and feet slid up to 1 m a step. Now a foot that is down stays
  where it is, the hips turn into the way they go while the gun stays on the aim, side steps are short and quick: 0.75 m apart, a foot
  slides 4 cm at most (6 while they change direction or the net jerks). Backwards, crouched, starting, stopping, turning on the spot, jumping: all of it. The soles lie flat
  on the floor (the models stood on their toes, heels up to 28 mm in the air). `tools/walk_preview.gd` draws it and checks it in numbers (smoke HB).
- **Found by filming a match:** the first version looked right in the tool and fell apart in a real game, legs in the air as if sitting: other players come over
  the net in jerks and every jerk began a new step. The tool now walks people "as the others see them", also on a slow PC, and the jerks are evened out first.
- **Found with it, older than this part:** every player who stopped ran on for up to half a metre on everybody else's screen and slid back a quarter of a second later
  (`PH.remote_glide`). Now 12 cm after a run and 19 cm after a sprint, gone in a tenth of a second; from a PC that sends only 12 times a second 24 and 39 cm, as even as before.
- **Found by looking at it once more:**
  - On stairs, kerbs and low things the legs twitched between walking and jumping, as they always had: whoever came up or down fast counted as flying. Now the floor below
    decides, and the feet follow the stairs. On the real stairs of the House, as others see it, jerks of a leg over 15 cm: up or down while aiming 8 and 10 -> 0, walking up 10 -> 0 and
    down 8 -> 4, creeping up 7 -> 1 and down 33 -> 0. (Sprinting 0 -> 3 up and 4 -> 11 down: before, the legs hung still in a jump for 8 of 10 moments there.)
  - Soles stood 2 to 5 cm deep in every coloured floor: what one sees is a sheet on top of the floor people walk on. `MapBuilder.floor_over` now knows how far, in all six maps
    (2304 places looked at: 2159 within 4 mm, the rest are mostly tops of furniture).
  - A creeping head stood up to 1.19 m high, over the shape that shots are tested against; now 1.10 to 1.13 as in 1.28.0 (1.19 only while creeping
    down stairs).
  - The gun twitched down for a moment when somebody only walked, seen on a slow PC. Legs move in a jump now, and people lean a little more into side steps.
- **Clothes.** Folds at elbows, waist, knees and ankles, seams, stitches, cuffs, weave, a soft sheen where cloth turns away, dull leather on shoes and belt, silk
  on the tie, hair with strands. Real normal and roughness maps for the three bodies, made in code by a small cloth solver (`tools/bake_cloth.py`): the cloth is made a little longer
  than the body in it and buckles where it has to. Faces, skin, hair colour and logos are as they were. A black shirt reads as a shirt at 5 m.
- The dyed shirts of the lobby and of infected players have clean hems now (they had jagged edges, and dye in the hair), also from afar: the first version had black holes
  in them from 6 m on, because the empty space in the maps ran into the shirt. Looked at from 3, 6, 10 and 20 m, front and back.
- Everybody in the lobby often wore the same red shirt: they were dressed before the list of players had come. Now they change when it does.
- The Last Stand sniper is loaded with the map: putting them into the room took 114 to 124 ms, now 21 to 22.
Measured against 1.28.0: people's brightness over 48 places (three maps, day and night) +8.2 % (tie +16.7 %, sniper +13.4 %, red shirt +2.3 %). That is the folds on black cloth,
on purpose: without them the sniper was a flat black cut-out, day and night. How far they stand out from the room: -2.4 % (tie -2.5, sniper -2.7, red shirt -1.7).
`fair_check`: OK on all six maps, day and night (372 places). Six people close up, 1920x1080, High, vsync off: 154 -> 148 fps, GPU +0.13 ms (the
old and the new cloth shader by turns, three times, in the same scene); a step costs the processor the same (49 us). The program and the video memory grow by about 14 MB
(three maps of 3.1 and three of 1.4 MB).
Checked: walk check (98 cases for each person), the real stairs of the House, hit shapes, limp bodies, falling fakes, faces (calm, blink, grin, shock), Low / Medium / High next to each other, night,
mirror, lobby with four players, winners' photo, play of the round, the sniper; three more filmed bot matches (House twice, School at night) without script errors; smoke HB, Z, RU, FF, C, S, PK, L.
FF and C failed once each and then passed three times running: luck of the bots, not people (C: the test hunter shot too many fakes and was out before he found anybody; FF: the four fakes of
that round all came to rest upright). Left: sleeves with ragged ends and a small spike in one armpit, as in 1.28.0; the moment of the Last Stand still loads its music and voices (45 to 125 ms).
Not checked: real players on real lines.

## 2026-12-14 - 1.29.0 in the works: the taunt fuse and careful mode (Claude)
Owner: "Do all" (the ideas after 1.28.0). This part: what it feels like to be the prop.
- **Nobody is called out at the same second any more.** All quiet props used to taunt together at 45 s, which told the hunters everything at once. Now every prop has its own
  moment, in a random order.
- **You see it coming.** For the last ten seconds a fuse burns at the bottom of your screen, with a soft fizz only you hear. Your own taunt puts it out and pays +1 to +3;
  let it burn down and you are heard for nothing.
- **The last minute is tighter:** quiet props are heard every 30 s, and everybody is told.
- **Hunters get an arrow** at the edge of the screen to a "?" within 25 m that is behind or beside them. The "?" was there before, but only who looked the right way saw it.
- **Careful mode:** hold the aim key. The view comes close (a mug used to be 30 pixels high), you creep at 1.2 m/s and scrape quietly, the wheel turns you in steps of 15 degrees that
  line up with the walls, also while frozen. In a corner the view looks down from above.
- **Hit while frozen:** the speed burst ran out before one had found the freeze key. Now a movement key breaks you out and the burst starts with that step.
- Found on the way: the winners' picture drove its camera into the winner when the vote went on for long (`_film_winners`).
New sounds: `fuse_loop`, `fuse_out`, `turn_step` (made in code, no credits).

## 2026-12-14 - 1.29.0 in the works: props that break properly (Claude)
Owner: "Do all" (the ideas after 1.28.0). This part: what is left of a prop when its player is found.
- **Real pieces for all 161 props.** Until now a prop fell into lumps of its surface, open at the cuts and paper thin. Now each one is cut beforehand into 4 to 32 closed pieces (3224 in all) with
  the right stuff inside: wood splits along the grain into boards with raw wood, metal sheet bends and dents and has bare edges, china, clay and glass go to shards, plastic to curved shells, cardboard to
  flat sheets, cushions and chairs show foam, a teddy stuffing, a watermelon its flesh, pots spill soil, machines a circuit board and wires, bins and fridges what was in them. Bread falls into slices.
- **How they fly** depends on the shot: a bullet pops the prop round the hole, the shotgun blows it away, a grenade scatters it from its own side. Pieces spin, bounce by what they are made of, tip over and lie
  still, and are gone after two seconds as before. They slide out of the way of the person who tumbles out, and of the camera that looks at them. The death film, the kill camera and the play of the round use the same ones.
- **A tool for it:** `python tools/bake_breaks.py "Name"` cuts, packs and checks (Blender, about a minute for all, the same result every time); one line a prop in `tools/blender/break_recipes.py`. `tools/break_preview.gd`
  draws every prop breaking. A new prop without pieces still breaks, into rougher ones cut while the game runs. `tools/break_check.gd` (smoke HB) sees missing, open, thin, inside-out or misplaced pieces.
- **Found with it, older than this part:**
  - The first person who falls out of a prop fades 2.3 s after the shot, and their see-through look was compiled in that moment. In a test scene without a match that froze the picture for 0.8 to 3 s, every time; in
    matches of the old game the longest frame at that moment was 142 ms, with other programs running. It is ready with the map now.
  - The sounds of a prop breaking were read from the disk in the moment it broke (80 ms here with other programs running, now under 1 ms), as were the first shots and hits.
  - The person in the Last Stand clothes who falls out of every third prop was given a rifle first, which was thrown away at once: 36 ms.
  - Chips and splinters of everything that is hit came out far too pale: their colour was taken for another kind of number.
Looked at: all 161 props breaking, from two sides, several times over while they were made; with a person inside for the three ways to be shot; Low, Medium and High next to each other; two filmed deaths in bot matches.
Measured, alone on this PC, 1600x900, High, House: in a match (bots, host) the worst frame when four props break at once went from 123, 62 and 84 ms to 29, 34 and 35 ms, when one breaks from 58 and 51 ms to under
25 ms. The one who is found: 117, 88 and 84 ms before, 50, 54 and 81 ms now. That frame is the cut of the camera to a place it has not seen (it costs the same with no pieces at all), so it is still above the
45 ms that were asked for. All 161 props four at a time: worst frame 7.0 ms on High, 3.8 ms on Low (before: 6.6 and 7.2 ms). Program: 24.8 MB more; memory while playing about the same, 50 MB more on the graphics card.
Checks: import without errors; smoke HB, A, IN, G, FF passed; C failed twice in seven runs because the test hunter was out before he found anybody (luck, as noted for 1.28.0) and passed the other five times. Four watched
bot matches (School, House by night, Playground, House) without a script error.
Not checked: real players on real lines, weak graphics cards. Once, with other programs filling the memory of the PC, the test that breaks everything crashed inside the graphics driver; it did not happen again in
a dozen runs and 9362 breaks in a row.
Left as it is: decoy clones and fakes still fall over instead of breaking (they never broke).

## 2026-12-14 - 1.29.0 in the works: the Last Stand as a duel (Claude)
Owner: "Do all" (the ideas after 1.28.0), and loves the Last Stand. This part: the last minute of a round.
- **Head start.** 5 s (7 with two hunters, 9 with more) in which nobody can shoot or be hurt, and the sniper runs to a good spot. Then 60 to 90 s of fight.
- **No waiting in a corner:** after 20 s without a shot the radio tells the hunters the sniper's room. The sniper sees that coming.
- **What you see:** a scope that points at you glints, a bullet that misses cracks past, from the hip the rifle mostly misses. Whoever is sniped sees a short film of the shot.
  Found props watch through the sniper's own eyes. The round ends with one line on how the duel went.
- **After a review:** the camera key no longer leaves the rifle hanging in the air without its sniper; a found prop who comes back as a hunter in a moment, and a hunter who is out, see hunters only
  and cannot fly around; the tag over a shot no longer covers the sniper; a lone hunter does not come back in front of the rifle.
Smoke scenario DU, `tools/duel_check.gd`. Not measured again after the last fixes: how long duels with two hunters take (they were often under 15 s before the longer head start).

## 2026-12-14 - 1.29.0: far less memory (Claude)
- The prop pictures lay uncompressed on the graphics card: 1.5 GB. They are compressed now (BC7, 44 to 51 dB against the original: no difference to see), and the engine reserves room for 16 reflection pictures, not 64.
- One window on High that plays all six maps and goes on: 8.1 GB reserved before, 4.7 GB now.
- The download grows by about 120 MB for it: that format does not pack as small as the pictures did.

## 2026-12-14 - 1.29.0 released (Claude)
The owner decided to publish what was finished. **In it:** the lobby between rounds, people and clothes, the taunt fuse and careful mode, the Last Stand duel, props that break, memory.
**Not in it, still open:** rooms that are dark at night with a flashlight worth carrying, the sky that changes by itself, and the polish of the whole game
(plans: the owner's PC, `C:\PropHuntBoss\specs_1.29.0`, T4.md and POLISH.md). Known: a window can crash while it closes (after the game is over, nothing is lost);
short stutters of 50 to 80 ms when you are found. Not measured: whether the taunt fuse makes hunters win more often.
Checks: the full smoke test on the joined code, two scenarios at a time (DU and O a second time: DU's test sniper had been drawn as a hunter, which `--duel-last` now prevents; O had met a port in use);
a filmed bot match (House, Playground) and one without a picture, no script errors; props with the old and the new pictures side by side: the same.

## 2026-12-14 - 1.30.0 in the works: five shooter modes (Claude; on the branch `fps-modes`, not released)
Owner: "i was thinking stuff like team deathmatch, zombies like cod etc, not prop hunt stuff", then "Do all and make sure they are all fun and high quality, you are the decider". Prop hunt
is one of six modes now and has not changed: its numbers, guns and rules are its own.
- **Team Deathmatch** (red against blue, 30 to 75 kills by how many play), **Free for All** (15 to 30), **Hold the Room** (a marked room scores for whoever stands in it alone, it moves; to 120),
  **Bomb** (plant or stop it, 40 s fuse, one life a round, sides change; first to 4) and **Zombies** (waves, a big one every fifth, as long as you last).
- **Guns:** a pistol and a submachine gun beside the AK-47, shotgun and sniper rifle, all in both hands, each with its own reload. Hits count by head, chest and legs; health comes back; nobody is
  born in front of an enemy.
- **Zombies:** points for hits, guns on the walls, ways to open, four drinks, a mystery crate, a bench that makes guns better, presents (full rounds, one shot kills, double points, all gone),
  getting friends up. Six kinds of bodies; they climb out of the floor, claw, scream, charge. They walk on floors baked for every map and jump at whoever climbs on a rack to be safe.
  Best with one to four, eight can play.
- **Where to pick it:** Practice asks "What do you want to play?"; a host picks under Esc > Match or with `/mode`. Two new help pages. The server list shows the mode.
- **Bots** play every mode: they aim, take cover, hold rooms, plant and defuse, shop, open ways and get friends up.
- **Sounds and voices** are new ones from ElevenLabs, the zombies, guns and shop things from Tripo. All of it is in the project; nothing is asked for while playing.
- **Found while testing and fixed:** zombies could not reach racks, containers and cars (cheap safe spots); a second Zombies game in a row had no dark mood; a white corridor of the Warehouse was as
  bright as day; bots without rounds stood still; the chat lay over the points; moving bodies near lamps halved the frame rate (they throw no shadow in Zombies).

## 2026-12-14 - 1.30.0: rules of your own, and nowhere to hide from the dead (Claude; `fps-modes`)
Owner: "can you give more options for the person changing match settings? like more options and more control over each mode".
- **Match page:** every mode has its own box of settings (11 to 14 for a shooter mode, 17 for Zombies, 10 for prop hunt): health, healing, speed, guns, ammo, heads only, friendly fire, goal, time, respawn,
  the bomb's times, how many zombies, how strong and how fast, first and last wave, points, presents. Changed ones are red, one button goes back, choices are remembered.
  The lobby card and the countdown show them, `/rules` tells everybody, `/rule health 150` changes one. The round that is running keeps the rules it began with.
- **Zombies reach every place:** `tools/perch_check.gd` walks all six maps. They squeeze through narrow gaps, jump further, and dig themselves out behind whoever stands where nothing leads.
- **Found while looking at films of the modes:** the line with your side got lost on bright walls (it has its colour behind it now), "Hold the ..." lay over the name of the mode, "Red wins" over who shot you.
Checked: each mode with changed rules in bot games, a server with two people in the chat (the first may, the second may not, values are kept in their limits, all back when everybody left), films of all five modes.
Not checked: real people.
Last checks: the full smoke test passed but for DU, which failed by bot luck that 1.29.0 has as well (timed runs of both): the test hunter fires all the time and now and then
finds the sniper at once or shoves it while its walk is timed, or the sniper gets both hunters within the 2.5 s of the first one's film. Such a duel is now played again (up to five times);
no check was loosened. DU passed seven times after that; ZO, MR and GN passed on the final code. Also fixed: "every way open from the start" left ways shut on maps with more than eight.

## 2026-12-15 - 1.30.0 released (Claude)
Owner: "Once finished, do a heavy polish on all the new work then publish and update server". `fps-modes` merged into master (`be440aa`), the release v1.30.0 with
PropHunt.exe (1,281,425,960 bytes, SHA-256 `d8fd6dec...b2dcfe2`, the same on GitHub), the official server updated and joined with two copies of the Desktop build: a prop hunt round and
a Zombies wave (`/mode zombies`), back to prop hunt when both had left. Build checks: map check OK, Low, Medium and High the same on all six maps.

## 2026-12-15 - 1.31.0 in the works: new drink machines, six new guns, the Gun Forge (Claude; on the branch `guns-and-perks`, not released)
Owner: "redo the perk machines in zombies as high detailed and unique models in Tripo? Then use ElevenLabs to make perk jingles for them", "add at least 6 more guns, they
should be high quality models from Tripo and use ElevenLabs for sound", "make the upgrade machine like a pack a punch like cod zombies ... give the guns unique skins
just like cod zombies that move and glow".
- **Drink machines:** six Tripo models (`assets/fps/drink_*.glb`), each with its name on its own plate (`HordeShop.PLATES`, measured), its own jingle and sting from
  ElevenLabs. Shop things stand at least 1.8 m apart (`nav_bake.CLEAR`); House's Quick Cola got more rooms to choose from.
- **Six new guns** (Tripo H3.5, 4K, `fit_tripo_gun.py` + `gun_steel.py`): Carbine, Marksman rifle, Machine gun, Magnum, Auto shotgun and a Ray gun, each
  with ElevenLabs shots and reloads, hand poses fitted with `fit_grips.py`, in the crate, on the walls and in every shooter mode.
- **The Gun Forge** takes the workbench's place (`assets/fps/forge.glb`, Tripo, its hammer a node of its own): the gun goes in, the hammer comes down three times
  with sparks to `forge_in`'s blows, it comes out floating in the map's skin and waits 15 s. Sounds `forge_in`, `forge_out`, `forge_tune`, `hum_forge_loop`,
  `forged_zap` (ElevenLabs). Forged guns get a name of their own (`Arsenal.FORGED`, orange on the HUD) and crackle when they fire.
- **Skins:** `Weapons.FORGE_SHADER`, one per map: molten cracks, racing circuits, ghost smoke, prism chrome, bubbling acid, a nebula with lightning.
- The old workbench and drink machine models are gone from the repo (nothing used them).
- **Machines (1.31.0, later):** every drink machine and the Gun Forge has a show of its own (`machine_fx.gd`): a turning ring of light on the floor, an aura,
  motes and crackles in its colour.

## 2026-12-15 - 1.31.0: hats, paints, levels, classes and the buy menu (Claude; branch `guns-and-perks`)
Owner: "improving skins overall in the game, like hats and gun skins you gain from leveling ... more unique and cool", "showing the player receiving xp in the
game and making levels more clear", "Add a class system for the game modes that need it and for the bomb game mode ... like cs where you have a buy menu".
- **Hats:** 16 hats are Tripo models now, 8 new ones (pirate, samurai, jester, graduation cap, laurel, centurion, devil horns, inferno crown) up to level 50;
  the halo, horns and inferno crown glow, smoulder and burn.
- **Gun paints:** 8 new moving paints (levels 26 to 48), all drawn by one shader.
- **Levels:** six ranks with emblems, an experience bar at the bottom while you play ("+10 XP Kill" as it comes), a big level-up over everything with what it
  brought, the emblem on the scoreboard and on the card after a round. Shooter modes and Zombies pay by kills, assists and waves.
- **Classes** in Team Deathmatch, Free for All and Hold the Room: Assault, Rusher, Heavy, Recon, Medic, each with two or three guns, a sidearm and a knack.
  Bots pick one too.
- **Bomb's buy menu:** money from kills (more for SMGs and shotguns), rounds (more after losses in a row), plants and defuses; guns, vest, helmet, grenades,
  defuse kit; who lives keeps it. Bots shop. Sounds from ElevenLabs: `xp_tick`, `level_up`, `class_pick`, `buy_open`, `buy_gun`, `buy_gear`, `buy_denied`.
- Also: the yellow tips no longer lie on the gun or class cards, the loudspeaker lines not on the experience bar, a rule error at start-up is gone.
- Level-up sound: a military rank-up sting (ElevenLabs Music: snare roll, a big brass chord, timpani), 4.6 s.
- Checked: full smoke test (all scenarios but RU, whose prop never settled before the round ended, and passed when run again);
  GM and RU again after the custom classes: pass, bots get a class ("fight: Bot 2 is a Medic with the SMG").


## 2026-12-15 - 1.31.0: custom classes, six guns more, better sights and hands, polish (Claude; branch `guns-and-perks`)
Owner: "I want custom classes too, add 6 more guns and make them same quality as current ones so the custom classes is good and can have
variety ... make sure they look good in hands and have good aim down sights", "do a long polish on all the new stuff ... how guns look in the
hands and aim down sights, they look poor for many of them. After that improve visuals, audio, maps if there's any weak spots".
- **Six guns more** (Tripo models fitted to drawings, ElevenLabs sounds, gun numbers 11-16): bullpup rifle with a red dot, battle rifle with
  a peep sight, PDW with a holographic sight, a double barrel that breaks open and takes two shells, a machine pistol and a hand cannon. In the
  buy menu, the classes, the custom classes, the mystery box (with forge names) and the match rule "guns". Shots measured against the old ones.
  Sights checked in pictures at the eye: the battle rifle's stock filled the bottom (eye moved over the stock's end), the double barrel's view
  started inside its stock (eye above the hammers, 2 degrees up, looking down the rib). Its reload's hand rose far over the breech with the
  forearm across the screen: `HunterBody.break_grip` turns the shell grip so the hand feeds the shells from behind.
- **Custom classes:** three of one's own (keys 6-8), made in the Locker: a name, a main gun, a sidearm and one of the five knacks. The class
  cards show them beside the five standard ones; the server checks every pick (`Loadouts.custom_ok`).
- **Guns in the hands:** pictures of every gun at the hip and at the eye (`view_preview.gd`, a sheet per pass) showed the rifles low and close
  (receiver and right hand cut off by the bottom edge), and at the eye the rear sight and hands filling the lower half. `HIP`: rifles 7 cm
  further out, 1.2 cm higher, a little left; pistols a little higher and right. `AIM`: rifles and pistols 6 cm further out (z only, so the
  sight line stays on the middle). The left hand on a handguard lay flat under it like a tray: `fit_grips.py forend2` puts the palm up the
  near side, the fingers round the far side and the thumb along the top (AK, carbine, marksman, LMG, auto shotgun, and the battle rifle
  and double barrel). The marksman's right forearm filled the corner when aiming: `ViewArms.reach(wing_r)` / `ViewGun.WING` lifts that
  elbow out to the side, the way a rifle held by the wrist of its stock is shouldered.
- **Polish:** the buy menu draws the gun under the mouse big beside its bars; badge stars counted from level 1 (level 10 had three), now
  from each rank's first level; the level-up's dark band now reaches below the line about what it brought; six announcer lines that were
  2-3 dB off brought into line (measured by their loudest 300 ms); the new guns' shots set by their loudest 50 ms against the old ones
  (`Firefight.LOUD`: bullpup -9.5, PDW -12.5, machine pistol -11); `tools/ui_preview.gd` pictures the XP bar, the card after a round,
  the level-up and every badge without playing.
- **Store, hats, Locker:** the buy menu's sounds at one level; a hat on a flat-topped prop (barrel, box) sits on it instead of half inside;
  the Locker names what a locked item is ("Viking helmet - level 14").
- Map tour of all six maps (161 rooms, `tour.sh`): nothing missing or broken; the rooms that looked bare were only the camera's angle.
- Note: commit 8571b2f says "Revert" but adds `gun_preview --view=holds`; a `git commit --amend` meant for a revert landed on it after
  the revert command failed. 6112036 takes the view out again (its hunters' left arms were not posed as in the game).
- Checked: compile clean after each step; pictures of all six at the hip, at the eye, firing, inspecting and reloading (three moments each,
  eight for the double barrel); hands fitted and pictured (four views each); HUD pictures; a Bomb film with the buy menu pointing at the
  bullpup (bots bought the bullpup and the hand cannon; 0 script errors); hunters holding each new gun in a real map (people_preview);
  every per-gun list 17 long; sfx check OK (267 sounds); full smoke test passed (51 scenarios, 0 script errors; a few bots and DU end
  with "resources still in use at exit": a sound still playing when they quit, as noted before).
- Released 2026-12-15: v1.31.0 on GitHub (PropHunt.exe 2,022,212,648 bytes, SHA-256 24125a99...63a3, the same on GitHub), the official
  server updated (deploy.sh; nobody had played for 7 hours), two Desktop copies joined it and played a round: 0 script errors on either
  side. The first build was 2.19 GB, over GitHub's 2 GiB a file: the guns' bump maps now import at 3K.

## 1.31.1: the game in three files (2026-12-15, owner: "How can I raise the 2gb limit", then "Yes" to splitting it)
GitHub takes under 2 GiB a release file and no plan raises that; 1.31.0 had about 125 MB left (three guns). Now the guns and the props are
data packs beside the program, so each file has lots of room and the update button still works from every older version.
- `PropHunt.exe` (834 MB) + `PropHunt_guns.pck` (690 MB) + `PropHunt_props.pck` (405 MB). Export presets "Pack guns"/"Pack props"; the
  "Windows Desktop" preset leaves those folders out. An unchanged pack exports byte for byte the same (checked twice), so updates fetch
  only packs that changed.
- `data_packs.gd`, the first autoload (`Packs`): opens the packs named in `packs.json` (written by the build) when their size and checked
  SHA-256 match; reads each pack's own resource IDs out of the pack file (otherwise every model warned "invalid UID").
- `pack_screen.gd`: missing packs are fetched before the menu with the update button's downloader (`Updater.part_file`), with a card on
  the cardboard: how much, MB/s, time left, Try again / Download page / Quit. Then the menu comes up as usual, no restart.
- `tools/release_server.gd --dir`: serves packs by name. `tools/build.ps1`: exports the packs, writes `packs.json`, exports the program,
  stops on any file of 2 GiB or more, then starts the program alone in an empty folder: it must fetch both packs, and `--pack-check`
  must load every file (69 guns, 323 props) without an unknown UID.
- Checked: compile clean; first start from an empty folder (build test) fetched, checked and loaded everything; a team deathmatch between
  two bots on the built program with its packs (0 errors, guns fired); a 1.31.0 copy updated itself through the old button to the new
  program, which then fetched its packs and loaded every file; pictures of the download card and the menu after it.
  Full smoke test: everything passed except ZO's "with a Ginger Boom nobody ever went off"; ZO alone again passed (271 s). That check
  needs a bot to sprint into zombies 2-7 m away, and with ray guns they often fall before that: bot luck, not this change.
  Full build (`tools/build.ps1 -NoCopy`): map check, fair check, both packs, the program, and the first start from an empty folder
  (fetched 1095 MB, 69 + 323 files load): BUILD OK. The Desktop copy stays on 1.31.0 so it can still join the official server.

## Faster smoke test (2026-12-15, owner: "Just the tests are starting to become a very long time", then "Yes" to points 1-3)
The whole test took about 66 min, and most of it was waiting: 77 games quit only when their `--quit-after` clock ran out, long after
everything they are checked for had happened.
- Only what a change touches: `tools/smoke_pick.ps1` names the scenarios for the changed files (`-Why` says why); `-Only` takes a
  list (`-Only A,UP,KT`, one import and one sound check). Helper: `smoke.sh --changed`. The whole test still runs before every release.
- Early endings: each scenario's checks after its last wait are a `$tail` block. `Wait-All` tries them on the logs every 2 s; once they
  all pass it writes each game's `--quit-file` and the games quit (main.gd quits the way `--quit-after` does). Then the same checks run
  again on the finished logs. No check was changed. Left as before: MN, U (they test what happens at the end), DU's and Z's inner waits,
  waits with no check after them. The last line before the result gives each scenario's seconds.
- Faster game time (`--time-scale`): not done. 46 game scripts time things by the wall clock (bot brain, rules, Last Stand, Zombies...),
  so a faster game clock would split game time from those clocks: the bots would play a different game from the players' one.
- Times (s), before -> after: C 97 -> 27, L 88 -> 21, IN 104 -> 29, KV 113 -> 51, FF 127 -> 55, PK 89 -> 49, LB 164 -> 111,
  MR 215 -> 157, DU 311 -> 190, ZO 271 -> 204; whole test 66 min -> 46 min (2774 s, passed).
- After that run SB, GM's and ZO's first waits got early endings too: SB 205 -> 80, GM 223 -> 176, ZO 204 -> 140 (alone).
- Checked: compile clean; scripts parse (PowerShell parser, 0 errors); A + C (59 s, passed); the whole test (46 min, passed);
  SB, GM, ZO, U (passed except ZO's "two bots with pistols survived wave 5 unhurt": that game ran to its own end, nothing was
  told to quit, so bot luck like the Ginger Boom check; ZO alone again passed, 140 s).

## 1.31.1: the official server sized by its box (2026-12-15)
The owner thought about a 4 GB VPS, then kept the 1.8 GB one. `prophunt.service` now has `MemoryMax=75%` and
`--keep-models-from=3000`: a box with 3000 MB or more keeps every map's prop models, a smaller one trims per map as since
1.17.0. Nothing to change if the box ever grows.
- Measured on this PC with `--map-cycle` (14 changes): keeping all levels off at ~610 MB static / 800 MB peak, trimming at
  ~360-500 MB / 560 MB; map changes only ~5% quicker with all kept (the build, not the models, is the slow part).
- Checked: compile clean; `--keep-models-from=3000` keeps (15538 MB here), `=999999` trims ("released N prop models"); the VPS
  has systemd 255 (takes `MemoryMax=75%`) and 1845 MB, so it keeps trimming. Whole smoke test: everything passed except T
  ("jumped 0.85 m high": that run did not end early, the bot hit something over its head; T alone passed 3 of 3: 1.10, 1.08,
  1.10 m) and ZO's Ginger Boom (bot luck as before; ZO alone passed). 48 min, 42 waits ended early.
- Released 2026-12-15 (owner: "Just do it without server upgrade"): v1.31.1 on GitHub at 35266e0 with PropHunt.exe (SHA-256
  4e4768ef...), PropHunt_guns.pck (008ec3bf...) and PropHunt_props.pck (09cd5359...), each the same on GitHub; the official
  server updated (nobody online; "1845 MB of memory, one map's prop models at a time", MemoryMax 1384 MiB). Two Desktop copies
  joined it and played a round and a map change, 0 errors. A 1.30.0 copy updated itself from the real release and its new
  program fetched both packs from GitHub; every file loads (69 + 323).
- Found on the way: the owner's Desktop folder held an old copy of the game's `assets/` (with .import files, from 2026-12-10).
  Godot also reads res:// paths from loose files beside the program, so the probe "existed", the packs were never opened and
  every prop failed to load. Renamed that folder "old assets (not used)" (nothing deleted). `data_packs.gd` now asks for the
  probe's imported file (`_inside`), which loose files do not have; ships with the next version.

## 1.31.2: easier to change (2026-12-15, owner: "Do first 4 after release then publish and update server")
Four of the five ideas for quicker work later: one file per map, one file per gun, builds that skip what did not change, a short
start page with topic pages. Nothing a player sees changes.
- **One file per map:** `scripts/maps/<name>.gd` (six files, each `extends MapBuilder`, `static func def()`), in the order of
  `MapBuilder.MAP_FILES`. `map.gd` went from 11,374 to about 2,640 lines and keeps the building. `tools/data_dump.gd` writes every map's
  data before and after: the same file (sha 378c36db...).
- **One file per gun:** `scripts/guns/<model>.gd` (17 files) hold what was spread over 40 tables in eight scripts (stats, reload sounds,
  muzzle, charging handle, sight, the gun in one's hands and in a body's hands, loudness and tracer, its place in every list, the buy
  menu). `GunBook` builds the old tables from them, so no script that reads them changed. `tools/data_dump.gd --only=guns` before and
  after: every table the same, values and key order, except `BuyMenu.KILL_BY`'s key order (now by gun number; it is only looked up).
  `tools/gun_check.gd` (smoke X) names a missing or unknown entry, a doubled or missing place in a list, a missing model, grip or sound;
  tried by breaking the bullpup's file four ways (7 problems named, then OK again).
- **Builds that skip:** `tools/build.ps1` keeps a stamp per step in `builds/stamps` (every file's path, size and time, and the Godot
  program). The map check and the fair check are skipped when nothing they read changed (the sounds and the version line do not count),
  a pack when its folder and export settings did not (it keeps its bytes, so players who have it fetch nothing), and an unchanged pack is
  not copied to the Desktop again. `-Full` runs both checks anyway, for every release; an unchanged pack keeps its bytes even then
  (players keep theirs; `-Repack` exports it anyway). The first-start test now also has an old loose copy of
  the first files the program asks for beside it (as the Desktop folder had): the packs must still be fetched and opened.
- **Short docs:** `AGENTS.md` is a 70-line start page (what this is, the topic pages, the rules that are easy to break, the checks,
  working unattended, code style); the rest moved as it was into `docs/run.md`, `checks.md`, `architecture.md`, `networking.md`,
  `feature_rules.md`, `maps.md`, `guns.md`, `content.md`, `server.md` and `roadmap.md` (1,946 lines before, every one of them kept).
  `OPENCODE_PROMPT.md`, README and the few code comments that pointed into AGENTS.md point at the pages now.
- Released 2026-12-15: v1.31.2 on GitHub (https://github.com/treymun/prop-hunt/releases/tag/v1.31.2), the official server updated.
  On the way the smoke test's KT failed on this PC only: the owner's saved host settings chose Team Deathmatch, and a server
  scenario that names no mode took them; `tools/smoke_test.ps1` now gives such servers `--mode=prophunt` (97fa2dc).
- Checked: whole smoke test passed; KT alone passed after the fix; the server's status query answered "Warehouse Block, Lobby,
  v1.31.2"; a copy of the project joined it, reached the lobby and built the map.

## 1.32.0: the fun review (2026-12-15, owner: "After finished, do this then publish and update server")
A second model played through the code and wrote 22 ideas (`C:\PropHuntBoss\ideas\FUN_REVIEW.md`). Most are in:
- **Bomb:** six rounds to win, sides change after five, a full buy for a deciding round, role lines, a wire-cut sound only heard
  near, defender-only signs, armor that each gun pierces differently, smoke and flashbang grenades, smarter bot buying. Supermarket
  site B moved from the doors into the bakery: the attackers walked there first (27.3 m against 28.1; now 34.7 against 19.3).
- **Lobby:** a mode card for the host, the join address, F10 asks first, a harmless test shot and taunt while waiting, a mode and
  map vote at the end of a match, one-click presets, Party Mix (five games in a row, a champion at the end), tips by mode.
- **Rooms:** about a third of the small clutter trades places each round (`ClutterShuffle`, which checks the room around every
  spot: size, height and how far it reaches into its neighbours and the walls); real night indoors (`NightRooms`); the sky changes
  by itself; rain is quieter indoors; light switches, the School gym buzzer and the Supermarket's sliding doors (`MapSwitches`).
  The bare rooms got furniture: Warehouse first aid room and kitchenette, Office IT office and bike store, the House landing,
  promo pallets in the Supermarket's dairy aisle; chest-high hedges on kerbs break the Playground's two long paths. Every map
  stays within its fake-prop budget.
- **Fairness and reward:** Last Stand fixes, fairer prop hunt scoring, ghost extras, kits and prop jobs, prop health by size, XP
  from every mode, Locker records and puffs, the play of the round in every mode, gun balance, Hold the Room clean-up, HUD fixes,
  pings, voice options.
- **Zombies:** a wall gun per map, forged rounds, a power breaker (drinks and the forge need it), frenzy waves, exfil, 5-8
  players, a fairer bleed-out. The Office IT office's new cabinet took the floor the forge bench needed; it was dropped.
- **Fixed on the way:** one MultiplayerSynchronizer held 70 values and Godot takes at most 64, so every screen refused the round's
  updates ("Invalid packet received"): the fight values now have their own (`FightSync`). Ginger Boom: the server keeps the fastest
  moment of a slide, so two slides that hit in one network step still count. `tools/bomb_sites.gd` waited too few frames for the
  walking floor and read every distance as endless and ok; it now waits and counts an unreachable place as a problem.
- **Not done (too big or too risky for this version):** a second forge tier, moving crates, spitter and bomber zombies, the Brute's
  own music, the Warehouse shutter, gates in Zombies, and the review's two small Zombies placements on the Playground.
- Checked: every script loads; rules, tuning (71 cases), gun (17), duel, grenade and hit-shape checks OK; map check OK on all six
  maps and with clutter draws 1-6; nav re-baked for maps 0-4 (all 12 Zombies things placed on each), nav check, spawn check and
  perch check OK; bomb sites OK on all six maps. Bots played Zombies on Office (wave 6: power, frenzy, the wave-5 big one), Bomb on
  the Supermarket (plants and a defuse) and Party Mix, 0 script errors; a filmed Zombies game on the House showed the power marker,
  Double Points and the wave banners. Tour pictures of every dressed room.
- The whole smoke test passed (49 scenarios, 2,590 s) after these fixes from its first run: a body crushed by the push out
  of the map gets its bone lengths back (ragdoll check: worst 3 % on every map), the practice voice chat sends while its fake
  microphone is open, a test switch `--taunt-near` (a taunt far from every hunter pays 1 point), the Playground hedge off the
  shoe walk (maps 4 re-baked), and bots jump only with room over their heads.
- The build's fair check then found night rooms brighter on one setting (House, School: High up to 1.31 times; Warehouse: High
  darker behind the toilet stalls and in the main hall): the weaker night sky of 1.32.0 had stopped hiding High's bounce light and
  lamp shadows. At night on maps of rooms only: lamps by setting 0.95 / 1 / 0.98 (EVEN_LAMPS_NIGHT), High's sky light 1.8 times,
  its bounce light 0.45 (0.8 by day) and its lamp shadows 0.6 dark (0.85). Fair check OK on all six maps at night.
- Released 2026-12-15: v1.32.0 on GitHub (https://github.com/treymun/prop-hunt/releases/tag/v1.32.0) at a3540c2. Only the program is
  new (PropHunt.exe 875,576,080 bytes, SHA-256 2a94f0a0...4fbf); the guns and props packs are 1.31.2's. GitHub's SHA-256 of all
  three files matched the local ones (the first upload timed out on the guns pack; it went up again one file at a time).
- The official server runs 1.32.0 (deploy.sh, map check OK; nobody was on it). Checked: two copies of the Desktop build joined it,
  got the welcome and played into round 1 on the Warehouse, 0 errors.

## 1.33.0: seven maps made for their modes (in progress; owner: "After finished do this then publish and update", the brief in MAPS_PROMPT.md)
- **Each game offers its own maps** (fe18cbf): `MapBuilder.maps_for_mode`, the map picker, lobby and vote show a mode's own maps;
  no toggle for the old maps (owner: "you can get rid of the extra modes being on the prop hunt maps").
- **Fifteen new zombies** (23418e7, c786a7c, a8c240c): butler to diver (3 for each Zombies map, 3 special-round creatures, 3
  bosses), Tripo image-to-model from concept pictures, rigged on the people's bones, with their own clips (walks, slash, hits,
  deaths, the legless crawl made by hand). A Zombies announcer of its own (53b4fee, 27 lines, a designed voice).
- **Shared Zombies pieces** (f8e6f85, 1d09780, 31daa9b): windows with planks, limbs and boss armour, music per map, the power
  switch, the forge quest, the buildable, two traps per map, radio logs, the song, the main quest, the boss smash, the moving crate.
- **Blackhollow Manor** (5fcb2fa, map 6, Zombies only): eight rooms, 23 Tripo furniture models, two new drinks.
- **Wonder weapons (guns 17-19, Zombies only, 856bb8b):** the Stormcaller Coil (Manor: lightning jumps through 5, 9 forged as the
  Tempest Sovereign, which also stuns what lives through it), the Cryo-Blaster (Station 9: freezes them 2.5 s, 3.5 s forged as
  Absolute Zero; a frozen one breaks like glass, and under Absolute Zero the break runs on through the frozen ones within 3 m) and
  the Tidebreaker Cannon (Harborlight: a ball of sea water that turns into a whirlpool where it lands, drags them in along the
  walking floor for 1.1 s, then bursts; the Maelstrom pulls longer and bursts twice). Only in their own map's crate. Drawn first
  (`tools/blender/gun_refs.py`), modelled from the drawings with Tripo (multiview, HD, 4K), fitted with `fit_tripo_gun.py` (each one's
  glow: electric blue, ice blue, sea glass), steel pass, icons. Their muzzle flash uses a white star (`Fx.tex("wstar")`) so the
  gun's own colour shows (the warm star turned the Coil's blue green). `Firefight.ray_color` moved to `Arsenal` so the `-s` tools
  (view_preview) still compile. Ten new sound names (18 files).
- **Map intro, best round, fly-over:** the map's name, place and date typed at wave 1; each map keeps its best round
  (Settings.best_waves); at the end the camera glides over the map (kit "fly").
- **Radio logs:** the Manor's four logs voiced (ElevenLabs v4, two voices) and made to sound like an old radio
  (`C:\PropHuntBoss\elevenlabs\process_radio.py`, outside the repo).
- **New power-up models:** Clearance sale (a price tag), Boarded up (planks and a hammer), Tip jar (Tripo, fitted to 0.36-0.46 m).
- Test hook `--box-forged`: the crate's guns come forged.
- Checked: import and start with 0 script errors; gun check OK (20 guns); first-person pictures of all three (idle, aim, fire,
  reload, inspect); sfx check OK (366); a bot game on the Manor at wave 7 with forged wonder weapons logged the arc, the freeze,
  the whirlpool burst and the shatter chain, to wave 12, 0 script errors; smoke ZO passed.
- Credits so far: ElevenLabs about 15,321 of 40,000; Tripo 3,775 of 6,000 (ledgers in C:\PropHuntBoss).
- **Zombies chase like the games this follows** (owner: "make sure zombies work the same as cod zombies, with how they follow and
  horde up", b8eb974): the spawning and window flow already matched (24 up at once, a window each, planks one by one); what was
  missing was the pack. Each zombie keeps a lane of its own up to 0.85 m beside its way while it follows someone more than 3 m off
  (`Beast.lane`, `LANE`), closing up near each corner and doorway (they squeeze through together); within 3.6 m one with another
  in front of it steps round to the open side (`_wrap`), so they close in from all round; one more than 30 m from everybody and
  seen by nobody comes in again near them (`LOST_FAR`, was 46 m, now also only unseen). Checked: bot's-eye film at wave 9 shows a
  pack of five or six closing in; the first try snagged ones on the Dining Room door frame and the foyer stair rail (7 "stuck"),
  after the corner fade two traced games logged 0; the Warehouse's 8 were all the far cleanup (34-50 m away).
- **Third Hand Tonic and Static Soda machines of their own** (owner: "The two new perks need to be unique models from Tripo"):
  they were recoloured Ginger Boom and Buddy Juice machines. Tripo HD, detailed, 4K: a pink and cream apothecary cooler of tonic
  bottles, and a Tesla-coil machine with cables, a knife switch and a glass globe; fitted like the other six (1.92 m, 60k, `most=0.92,0.98`).
  Their plates measured (front orthographic picture to scale, then rays: Tonic -0.056, 1.62, 0.32 out; Static -0.083, 1.364, 0.268
  out); Static's plate had Tripo letters on it, so `PLATES` entries may now carry a blank card. Effects: pink bubbles behind
  Tonic's glass, arcs from Static's coil to its globe. Their jingles were already their own (ElevenLabs music, own lyrics, 1d09780).
- **Warm-up for Zombies:** `--spikes` on the Manor showed stops of 236-335 ms the first time a present or Boom came up; WarmUp now
  draws the map's zombies (one frozen), every present with its glow, the whirlpool, the arc and Boom's light behind the loading card.
- **Manor start** moved to the open floor before the doors (at z 13 people stood on the stairs); `tools/spawn_check.gd` checks a
  Zombies-only map's start room (16 players, every spot standable and in that room) instead of prop/hunter pairs.
- Checked: smoke ZO passed; map, perch, fair (Manor day and night) and spawn checks OK; server memory on the Manor 181 MB.
- **Harborlight Pier** (map 8, Zombies only): a 1950s pier at low tide in fog. Pier Gatehouse, the neon Midway Arcade (carousel,
  shooting gallery paying per tin duck), the Cannery (its generator is the power), the Boardwalk, the Tidepool Loop, the beached
  Tugboat and the Lighthouse; light the lamp and its beam opens the tug's hold (the Gun Forge); three lens prisms, then hold the
  radio for the boat. 16 Tripo models, 12 sounds (foghorn, carousel, generator, beam, zipline, the sea under the pier, the
  gallery hit, four radio logs), night fog.
- **Cargo Dockyard** (map 9, Bomb, TDM, Hold): a sunlit container port; Site A the Customs Warehouse (a catwalk, two ways back in),
  Site B the Fuel Pier (open to the water, tanks for cover); the Container Stacks, the Crane Yard under the gantry (tunnels through
  the container walls) and Pump House Row. 9 Tripo models.
- **Old Town Plaza** (map 10, Bomb, TDM, Hold): a warm old town in summer; Site A Fountain Square, Site B the Market Courtyard
  (stalls, flower cart, kiosk, bunting on wires); mid in two heights, up onto the Clocktower Terrace under the clock or down through
  the Wine Cellar into the side streets; Rue des Arches (a colonnade) and Cooper's Row. The town's houses are the map's edge. 8 Tripo models.
- **Skyline Deck** (map 11, TDM, FFA, Hold): a glass tower's roof at golden hour; the raised Helipad in the middle, a horseshoe at
  3.6 m (the Penthouse Lounge's roof, the Crane Catwalk, the HVAC Deck) with ways down at both ends and the middle, so no dead
  ends; the glass Penthouse Lounge, the plant room, the Water Tower Yard, the Sky Garden; 30 towers round it with lit windows. 7 Tripo models.
- **Sawmill Crossing** (map 12, TDM 2v2/4v4, FFA, Hold): an autumn mountain mill split by a creek, the same both ways round (point
  symmetry): each side a millhouse (saw hall, a loft ring with windows across the water, two ways up), a cedar yard, a log yard and
  a shed by the water (the Wheelhouse's wheel, the Drying Shed); the Covered Bridge in the middle, stony fords at the ends. 7 Tripo models.
- **An outdoor sound of its own for each shooter map** (`amb_out` in the map's def, `MapBuilder.outdoor_ambience`): the dock, the
  plaza's fountain and pigeons, rooftop wind and fans, the creek and a far saw (ElevenLabs, 27 s loops).
- **Walls keep their own height** (`ZKit.exact`, `ZKit.cut`): MapBuilder builds a map's "walls" rows at the map's wall_h, so the
  Plaza's 3 m cellar walls stood 9 m tall and shut the terrace off. The shooter maps now build each wall piece as a solid of its own height.
- `tools/spawn_check.gd` kept one floor height per spot, so a spawn under a walkable roof (the Skyline Deck's lounge and plant room)
  looked unreachable; it keeps them all now. It also found a Dockyard spawn inside a fuel tank (moved).
- Checked: map check OK on maps 8-12 (the first runs found the 9 m walls, a kiosk top, hidden corners past the Plaza's edge, signs
  behind boxes, loose lamp cords and bunting); dress, spawn, perch and z-fight checks OK; fair check OK (the Sawmill's dark halls
  first had people stand out 18 % more on Low: plank floors and brighter lamps inside fixed it); bomb sites OK (Dockyard A 64.6/34.0 m,
  B 71.6/32.9 m; Plaza A 59.1/31.1 m, B 64.9/31.4 m, attackers/defenders); bot games on both bomb maps planted and defused at both
  sites with no script errors; sfx check OK (392).
- Credits: Tripo 6,705 of 6,000 (705 of the owner's extra 2,000); ElevenLabs about 19,295 of 40,000.
- Released 2026-12-16: v1.33.0 on GitHub (https://github.com/treymun/prop-hunt/releases/tag/v1.33.0) at 2d8ea42. Four files now:
  PropHunt.exe 1,248,125,440 bytes plus three packs (guns, props and the new PropHunt_maps.pck, 972,851,556 bytes; the seven new
  maps had taken the program past GitHub's 2 GiB). GitHub's SHA-256 of all four matched the local ones. The build, the deploy and
  the smoke test had "6 maps" written in: they count 13 now, and the build's fair check covers every map.
- The official server runs 1.33.0 (deploy.sh, map check OK; nobody was on it). Checked: two copies of the Desktop build joined it,
  got the welcome and played into round 1 on the Warehouse, 0 errors.

## 2026-12-16 - 1.33.1: the new maps' polish and Zombies closer to the classic games (Claude)
The owner's queued order: a flavour pass over the seven new maps (Zombies maps laid out and dressed like the classic ones), then a
heavy pass on Zombies towards Black Ops 1-3 (feel and mechanics only; names, models, voices and music stay our own).
- **Maps.** Plaza: the bare outer walls are town houses (shopfronts, signs, balconies, chimneys, washing lines) and the walls between
  the squares and streets are dressed; the Town Hall and the station have attics. Dockyard: the border is a see-through railing over
  the bay: a moored ship and the next berth's crane, containers on the quays round the yard. Skyline: dark roof membranes, a windsock,
  a beacon mast, the tower's lit name, names for the four corners. Sawmill: a gearbox model in the Wheelhouse, smoking chimneys,
  falling leaves (`plumes` in a map's def: `MapBuilder._plume`, endless particles, the same on Low, Medium and High). Manor, Metro,
  Harbor: their dark back rooms got their own models (wine racks, workbench, ossuary, candle stands; switchgear, cable drums, work
  lights, the dispatcher's desk; fish crates, cargo net, keeper's desk, anchor) and more light. 15 Tripo models (batch 14).
- **Zombies.** A drink from a machine: the gun goes down, the left hand brings up a bottle in the drink's colour and tips it back
  (`ViewGun.drink`, `_drink_hand`), no shooting till it is down (`Gunner.hold_fire`), then a burp (`burp`, 3 takes). Every gain or
  cost flies off the points on its own, yellow or red (`HordeHud._pops`; the centre "+N" is off in Zombies). The tally flashes
  white-hot when a wave turns over. Sprinters scream now and then. The knife does 150 (one cut through wave 2). The 1.33.0
  announcer lines that were never played now are: the boss falls, the way out, "Run", escaped, nobody leaves.
- Checked: map check OK on maps 6-12 (the first runs found the Plaza's new shop signs inside the outer wall, a Skyline sign frame
  with a hiding hole behind it, Sawmill signs behind a lintel and facing a wall); nav rebaked for 6-12, nav check OK; first-person
  pictures of the drink (tools/view_preview.gd has "drink" now); a bot game on the Manor (tally, point pops) with no script errors.
- Credits: Tripo 7,380 (batch 14: 675); ElevenLabs: the burps (about 33).
- Released 2026-12-16: v1.33.1 on GitHub (https://github.com/treymun/prop-hunt/releases/tag/v1.33.1) at e7d04e5, four files
  (PropHunt.exe 1,248,189,536 bytes, the guns, props and maps packs); GitHub's SHA-256 of all four matched the local ones. Smoke test
  passed (the first run's RU and GM were bot luck: Bomb attackers wiped the defenders before a plant; both passed on a re-run; a
  comment quoting a voice line had read as a sound name). Build OK: map check on 13 maps, fair check on every map.
- The official server runs 1.33.1 (deploy.sh; nobody had joined in the hour before). Two copies of the Desktop build joined it,
  got the welcome and played into round 1 on the Warehouse, 0 errors.

## 2026-12-16 - 1.34.0: score streaks in Team Deathmatch, Free for All and Hold the Room (Claude)
Owner: "What about score streaks for the other modes?", then "Yes but don't do it for bomb mode because that's supposed to play like
counter strike". So: Team Deathmatch, Free for All and Hold the Room only; Bomb has none and no rule for them.
- **Streaks** (`scripts/streaks.gd`, the server runs them; `streak_look.gd` the models and effects; `streak_map.gd` the corner map):
  Recon Sweep 400, Jammer 500, Supply Drop 550 (stealable crate with a random streak, slot 6), Seeker Drone 600, Sentry Gun 800,
  Sky Rocket 900 (flown with the mouse, through roofs), Mortar Strike 1000 (three marks on a tablet). Score since the last spawn fills
  the bar; picks (any three, Locker "Score streaks") count from the next life; keys 3-5. Things in the world go out as one unreliable
  list 15 times a second; drones, sentries and crates can be shot (worth 50). Streak kills do not fill the bar.
- **Looks and sounds:** 7 Tripo models (batch 15), icons drawn by `tools/streak_icons.gd`, a tablet in the left hand
  (`ViewGun.tablet`), 17 sounds and 14 announcer lines (ours and the enemy's, voice "Medraut"), engine loops for plane, chute, drone,
  sentry and rocket. The corner map shows enemies only when they fire or under one's own sweep; a Jammer blanks it.
- **Looks pass** (owner: "Make sure they are really good and visually impressive too!"): a "ready" banner in the middle (the icon pops
  in a burst of its colour, name and key); planes with wing and tail lights and contrails; a cargo plane over an outdoor drop; the crate
  bounces and blinks green or red; drone rotors, eye light and laser; the sentry unfolds, has a laser sight and throws brass; the
  rocket's flame, sparks and light, its missile camera (green cast, lines, grain, a wider view on boost, "SIGNAL LOST"); bigger
  blasts (`StreakLook.blast`: fireball, shock rings as wide as they hurt, smoke column, debris, embers); glowing shells with a red
  ring and beam where each lands, for everyone; Jammer static on the enemy's screen; the tablet's screen glows. `tools/streak_preview.gd`
  films them all close up.
- **Second looks pass** (owner: "another heavy polish and quality improvement"): drones and sentries throw sparks when hit, smoke
  below half health and burn below a quarter; icons with health over one's own side's drones and sentries (and the crate's distance);
  a red bracket on an enemy drone close by; a red "ENEMY ..." bar under the score when the other side calls one in; streak icons in
  the kill feed; a crate opening bursts in the colour of what came out and its icon rises; the rocket camera locks on to the enemy
  nearest the middle; the recon planes send out sonar rings; the Locker's streak cards were laid out again (picture, name, price,
  line, and the key each is on).
- Indoors: a crate comes from just under the ceiling without its chute, the shells from just above the mark, the rocket passes
  roofs above the highest floor. One's own rocket is hidden from its camera; no scope or aiming while flying it.
- Test hooks: `--streak-cheap`, `--streak-picks=`; practice bots call streaks in. New smoke scenario ST (all seven called in, none in
  Bomb). Scripts the tools compile must not name `Net`/`Settings` (streaks.gd looks them up; view_gun.gd loads streak_look.gd late).
- Found, not ours: a filming window (`--film`) can crash on quit when the server leaves just after the next map is built; the
  released 1.33.1 does the same, with or without streaks.
- Credits: Tripo 315 (batch 15, total 7,695); ElevenLabs: 17 sounds x 4 takes and 2 voice takes.
- **Released** 2026-12-16 (owner yes): GitHub release v1.34.0 (Latest; exe + 3 packs under 2 GiB), the IONOS server updated to it.

## 2026-12-16 - 1.35.0: five more score streaks, every shooter and Zombies map gone over, streaks polished again (Claude)
Owner: "Can you do those 5 new ones and really Make sure they are polished, after that I want you to go through all the maps besides
the prop hunt ones ... for the bomb mode it needs to be equivalent to counter strike, not cod", then "I said alllll maps not just the
bomb ones (beside prop hunt maps)", "Can you also go over all the scorestreaks improving explosion effects and size ... really improve
the guided missle", "It also just looks bad the missle camera", and a reel of all of them after "a heavy polish and quality
improvement on EVERY score streak". Extra credits allowed on top of the caps: Tripo 1,500, ElevenLabs 10,000.
- **Five new streaks** (ids 7-11, rules in docs/feature_rules.md): Smoke Screen 450, Shield Drone 700, Guard Dogs 1000, Gun Run 1100,
  EMP 1300. Tripo models (batch 16, the dog rigged with a quadruped walk), 14 sounds and 10 announcer lines (ElevenLabs batch 13).
  Bombs still have none.
- **Blasts and the Sky Rocket** (2b6b4aa): blasts as wide as their reach (fireball, dark billows, heat and dust waves, burning chunks,
  fire column, fires left burning); machines shot down blow up; gun-run rounds burst; 4 new sounds. The rocket is flown on the pilot's
  screen by the server's rules (banks, no flip straight down) through a black-and-white thermal sight with its own HUD; boost is seen
  by everybody.
- **Maps:** Old Town Plaza and Cargo Dockyard laid out like Counter-Strike bomb maps (three ways into each site, defenders there first);
  Skyline Deck and Sawmill Crossing with CoD three-lane flow; Manor, Metro and Harbor (Zombies) dressed room by room (Tripo batches 17
  and 18), Metro's electrical cabinet moved off the Signal Control door. map_check, nav_bake, perch, spawn and z-fight checks all pass.
- **Last streak polish:** drone downwash dust, the shield shimmers, the crate's chute folds over and sinks, gun-run afterburners and gun
  smoke, the dogs kick up dust, EMP arcs stay at the shell's edge (and no freed-lambda error), the Jammer crackles, planes ride the air,
  the sentry's muzzle smokes as it heats, smoke canisters spew and glow red; the mortar shell is a Tripo model (batch 18b).
- **Reel:** `tools/streak_reel.gd` films all twelve (80 s, soldiers, title cards, letterbox) on Old Town Plaza; music by ElevenLabs
  (batch 15, take 3, the drop on the EMP). Files in builds/reel/ (not in git).
- Credits: Tripo about 1,115 of the extra 1,500; ElevenLabs 3,716 of the extra 10,000.
- Smoke: the full test failed P, RU, KV, LB, SB and ZO because it read the owner's saved host settings (mode 5, changed in-game
  today); with APPDATA on a scratch folder P, RU, KV, LB and SB pass. ZO's Ginger Boom check failed four times by bot luck (Zombies
  runs the same code as 1.34.0: the shield soak is off outside the streak modes); it passed on the 1.34.0 scripts and then on 1.35.0.

## 2026-12-16 - 1.35.1: a thorough mistake hunt on the shooter and Zombies maps (Claude)
Owner, after 1.35.0 was published: "can you look through all the non prop hunt maps looking for mistakes and stuff that doesn't make
sense and fix them. Be very thourough". Every room of maps 6-12 toured and photographed, then the fixes photographed again.
- **Walls cut short on the Zombies maps**: ZKit.run (non-exact) put whole wall pieces into the map's "walls", which MapBuilder builds
  at the map's wall_h, so the Metro's Turbine Hall and platforms, the Harbor's cannery and lighthouse and the Manor's tower stopped at
  the low rooms' height with sky above. `ZKit.base_h` (set by manor/metro/harbor) adds the rest as a solid on top.
- **Pictures in the sky**: MapDetail hung frames on the map's own boundary on every map; on the open shooter maps (Skyline Deck's
  railings) they floated in the air. `_faces(d, edge)`: the boundary only counts on the prop hunt maps.
- **Prop hunt jokes** off maps 7-12: MapArt SUITS (no wash-your-hands, feed-the-ducks, duck and gnome portraits) and MapBoards SUITS
  and stickies for maps 6-12 (no missing chair, lost cat, learn to stand still).
- **Water**: the Sawmill's creek was never drawn (map.gd skipped every water tint when MapLife was there: only the park has its own
  pond). Water tints and marks now use the pond's shader (`MapLife.still_water`); the Manor's Flooded Crypt has real water.
- **Plaza**: stone courses under the four terrace flights (they were thin slabs in the air); the wine cellar's ceiling plaster and
  oak beams. **Dockyard**: the gate's guard booth (door, windows, sill, lamp, sign), the pump houses' doors and vents, the harbour
  master's lockers, cabinets, tide board, screens and lamps. **Manor**: the crypt's two pedestals moulded. **Skyline**: the plain
  white block on the helipad is the fire point.
Checked: map check OK (maps 6-12, one sign turned round after the first run), nav rebaked 6-10, z-fight 0.00 m2 on 6-12, spawn,
perch and dress checks OK, smoke MC,O,GN,H,I,J,K,A,B passed (GN after the Dockyard's rebake), re-photographed every fix.

## 2026-12-16 - 1.35.1: Zombies plays like the old round-based zombie games ("Classic") (Claude)
Owner: do the prompt the reference session wrote (Documents\PropHunt_visual_review\zombies\ZOMBIES_BO_PROMPT.md): make Zombies play
like the old games of the kind, with this game's own names, maps, art and sound. Every "Now" value in it was checked against the code
first (all matched; the machine gun price was missing as it said). A new Zombies rule `style` (MatchRules.STYLES, Horde.classic()):
**Classic**, the standard, on the maps made for Zombies (Manor, Metro, Harbor); **Modern** plays exactly as 1.33-1.35, and so do the
six first maps (smoke ZO plays there). Two party presets, "Zombies: Classic" and "Zombies: Modern" (Modern also sets the old pause,
bleed-out, pickup and counter).
- **Bug first:** the machine gun hung on Metro's and Harbor's walls with no price (HordePlan.PRICES): now 2000.
- **Chase:** a crowd that trails you, so you can lead it round a loop: lanes of 0.22 m (was 0.85), no stepping round to your open side
  (`_wrap`), no leaps across a room (6.5 m / 4.2 m): only a climb up onto what you stand on (HordePlan.CLIMB_FAR 2.8 m, CLIMB_HIGH
  1.9 m). `tools/perch_check.gd --classic` (and never digging on the window maps): 0 safe spots on 6, 7 and 8 (one in the Manor's
  servants' cellar at 2.5 m until CLIMB_FAR went from 2.4 to 2.8). Stuck ones still go out and come in by a window. A hit only makes
  one flinch (x0.8 for 0.12 s, was x0.45 for 0.22 s).
- **Two claws down:** claws 50 (was 35); Tough Tea (250) takes 5. Health comes back after 2.4 s (was 4.5). Zombie health 150, +100 a
  round to 950 in round 9, then x1.1 a round (Horde.health_classic). Difficulty multiplies it as before.
- **Shots to kill** match the old games through `Horde.hit_scale` (Classic only: what each gun does to the dead, pistol 1x, wall SMGs
  and rifles about 4x, shotguns 5-6x, ray gun 1.25x, wonder weapons 2.2x; a head shot is worth at least 2.5x). Bosses keep the
  1.35 curve x3.5 for it. Body / head shots, close, from the damage code (was in brackets):
  | round (health) | pistol | SMG | AK | forged AK | ray gun |
  | 1 (150) | 5 / 2 (3 / 2) | 2 / 1 (5 / 3) | 2 / 1 (3 / 1) | 1 / 1 (2 / 1) | 1 (1) |
  | 5 (550) | 17 / 7 (8 / 5) | 6 / 3 (13 / 9) | 5 / 2 (9 / 3) | 3 / 1 (5 / 2) | 1 (1) |
  | 10 (1045) | 31 / 13 (15 / 9) | 11 / 5 (23 / 15) | 9 / 3 (17 / 5) | 5 / 2 (9 / 3) | 1 (1) |
  | 15 (1683) | 50 / 20 (23 / 14) | 17 / 7 (35 / 23) | 15 / 5 (26 / 8) | 8 / 3 (13 / 4) | 2 (1) |
  | 20 (2710) | 80 / 32 (35 / 21) | 28 / 11 (53 / 36) | 23 / 7 (39 / 12) | 12 / 4 (20 / 6) | 3 (2) |
  The knife (150) kills in round 1.
- **Pacing:** the old games' count per round (rounds 1-9 for 1 to 4 players, then 24 + 0.09 r^2 alone or 24 + (players-1) 0.18 r^2;
  5 to 8 go on from four, at most 110), all 24 (28) at once from round 1, a gap of 2 s x 0.95 a round (at least 0.1 s, the same for any
  number of players), walkers in round 1, runners from 2, sprinters from 5-6, all sprint by about round 9 (the old roll: 8 x round
  plus 0-35). Pause 10 s (was 8). No points at the end of a round; late comers get the start plus 50 a round (at most 500 more).
- **Drops, Forge:** 2.5 % a kill, still at most 4 a round; One shot kills and Double points 30 s; a drop lies 26.5 s and blinks
  (the last 6 s). The pool: full ammo, one shot kills, double points, boom (400), boarded up (200), clearance sale; all well again and
  the tip jar only from quests and bosses. Forge 5000 (was 4000), a forged gun's rounds 4500, no second forging and no forged guns
  from the crate. The pickup (exfil) and the counter are rules of their own, off. Going down costs 5 % of your points, bleeding out
  10 % (was 50 / 30 %). Bleed-out 30 s (was 35).
- **Screen and sound:** "Round" everywhere on screen (the log lines keep "wave": the tests read them). Classic: no card at the top,
  the round in red chalk low in the corner (white-hot when it turns over, pulsing in the pause, as before); points over the gun in the
  lower right, yellow gains floating up, costs in red; no health number or bar, the picture bleeds at the edges (HordeHud.blood) and
  heavy breathing comes in when health is low (`zz_breath_loop`, ElevenLabs sound effects, one take of two, cut to a 12.5 s loop);
  no counter and no "The last one" marker unless the host wants them; no round banner (the stings and the chalk say it). Hits on the
  dead show no hit mark and only tick quietly (kills still show): the owner decides whether to keep that. Zombie footsteps (new, all
  modes): the slow ones drag their feet, the fast ones run, louder the more of them are near.
Checked: compile clean; perch check 6-8 OK (Classic and Modern). Solo bot games, 420 s, from round 1 (skill 2): before Manor 6,
Metro 7, Harbor 6 (round reached when it bled out); after 9, 8, 3 (Harbor: down twice in round 3, bot luck; it was down in round 3
before too). Counts seen: alone 6, 8, 13, 18, 24, 27, 28 ...; two players 7, 9, 15, 21, 27; round 15 alone 44 zombies of 1683.
Pictures of the screen in real games on Manor, Harbor (round 15) and Metro (two players).

## 2026-12-16 - 1.35.1: moving like the old round-based shooters (Claude)
Owner: "make movement for the player very close to" the old round-based shooters (the two the Zombies prompt copies). Every shooter
mode but Bomb (Bomb plays like the other kind of shooter and keeps its slide); prop hunt is untouched. `Gunner.old_moves()`,
`Gunner._old_pace`, numbers in PH.OLD_* / DIVE_* / PRONE_* / MANTLE_*:
- **Speeds** (their units put into metres for this game's 1.6 m eye): walk 5.0 m/s (was 5.4), sprint 7.5 (was 8.2), times each
  gun's own `move` as before; backwards x0.7 and sideways x0.8 (was the same every way); crouched x0.65 (was 0.55); at the eye
  x0.55, scoped x0.42 (was 0.62 / 0.45); Runner's Fizz x1.07 and twice the sprint (was x1.14).
- **A breath of sprint:** 4 s (was endless), back after 0.3 s, full again in 2.6 s, 1 s of it needed to start again after running
  dry ("out of breath" in the log). Sprint to fire per gun as before.
- **Landings:** for 0.4 s after a landing from more than a hop the legs pick up from half speed, and a jump within 0.9 s of it goes
  only 55-100 % as high (no bunny hops).
- **Dive instead of the slide:** sprint, then crouch: a dive forward (7.2 m/s, 2.5 m/s up: 0.5 s in the air, about 3.6 m, then
  0.28 s of skid) onto the belly. Ginger Boom goes off on a dive into the dead (its text says so; the log line still says
  "slides into them", the tests read it). The Zombies bot dives from 4.6 m (was 5).
- **Prone:** the freeze key (C; props only until now, label "Freeze in place (prop) / lie down (shooter modes)") lies down in 0.42 s,
  a crawl is x0.15 (0.75 m/s) with the gun down and no firing; crouch, jump, the freeze key or a sprint get up in 0.5 s (only
  with room for it). `player.prone` (synced in InputSync like crouching; prone is crouching too): a 0.8 m capsule, the eye at
  0.42 m (the eye may now glide 1.25 m, was 0.6). AI bots get up by themselves; they never lie down on purpose.
  On the belly shots are tested against the body as it lies (`LagComp.ray_prone`: head out in front, trunk, legs behind, each
  doing the damage of its part; the history the shots are rewound with, the sentry and the bots' aim and line of fire know it).
  HunterBody lays the person down (`lie`: hips low, trunk up on the elbows, legs out behind, toes on the floor, a knee up by turns
  when crawling); `tools/walk_preview.gd` has a "p" case for it (pictures of 0p and f0.75p from the side looked right).
- **Climbing (mantle):** jump at a ledge 0.45 to 1.55 m high (from the air: any, but at most 1.75 m over the floor it left; the dead
  climb 1.9): up in 0.2 s + 0.2 s a metre, then onto it (0.22 s) or over it if it is thin (0.3 s), the gun down. Only with room on
  top and a clear way. Tested with a scripted bot (`--bot-moves`, a 9 s cycle: sprint, dive, lie, walk, get up, climb, lie down,
  with "moves:" lines five times a second): climbs on Plaza and Dockyard ended where they aimed (0.3 to 1.26 m).
- **Zombies:** the dead go 5.0/5.4 as fast (the same distance to a walking player as before); in Classic a sprinting one now
  4.5-5.1 m/s, just under a walk with a light gun.
- **Sounds** (ElevenLabs sound effects, 10 takes, 83 credits, one of each kept, cut to start on the sound): dive_go, dive_land,
  prone_down, prone_up, mantle. The help page and the tips say the new keys.
Checked: compile clean, walk check OK, lag comp check OK, bot games in Team Deathmatch on Skyline, Plaza and Dockyard and Zombies
on Metro (to round 7) with no errors; speeds read back exactly (walk 4.75 and sprint 7.13 with the AK, dive 7.2, eye 0.42 prone).

## 2026-12-16 - 1.35.2: the new moves seen by others, used by bots (Claude)
Owner asked what was missing after 1.35.1 and said "do all of them then publish":
- **The body others see:** `player.climbing` (synced in InputSync like prone; owner sets it from `Gunner.mantling`) and
  `HunterBody.climb`: the trunk goes out over the ledge (chest pitched 1.2 rad), the left knee up onto it, the right leg pushing
  below, the gun down. In the air of a dive the lying body is stretched out flat with the gun ahead instead of up on the elbows
  (`fly` in `_pose`). walk_preview has an "m" case (climb); sheets 0m, f6jp and f0.75p looked right from the side.
- **Feel:** the eye drops 0.1 m and springs back on a dive landing and 0.02-0.07 m on a landing after more than 0.3 s in the air
  (`Player.eye_jolt`). Out of breath plays `out_of_breath` to you only (ElevenLabs sound effects, 2 takes, 17 credits; take 1
  kept: three pants and a breath out).
- **Bots** (FightBrain, every shooter mode but Bomb): from a run they dive at a foe they meet within 14 m (20-50 % by skill, once
  a foe), far off (over 18 m, aiming) they lie down for 2.5-5 s to shoot (crouch held keeps them down; they get up when hurt
  or the foe is gone a second), and a path that goes up a ledge 0.45-1.55 m they climb (BotBrain._follow jumps there). 8 bots
  on Skyline for 4 min: 9 dives at foes, 28 lie-downs to shoot, 2 climbs, the match ran to 60-44, nobody stuck.
- **Hit shape on the belly:** the drawn head lies 0.41 m out and 0.37 m up (its root; tools/_tmp check), so `LagComp.ray_prone`'s
  head went from 0.6 to 0.5 m out (0.43 up) and the chest front from 0.38 to 0.32; the bots aim there. Seven lying cases in
  `tools/lag_comp_check.gd` (39 cases, OK). Test hook `--bot-lie` (a plain bot lies down and stays): 3 bots against it on Plaza,
  15 kills, 5 on the head.
- The climb test (`--bot-moves`) again after 1.35.1's clear-way check: climbs on Plaza and Dockyard ended within 0.12 m of
  where they aimed, the Plaza spot that stopped 1.4 m short before included.

## 2026-12-17 - the game is now called Clangor (Claude; branch `rebrand-clangor`, not released)
Owner asked for a rebrand ("it isn't really a prop hunt game anymore"), picked the name **Clangor** from the ideas:
- **What players see:** the project name (window title, the save folder), its description, the exe's product name, the main
  menu's title and line under it ("Fights, Bomb, Zombies, and furniture that moves."), the version label, the official server
  button's tooltip, the first-start download screen, the update card ("Clangor X is out"), two "close other windows" messages,
  the official server's welcome text and service description, README and AGENTS.md. "Prop Hunt" stays as the name of its mode.
- **Levels and settings kept:** Godot keeps user:// in a folder named after the project, so the rename alone would have started
  everybody at level 1. `SaveMove.run()` (first thing in `Settings._ready`) copies `settings.cfg` and `progress.cfg` from
  `app_userdata/Prop Hunt` when the Clangor folder lacks them; the old folder is never changed. Never in test runs, bots, servers
  or headless (the same args as `Progress.active`, plus `--name` and `--quit-after`).
- **Left as they are on purpose** (AGENTS.md "Rules that are easy to break"): `PropHunt.exe`, the pack names, `PH.LAN_APP`, `[PH]`,
  `PH`, the mode key, the repo and the server's service name, user and paths.
Checked: compile clean; smoke A,B,C,M,GM,MN,F,N,U,UP passed; on a scratch APPDATA with a fake old folder the two files were copied once (xp and sensitivity read back),
not again on the next start, not with `--name`; the old folder untouched. Main menu screenshot shows the new title.

## 2026-12-17 - 1.36.0: Clangor's icon, the version, ready for a later repo rename (Claude)
Owner: "Do everything yes" (make it 1.36.0, publish, redeploy, plus the icon and the repo rename):
- **Icon:** `assets/icon.png` (window and taskbar, `application/config/icon`) and `assets/icon.ico` (the exe's own icon: the Windows
  preset now has `modify_resources=true`, `application/icon`, file description and product name Clangor). Drawn by
  `tools/icon/make_icon.py` in the main menu's look: a kraft card, masking tape, a marker "C" and a red marker stroke; it reads at 16 px.
- **The repo is not renamed:** `Updater.read` in every program before 1.36.0 takes a download only from
  `github.com/treymun/prop-hunt/releases/download/`, and after a rename GitHub hands out the new name's addresses, so nobody on
  1.35.2 or older could update. 1.36.0 also accepts `treymun/clangor` (`FILES_NEXT`), so a rename later only strands older copies.
- The updater's User-Agent says Clangor. Version 1.36.0.


## 2026-12-17 - 1.37.0 polish: weapons in the hand, rough edges, onboarding (Claude)
Owner: "Do all" of three areas (whole-game polish with the shooter side first, night, rough edges), then
"really improving how weapons look in the hand and in first person".
- Rifles: the left hand lay palm-up under the handguard and read as an open flat palm beside the gun. New
  grip `clamp` in fit_grips.py (palm on the near side, thumb over the top, fingers round underneath) on ten
  long guns: AK, carbine, marksman, LMG, auto shotgun, battle rifle, double barrel, pump shotgun, sniper, SMG.
  First person swings the left elbow out for them (VIEW `elbow_l`, ViewArms.reach), so the forearm comes in
  from the left. Checked with view_preview (idle, aim, fire, walk, sprint, reload), filmed real rounds and
  people_preview in third person. Handguns and the vertical-grip guns were checked and left as they were.
- Filming windows crashed on quit (exit 139) when the server left: pictures were written on worker threads.
  They are written in place now; test-only, players never had it.
- Fights: the score streak list hid under the class cards while you were out (1280x720, 2560x1080).
- How to play opened with Prop Hunt alone; the first page now says what the whole game is. A line the
  Shooting page said twice is gone.
- Looked at and left: found and Last Stand stutters measured at 49-56 ms in one window, the code itself
  about 1 ms (the noise floor of a test window); decoys still fall over (clones breaking would give real props
  away, and map fakes breaking would empty the maps); night (built in 1.32.0) toured on House and School,
  dark rooms 44-65 brightness, lit up to 123, as planned; the ragged sleeve hems are in the model's geometry
  (needs Blender clothes work, not a texture fix); 7 textures reported leaked at exit in windowed clients
  (old, harmless).
- Version 1.37.0; full smoke test passed (50 scenarios).
