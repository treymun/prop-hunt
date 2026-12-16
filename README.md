# Prop Hunt

A multiplayer game made with Godot 4.7, for a group of friends or on your own with bots. Six ways to play on thirteen maps:

- **Prop Hunt** - props disguise themselves as objects on the map; hunters have a few minutes to find and shoot them.
  Shooting a real, innocent object hurts the hunter.
- **Team Deathmatch** - Red against Blue, first team to the kill limit. Pick a class: Assault, Rusher, Heavy, Recon or Medic.
- **Free for All** - everyone for themselves.
- **Hold the Room** - one room counts at a time. Keep the others out of it; after 45 seconds it is another room's turn.
- **Bomb** - one life a round. One side plants the bomb at A or B, the other stops them or makes it safe. Earn money and buy your guns and armor.
- **Zombies** - you and your friends against wave after wave (best with one to four). Earn points, buy guns, open ways, drink something strange.

**Maps:** each mode has maps made for it. Prop Hunt plays on Warehouse Block, Office, House, Supermarket, Playground and School; since 1.33.0: **Blackhollow Manor**, **Station 9 Metro** and **Harborlight Pier** for Zombies; **Cargo Dockyard** and **Old Town Plaza** for
Bomb, Team Deathmatch and Hold the Room; **Skyline Deck** and **Sawmill Crossing** for Team Deathmatch, Free for All and Hold the Room.

The host picks the mode under **Esc > Match** (or types `/mode zombies`). **Practice vs bots** asks what you want to play.

**Make your own rules:** every mode has its own settings on that page: health, speed, healing, guns, ammo, only headshots, friendly fire, how long and how far to play, the bomb's times,
how many zombies and how strong, and more. Changed ones turn red, one button brings the standard rules back. In the chat: `/rules` shows them, `/rule health 150` changes one.

