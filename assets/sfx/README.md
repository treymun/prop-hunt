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
| `ak` | AK-47 shot (each hunter bullet) | 0.11 s | no |
| `boost` | Prop adrenaline speed-burst whoosh | 0.28 s | no |
| `die` | Player death sound (played at the body) | 0.40 s | no |
| `dry` | Empty gun dry-fire click | 0.10 s | no |
| `flashlight` | Flashlight switch click | 0.05 s | no |
| `grenade` | Grenade explosion | 0.70 s | no |
| `heartbeat_loop` | Hunter heartbeat while the sniper is scoped nearby | 1.00 s | **yes** |
| `hit` | Bullet or pellet hit confirm | 0.07 s | no |
| `horn` | Hunt start horn | 0.50 s | no |
| `hunt_loop` | Tense hiding/hunting background music | 8.00 s | **yes** |
| `hurt` | Local player hurt buzz | 0.12 s | no |
| `kill` | Hunter kill confirm jingle | 0.21 s | no |
| `land` | Landing thud after a fall or jump | 0.14 s | no |
| `laststand` | Last Stand start alarm | 0.66 s | no |
| `laststand_loop` | Last Stand background music | 4.00 s | **yes** |
| `lobby_loop` | Calm lobby background music | 8.00 s | **yes** |
| `lose` | Round/match loss jingle | 0.76 s | no |
| `morph` | Prop disguise change poof | 0.40 s | no |
| `rain_loop` | Rain weather ambience | 2.00 s | **yes** |
| `reload` | AK-47 reload (magazine out/in, bolt) | 1.80 s | no |
| `scan` | Hunter scanner ping | 0.22 s | no |
| `scope` | Sniper scope in/out click | 0.04 s | no |
| `scrape` | Prop dragging/scraping footstep | 0.14 s | no |
| `shot` | Generic gunshot (legacy, not played by any code) | 0.12 s | no |
| `shotgun` | Shotgun blast | 0.25 s | no |
| `sniper` | Last Stand sniper crack | 0.35 s | no |
| `step` | Hunter footstep | 0.07 s | no |
| `taunt` | Taunt alias for taunt0 (kept for compatibility) | 0.55 s | no |
| `taunt0` | Taunt 1: happy jingle | 0.55 s | no |
| `taunt1` | Taunt 2: cartoon boing | 0.45 s | no |
| `taunt2` | Taunt 3: duck quack | 0.46 s | no |
| `taunt3` | Taunt 4: air horn | 0.70 s | no |
| `taunt4` | Taunt 5: wolf whistle | 0.70 s | no |
| `taunt5` | Taunt 6: ba-dum-tss | 0.77 s | no |
| `tick` | Tick for each of the last 10 seconds | 0.05 s | no |
| `timer` | Round timer warning beep (60 s and 30 s) | 0.14 s | no |
| `ui_click` | Menu or button click | 0.04 s | no |
| `vo_hide` | Announcer: "Props... go hide!" (hiding phase starts) | 1.70 s | no |
| `vo_hunt` | Announcer: "The hunt is on!" (hunters released) | 1.00 s | no |
| `vo_hunters_win` | Announcer: "Hunters win!" | 0.80 s | no |
| `vo_laststand` | Announcer: "Last stand!" | 1.00 s | no |
| `vo_one_minute` | Announcer: "One minute remaining." | 0.90 s | no |
| `vo_props_win` | Announcer: "Props win!" | 0.70 s | no |
| `vo_thirty` | Announcer: "Thirty seconds!" | 0.90 s | no |
| `win` | Round/match win jingle | 0.60 s | no |

Notes:
- `taunt` is a compatibility alias of `taunt0`; `taunt0` .. `taunt5` are the six taunt keys.
- `shot` is a legacy generic gunshot that no code plays at the moment; it is kept so an
  old override still loads.
- Music loops follow the Esc > Audio > Music volume slider; ambient/UI sounds are mixed
  through the game and are not affected by that slider.
