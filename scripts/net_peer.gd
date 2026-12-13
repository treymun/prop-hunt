class_name NetPeer
extends MultiplayerPeerExtension
## The game's network connection (1.25.0). It says exactly what Godot's ENetMultiplayerPeer says on the wire, with one
## difference: that one closes for good after a single failed send or receive, which threw a whole game out in a few of
## a hundred rounds. ENet itself carries on after such an error (a lost packet is sent again), so this one does too, and
## only gives up when nothing has worked for GIVE_UP.

const GIVE_UP := 10000 # ms of nothing but errors
## ENet drops whoever says nothing for 5 s. A game that builds a map says nothing until it is done, and a slow PC takes longer
## than that: its player was thrown out while loading (until 1.28.0). Both ends wait longer, most of all while maps load (`loading`).
const SILENT := 10000 # ms without a sign of life...
const SILENT_LOADING := 45000 # ...and while a map may be loading at either end:
const LOADING_TIME := 60000 # this long after somebody came in or a map was built
const RELIABLE := 0 # ENetMultiplayerPeer keeps the first two channels for itself
const UNRELIABLE := 1
const OWN := 2

var host: ENetConnection # null = closed
var errors := 0
var _server := false
var _status := MultiplayerPeer.CONNECTION_DISCONNECTED
var _id := 1
var _peers := {} # id -> ENetPacketPeer
var _ids := {} # ENetPacketPeer -> id
var _in: Array = [] # packets to hand over: [bytes, from, channel, mode]
var _next := 0 # the first of them not handed over yet
var _target := 0
var _channel := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _refuse := false
var _bad_since := 0
var _loading_until := 0 # 0 = nobody is loading
var _gone: ENetPacketPeer # it left, but its last packets are not handed over yet


## Where this player connects from, "" when unknown.
func address_of(id: int) -> String:
	return (_peers[id] as ENetPacketPeer).get_remote_address() if _peers.has(id) else ""


func serve(port: int, max_clients: int) -> Error:
	host = ENetConnection.new()
	var err := host.create_host_bound("*", port, max_clients)
	if err != OK:
		host = null
		return err
	_server = true
	_id = 1
	_status = MultiplayerPeer.CONNECTION_CONNECTED
	return OK


func connect_to(address: String, port: int) -> Error:
	var ip := address if address.is_valid_ip_address() else IP.resolve_hostname(address)
	if not ip.is_valid_ip_address():
		return ERR_CANT_RESOLVE
	host = ENetConnection.new()
	var err := host.create_host(1)
	if err != OK:
		host = null
		return err
	_id = generate_unique_id()
	var p := host.connect_to_host(ip, port, 0, _id)
	if p == null:
		host.destroy()
		host = null
		return ERR_CANT_CREATE
	_add(1, p)
	_status = MultiplayerPeer.CONNECTION_CONNECTING
	return OK


## The connection to this player (a client has only the server: 1), or null.
func link(id: int) -> ENetPacketPeer:
	return _peers.get(id)


