class_name SaveMove
extends RefCounted
## (1.36.0) The game was called Prop Hunt until 1.35.2. Godot keeps user:// in a folder named after the project
## (%APPDATA%\Godot\app_userdata\<name>), so renaming it to Clangor would start everybody with no levels and default
## settings. The first start that finds a file missing in the new folder copies it from the old one. The old folder is
## never changed or deleted (an older copy of the game still reads it). Called first thing by Settings._ready, before
## Progress.ready reads progress.cfg.

const OLD_NAME := "Prop Hunt" # application/config/name until 1.35.2: never change
const FILES := ["settings.cfg", "progress.cfg"]
## Test runs, bots and servers never touch the player's own folders (like Progress.active).
const TEST_ARGS := ["name", "bot", "practice-bot", "dedicated", "quit-after", "xp", "wear"]


static func run() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for a: String in OS.get_cmdline_user_args():
		for k: String in TEST_ARGS:
			if a == "--" + k or a.begins_with("--%s=" % k):
				return
	var mine := OS.get_user_data_dir()
	var old := mine.get_base_dir().path_join(OLD_NAME)
	if old == mine or not DirAccess.dir_exists_absolute(old):
		return
	for f: String in FILES:
		var to := mine.path_join(f)
		var from := old.path_join(f)
		if FileAccess.file_exists(to) or not FileAccess.file_exists(from):
			continue
		var err := DirAccess.copy_absolute(from, to)
		print("[PH] save move: %s from the %s folder (%s)" % [f, OLD_NAME, "ok" if err == OK else error_string(err)])