## Playing with friends
1. One person hosts: open the game, type a name, click **Host game**.
2. Friends on the same network see the game under **Games on your network** on the main menu (the host's
   name, map, players and phase) and can click **Join** - no IP needed. It refreshes live and entries
   disappear a few seconds after a host stops. If the list is empty, type the address and click
   **Join game** (the menu remembers the last address you used).
   - Same house / LAN: the host's local IP (run `ipconfig`, look for IPv4, e.g. `192.168.1.20`).
   - Over the internet: see [Playing over the internet](#playing-over-the-internet) below.
   - LAN discovery uses UDP port **24566** (the game itself uses **24565**). Allow the game through the
     Windows firewall on the host PC if the list stays empty.
3. When everyone is in, press **Enter**: it says you are ready, and the round starts as soon as everybody is.
   The host presses it twice to start at once. The **How to play** button on the main menu (and in the **Esc** menu) shows the rules and every control, with your own keys.
4. The host picks the map (Warehouse Block, Office, the two-storey House, the Supermarket, the
   Playground park or the School), hiding/hunting time, match length, team split, night mode, rain or
   snow weather, and low gravity in the **Esc** menu.

**Dedicated server** (a spare PC runs the game without playing):
`PropHunt.exe --headless -- --dedicated` - it broadcasts the same LAN beacon, so players on the network
see it in the list. Everybody presses Enter when they are ready.
On a dedicated server (the Official server too) the **first player in runs the match**: they get the Match tab in
the Esc menu and can start rounds. When they leave, whoever has been there longest takes over. When everybody has
left, the server goes back to its own settings.
Chat commands for the host or that player: `/start`, `/mode tdm|ffa|room|bomb|zombies|prophunt`, `/map 2`, `/hide 45`, `/hunt 240`, `/ratio 4`, `/rounds 6`,
`/infection on|off`, `/foundjoin on|off`, `/laststand on|off`, `/night on|off`, `/weather off|rain|snow`.

**New versions:** everybody needs the same one. Since 1.28.0 the main menu tells you when a new version is out: press **Update now**, and
the game downloads it, checks it and restarts. Your name, settings and levels stay. (Older versions: download it once by hand.)

## Playing over the internet
The host's PC must be reachable by the other players. There are two ways to do it.

**Port forwarding (direct connection)**
1. Pick the port in the main menu (the default is **24565**) and click **Host game**. The game uses **UDP**,
   not TCP; forward UDP if the router asks.
2. On the host's router, forward that UDP port to the host PC's LAN IP (e.g. `192.168.1.20`).
3. Allow the game through the Windows firewall when the prompt appears, or add an inbound UDP rule.
4. Find the host's public IP (search "what is my IP") and send it to the friends.
5. Everyone on the same router uses the LAN IP instead of the public one.

**Virtual LAN (no router changes)**
Install a free virtual LAN on every PC, join the same network and use the host's VPN address. This also
works when the ISP uses CGNAT, where port forwarding cannot work.
- **Tailscale**: sign in on both PCs; the host's `100.x.y.z` address works directly.
- **ZeroTier**: create a network, join it on both PCs, use the managed address.
- **Radmin VPN**: create/join a network and use the host's Radmin IP.

A dedicated server works the same way: start it with `--dedicated`, share the address (and `--port=N` if
you changed it), and players press **Enter** when they are ready. If the host leaves,
the clients go back to the main menu with a "Lost connection" message.

## Controls
| | |
|---|---|
| WASD / Space / Shift | move / jump / sprint |
| Mouse | look (click the window to capture the mouse) |
| Left click (hold) | shoot - hunters have an automatic AK-47 |
| 1 / 2 | hunter: switch AK-47 / shotgun - round over: vote for the next map |
| 1-4 | hunter, while the props hide: pick your extra tool |
| 3-6 | round over: vote for that map (up to six maps) |
| Right click (hold) | raise the gun and aim - with the sniper rifle: look through the scope - as a prop: careful mode |
| Q | hunter scanner - nearby real props glow faintly through walls (2 per round) |
| G | throw a grenade (hunters, 1 per round) |
| Ctrl | hunter: crouch - slower, quieter and a smaller target |
| L | night: toggle the hunter flashlight |
| Shift (scoped) | steady the scoped aim for up to 3 s |
| E | become the object you're looking at (props) - dots mark what you can become, the outlined one is what you get |
| Mouse wheel | props: go through the things near the crosshair |
| F | props: drop a frozen decoy copy of your disguise (once per round) - hunters: use your whistle or stick a motion sensor |
| R | props: lock / unlock rotation - hunters: reload the AK-47 (with a full magazine: have a look at your gun) |
| T | taunt - plays a sound everyone hears, +1 point (props) |
| X | props: throw your voice - a small taunt comes from the spot you look at (2 per round) |
| B (hold) | talk - players near you hear you |
| G / E | when you're out as a prop: make lamps flicker / rattle what you look at |
| C | props: freeze in place - no moving, jumping or turning until you press C again (hold mode in Esc > Controls) |
| U | unstuck - move to the nearest free spot |
| Tab | scoreboard |
| Y | chat |
| F2 / F3 | vote yes / no when somebody started a vote to kick |
| Click / Right click | when you're out: watch next / previous player |
| V | when you're out: toggle follow-cam / free-cam (WASD/Space/Ctrl fly, hold Shift: 3x faster) |
| Enter | in the lobby and after a round: ready for the next one (again: not yet) - the host, or who runs the match: press twice to start at once |
| Esc | the game menu: **Back to main menu**, **Quit to desktop**, change keys and the settings (Controls, Video, Audio, HUD, and Match for the host) |
| F10 | leave to menu |

### In the shooter modes and Zombies
| | |
|---|---|
| Left / right click | shoot / aim |
| 1-5 | before a fight and while you are out: your class for the next life (press again for its other gun) - in the fight: 1 / 2 your guns |
| Z | Bomb: the buy menu, at the start of a round near where you start |
| Q / mouse wheel | the other gun |
| R | reload |
| F | hit with the gun - from behind one blow is enough |
| G | grenade |
| Ctrl | crouch - while you run: slide |
| E | plant the bomb or make it safe, buy, open a way, help somebody up (hold) |
| Tab | scores |

## The shooter modes
- Everybody has 100 health. It comes back when nobody has hit you for a few seconds. Heads count more, legs less.
- You come back after 3.5 seconds, out of sight of the others, and cannot be hurt for a moment or until you shoot. In **Bomb** you have one life a round.
- Standing still, crouching, aiming and short bursts make your shots go where you point.
- **Classes** (Team Deathmatch, Free for All, Hold the Room): **Assault** (AK-47 or carbine, an extra grenade and ammo), **Rusher** (SMG or shotguns, quicker legs
  and aim), **Heavy** (machine gun, more health), **Recon** (sniper or marksman rifle, steady aim), **Medic** (carbine or SMG, heals fast and heals friends near).
  Make three classes of your own in the **Locker**: a name, any main gun, a sidearm and one class's knack. Keys 6, 7 and 8 pick them.
  The host can also let everybody pick any gun under Esc > Match.
- **Bomb:** first side to six rounds wins; after five rounds the sides swap. Whoever carries the bomb drops it when they go down. Once it is planted, its fuse burns 40 seconds.
  Everybody starts with $800 and a pistol. Kills, plants, defuses and every round pay (more after a loss in a row); spend it with **Z** in the first seconds of a
  round: guns, a vest and helmet, grenades, a defuse kit. Live through a round and you keep what you carry; the money starts again when the sides swap.

## Zombies
- You start with a pistol and 500 points. Every hit and every kill pays, heads and blows with the gun most of all.
- **Boards** block the ways to other rooms. Pay once and everybody can go through.
- **Guns** hang on the walls (800 to 1600 points); at the same place you buy rounds for half of that (more once the gun is improved). The **crate** (950) gives you any gun, sometimes a
  better one. The **Gun Forge** (4000) takes the gun in your hands, hammers it and gives it back twice as strong, with a new name and a moving, glowing skin
  of its own on every map: come back for it within 15 s.
- **Drinks**, each from its own singing machine, four at once at most, until you go down: **Tough Tea** (2500: two and a half times the health), **Quick Cola** (3000: reload
  twice as fast), **Double Shot** (2000: every shot is two, and they come a third faster), **Runner's Fizz** (2000: faster legs), **Buddy Juice** (1500: quicker revives and
  healing; alone it costs 500 and gets you up again, three times at most), **Ginger Boom** (2000: your own blasts do nothing to you, and a slide into the dead goes off).
