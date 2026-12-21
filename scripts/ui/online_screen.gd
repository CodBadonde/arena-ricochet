class_name OnlineScreen
extends Control
## Online lobby (D-037): pick a server (or host on this phone), then quick
## match or a private room with a join code. When the server starts the match,
## Main switches to it (Online.match_ready).

signal back_requested
signal fighter_requested

const MODES: Array[String] = ["ELIMINATION", "CAPTURE"]

var _name_edit: LineEdit
var _server_edit: LineEdit
var _host_button: Button
var _host_note: Label
var _code_edit: LineEdit
var _status: Label
var _lobby_box: VBoxContainer
var _mode: int = NetProtocol.MODE_ELIMINATION
var _bots: int = 2
var _busy: bool = false


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_02().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.84))

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 60)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 22)
	margin.add_child(main)
	main.add_child(UiKit.screen_header("ONLINE", func() -> void: back_requested.emit()))

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 36)
	main.add_child(cols)
	cols.add_child(_build_setup_panel())
	cols.add_child(_build_play_panel())

	Online.status_changed.connect(_on_status)
	Online.failed.connect(_on_failed)
	Online.lobby_changed.connect(_show_lobby)
	_refresh_host()
	if not Online.lobby.is_empty():
		_show_lobby(Online.lobby)
	UiKit.animate_in(main, 0.05, Vector2(0, 40))


func _panel(width: float) -> Array:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_box())
	panel.custom_minimum_size.x = width
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 30)
	panel.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	pad.add_child(box)
	return [panel, box]


func _edit(text: String, placeholder: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(0, 78)
	e.add_theme_font_size_override("font_size", 36)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.select_all_on_focus = true
	return e


func _build_setup_panel() -> Control:
	var parts: Array = _panel(760)
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.label("YOUR NAME", 28, UiKit.TEXT_DIM))
	_name_edit = _edit(GameSettings.online_name, Online.player_name())
	_name_edit.max_length = 14
	_name_edit.text_changed.connect(func(t: String) -> void: GameSettings.online_name = t)
	box.add_child(_name_edit)

	box.add_child(UiKit.label("GAME SERVER ADDRESS", 28, UiKit.TEXT_DIM))
	_server_edit = _edit(GameSettings.server_address, "e.g. 203.0.113.10")
	_server_edit.text_changed.connect(func(t: String) -> void: GameSettings.server_address = t.strip_edges())
	box.add_child(_server_edit)
	_host_button = UiKit.button("HOST ON THIS PHONE", _toggle_host, 0)
	box.add_child(_host_button)
	_host_note = UiKit.label("", 26, UiKit.TEXT_DIM)
	_host_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_host_note)

	box.add_child(UiKit.label("MODE", 28, UiKit.TEXT_DIM))
	var tab_row := HBoxContainer.new()
	var tabs: Array[Button] = UiKit.tabs(MODES, func(i: int) -> void:
		_mode = NetProtocol.MODE_CAPTURE if i == 1 else NetProtocol.MODE_ELIMINATION, 340)
	for t: Button in tabs:
		tab_row.add_child(t)
	tabs[0].button_pressed = true
	box.add_child(tab_row)
	box.add_child(UiKit.label("FIGHTER", 28, UiKit.TEXT_DIM))
	box.add_child(_fighter_row())
	return parts[0]


## Your fighter's portrait and name, with a button to the online fighter select.
func _fighter_row() -> Control:
	var cid: String = GameSettings.player_character
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var tex: Texture2D = GameArt.portrait(cid)
	if tex != null:
		var pic: TextureRect = GameArt.rect(tex, Vector2(96, 96))
		row.add_child(pic)
	var name_label := UiKit.label(CharacterRoster.display_name(cid), 40, CharacterRoster.accent(cid), 8)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	var change: Button = UiKit.button("CHANGE", func() -> void: fighter_requested.emit(), 220)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(change)
	return row


func _build_play_panel() -> Control:
	var parts: Array = _panel(0)
	var panel: PanelContainer = parts[0]
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box: VBoxContainer = parts[1]
	var quick: Button = UiKit.primary_button("QUICK MATCH", _quick_match, 0)
	quick.custom_minimum_size.y = 110
	quick.add_theme_font_size_override("font_size", 48)
	box.add_child(quick)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(UiKit.button("CREATE ROOM", _create_room, 330))
	_code_edit = _edit("", "ROOM CODE")
	_code_edit.max_length = NetProtocol.CODE_LENGTH
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.text_changed.connect(func(t: String) -> void:
		var clean: String = NetProtocol.clean_code(t)
		if clean != t:
			_code_edit.text = clean
			_code_edit.caret_column = clean.length())
	row.add_child(_code_edit)
	row.add_child(UiKit.button("JOIN", _join_room, 170))
	box.add_child(row)
	_status = UiKit.label("Quick match finds other players. Bots fill empty seats after %d s." % int(NetProtocol.QUICK_WAIT), 28, UiKit.TEXT_DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_lobby_box = VBoxContainer.new()
	_lobby_box.add_theme_constant_override("separation", 10)
	_lobby_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_lobby_box)
	return panel


