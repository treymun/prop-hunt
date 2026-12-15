extends SceneTree
## Lists every sound slot the game can play and whether a file override exists.
## Also checks that the code does not use a sound missing from Sfx.CATALOG, and can regenerate
## the owner's ElevenLabs checklist (assets/sfx/README.md).
##
##   godot --headless --path . -s tools/sfx_list.gd
##   godot --headless --path . -s tools/sfx_list.gd -- --check
##   godot --headless --path . -s tools/sfx_list.gd -- --write-readme
##   godot --headless --path . -s tools/sfx_list.gd -- --sfx-dir=C:/my/sounds
##
## Exit code 0 = OK; --check exits 1 when the catalog is out of sync with the code.

const README_PATH := "res://assets/sfx/README.md"
const CALL_RE := "Sfx\\.(?:play_at|play_ui|play_voice|stream)\\("
const STRING_RE := "\"([^\"]+)\""

var _failed := false


func _initialize() -> void:
	var dir := ""
	var check := false
	var write := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sfx-dir="):
			dir = a.substr(10)
		elif a == "--check":
			check = true
		elif a == "--write-readme":
			write = true
	if not dir.is_empty():
		Sfx.set_sfx_dir(dir)
	print("[PH] sfx dir: %s" % Sfx.sfx_dir())

	var names: Array = Sfx.CATALOG.keys()
	names.sort()
	var overrides := 0
	for kind: String in names:
		var info: Array = Sfx.CATALOG[kind]
		var path := Sfx.override_path(kind)
		if not path.is_empty():
			overrides += 1
		print("[PH] sfx %-16s %5.2fs %-4s  %-52s  %s" % [kind, float(info[1]),
			"loop" if bool(info[2]) else "", info[0], path if not path.is_empty() else "(synth)"])
	print("[PH] sfx list: %d sounds, %d file override(s)" % [names.size(), overrides])

	if write:
		_write_readme(names)
	if check:
		_check_catalog()
	quit(1 if _failed else 0)


## Fails when a sound name is played in scripts/*.gd (or synthesized in sfx.gd) but missing
## from Sfx.CATALOG, or when a catalog loop is mistakenly marked as one-shot.
func _check_catalog() -> void:
	var re_call := RegEx.new()
	re_call.compile(CALL_RE)
	var re_string := RegEx.new()
	re_string.compile(STRING_RE)
	var used := {}
	var calls := 0

	for path in _script_files():
		var text := FileAccess.get_file_as_string(path)
		for line: String in text.split("\n"):
			var m := re_call.search(line)
			if m == null:
				continue
			calls += 1
			for sm in re_string.search_all(line.substr(m.get_end())):
				var kind := sm.get_string(1)
				if kind.contains("%d"): # player.gd builds "taunt%d" from the taunt number
					for i in PH.TAUNT_ALL:
						used[kind.replace("%d", str(i))] = true
				elif kind == "toy_": # MapSounds.shot: "toy_" + what hangs there
					for t: String in MapSounds.REACH:
						used["toy_" + t] = true
				elif kind == "impact_": # GunFx: "impact_" + surface group
					for g in GunFx.IMPACTS:
						used["impact_" + g] = true
				elif kind == "break_": # game._death_fx: "break_" + what the prop is made of
					for mat in PropFeel.MATERIALS.keys() + ["metal"]: # metal = in no list
						used["break_" + str(mat)] = true
				elif kind == "_distant": # game._gun_sound: kind + "_distant"
					for g: Dictionary in Arsenal.GUNS:
						used[str(g["sound"]) + "_distant"] = true
						used[str(g["sound"])] = true
					for list: Array in Arsenal.FOLEY: # (player.reloading plays them from there)
						for step: Array in list:
							used[str(step[1])] = true
				elif kind == "jingle_" or kind == "sting_": # HordeShop: + Perks.key
					for d: Array in Perks.LIST:
						used[kind + str(d[4])] = true
				else:
					used[kind] = true
	for g in PH.STEP_SURFACE.values(): # player._footsteps builds "step_" + group
		used["step_" + str(g)] = true

	# Every synthesized match case must be listed too (catches a new sound added to the match only).
	var synth := {}
	var sfx_text := FileAccess.get_file_as_string("res://scripts/sfx.gd")
	for line: String in sfx_text.split("\n"):
		if line.begins_with("\t\t\""):
			for sm in re_string.search_all(line):
				synth[sm.get_string(1)] = true

	var missing: Array = []
	for kind in used:
		if not Sfx.CATALOG.has(kind):
			missing.append(kind)
	for kind in synth:
		if not Sfx.CATALOG.has(kind):
			missing.append(kind)
	missing.sort()
	if not missing.is_empty():
		_failed = true
		print("[PH] sfx check: FAILED - missing from Sfx.CATALOG: %s" %
			", ".join(PackedStringArray(missing)))
	for kind in Sfx.CATALOG:
		var info: Array = Sfx.CATALOG[kind]
		if String(kind).ends_with("_loop") and not bool(info[2]):
			_failed = true
			print("[PH] sfx check: FAILED - '%s' ends in _loop but is marked one-shot" % kind)
	if not _failed:
		print("[PH] sfx check: OK (%d sounds, %d played names, %d synthesized)" %
			[Sfx.CATALOG.size(), used.size(), synth.size()])


