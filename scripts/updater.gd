class_name Updater
extends Node
## The menu's update button (1.28.0). Asks GitHub which release is the newest; when the player says so it fetches that
## program next to this one, proves it is the right file, and swaps the two.
## - Nothing is downloaded and nothing is replaced without a press of the button.
## - Only our own releases over https (LATEST, FILES). A release without a SHA-256 is not offered.
## - A broken connection goes on where it stopped, also after the game was closed.
## - Windows lets a running program be renamed but not removed: ours becomes "<name>.old.exe", the new one takes its
##   name, and the new one clears the old one away when it starts (`clear_old`).
## Tests (only against this PC, tools/release_server.gd): --update-url=http://127.0.0.1:PORT/latest [--update-exe=FILE] what gets
##   replaced [--update-go] presses the buttons by itself [--update-then=A|B|C] how the new program is started

signal changed

enum {IDLE, NEWER, LOADING, PROVING, READY, FAILED, NO_ROOM}

const LATEST := "https://api.github.com/repos/treymun/prop-hunt/releases/latest"
const FILES := "https://github.com/treymun/prop-hunt/releases/download/"
## (1.36.0) Where the files will be if the repo is ever renamed to the game's name: GitHub then hands out these addresses.
## Programs before 1.36.0 accept only FILES, so a rename strands them: do it only once nobody plays those.
const FILES_NEXT := "https://github.com/treymun/clangor/releases/download/"
const PAGE := "https://github.com/treymun/prop-hunt/releases/latest"
const FILE_NAME := "PropHunt.exe"
const HEADERS: PackedStringArray = ["User-Agent: Clangor", "Accept: application/vnd.github+json"]
const ASK_AGAIN := 600.0 # s: coming back to the menu asks again after this long
const NO_ANSWER := 12.0 # s: no answer at all (the menu was still loading, the Wi-Fi was not up yet)? Ask again after this long...
const ASKS := 8 # ...and at most this often
const STALL := 30.0 # s without a new byte: hang up and try again
const TRIES := 6 # in a row without getting any further
const SPARE := 64 * 1024 * 1024 # bytes to leave free on the disk
const BLOCK := 4 * 1024 * 1024

var state := IDLE
var found := {} # {version, url, size, sha, notes}
var problem := "" # (FAILED, NO_ROOM) what to tell the player
var mine := "" # our own version
var exe := "" # the program that gets replaced
var ask_url := LATEST
var files_url := FILES
var start_with: PackedStringArray = [] # (tests) what else the new program is started with
var rate := 0.0 # bytes a second
var part_file := "" # (DataPacks) where the download lies until it is checked; "": beside the program, named by version

var _ask: HTTPRequest
var _asked_at := -INF
var _asks := 0 # without an answer
var _here := 0 # bytes of the new program on the disk (written by the worker while it fetches)
var _was := 0 # the same, last time we looked
var _was_at := 0.0
var _tries := 0
var _stopped := false
var _worker: Thread


func _init(version: String, exe_path: String, test_url := "") -> void:
	mine = version
	exe = exe_path
	if test_url.begins_with("http://127.0.0.1:"):
		ask_url = test_url
		files_url = test_url.get_base_dir() + "/"


func _exit_tree() -> void:
	_stopped = true
	if _worker != null and _worker.is_started():
		_worker.wait_to_finish()


## Is there a newer release? Quiet when there is none, or no way to find out.
func check(now := false) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if state != IDLE or _ask != null or (not now and t - _asked_at < ASK_AGAIN):
		return
	_asked_at = t
	_ask = HTTPRequest.new()
	_ask.timeout = 15.0
	_ask.use_threads = true # (the menu still loads while we wait, and that stops everything for a moment now and then)
	_ask.body_size_limit = 1024 * 1024
	add_child(_ask)
	_ask.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		_ask.queue_free()
		_ask = null
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			print("[PH] update: could not ask (result %d, code %d)" % [result, code])
			_asks += 1
			if result != HTTPRequest.RESULT_SUCCESS and _asks < ASKS:
				get_tree().create_timer(NO_ANSWER).timeout.connect(check.bind(true))
			return
		_asks = 0
		var r := read(body.get_string_from_utf8(), files_url)
		if r.is_empty() or not newer(r["version"], mine):
			print("[PH] update: none (%s is the newest, this is %s)" % [r.get("version", "nothing usable"), mine])
			return
		found = r
		print("[PH] update: %s is out (%d MB), this is %s" % [r["version"], mb(r["size"]), mine])
		_go(NEWER))
	if _ask.request(ask_url, HEADERS) != OK:
		_ask.queue_free()
		_ask = null