- **Green presents** that the dead leave behind: full ammo, one shot kills, double points, boom, all well again. Run through them.
- Down? You can still shoot with the pistol. A friend holds E next to you to get you up. After 35 seconds you are out until the wave is beaten.
- Watch out for the runners, for the nurse whose scream drives the others wild, and for what comes every fifth wave.

## Rules (Prop Hunt)
- About 1 in 3 players are hunters (at least 1).
- Hunters can sprint for about 5 seconds before stamina runs out; it refills after a short pause. Heavy
  props also sprint slower than small ones.
- A hunter who hits a prop sees its remaining health above it for 2 seconds.
- 30 s hiding phase: hunters are blindfolded and frozen. Then 3 minutes of hunting. The clock beeps
  at 1:00 and 0:30 left and every second for the last 10 s, turning red.
- Hunters win if every prop is found; props win if the time runs out or all hunters die.
- **Last Stand:** when only one prop is left, it gets a sniper rifle (5 rounds, one shot downs a
  hunter, hold right click to look through the scope; from the hip it mostly misses) and can fight back. First comes a head
  start: for 5 s (7 with two hunters, 9 with more) nobody can shoot or be hurt while the sniper runs to a good spot. Then the
  duel has 60 to 90 s. If the sniper does not shoot for 20 s, the radio tells the hunters which room they are in. A scope that
  points at you glints. In small games that start with
  a single prop, it is armed when 30 s are left. Through the scope the view
  sways gently; hold Shift to steady it for up to 3 s. The HUD shows the rounds left. Every shot
  reveals the sniper's position to the hunters for 2 s (a red "SNIPER!" tag), so make them count.
  Found props watch the duel through the sniper's own eyes (V changes the camera); a hunter who is hit sees a short film
  of the shot.
  A tense synth loop plays for everyone during the Last Stand and stops when the round ends; the
  round recap credits how many hunters the sniper took out. If it takes out every hunter, the props win.
  The host can turn Last Stand off for a more classic round in the Esc menu or with `/laststand off`.
- **Infection** (Esc > Match): every prop that is found turns into a hunter in a green shirt. The last survivor gets the
  sniper rifle.
- **Ghosts:** a found prop can haunt the rest of the round. If a hunter shoots a fake prop because of a ghost or a thrown
  voice, whoever did it gets a point.
- **Voice chat:** hold B. Voices come from where the player stands and fade with distance; walls muffle them. In the
  lobby everybody hears everybody. A hiding prop that a hunter can hear scores like a small taunt. Esc > Audio has
  the volume and a microphone test, or turns it off.
- **Play of the round:** after each round everybody sees a short film of its best moment.
- **Levels:** every round gives experience, and the bar at the bottom shows it coming in. Fifty levels in six ranks (Rookie, Veteran, Elite,
  Master, Legend, Mythic), each with its emblem. New levels unlock hats (18, some of them glow or burn), moving gun paints and taunts, worn from the **Locker** (main
  menu or Esc). They change looks and sounds only, and hunters never see a hiding prop's hat.
- The host can turn on **Night** (Esc menu or `/night on`) on any map: the sky goes dark, the map lamps
  glow and extra lamp posts light the paths, and every hunter carries a flashlight. The flashlight
  battery drains while the beam is on and recharges while it is off; when it runs out the light stays
  dark until it has recharged a little. Press **L** to switch it off and save power. A night switch made
  during a round applies when everyone is back in the lobby.