func _script_files() -> Array:
	var out: Array = []
	var dir := DirAccess.open("res://scripts")
	if dir == null:
		return out
	for f: String in dir.get_files():
		if f.ends_with(".gd"):
			out.append("res://scripts/" + f)
	return out


func _write_readme(names: Array) -> void:
	var text := "# Sound slots - the ElevenLabs checklist\n\n"
	text += "Every sound the game can play is listed below. To replace one, export your ElevenLabs\n"
	text += "sound as **.ogg**, **.wav** or **.mp3** and drop it into this folder (`assets/sfx/`)\n"
	text += "with the exact sound name. No code change is needed - the game looks for files first\n"
	text += "and falls back to the built-in synthesized sound when none is found.\n\n"
	text += "## How files are found\n\n"
	text += "- Lookup order for the plain file: `<name>.ogg`, then `<name>.wav`, then `<name>.mp3`.\n"
	text += "- Variations: `<name>_1.ogg`, `<name>_2.ogg`, ... up to `_8` (any of the three extensions).\n"
	text += "  If any variation exists, a fresh one is picked at random every time the sound plays\n"
	text += "  (loops keep one take per session) and the plain\n"
	text += "  `<name>.ogg` is ignored. Use variations for footsteps, taunts and gunshots.\n"
	text += "- Sounds marked **loops** are looped automatically, also when they come from a file.\n"
	text += "  Make the file seamless (trim silence, match the start and end).\n"
	text += "- Godot must import the file before the game sees it: reopen the project or run\n"
	text += "  `godot --headless --path . --import`. Import settings do not matter (mono/stereo and\n"
	text += "  loudness are kept as exported); just keep `.wav` uncompressed 16-bit PCM if in doubt.\n"
	text += "- The log prints `[PH] sfx file: <name> <- <path>` when a file is used and\n"
	text += "  `[PH] sfx synth: <name>` when the built-in fallback is synthesized, so you can verify\n"
	text += "  that a file was picked up.\n\n"
	text += "## Checking your folder\n\n"
	text += "```\n"
	text += "godot --headless --path . -s tools/sfx_list.gd\n"
	text += "godot --headless --path . -s tools/sfx_list.gd -- --sfx-dir=C:/my/elevenlabs/sounds\n"
	text += "```\n\n"
	text += "It prints every name, the expected rough length, whether it loops, and whether an\n"
	text += "override file exists (also in an external `--sfx-dir` folder).\n\n"
	text += "## The list\n\n"
	text += "| Sound name | Used for | Rough length | Loops? |\n"
	text += "|---|---|---|---|\n"
	for kind: String in names:
		var info: Array = Sfx.CATALOG[kind]
		text += "| `%s` | %s | %.2f s | %s |\n" % [kind, info[0], float(info[1]),
			"**yes**" if bool(info[2]) else "no"]
	text += "\nNotes:\n"
	text += "- `taunt` is a compatibility alias of `taunt0`; `taunt0` .. `taunt5` are the six taunt keys.\n"
	text += "- `shot` is a legacy generic gunshot that no code plays at the moment; it is kept so an\n"
	text += "  old override still loads.\n"
	text += "- Music loops follow the Esc > Audio > Music volume slider; ambient/UI sounds are mixed\n"
	text += "  through the game and are not affected by that slider.\n"
	var f := FileAccess.open(README_PATH, FileAccess.WRITE)
	if f == null:
		_failed = true
		print("[PH] sfx check: FAILED - cannot write %s" % README_PATH)
		return
	f.store_string(text)
	f.close()
	print("[PH] sfx readme: wrote %s" % README_PATH)
