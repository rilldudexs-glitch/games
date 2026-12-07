extends Control
class_name MultiplayerLobbyUI
## Standalone local-Wi-Fi lobby screen. Match scene hookup is provided by match_requested.

const LobbyScript = preload("res://local_wifi_lobby.gd")
const Catalog = preload("res://game_mode_catalog.gd")

signal match_requested(mode_id: String)

var lobby
var _status: Label
var _players: Label
var _ip: LineEdit
var _mode: OptionButton
var _ready_button: Button
var _start_button: Button

func _ready() -> void:
	lobby = LobbyScript.new()
	add_child(lobby)
	lobby.connection_status_changed.connect(_on_status)
	lobby.lobby_changed.connect(_on_lobby_changed)
	lobby.match_start_requested.connect(_on_match_requested)
	_build_ui()

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.035, 0.045, 0.075, 0.98)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 560)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := Label.new()
	title.text = "SLASHING WORLD — LOCAL ROOM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)

	_status = Label.new()
	_status.text = "Offline • Local Wi-Fi only"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)

	var host_button := Button.new()
	host_button.text = "CREATE ROOM"
	host_button.pressed.connect(_on_host_pressed)
	column.add_child(host_button)

	_ip = LineEdit.new()
	_ip.placeholder_text = "Host IPv4 address (example: 192.168.1.10)"
	_ip.text = "192.168.1.10"
	column.add_child(_ip)
	var join_button := Button.new()
	join_button.text = "JOIN ROOM"
	join_button.pressed.connect(_on_join_pressed)
	column.add_child(join_button)

	var mode_label := Label.new()
	mode_label.text = "GAME MODE (host selects)"
	column.add_child(mode_label)
	_mode = OptionButton.new()
	for item in Catalog.all_modes():
		_mode.add_item("%s — %s" % [item.name, item.category])
		_mode.set_item_metadata(_mode.item_count - 1, item.id)
	_mode.item_selected.connect(_on_mode_selected)
	column.add_child(_mode)

	_players = Label.new()
	_players.text = "Players: waiting for room"
	_players.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_players)

	_ready_button = Button.new()
	_ready_button.text = "READY: OFF"
	_ready_button.toggle_mode = true
	_ready_button.toggled.connect(_on_ready_toggled)
	_ready_button.disabled = true
	column.add_child(_ready_button)

	_start_button = Button.new()
	_start_button.text = "START MATCH"
	_start_button.pressed.connect(_on_start_pressed)
	_start_button.disabled = true
	column.add_child(_start_button)

	var note := Label.new()
	note.text = "Both devices must be on the same Wi-Fi network. The host shares its local IPv4 address with the other player."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)

	var back_button := Button.new()
	back_button.text = "DISCONNECT"
	back_button.pressed.connect(_on_disconnect_pressed)
	column.add_child(back_button)

func _on_host_pressed() -> void:
	var result: Error = lobby.host_room()
	if result == OK:
		_ready_button.button_pressed = true
		_mode.disabled = false
		_refresh_buttons()

func _on_join_pressed() -> void:
	var result: Error = lobby.join_room(_ip.text.strip_edges())
	if result == OK:
		_mode.disabled = true
		_ready_button.button_pressed = false
		_refresh_buttons()

func _on_mode_selected(index: int) -> void:
	if not lobby.is_host:
		return
	var mode_id := String(_mode.get_item_metadata(index))
	lobby.host_select_mode(mode_id)

func _on_ready_toggled(value: bool) -> void:
	lobby.set_ready(value)
	_ready_button.text = "READY: ON" if value else "READY: OFF"
	_refresh_buttons()

func _on_start_pressed() -> void:
	if not lobby.host_start_match():
		_status.text = "Need two connected players, both READY."
		return
	_status.text = "Match start sent to both devices."

func _on_disconnect_pressed() -> void:
	lobby.disconnect_room()
	_ready_button.button_pressed = false
	_ready_button.disabled = true
	_mode.disabled = true
	_start_button.disabled = true
	_players.text = "Players: waiting for room"

func _on_status(value: String) -> void:
	_status.text = value.replace("_", " ").capitalize()
	if value in ["connection_failed", "host_disconnected"]:
		_ready_button.button_pressed = false
	_refresh_buttons()

func _on_lobby_changed(snapshot: Dictionary, mode_id: String) -> void:
	var lines: PackedStringArray = ["Players: %d/2" % snapshot.size()]
	for player in snapshot.values():
		var ready_text := "READY" if bool(player.get("ready", false)) else "NOT READY"
		lines.append("• %s — %s" % [String(player.get("name", "Player")), ready_text])
	_players.text = "\n".join(lines)
	for i in _mode.item_count:
		if String(_mode.get_item_metadata(i)) == mode_id:
			_mode.select(i)
			break
	_refresh_buttons()

func _on_match_requested(mode_id: String) -> void:
	match_requested.emit(mode_id)
	_status.text = "Mode selected: %s. Connect this signal to the match scene." % mode_id.replace("_", " ").capitalize()

func _refresh_buttons() -> void:
	var connected := multiplayer.multiplayer_peer != null
	_ready_button.disabled = not connected
	_start_button.disabled = not lobby.is_host or lobby.players.size() < 2
	_mode.disabled = not lobby.is_host