# --- Actions ------------------------------------------------------------------------------

func _address() -> String:
	return "127.0.0.1" if Online.is_hosting() else _server_edit.text.strip_edges()


func _quick_match() -> void:
	GameSettings.save_settings()
	Online.request(_address(), [NetProtocol.C_QUICK, _mode])


func _create_room() -> void:
	GameSettings.save_settings()
	Online.request(_address(), [NetProtocol.C_CREATE, _mode, GameSettings.arena_id])


func _join_room() -> void:
	var code: String = NetProtocol.clean_code(_code_edit.text)
	if code.length() != NetProtocol.CODE_LENGTH:
		_on_failed("Room codes have %d letters" % NetProtocol.CODE_LENGTH)
		return
	GameSettings.save_settings()
	Online.request(_address(), [NetProtocol.C_JOIN, code])


func _toggle_host() -> void:
	if Online.is_hosting():
		Online.stop_hosting()
	else:
		Online.host_here()
	_refresh_host()


func _refresh_host() -> void:
	var hosting: bool = Online.is_hosting()
	_host_button.text = "STOP HOSTING" if hosting else "HOST ON THIS PHONE"
	_server_edit.editable = not hosting
	if hosting:
		var addrs: Array[String] = Online.local_addresses()
		_host_note.text = "This phone is the server. Friends on the same Wi-Fi type: %s" % (
			", ".join(addrs) if not addrs.is_empty() else "(no Wi-Fi address found)")
		_host_note.add_theme_color_override("font_color", UiKit.GOOD)
	else:
		_host_note.text = "Or type the address of a game server."
		_host_note.add_theme_color_override("font_color", UiKit.TEXT_DIM)


func _on_status(text: String) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", UiKit.TEXT_DIM)


func _on_failed(text: String) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", UiKit.DANGER)
	Sound.play("ui_back", 0.6)


# --- Lobby ------------------------------------------------------------------------------

func _show_lobby(info: Dictionary) -> void:
	for c: Node in _lobby_box.get_children():
		c.queue_free()
	if info.is_empty():
		return
	var mode_name: String = MODES[1] if int(info.get("mode", 0)) == NetProtocol.MODE_CAPTURE else MODES[0]
	var players: Array = info.get("players", [])
	if bool(info.get("queue", false)):
		_on_status("Finding players for %s…  bots join in %d s" % [mode_name, ceili(float(info.get("wait", 0.0)))])
	else:
		_on_status("Room ready. Share the code; the host starts the match.")
		var code := UiKit.label("ROOM  %s" % str(info.get("code", "")), 64, UiKit.ACCENT, 10)
		code.add_theme_color_override("font_outline_color", Color("2a1300"))
		_lobby_box.add_child(code)
		_lobby_box.add_child(UiKit.label("%s  •  %d / %d players" % [mode_name, players.size(), int(info.get("max", 8))], 28, UiKit.TEXT_DIM))
	for p: Dictionary in players:
		var line := UiKit.label("%s   %s%s" % [str(p.get("name", "")), CharacterRoster.display_name(str(p.get("character", ""))),
			"   (HOST)" if bool(p.get("host", false)) else ""], 32, UiKit.TEXT)
		_lobby_box.add_child(line)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	if bool(info.get("you_host", false)):
		var bots_label := UiKit.label("BOTS %d" % _bots, 32, UiKit.TEXT)
		buttons.add_child(UiKit.button("-", func() -> void:
			_bots = maxi(0, _bots - 1)
			bots_label.text = "BOTS %d" % _bots, 80))
		buttons.add_child(bots_label)
		buttons.add_child(UiKit.button("+", func() -> void:
			_bots = mini(NetProtocol.MAX_PLAYERS - 1, _bots + 1)
			bots_label.text = "BOTS %d" % _bots, 80))
		buttons.add_child(UiKit.primary_button("START", func() -> void: Online.client.start_room(_bots), 260))
	buttons.add_child(UiKit.with_sound(UiKit.button("LEAVE", func() -> void:
		Online.leave()
		_show_lobby({})
		_on_status("Left."), 220), "ui_back"))
	_lobby_box.add_child(buttons)
