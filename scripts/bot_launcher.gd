class_name BotLauncher
extends RefCounted
## Host side of practice bots: each bot is a headless copy of this game that joins the local
## server with `--practice-bot` (see BotBrain). Real clients keep the whole network path honest
## and need no special cases on the server. Bots quit when their connection drops (a crashed
## host times out the same way) or can't be made, and the host stops them when it leaves.
## (No parent-PID watchdog: on Windows OS.is_process_running only knows our own children.)

const NAMES := ["Ada", "Bix", "Cleo", "Dex", "Echo", "Fitz", "Gus", "Hana", "Ivo", "Juno"]
const MAX_BOTS := 7

static var _pids: Array[int] = []


static func count() -> int:
	_prune()
	return _pids.size()


## Start or stop bot processes until `n` are running. Returns how many are running.
static func set_count(n: int, port: int, skill := 1) -> int:
	_prune()
	n = clampi(n, 0, MAX_BOTS)
	while _pids.size() > n:
		OS.kill(_pids.pop_back())
	while _pids.size() < n:
		var pid := _launch(_pids.size(), port, skill)
		if pid <= 0:
			break
		_pids.append(pid)
	return _pids.size()


## A practice bot by its name (the bots are named "Bot Ada", "Bot Bix"...).
static func is_bot_name(player: String) -> bool:
	return player.begins_with("Bot ") and NAMES.has(player.substr(4).rstrip("0123456789"))


static func stop_all() -> void:
	for pid in _pids:
		OS.kill(pid)
	_pids.clear()


static func _launch(i: int, port: int, skill: int) -> int:
	var args := PackedStringArray(["--headless"])
	if OS.has_feature("editor"): # running from the editor binary: point it at this project
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", "--join=127.0.0.1", "--port=%d" % port,
		"--name=Bot_%s" % NAMES[i % NAMES.size()], "--practice-bot", "--quit-on-disconnect", "--bot-skill=%d" % clampi(skill, 0, 2)])
	var pid := OS.create_process(OS.get_executable_path(), args)
	print("[PH] practice bot %s started (pid %d)" % [NAMES[i % NAMES.size()], pid])
	return pid


static func _prune() -> void:
	_pids = _pids.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
