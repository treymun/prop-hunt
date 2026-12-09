extends Node
## Autoload "Settings": player preferences saved to user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"

var mouse_sensitivity := 1.0 # multiplier on the base sensitivity
var fov := 80.0
var volume := 0.8 # 0..1 master volume
var music_volume := 0.5 # 0..1 phase music, separate from the master volume
var player_name := ""
var last_ip := "127.0.0.1" # remembered so friends don't retype the host address
var last_port := PH.DEFAULT_PORT
# Host's match settings (used when this PC hosts)
var host_map := 0
var host_hide_time := PH.HIDE_TIME
var host_hunt_time := PH.HUNT_TIME
var host_players_per_hunter := PH.PLAYERS_PER_HUNTER
var host_match_rounds := PH.MATCH_ROUNDS
var host_last_stand := true
var host_night := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
		fov = float(cfg.get_value("video", "fov", fov))
		volume = float(cfg.get_value("audio", "volume", volume))
		music_volume = float(cfg.get_value("audio", "music_volume", music_volume))
		player_name = str(cfg.get_value("player", "name", player_name))
		last_ip = str(cfg.get_value("network", "last_ip", last_ip))
		last_port = int(cfg.get_value("network", "last_port", last_port))
		host_map = int(cfg.get_value("host", "map", host_map))
		host_hide_time = float(cfg.get_value("host", "hide_time", host_hide_time))
		host_hunt_time = float(cfg.get_value("host", "hunt_time", host_hunt_time))
		host_players_per_hunter = int(cfg.get_value("host", "players_per_hunter", host_players_per_hunter))
		host_match_rounds = int(cfg.get_value("host", "match_rounds", host_match_rounds))
		host_last_stand = bool(cfg.get_value("host", "last_stand", host_last_stand))
		host_night = bool(cfg.get_value("host", "night", host_night))
	_apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("player", "name", player_name)
	cfg.set_value("network", "last_ip", last_ip)
	cfg.set_value("network", "last_port", last_port)
	cfg.set_value("host", "map", host_map)
	cfg.set_value("host", "hide_time", host_hide_time)
	cfg.set_value("host", "hunt_time", host_hunt_time)
	cfg.set_value("host", "players_per_hunter", host_players_per_hunter)
	cfg.set_value("host", "match_rounds", host_match_rounds)
	cfg.set_value("host", "last_stand", host_last_stand)
	cfg.set_value("host", "night", host_night)
	cfg.save(PATH)
	_apply()


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	changed.emit()
