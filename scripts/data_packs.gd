extends Node
## The game in more than one file (1.31.1): GitHub takes at most 2 GiB a release file, so the guns and the props ship as
## data packs beside PropHunt.exe (PropHunt_guns.pck, PropHunt_props.pck). This is the first autoload (`Packs`): it opens
## them before any other script has run, so nothing else needs to know that they are separate files.
## - `res://packs.json` (written by tools/build.ps1 just before the program is exported, not in git) names the packs this
##   program was built with: {version, packs: [{name, size, sha, probe, what}]}. A pack is opened only when its size and the
##   SHA-256 written beside it once it was checked ("<name>.sha256") are the ones named there.
## - Missing or different packs are fetched from this version's GitHub release before the menu (main.gd, `PackScreen`),
##   with the update button's downloader (goes on after a broken connection, proves the SHA-256). Players who update from
##   1.31.0 or older, or who downloaded only PropHunt.exe, get them that way.
## - Runs from the project folder and the Linux server have those files inside already: then nothing happens here.
## Tests: --update-url=http://127.0.0.1:PORT/latest fetches from tools/release_server.gd --dir=FOLDER;
##   --pack-check loads every file of every pack and prints how many (tools/build.ps1).

const MANIFEST := "res://packs.json"

var version := "" # the release the packs come from
var missing: Array[Dictionary] = [] # packs still to fetch
var opened: PackedStringArray = []
var dir := "" # where the packs lie: beside the program


func _init() -> void:
	if not FileAccess.file_exists(MANIFEST):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not d is Dictionary or not d.get("packs") is Array:
		return
	version = str(d.get("version", ""))
	dir = OS.get_executable_path().get_base_dir()
	for p: Variant in d["packs"]:
		if not p is Dictionary or _inside(str(p.get("probe", ""))): # (inside already: the project, the server)
			continue
		if not open(p):
			missing.append(p)
	if not opened.is_empty():
		print("[PH] packs: opened %s" % ", ".join(opened))
	if not missing.is_empty():
		print("[PH] packs: %d to fetch (%d MB)" % [missing.size(), Updater.mb(bytes_missing())])


## Is this model inside the program already (the project folder, the Linux server)? Its imported file must be there: Godot also
## reads res:// paths from loose files beside the program, and a folder holding an old copy of the game's assets/ (the owner's
## Desktop had one, with .import files) made 1.31.1 think its packs were open when they were not.
static func _inside(probe: String) -> bool:
	if probe == "" or not FileAccess.file_exists(probe + ".import"):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(probe + ".import") != OK:
		return false
	var to := str(cfg.get_value("remap", "path", ""))
	return to.begins_with("res://.godot/") and FileAccess.file_exists(to)


func path_of(p: Dictionary) -> String:
	return dir.path_join(str(p["name"]))


## Opens the pack when it is the one this program was built with. Never lets it replace a file of the program itself.
func open(p: Dictionary) -> bool:
	var path := path_of(p)
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".sha256") \
			or FileAccess.get_file_as_string(path + ".sha256").strip_edges() != str(p["sha"]):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() != int(p["size"]):
		return false
	f.close()
	if not ProjectSettings.load_resource_pack(path, false) or not _inside(str(p["probe"])):
		print("[PH] packs: %s would not open" % p["name"])
		return false
	_add_ids(path)
	opened.append(str(p["name"]))
	return true


## The pack's own list of resource IDs. The program's list (res://.godot/uid_cache.bin) names only its own files, and a model
## asks for its pictures by ID (without this Godot warns once a model and goes by the path). Read from the pack file itself:
## inside the game the program's copy of that list is the one that counts.
static func _add_ids(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "GDPC":
		return 0
	var format := f.get_32()
	f.get_buffer(12) # (the engine version)
	var flags := f.get_32()
	var base := f.get_64()
	if format < 3 or flags & 1: # (an older layout, or an encrypted list)
		return 0
	f.seek(f.get_64())
	for i in f.get_32():
		var name := _text(f.get_buffer(f.get_32()))
		var at := f.get_64()
		f.get_buffer(28) # (size, md5, flags)
		if name.trim_prefix("res://") != ".godot/uid_cache.bin":
			continue
		f.seek(at + (base if flags & 2 else 0))
		var n := f.get_32()
		for j in n:
			var id := f.get_64()
			var res := _text(f.get_buffer(f.get_32()))
			if ResourceUID.has_id(id):
				ResourceUID.set_id(id, res)
			else:
				ResourceUID.add_id(id, res)
		return n
	return 0


static func _text(b: PackedByteArray) -> String:
	var z := b.find(0)
	return (b if z < 0 else b.slice(0, z)).get_string_from_utf8()


func bytes_missing() -> int:
	var n := 0
	for p in missing:
		n += int(p["size"])
	return n


## What the missing packs hold, for people: "the guns and the props".
func what_missing() -> String:
	var w: PackedStringArray = []
	for p in missing:
		w.append("the " + str(p.get("what", "rest")))
	return " and ".join(w) if w.size() < 3 else ", ".join(w.slice(0, -1)) + " and " + w[-1]


## (--pack-check) Loads every file of every pack; prints how many came through, per folder.
func check_all() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST)) if FileAccess.file_exists(MANIFEST) else null
	if not d is Dictionary:
		print("[PH] pack check: no packs.json")
		return
	for p: Dictionary in d.get("packs", []):
		var folder := str(p["probe"]).get_base_dir()
		var good := 0
		var bad: PackedStringArray = []
		for path in _all(folder):
			if ResourceLoader.load(path) != null:
				good += 1
			else:
				bad.append(path.get_file())
		print("[PH] pack check: %s %d files load%s" % [folder, good, ("" if bad.is_empty() else ", %d do not: %s" % [bad.size(), ", ".join(bad)])])


static func _all(folder: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for n in ResourceLoader.list_directory(folder):
		if n.ends_with("/"):
			out.append_array(_all(folder.path_join(n.trim_suffix("/"))))
		else:
			out.append(folder.path_join(n))
	return out
