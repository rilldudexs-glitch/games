extends Node
class_name LocalWifiLobby
## LAN-only two-player lobby foundation. Host is authoritative.
## Joiners connect using the host device's local IPv4 address.

signal connection_status_changed(status: String)
signal lobby_changed(players: Dictionary, selected_mode: String)
signal match_start_requested(mode_id: String)

const DEFAULT_PORT := 24560
const MAX_REMOTE_PLAYERS := 1

var selected_mode := "slashing_duel"
var room_name := "Slashing World Room"
var is_host := false
var room_active := false
var local_ready := false
var players: Dictionary = {}

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_room(port: int = DEFAULT_PORT, name: String = "Slashing World Room") -> Error:
	disconnect_room()
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_server(port, MAX_REMOTE_PLAYERS)
	if result != OK:
		connection_status_changed.emit("host_failed:%s" % error_string(result))
		return result
	multiplayer.multiplayer_peer = peer
	is_host = true
	room_active = true
	room_name = name.strip_edges() if not name.strip_edges().is_empty() else "Slashing World Room"
	local_ready = true
	players = {1: {"name": "Host", "ready": true, "peer_id": 1}}
	lobby_changed.emit(players.duplicate(true), selected_mode)
	connection_status_changed.emit("hosting")
	return OK

func join_room(host_ip: String, port: int = DEFAULT_PORT) -> Error:
	disconnect_room()
	if not host_ip.is_valid_ip_address():
		connection_status_changed.emit("invalid_host_ip")
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(host_ip, port)
	if result != OK:
		connection_status_changed.emit("join_failed:%s" % error_string(result))
		return result
	multiplayer.multiplayer_peer = peer
	is_host = false
	room_active = true
	local_ready = false
	connection_status_changed.emit("connecting")
	return OK

func disconnect_room() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	is_host = false
	room_active = false
	local_ready = false
	players.clear()
	lobby_changed.emit(players.duplicate(true), selected_mode)

func set_ready(ready: bool) -> void:
	local_ready = ready
	if is_host:
		players[1] = {"name": "Host", "ready": ready, "peer_id": 1}
		_broadcast_lobby()
	elif multiplayer.multiplayer_peer != null:
		request_ready.rpc_id(1, ready)

@rpc("any_peer", "reliable")
func request_ready(ready: bool) -> void:
	if not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender):
		return
	players[sender]["ready"] = ready
	_broadcast_lobby()

func host_select_mode(mode_id: String) -> bool:
	if not is_host or not _mode_exists(mode_id):
		return false
	selected_mode = mode_id
	broadcast_mode.rpc(mode_id)
	_broadcast_lobby()
	return true

@rpc("authority", "call_local", "reliable")
func broadcast_mode(mode_id: String) -> void:
	if _mode_exists(mode_id):
		selected_mode = mode_id
		lobby_changed.emit(players.duplicate(true), selected_mode)

func host_start_match() -> bool:
	if not is_host or players.size() < 2:
		return false
	for player in players.values():
		if not bool(player.get("ready", false)):
			return false
	start_match.rpc(selected_mode)
	return true

@rpc("authority", "call_local", "reliable")
func start_match(mode_id: String) -> void:
	if _mode_exists(mode_id):
		match_start_requested.emit(mode_id)

func _on_peer_connected(peer_id: int) -> void:
	if not is_host:
		return
	players[peer_id] = {"name": "Player %d" % peer_id, "ready": false, "peer_id": peer_id}
	_broadcast_lobby()

func _on_peer_disconnected(peer_id: int) -> void:
	if is_host:
		players.erase(peer_id)
		_broadcast_lobby()
		connection_status_changed.emit("player_left:%d" % peer_id)

func _on_connected_to_server() -> void:
	connection_status_changed.emit("connected")

func _on_connection_failed() -> void:
	connection_status_changed.emit("connection_failed")
	disconnect_room()

func _on_server_disconnected() -> void:
	connection_status_changed.emit("host_disconnected")
	disconnect_room()

func _broadcast_lobby() -> void:
	lobby_changed.emit(players.duplicate(true), selected_mode)
	update_lobby.rpc(players, selected_mode)

@rpc("authority", "call_local", "reliable")
func update_lobby(snapshot: Dictionary, mode_id: String) -> void:
	players = snapshot.duplicate(true)
	selected_mode = mode_id
	lobby_changed.emit(players.duplicate(true), selected_mode)

func _mode_exists(mode_id: String) -> bool:
	var catalog = load("res://game_mode_catalog.gd")
	return not catalog.get_mode(mode_id).is_empty()
