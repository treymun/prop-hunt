# AGENTS.md - start here (guide for AI agents improving Clangor)

This page is short on purpose: read all of it, then only the topic pages your change needs. Keep the pages up to date when you change
how things work (they are the project's memory between sessions). Until 1.31.2 all of this was one 1,946-line file; the text moved
into the pages below as it was. A quoted name in a page ("Practice bots (1.20.0)", "The duel") is a heading or a bold entry: search
`docs/` for it.

## What this is
**Clangor** (called Prop Hunt until 1.35.2; the repo, folders and code still use the old name) started as a small multiplayer **prop hunt** game in **Godot 4.7** (GDScript, no C#), played
by a group of friends: one player hosts, the others join by IP. Hunters must find
and shoot props; props disguise themselves as objects on the map and hide.
Since 1.30.0 the host can also pick a **shooter mode** (Team Deathmatch, Free for All, Hold the Room, Bomb) or **Zombies**
on the same maps. Prop hunt stays as it is: its numbers and its way of shooting are its own (see "Rules of the 1.30.0 features" in [docs/feature_rules.md](docs/feature_rules.md)).

## Topic pages
| Page | What is in it |
|---|---|
| [docs/run.md](docs/run.md) | Running the game, two windows on one PC, every command-line option (`--host`, `--bot`, the test flags) |
| [docs/checks.md](docs/checks.md) | The required checks in full: every smoke scenario, early endings, `smoke_pick` |
| [docs/architecture.md](docs/architecture.md) | Every script and what it does, screens and cameras, our own hands, adding a player setting |
| [docs/networking.md](docs/networking.md) | Networking rules: breaking them causes desyncs |
| [docs/feature_rules.md](docs/feature_rules.md) | The rules of each version's features, 1.24.0 to 1.31.0: shooter modes, Zombies, Last Stand duel, classes, ranks, the three files |
| [docs/maps.md](docs/maps.md) | Maps: one file per map, a new map, building helpers, placement and look rules, the map checker, photos |
| [docs/guns.md](docs/guns.md) | Guns: one file per gun, a new gun, gunplay, gun models |
| [docs/content.md](docs/content.md) | Props, people, sounds (ElevenLabs), effects, UI, practice bots, looks and the rest of "Adding content" |
| [docs/server.md](docs/server.md) | The official server on the owner's VPS: deploy, service, updates |
| [docs/roadmap.md](docs/roadmap.md) | What was done, the open roadmap items, agent ideas, known limitations |
| [docs/MAP_PROP_REFERENCE.md](docs/MAP_PROP_REFERENCE.md) | How dense maps are and where props go |
| `WORKLOG.md` | The history, newest at the end: append an entry for every change, with "Checked:" lines. Read only the entries you need |

## Rules that are easy to break
- **Secrets:** the server's address, SSH key and admin password live only on the owner's PC (`~/PropHuntServer/`), never in the repo or
  a log; the same for the ElevenLabs API key.
- **Append only** (the numbers are saved, sent over the network or shown): `PropLibrary.PROPS`, `MapBuilder.MAP_FILES`, `Perks`, the gun
  numbers (`GunBook.FILES`, the consts in `Arsenal`), the gun files' `LISTS.rule` (`Arsenal.BY_RULE`), `MatchRules.GUNS`,
  `Progress.HATS` / `PAINTS` / `TAUNTS`.
- `Net._register` keeps its signature (older programs call it).
- **The old name stays where players never see it** (1.36.0 rename to Clangor): `PropHunt.exe` and its update file name
  (`Updater.FILE_NAME`: older programs update only from a release file of that name), the pack names `PropHunt_*.pck`
  (renaming them makes everybody download 2.4 GB again), `PH.LAN_APP = "prophunt"` (older programs would see the official
  server as offline), the `[PH]` log tag, the `PH` class, the mode key `prophunt`, the repo name and the server's service,
  user and paths. `SaveMove.OLD_NAME` ("Prop Hunt") is where the levels and settings are copied from: never change it.
  **Renaming the repo** strands every program before 1.36.0 (their `Updater.read` accepts only `prop-hunt` download addresses);
  1.36.0 also accepts `treymun/clangor` (`Updater.FILES_NEXT`). The icon: `assets/icon.png` / `.ico` from `tools/icon/make_icon.py`.
- Every sound is in `Sfx.CATALOG` and `assets/sfx/README.md`.
- Low, Medium and High show the same things: nobody may see more on one setting (`tools/fair_check.gd`, run by the build).
- `--bot` is what the smoke scenarios rely on: new bot behaviour goes behind a new flag.
- `docs/REVIEW.md`, `tools/_tmp/` and `tools/blender/__pycache__/` are not the project's: leave them out of commits (name the files you add).

## Required checks (in full: [docs/checks.md](docs/checks.md))
1. `godot --headless --path . --import` prints no `SCRIPT ERROR` / `Parse Error`.
2. Between releases, only what the change touches: `tools/smoke_pick.ps1` names the scenarios, `tools/smoke_test.ps1 -Only A,UP,KT`
   runs them. Before every release the whole `tools/smoke_test.ps1` must print `SMOKE TEST PASSED`.
3. Moving data between files (maps, guns): `tools/data_dump.gd` must write the same file before and after. Guns: `tools/gun_check.gd`.
4. `tools/build.ps1` checks every map and Low/Medium/High before it exports. It skips the checks and packs when nothing they read changed
   since they last passed; `-Full` runs both checks anyway (every release build). An unchanged pack keeps its bytes even then, so
   players who have it download nothing (`-Repack` exports it anyway).

## Working unattended (long autonomous sessions)
The owner often leaves an agent working for many hours with nobody watching. Rules:
- **One roadmap item at a time**, smallest useful version first. Loop: pick item -> implement ->
  required checks -> screenshot if visual -> update the guide (tick it in `docs/roadmap.md`, add notes where they belong) -> append to
  `WORKLOG.md` -> `git commit`. Then the next item. Do not stop after one item.
- **Never commit a failing build.** If an item still fails after 3 honest attempts, run
  `git checkout -- . && git clean -fd scripts scenes assets` to drop the attempt, write in `WORKLOG.md` what went wrong,
  mark the item `[~]` with a note, and move on.
- **Never** weaken or delete checks in `tools/smoke_test.ps1` to make it pass, never delete working
  features, never rewrite git history (`reset --hard` to older commits, `rebase`, `push --force`),
  never push, never touch files outside this folder, never install software system-wide.
- Don't ask questions - nobody will answer. Make a sensible choice, note it in `WORKLOG.md`.
- Prefer many small commits over one giant change. Keep each change easy to undo with `git revert`.
- When the roadmap's open items run out, add new ones yourself under "Agent ideas" (`docs/roadmap.md`) (fun for a group
  of friends > polish > tech) and keep going.
- Every ~5 commits, run the full smoke test and play-check with screenshots that nothing regressed.

## Code style
- GDScript with static types (`var x: int`, `:=`). Avoid `:=` on Variant results (Dictionary
  lookups, `max()`), use `maxf/maxi/clampf` etc.
- Tabs for indentation. Log important events with `print("[PH] ...")` - the smoke test reads them.
- Tuning numbers go in `ph.gd`, not scattered in code.
- Keep the game runnable after every commit.
