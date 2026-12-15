# Guns
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Since 1.31.2 every gun is one file in `scripts/guns/`; below that, the gun entries of AGENTS.md's "Adding content" as they were.

## One file per gun (1.31.2)
- `scripts/guns/<model>.gd` (ak47, shotgun, sniper, pistol, smg, carbine, marksman, lmg, magnum, autoshot, raygun, bullpup, battle, pdw,
  double, mpistol, cannon): everything the game knows about that gun, as constants: `ID`, `MODEL`, `STATS` (what it does in a fight),
  `LINE`, `FORGED`, `FOLEY` (reload sounds), `MUZZLE`, `HANDLE`, `OPTIC`, `VIEW` (in one's own hands), `BODY` (in a body's hands),
  `SHOT` (loudness, tracer), `LISTS` (its place in every list of several guns) and `BUY` (the Bomb buy menu). What every entry means:
  the top of `scripts/gun_book.gd`.
- `GunBook` (`scripts/gun_book.gd`) lists the files in gun-number order (`FILES`: append only) and builds the tables the rest of the game
  has always read: `Arsenal.GUNS/FOLEY/LINES/FORGED/SLOTS/PRIMARY/SIDEARMS/BY_RULE/PROP_HUNT`, `Weapons.NAMES/MUZZLES/HANDLES/OPTICS`,
  `ViewGun.HIP` to `ViewGun.WING`, `HunterBody.HELD_AT/HOLD/MAG_HOLD/SHOT_KICK`, `Firefight.LOUD/TRACER`, `BuyMenu.ITEMS/KILL_BY` (the
  gear rows stay in `BuyMenu.GEAR`), `Loadouts.CUSTOM_GUNS/SIDEARMS` and `HordeBot.LIKES`. They are `static var`s now: read them as
  before, never change them (the gun files' values are constants; writing to one fails).
- Still outside the gun file: its name and number in `Arsenal` (`const BULLPUP := 11`, `COUNT`), its model `assets/guns/<model>.glb`
  (`tools/blender`, it ships in the guns pack), its hand grips in `HandPoses` (written by `tools/blender/write_poses.py`), its sounds in
  `Sfx.CATALOG` and `assets/sfx/README.md`, and the few moves written as code (search the scripts for `Arsenal.<NAME>`).
- **A new gun:** copy the file of the gun most like it to `scripts/guns/<model>.gd`, give it the next `ID`, add it at the end of
  `GunBook.FILES` and to `Arsenal` (its const, `COUNT` + 1), give it the next free place in each list of `LISTS` it belongs in (-1 = not
  in it; `rule` is its value of the match rule "guns": append only, and `MatchRules.GUNS` gets its name), then change what differs.
  Then `godot --headless --path . -s tools/gun_check.gd`: it names every missing or unknown entry, a place two guns share, a gap in a list,
  and a missing model, grip or sound. Smoke X runs it too.
- **Moving gun data around:** `godot --headless --path . -s tools/data_dump.gd -- --only=guns --out=FILE` before and after must write the
  same file (every table above, and the key order of its dictionaries).
- A tool run with `-s` has no autoloads, so the scripts that name `Net` (`Firefight`, `BuyMenu`, `HordeBot`) do not compile there and their
  tables stay empty: read those through `GunBook` in a tool, as `tools/data_dump.gd` does.

## More about guns
- **Gunplay (1.10.0):** AK spread is rolled on the shooter's client before the shot is sent
  (`player.spread_deg()`: base + bloom + movement/air, x crouch, x ADS); the first shot after a pause
  goes exactly where you aim. Recoil follows `PH.AK_RECOIL_UP` plus a sine drift and partly recovers
  after a burst. Bots skip both (their aim model is `BOT_AIM_*`). Damage, fire rate and the decoy
  penalty were deliberately left unchanged - ask before touching them. The view model's position is
  owned by `_view_bob` (rest + `_kick` + `_reload_off`); tween those vars, not the gun node, or the
  next frame overwrites it.
- **Gun models** (remade for 1.23.0, 42k triangles, real 4K textures with normal, shine and metal maps):
  `assets/guns/ak47.glb`, `sniper.glb`, `shotgun.glb`, used by `Weapons._build` (`--no-gun-models` forces the simple
  look). How they are made: `tools/blender/gun_refs.py` draws each gun from four sides in the game's own measures;
  Tripo turns the four pictures into a model (multiview, HD v3.5, detailed geometry, 4K texture, PBR, delight, a
  million faces; about 70 credits each, ask the owner first); `decompress_glb.py`; `fit_tripo_gun.py -- raw.glb
  ref.blend GUN OUT [mirror=1]` lines it up with the drawing, cuts the moving parts loose and bakes a light copy
  (`mirror=1` when Tripo built it left-handed: look where the port and the bolt are); `--import`,
  `tools/fix_texture_imports.py`, `--import`. Moving nodes: `Mag` and `Handle` (AK), `Pump` (shotgun), `Bolt` (sniper).
  **Six more in 1.31.0** (carbine, marksman rifle, machine gun, magnum, auto shotgun, ray gun), made the same way. **And six more later in 1.31.0** (bullpup rifle, battle rifle, PDW, double barrel, machine pistol, hand cannon: gun numbers 11-16). For another one: a drawing in `gun_refs.py`; its rows in the tables at the top of
  `fit_tripo_gun.py` (`SCALE`, `MOVING`, `FILL`, `INSIDE`, `WELL`); its grips in `fit_grips.py`; a row in `Arsenal.GUNS` and one at the same place in every list by gun number in
  `weapons.gd`, `view_gun.gd` and `hunter_body.gd`; its sounds in `Sfx.CATALOG`; its picture with `tools/gun_icons.gd`. Keep an eye on the size: about 40 MB a gun. GitHub takes under 2 GiB a release file, so since 1.31.1 the guns are a data pack of their own (`PropHunt_guns.pck`, see "The game is three files" in [feature_rules.md](feature_rules.md)); the build stops on a file that is too big. (1.31.0 imported the guns' bump maps at 3K to fit in one file; they stay so.)
  Last step for a new one (1.26.0): `python tools/blender/gun_steel.py ak47` takes the white blots off the steel and fills the
  black gaps between the pieces of the texture (they showed as dotted lines along the seams), then `--import`.
  The raw models are in `C:\PropHuntBoss\tripo`. The guns before these had 12k triangles and 2K textures without
  normal maps (older notes say 4K: that was the order, not the result). `fit_gun.py` is kept for reference.
- The Rug uses `assets/props/rug.glb`, a flat box with a code-drawn texture (C:\PropHuntBoss\rug).
- (old notes) Hunter character models used to be built by `tools/blender/build_hunters.py`
  (`blender --background --python tools/blender/build_hunters.py -- C:/PropHunt/assets/hunters [preview_dir]`).
  Textures come from `tools/blender/prep_hunter_textures.py <frames_dir> <tex_dir>` (the owner's reference
  frames and the cut textures live outside the repo in `C:\PropHuntBoss\hunters`; the GLBs embed them).
  Each GLB must keep the top-level nodes `Torso`, `Hips`, `Neck`, `Head` and the limb pivots `ArmL`/`ArmR`
  (shoulder, y 1.4) and `LegL`/`LegR` (hip, y 0.86): the walk cycle swings them and the AK goes on `ArmR`.
  Front = Blender +Y (= Godot -Z). Register a new one by **appending** to `PropLibrary.HUNTER_MODELS`
  (the index is synced as player `look`; the server picks looks per round in `start_round` so two hunters
  differ). Check with `godot --path . -s tools/gun_preview.gd -- --out=X.png --view=hunters`.