## GitHub's answer -> {version, url, size, sha, notes}; {} when anything about it is not as it should be.
static func read(text: String, files: String) -> Dictionary:
	var d: Variant = JSON.parse_string(text)
	if not d is Dictionary or bool(d.get("draft", false)) or bool(d.get("prerelease", false)):
		return {}
	var version := str(d.get("tag_name", "")).trim_prefix("v")
	var parts := version.split(".")
	if parts.size() < 2 or parts.size() > 4 or not Array(parts).all(func(p: String) -> bool: return p.is_valid_int() and p.length() < 6 and int(p) >= 0):
		return {}
	var assets: Variant = d.get("assets", [])
	if not assets is Array:
		return {}
	for a: Variant in assets:
		if not a is Dictionary or str(a.get("name", "")) != FILE_NAME:
			continue
		var url := str(a.get("browser_download_url", ""))
		var sha := str(a.get("digest", "")).trim_prefix("sha256:").to_lower()
		var size := int(a.get("size", 0))
		if (url.begins_with(files) or (files == FILES and url.begins_with(FILES_NEXT))) and not url.contains("..") and sha.length() == 64 and sha.is_valid_hex_number() and size > 0:
			return {"version": version, "url": url, "size": size, "sha": sha, "notes": notes(str(d.get("body", "")))}
	return {}


## The first few points of the release text, as plain lines.
static func notes(body: String, most := 4) -> PackedStringArray:
	var out: PackedStringArray = []
	for raw in body.replace("\r", "").split("\n"):
		var line := raw.strip_edges()
		if not (line.begins_with("- ") or line.begins_with("* ")):
			continue
		line = line.substr(2).replace("**", "").replace("`", "").strip_edges()
		if line.length() > 90: # its first sentence, or as many whole words as fit
			var first := line.get_slice(". ", 0)
			line = first if first.length() <= 90 else line.substr(0, 88).rsplit(" ", true, 1)[0] + "..."
		out.append(line)
		if out.size() == most:
			break
	return out


static func newer(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false


static func mb(bytes: int) -> int:
	return roundi(bytes / 1048576.0)


## Bytes of the new program that are here.
func got() -> int:
	return _here


func seconds_left() -> float:
	return (int(found.get("size", 0)) - got()) / rate if rate > 1000.0 else INF


func _part() -> String:
	if part_file != "":
		return part_file
	return exe.get_base_dir().path_join("PropHunt-%s-%s.part" % [found["version"], str(found["sha"]).substr(0, 8)])


func start() -> void:
	if not state in [NEWER, FAILED, NO_ROOM] or _worker != null:
		return
	_stopped = false
	problem = ""
	rate = 0.0
	var f := FileAccess.open(_part(), FileAccess.READ_WRITE if FileAccess.file_exists(_part()) else FileAccess.WRITE)
	if f == null:
		_fail("Windows does not let the game write into its own folder. Get the new version from the download page instead.", NO_ROOM)
		return
	_here = f.get_length()
	f.close()
	var dir := DirAccess.open(exe.get_base_dir())
	var need := int(found["size"]) - _here + SPARE
	if dir != null and dir.get_space_left() < need:
		_fail("The new version needs %d MB of free space on this disk." % mb(need), NO_ROOM)
		return
	if _here > 0:
		print("[PH] update: going on at %d MB" % mb(_here))
	_was = _here
	_was_at = Time.get_ticks_msec() / 1000.0
	_go(LOADING)
	_fetch_all()


func cancel() -> void:
	if state == LOADING:
		_stopped = true


## One connection after the other until everything is here.
func _fetch_all() -> void:
	var size := int(found["size"])
	_tries = 0
	while _here < size:
		var before := _here
		var why: String = await _work(_fetch.bind(str(found["url"]), _part(), size))
		if _stopped:
			print("[PH] update: stopped at %d MB" % mb(_here))
			_go(NEWER)
			return
		if _here >= size:
			break
		_tries = 1 if _here > before else _tries + 1
		print("[PH] update: connection broke at %d MB (%s), try %d" % [mb(_here), why, _tries])
		if _tries >= TRIES:
			_fail("The download stopped. What is here is kept: try again and it goes on from there.")
			return
		await get_tree().create_timer(minf(pow(2.0, _tries - 1), 10.0)).timeout
	_go(PROVING)
	var sha: String = await _work(sha_of.bind(_part()))
	if sha == str(found["sha"]):
		print("[PH] update: %s is here and it is the right file" % found["version"])
		_go(READY)
		return
	print("[PH] update: wrong file (%s)" % sha.substr(0, 8))
	DirAccess.remove_absolute(_part())
	_here = 0
	_fail("The file came through damaged and was thrown away. Please try again.")


## Something slow, beside the game.
func _work(what: Callable) -> Variant:
	_worker = Thread.new()
	_worker.start(what)
	while _worker.is_alive():
		await get_tree().process_frame
	var out: Variant = _worker.wait_to_finish()
	_worker = null
	return out


## (worker) One connection: from the first byte that is missing for as long as it holds. Every byte goes straight to the disk.
## (Godot's HTTPRequest throws a file away when the connection breaks.) Returns why it ended.
func _fetch(url: String, path: String, size: int) -> String:
	for hop in 6: # GitHub sends you on to where its files are
		var tls := url.begins_with("https://")
		if not tls and not url.begins_with("http://127.0.0.1:"):
			return "not a safe address"
		var rest := url.get_slice("://", 1)
		var host := rest.get_slice("/", 0)
		var port := int(host.get_slice(":", 1)) if host.contains(":") else (443 if tls else 80)
		var c := HTTPClient.new()
		c.read_chunk_size = 256 * 1024
		if c.connect_to_host(host.get_slice(":", 0), port, TLSOptions.client() if tls else null) != OK \
				or not _until(c, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]) or c.get_status() != HTTPClient.STATUS_CONNECTED:
			return "no connection"
		var have := _here
		var headers: PackedStringArray = [HEADERS[0]]
		if have > 0:
			headers.append("Range: bytes=%d-" % have)
		if c.request(HTTPClient.METHOD_GET, rest.substr(rest.find("/")), headers) != OK or not _until(c, [HTTPClient.STATUS_REQUESTING]) \
				or not c.has_response():
			return "no answer"
		var code := c.get_response_code()
		var h := {}
		for line in c.get_response_headers(): # (it hands them out only once)
			h[line.get_slice(":", 0).to_lower()] = line.substr(line.find(":") + 1).strip_edges()
		if code in [301, 302, 303, 307, 308]:
			url = h.get("location", "")
			c.close()
			continue
		if code != 200 and (code != 206 or not str(h.get("content-range", "")).begins_with("bytes %d-" % have)):
			return "code %d" % code
		var f := FileAccess.open(path, FileAccess.READ_WRITE if code == 206 else FileAccess.WRITE) # (200: the whole file from the start)
		if f == null:
			return "cannot write"
		f.seek_end()
		_here = f.get_length()
		var quiet := Time.get_ticks_msec()
		while c.get_status() == HTTPClient.STATUS_BODY and not _stopped:
			c.poll()
			if c.get_status() != HTTPClient.STATUS_BODY:
				break
			var block := c.read_response_body_chunk()
			if block.is_empty():
				if Time.get_ticks_msec() - quiet > STALL * 1000.0:
					return "nothing came for %d s" % STALL
				OS.delay_msec(2)
				continue
			quiet = Time.get_ticks_msec()
			if not f.store_buffer(block):
				return "disk full"
			_here += block.size()
			if _here > size:
				return "too long"
		return "status %d" % c.get_status()
	return "sent round in circles"