## Round trip in ms, 0 = not known.
func ping(id: int) -> int:
	var p := link(id)
	return 0 if p == null else roundi(p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


func _add(id: int, p: ENetPacketPeer) -> void:
	_peers[id] = p
	_ids[p] = id
	loading() # (the first thing a newcomer does)


## Maps are loading here or at the other end: be patient with everybody for a while.
func loading() -> void:
	_loading_until = Time.get_ticks_msec() + LOADING_TIME
	_be_patient(SILENT_LOADING)


func _be_patient(ms: int) -> void:
	for p: ENetPacketPeer in _peers.values():
		if p.is_active():
			p.set_timeout(32, ms, ms) # (32 = how often it asks again, ENet's own number)


func _drop(id: int) -> void:
	_ids.erase(_peers.get(id))
	_peers.erase(id)


func _poll() -> void:
	if _gone != null:
		var p := _gone
		_gone = null
		_lost(p)
	if _loading_until > 0 and Time.get_ticks_msec() > _loading_until:
		_loading_until = 0
		_be_patient(SILENT)
	var failed := 0
	while host != null:
		var e: Array = host.service(0)
		var what: int = e[0]
		if what == ENetConnection.EVENT_ERROR:
			_note_error()
			failed += 1
			if failed >= 8: # (one player who cannot be reached must not hold up the others)
				return
			continue
		if failed == 0:
			_bad_since = 0
		if what == ENetConnection.EVENT_NONE:
			return
		var p: ENetPacketPeer = e[1]
		match what:
			ENetConnection.EVENT_CONNECT:
				if not _server:
					_status = MultiplayerPeer.CONNECTION_CONNECTED
					peer_connected.emit(1)
				elif _refuse or int(e[2]) < 2 or _peers.has(int(e[2])):
					p.reset()
				else:
					_add(int(e[2]), p)
					peer_connected.emit(int(e[2]))
			ENetConnection.EVENT_DISCONNECT:
				if _get_available_packet_count() > 0: # what it said last comes first ("wrong version", then goodbye)
					_gone = p
					return
				_lost(p)
			ENetConnection.EVENT_RECEIVE:
				var flags := p.get_packet_flags()
				var mode := MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
				if flags & ENetPacketPeer.FLAG_RELIABLE:
					mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
				elif flags & ENetPacketPeer.FLAG_UNSEQUENCED:
					mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
				var bytes := p.get_packet()
				if _ids.has(p):
					_in.append([bytes, _ids[p], int(e[3]), mode])


func _lost(p: ENetPacketPeer) -> void:
	if not _server:
		if _status == MultiplayerPeer.CONNECTION_CONNECTED:
			peer_disconnected.emit(1)
		close()
	elif _ids.has(p):
		var id: int = _ids[p]
		_drop(id)
		peer_disconnected.emit(id)


func _note_error() -> void:
	errors += 1
	var now := Time.get_ticks_msec()
	if _bad_since == 0:
		_bad_since = now
	if errors <= 5 or errors % 500 == 0:
		print("[PH] network: a send or receive failed (%d so far), carrying on" % errors)
	if now - _bad_since > GIVE_UP:
		print("[PH] network: nothing has worked for %d s, giving up" % roundi(GIVE_UP / 1000.0))
		close()


func _close() -> void:
	if host == null:
		return
	var h := host
	host = null
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	for p: ENetPacketPeer in _peers.values():
		if p.get_state() == ENetPacketPeer.STATE_CONNECTED:
			p.peer_disconnect_now(0)
	h.flush()
	_peers.clear()
	_ids.clear()
	_in.clear()
	_next = 0
	_gone = null
	h.destroy()


func _disconnect_peer(id: int, force: bool) -> void:
	var p := link(id)
	if p == null or host == null:
		return
	if force:
		p.peer_disconnect(0)
	else: # once it has what was sent to it, such as the reason
		p.peer_disconnect_later(0)
	host.flush()
	if force:
		_drop(id)
		if not _server:
			close()


# ------------------------------------------------------------------ packets

func _get_available_packet_count() -> int:
	return _in.size() - _next


func _get_packet_script() -> PackedByteArray:
	if _next >= _in.size():
		return PackedByteArray()
	var bytes: PackedByteArray = _in[_next][0]
	_next += 1
	if _next >= _in.size():
		_in.clear()
		_next = 0
	return bytes


func _get_packet_peer() -> int:
	return _in[_next][1] if _next < _in.size() else 1


func _get_packet_channel() -> int:
	return maxi(int(_in[_next][2]) - OWN + 1, 0) if _next < _in.size() else 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return _in[_next][3] if _next < _in.size() else MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _put_packet_script(bytes: PackedByteArray) -> Error:
	if host == null:
		return ERR_UNCONFIGURED
	var channel := UNRELIABLE
	var flags := 0
	match _mode:
		MultiplayerPeer.TRANSFER_MODE_RELIABLE:
			channel = RELIABLE
			flags = ENetPacketPeer.FLAG_RELIABLE
		MultiplayerPeer.TRANSFER_MODE_UNRELIABLE:
			flags = ENetPacketPeer.FLAG_UNSEQUENCED
	if _channel > 0:
		channel = OWN + _channel - 1
	if not _server: # everything goes by way of the server
		return _send(1, channel, bytes, flags)
	if _target > 0:
		return _send(_target, channel, bytes, flags)
	for id: int in _peers:
		if id != -_target:
			_send(id, channel, bytes, flags)
	return OK


func _send(id: int, channel: int, bytes: PackedByteArray, flags: int) -> Error:
	var p := link(id)
	if p == null:
		return ERR_INVALID_PARAMETER
	if p.get_state() != ENetPacketPeer.STATE_CONNECTED: # on its way out
		return ERR_CONNECTION_ERROR
	return p.send(channel, bytes, flags)


func _get_max_packet_size() -> int:
	return 1 << 24


# ------------------------------------------------------------------ what the engine asks

func _is_server() -> bool:
	return _server


func _is_server_relay_supported() -> bool:
	return true


func _get_unique_id() -> int:
	return _id


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _status


func _set_target_peer(id: int) -> void:
	_target = id


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _set_refuse_new_connections(on: bool) -> void:
	_refuse = on


func _is_refusing_new_connections() -> bool:
	return _refuse
