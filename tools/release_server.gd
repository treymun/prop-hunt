extends SceneTree
## A pretend GitHub for testing the update button: answers /latest, sends /download/... somewhere else first (as GitHub does) and
## serves one file, also from the middle (Range). Only on this PC.
## godot --headless --path . -s tools/release_server.gd -- --port=N --file=EXE --version=9.9.9 [--dir=FOLDER] (1.31.1) also serves the
##   data packs in FOLDER by name: /download/vX/NAME (data_packs.gd) [--cut=BYTES] hang up after that many
##   bytes of each connection [--wrong] the release names another SHA-256 [--no-range] always the whole file [--slow=BYTES a second] [--quit-after=S]
var _srv := TCPServer.new()
var _a := {}
var _size := 0
var _sha := ""
var _conns: Array = [] # {peer, req, file, left, cut}
var _wait := 0

func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		_a[kv[0]] = kv[1] if kv.size() > 1 else true
	if _a.has("file"):
		var f := FileAccess.open(str(_a["file"]), FileAccess.READ)
		_size = f.get_length()
		f.close()
		_sha = Updater.sha_of(str(_a["file"])) if not _a.has("wrong") else "0".repeat(64)
	if _a.has("quit-after"):
		create_timer(float(_a["quit-after"])).timeout.connect(quit)
	print("[RS] %s on port %s: %d bytes (%s)" % [_a["version"], _a["port"], _size, error_string(_srv.listen(int(_a["port"]), "127.0.0.1"))])

func _process(_d: float) -> bool:
	while _srv.is_connection_available():
		_conns.append({"peer": _srv.take_connection(), "req": "", "file": null, "left": 0, "cut": int(_a.get("cut", 0))})
	for c: Dictionary in _conns.duplicate():
		var p: StreamPeerTCP = c["peer"]
		p.poll()
		if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_conns.erase(c)
		elif c["file"] != null:
			_send(c)
		elif p.get_available_bytes() > 0:
			c["req"] += p.get_utf8_string(p.get_available_bytes())
			if str(c["req"]).contains("\r\n\r\n"):
				_answer(c)
	return false

func _answer(c: Dictionary) -> void:
	var p: StreamPeerTCP = c["peer"]
	var req := str(c["req"])
	var path := req.get_slice(" ", 1)
	var range_ := 0
	for l in req.split("\r\n"):
		if l.to_lower().begins_with("range: bytes="):
			range_ = int(l.get_slice("=", 1))
	print("[RS] %s from %d" % [path, range_])
	var base := "http://127.0.0.1:%s" % _a["port"]
	if path == "/latest":
		var body := JSON.stringify({"tag_name": "v" + str(_a["version"]), "draft": false, "prerelease": false,
			"body": "Big one:\n- **Update button**: new versions come in by themselves\n- Fair `graphics` on every setting\n* Softer nights",
			"assets": [{"name": "notes.txt"}] + ([{"name": "PropHunt.exe", "size": _size, "digest": "sha256:" + _sha,
			"browser_download_url": base + "/download/PropHunt.exe"}] if _a.has("file") else [])}).to_utf8_buffer()
		p.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % body.size()).to_utf8_buffer())
		p.put_data(body)
		c["req"] = ""
	elif path.begins_with("/download/"):
		p.put_data(("HTTP/1.1 302 Found\r\nLocation: %s/cdn/%s?sig=1\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % [base, path.get_file()]).to_utf8_buffer())
		c["req"] = ""
	elif path.begins_with("/cdn/"):
		if _a.has("no-range"):
			range_ = 0
		var name := path.get_slice("?", 0).get_file()
		var from := str(_a["dir"]).path_join(name) if _a.has("dir") and name != "PropHunt.exe" else str(_a.get("file", ""))
		var f := FileAccess.open(from, FileAccess.READ) if name.is_valid_filename() else null
		if f == null:
			print("[RS] no %s" % name)
			p.put_data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer())
			c["req"] = ""
			return
		var size := f.get_length()
		f.seek(range_)
		c["file"] = f
		c["left"] = size - range_
		p.put_data((("HTTP/1.1 206 Partial Content\r\nContent-Range: bytes %d-%d/%d\r\n" % [range_, size - 1, size] if range_ > 0 else "HTTP/1.1 200 OK\r\n")
			+ "Content-Type: application/octet-stream\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % c["left"]).to_utf8_buffer())
	else:
		p.put_data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer())

func _send(c: Dictionary) -> void:
	var p: StreamPeerTCP = c["peer"]
	var f: FileAccess = c["file"]
	for i in 1 if _a.has("slow") else 64:
		var n := mini(int(_a["slow"]) / 60 if _a.has("slow") else 262144, c["left"])
		if int(_a.get("cut", 0)) > 0:
			n = mini(n, c["cut"])
		if n <= 0:
			break
		var at := f.get_position()
		var r := p.put_partial_data(f.get_buffer(n))
		f.seek(at + int(r[1]))
		c["left"] -= int(r[1])
		c["cut"] -= int(r[1])
		if int(r[1]) < n:
			break
	if c["left"] <= 0 or (int(_a.get("cut", 0)) > 0 and c["cut"] <= 0):
		if c["left"] > 0:
			print("[RS] hung up with %d to go" % c["left"])
		p.disconnect_from_host()
		_conns.erase(c)