- The host can also pick **Rain** or **Snow** weather on any map (Esc menu, `/weather rain`, or the
  `--weather=rain|snow` server flag). Rain streaks (with a quiet rain loop) or snowflakes fall around
  each player's camera, the sky closes over, the ground gets wet with puddles or white with snow, and it stays
  dry indoors. Weather changes apply immediately, even mid-round.
- Props that stay quiet for about 45 s taunt automatically, one after the other. Ten seconds before that a fuse burns at the bottom of that
  prop's screen: a taunt of your own puts it out and pays points. In the last minute quiet props are heard every 30 s. Hunters see a "?" where
  taunts come from, and an arrow at the edge of the screen for one close by.
- **Careful mode:** hold the aim key as a prop for a closer look at yourself. You creep, and the mouse wheel turns you in small steps that line
  up with the walls, also while you are frozen.
- Each prop can drop one frozen copy of its disguise per round (F). It is a fake prop: shooting it
  costs the hunter health like any other decoy, and it vanishes at the end of the round.
- A prop that survives a hit gets a 1 s speed burst (1.6x) to escape, at most once every 10 s. If you were frozen, the first step breaks you out and starts it.
- When you're out, your chat goes only to other spectators and is tagged `[DEAD]`; the living can't see it.
- A found prop gets a 2.5 s kill cam: it watches itself break apart, then sees who found it. When the round
  ends, the camera visits the best hiding place first, then the others, while everyone votes.
- While spectating, you see hunters' names and props' disguise names above the players.
- After each round, vote for the next map with 1-6 during the round-over screen (one key per map, most
  votes wins, ties are random). The host can still force a map with `/map` or the Esc menu.
- A match is 6 rounds by default (host setting in the Esc menu or `/rounds N`). After the last round,
  a summary shows the MVP, most taunts/finds, longest survivor, most fake props shot and final scores;
  scores then reset for the next match.
- Hunters have 2 scanner pings per round: press Q to make real props within 12 m glow faintly through
  walls for 1.5 s. Only the hunter who scanned sees the glow; fake props never light up.
- Hunters get 1 grenade per round (G): it bounces off walls, furniture and people, explodes after 2 s and damages props
  within 4 m with falloff. If it only catches fake props, the thrower takes a small self-damage penalty.
- Hunters can swap to a shotgun (2, back to the AK with 1): 8 pellets in a spread, 35 m range, slower
  fire. It is deadly up close; the spread makes it weaker at distance (each pellet does its own damage).
- The AK-47 magazine holds 30 rounds; press R to reload (1.8 s, watch the mag drop and go back in).
- Props get more health as bigger objects (a paint bucket ~52, a crate 100, a couch ~112).
  Hunters heal a little on every bullet that hits a real prop, and lose 3 health for every bullet that
  hits a fake object - so don't just spray everything. Hits on a real prop leave a brief dust puff,
  so hunter teammates can spot the action. A fake prop a hunter shoots gets a cyan X for the hunter team,
  so nobody wastes bullets on it twice.
- Points: find a prop +3, hunters win +2 each, survive as a prop +3, taunt +1. Everyone takes a turn as hunter, and the number of
  rounds is moved to the nearest one where everybody hunts equally often.
- **Points for daring:** a hiding prop gets +1 for every minute it stays hidden, for a hunter who looks it over and walks away, and for
  moving to a new hiding place. Now and then it gets a side job (+2), such as fetching a price tag. These points
  show up when the prop is found or the round ends, so the scoreboard never gives anybody away.
- **Hunter tools:** while the props hide, each hunter picks one extra: a second grenade, a vest (+40 health), a whistle the nearest
  prop has to answer (twice), or two motion sensors that beep when a prop moves near them.
- **One hunter only:** in small games a lone hunter who goes down comes back once.
- Shots hit what they look like they hit: a bullet between the legs of a chair flies on. Light fake props fall over when
  they are shot or blown up, and stand up again for the next round. Heavy disguises start, stop and jump more slowly.
- **Trouble?** Esc > Players: mute somebody or start a vote to kick them (the host can remove them at once). Whoever walks
  away from the keyboard sits out until they are back.

## Building an .exe to share
Open the project in Godot and use Project > Export > "Windows Desktop", or:
```
godot --headless --path . --export-release "Windows Desktop" builds/PropHunt.exe
```
On the owner's PC, `tools/build.ps1` does this too, after checking every map for mistakes.
Everyone must run the same version.

## For developers / AI agents
See [AGENTS.md](AGENTS.md), a short start page, and the topic pages in [docs/](docs/) for the architecture, networking rules, test commands and roadmap.