## (worker) Waits for as long as the connection is in one of these states; false: that took too long.
func _until(c: HTTPClient, states: Array) -> bool:
	var t0 := Time.get_ticks_msec()
	while c.get_status() in states:
		if _stopped or Time.get_ticks_msec() - t0 > STALL * 1000.0:
			return false
		c.poll()
		OS.delay_msec(5)
	return true


## How fast it goes, for the time left.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if state != LOADING or now - _was_at < 0.5:
		return
	var r := maxi(_here - _was, 0) / (now - _was_at)
	rate = r if rate <= 0.0 else lerpf(rate, r, 0.15)
	_was = _here
	_was_at = now


static func sha_of(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		h.update(f.get_buffer(BLOCK))
	return h.finish().hex_encode()


static func _old(of: String) -> String:
	return of.get_basename() + ".old.exe"


## Swap the two programs and start the new one. True: ours should close now.
func swap() -> bool:
	if state != READY:
		return false
	if await _work(sha_of.bind(_part())) != str(found["sha"]): # (it may have lain there for a while)
		_fail("The file changed since it was checked. Please try again.")
		return false
	var old := _old(exe)
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	if not await _rename(exe, old):
		_fail("Windows would not let go of the old program. Close other Clangor windows and try again.", READY)
		return false
	if not await _rename(_part(), exe) or OS.create_process(exe, _start_args()) <= 0:
		if FileAccess.file_exists(exe):
			await _rename(exe, _part())
		await _rename(old, exe)
		_fail("The new version could not be started, so you still have the old one.", READY)
		return false
	print("[PH] update: swapped, starting %s" % found["version"])
	return true


func _start_args() -> PackedStringArray:
	var done := "--updated=" + str(found["version"])
	if start_with.is_empty():
		return ["--", done]
	return start_with + PackedStringArray([done])


## (a virus scanner, or a model that is just being read, can hold a file for a moment)
func _rename(from: String, to: String) -> bool:
	for i in 30:
		if DirAccess.rename_absolute(from, to) == OK:
			return true
		await get_tree().create_timer(0.1).timeout
	return false


## After an update: the old program goes as soon as its window is gone, and so do parts of downloads nobody needs any more.
func clear_old() -> void:
	var dir := DirAccess.open(exe.get_base_dir())
	if dir == null:
		return
	for f in dir.get_files():
		if f.begins_with("PropHunt-") and f.ends_with(".part") and not newer(f.get_slice("-", 1), mine):
			dir.remove(f)
	for i in 40:
		if not FileAccess.file_exists(_old(exe)):
			return
		if DirAccess.remove_absolute(_old(exe)) == OK:
			print("[PH] update: the old program is cleared away")
			return
		await get_tree().create_timer(0.5).timeout


func _fail(text: String, to := FAILED) -> void:
	problem = text
	print("[PH] update: %s" % text)
	_go(to)


func _go(s: int) -> void:
	state = s
	changed.emit()
