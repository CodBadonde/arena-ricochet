class_name OnlineScreen
extends Control
## Online lobby (D-037, D-040). Home: your fighter, the mode, QUICK MATCH and
## private rooms. Once you are in a queue or room the right side becomes seats
## that fill up. When the server starts the match, Main switches to it
## (Online.match_ready). The server itself is out of sight: WI-FI PLAY has what
## friends on one network need, and the raw address is a developer tool.

signal back_requested
signal fighter_requested

## What to do on arrival, from the match setup (D-061): "quick" joins the queue,
## "create" opens a room, "" shows the choices.
var action: String = ""

var _name_edit: LineEdit
var _server_edit: LineEdit
var _code_edit: LineEdit
var _you: Control
var _home: VBoxContainer
var _lobby: VBoxContainer
var _status: Label
var _lobby_title: Label
var _lobby_note: Label
var _seat_grid: GridContainer
var _seats: Array[SeatCard] = []
var _host_row: HBoxContainer
var _bots_label: Label
var _wifi: Control
var _bots: int = 2
var _last_info: Dictionary = {}


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = GameArt.ui("matchmaking")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.3))
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 22)
	margin.add_child(main)
	main.add_child(UiKit.screen_header("PLAY ONLINE", func() -> void: back_requested.emit()))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 32)
	main.add_child(cols)
	_you = _build_you()
	cols.add_child(_you)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_home = _build_home()
	right.add_child(_home)
	_lobby = _build_lobby()
	right.add_child(_lobby)
	_status = UiKit.label("", 26, UiKit.TEXT_DIM, 4)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_status)

	Online.status_changed.connect(_on_status)
	Online.failed.connect(_on_failed)
	Online.lobby_changed.connect(_show_lobby)
	_show_lobby(Online.lobby)
	_default_status()
	if Online.lost_message != "":
		_on_failed(Online.lost_message)
		Online.lost_message = ""
	UiKit.animate_in(main, 0.05, Vector2(0, 40))
	match action:
		"quick":
			_quick_match.call_deferred()
		"create":
			_create_room.call_deferred()


func _edit(text: String, placeholder: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(0, 84)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 36)
	var box: StyleBoxFlat = UiKit.box(Color(0, 0, 0, 0.5), 16, Color(UiKit.ACCENT_2, 0.45), 3)
	e.add_theme_stylebox_override("normal", box)
	e.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0.0), 16, UiKit.ACCENT, 3))
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.select_all_on_focus = true
	return e


# --- Your fighter ------------------------------------------------------------------

func _build_you() -> Control:
	var cid: String = GameSettings.player_character
	var accent: Color = CharacterRoster.accent(cid)
	var card: PanelContainer = UiKit.framed_card(accent)
	card.custom_minimum_size.x = 440
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var stage := HeroStage.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	box.add_child(stage)
	stage.set_character(cid, false, PlayerProfile.skin_of(cid))
	var fighter := UiKit.label(CharacterRoster.display_name(cid), 50, accent.lightened(0.35), 12)
	fighter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(fighter)
	var change: Button = UiKit.button("CHANGE HERO", func() -> void: fighter_requested.emit(), 0)
	change.custom_minimum_size.y = 80
	change.add_theme_font_size_override("font_size", 28)
	box.add_child(change)
	var cap := UiKit.label("YOUR NAME", 20, UiKit.TEXT_DIM)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cap)
	_name_edit = _edit(PlayerProfile.data.player_name, "YOUR NAME")
	_name_edit.max_length = 14
	_name_edit.text_changed.connect(PlayerProfile.rename)
	box.add_child(_name_edit)
	return card


# --- Home ----------------------------------------------------------------------------

func _build_home() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 24)

	var quick_card: PanelContainer = UiKit.framed_card(UiKit.GOOD)
	quick_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quick_card.size_flags_stretch_ratio = 1.25
	box.add_child(quick_card)
	var quick_box := VBoxContainer.new()
	quick_box.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_box.add_theme_constant_override("separation", 22)
	quick_card.add_child(quick_box)
	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 20)
	var tabs: Array[Button] = UiKit.tabs(MatchSetup.MODES.map(func(m: Dictionary) -> String: return m["name"]),
		func(i: int) -> void: GameSettings.paint_mode = MatchSetup.MODES[i]["mode"], 380)
	for t: Button in tabs:
		tab_row.add_child(t)
	tabs[1 if _mode() == NetProtocol.MODE_CAPTURE else 0].button_pressed = true
	var sizes: Array[Button] = UiKit.tabs(NetProtocol.QUICK_SIZES.map(func(n: int) -> String: return NetProtocol.size_name(n)),
		func(i: int) -> void: GameSettings.quick_seats = NetProtocol.QUICK_SIZES[i], 220)
	var size_row := HBoxContainer.new()
	size_row.alignment = BoxContainer.ALIGNMENT_CENTER
	size_row.add_theme_constant_override("separation", 20)
	for t: Button in sizes:
		size_row.add_child(t)
	sizes[NetProtocol.QUICK_SIZES.find(NetProtocol.valid_seats(GameSettings.quick_seats))].button_pressed = true
	quick_box.add_child(tab_row)
	quick_box.add_child(size_row)
	var quick: Button = UiKit.primary_button("QUICK MATCH", _quick_match, 780, UiKit.GOOD)
	quick.custom_minimum_size.y = 150
	quick.add_theme_font_size_override("font_size", 68)
	quick.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quick_box.add_child(quick)
	var quick_note := UiKit.label("Bots take any empty seats. The biggest battles pay the most Trophies.", 26, UiKit.TEXT)
	quick_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick_box.add_child(quick_note)

	var rooms := HBoxContainer.new()
	rooms.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rooms.add_theme_constant_override("separation", 24)
	box.add_child(rooms)
	var create: VBoxContainer = _room_card(rooms, "PLAY WITH FRIENDS", "Open a private room for up to %d and share its code." % NetProtocol.MAX_PLAYERS)
	create.add_child(UiKit.primary_button("CREATE ROOM", _create_room, 0))
	var join: VBoxContainer = _room_card(rooms, "GOT A CODE?", "Type the %d characters your friend sent you." % NetProtocol.CODE_LENGTH)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 14)
	_code_edit = _edit("", "CODE")
	_code_edit.custom_minimum_size.y = 104
	_code_edit.add_theme_font_size_override("font_size", 46)
	_code_edit.max_length = NetProtocol.CODE_LENGTH
	_code_edit.text_changed.connect(func(t: String) -> void:
		var clean: String = NetProtocol.clean_code(t)
		if clean != t:
			_code_edit.text = clean
			_code_edit.caret_column = clean.length())
	join_row.add_child(_code_edit)
	join_row.add_child(UiKit.primary_button("JOIN", _join_room, 190))
	join.add_child(join_row)

	var wifi: Button = UiKit.button("WI-FI PLAY", _open_wifi, 300)
	wifi.custom_minimum_size.y = 76
	wifi.add_theme_font_size_override("font_size", 26)
	wifi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(wifi)
	return box


func _room_card(parent: Control, title: String, text: String) -> VBoxContainer:
	var card: PanelContainer = UiKit.framed_card(UiKit.ACCENT_2)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	var head := UiKit.label(title, 34, UiKit.ACCENT_2, 8)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var note := UiKit.label(text, 22, UiKit.TEXT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	return box


# --- Wi-Fi play ------------------------------------------------------------------------

func _open_wifi() -> void:
	_wifi = UiKit.dim_layer(0.8)
	add_child(_wifi)
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	_wifi.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 1100
	panel.add_theme_stylebox_override("panel", GameArt.panel_box())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title := UiKit.label("WI-FI PLAY", 54, UiKit.ACCENT, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var addrs: Array[String] = Online.local_addresses()
	var steps := UiKit.label("Everyone joins the same Wi-Fi. One of you taps CREATE ROOM and tells the others the room code and this Wi-Fi address: %s" % (
		addrs[0] if not addrs.is_empty() else "(no Wi-Fi found)"), 28, UiKit.TEXT)
	steps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	steps.custom_minimum_size.x = 1000
	box.add_child(steps)
	box.add_child(UiKit.label("JOINING A FRIEND? TYPE THE WI-FI ADDRESS FROM THEIR SCREEN", 24, UiKit.ACCENT_2))
	_server_edit = _edit("" if Online.uses_own_phone() else GameSettings.server_address, "192.168.1.20")
	_server_edit.text_changed.connect(func(t: String) -> void: GameSettings.server_address = t.strip_edges())
	box.add_child(_server_edit)
	var hint := UiKit.label("Leave it empty to host games on this phone.", 22, UiKit.TEXT_DIM)
	box.add_child(hint)
	var done: Button = UiKit.primary_button("DONE", func() -> void:
		GameSettings.save_settings()
		_wifi.queue_free()
		_default_status(), 340)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(done)


# --- Actions ------------------------------------------------------------------------------

func _go(command: Array) -> void:
	GameSettings.save_settings()
	var address: String = Online.play_address()
	if address != "":
		Online.request(address, command)


## The mode picked last, here or in the match setup.
func _mode() -> int:
	return NetProtocol.MODE_CAPTURE if GameSettings.paint_mode == GameSettings.PAINT_CAPTURE else NetProtocol.MODE_ELIMINATION


func _quick_match() -> void:
	_go([NetProtocol.C_QUICK, _mode(), GameSettings.arena_id, GameSettings.quick_seats])


func _create_room() -> void:
	_go([NetProtocol.C_CREATE, _mode(), GameSettings.arena_id])


func _join_room() -> void:
	var code: String = NetProtocol.clean_code(_code_edit.text)
	if code.length() != NetProtocol.CODE_LENGTH:
		_on_failed("Room codes have %d characters" % NetProtocol.CODE_LENGTH)
		return
	_go([NetProtocol.C_JOIN, code])


func _default_status() -> void:
	if Online.uses_own_phone():
		_on_status("Worldwide servers are not open yet. For now you play bots here, or friends on your Wi-Fi.")
	else:
		_on_status("")


func _on_status(text: String) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", UiKit.TEXT_DIM)


func _on_failed(text: String) -> void:
	if Online.lobby.is_empty():
		_show_lobby({})
	_status.text = text
	_status.add_theme_color_override("font_color", UiKit.DANGER)
	Sound.play("ui_back", 0.6)


# --- Lobby ------------------------------------------------------------------------------

func _build_lobby() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 16)
	_lobby_title = UiKit.label("", 64, UiKit.ACCENT, 14)
	_lobby_title.add_theme_color_override("font_outline_color", Color("2a1300"))
	_lobby_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_lobby_title)
	_lobby_note = UiKit.label("", 28, UiKit.TEXT, 5)
	_lobby_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_lobby_note)
	_seat_grid = GridContainer.new()
	_seat_grid.columns = 4
	_seat_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_seat_grid.add_theme_constant_override("h_separation", 18)
	_seat_grid.add_theme_constant_override("v_separation", 18)
	box.add_child(_seat_grid)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)
	_host_row = HBoxContainer.new()
	_host_row.add_theme_constant_override("separation", 16)
	buttons.add_child(_host_row)
	_host_row.add_child(UiKit.button("-", _change_bots.bind(-1), 96))
	_bots_label = UiKit.label("", 34, UiKit.TEXT, 6)
	_bots_label.custom_minimum_size.x = 150
	_bots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_host_row.add_child(_bots_label)
	_host_row.add_child(UiKit.button("+", _change_bots.bind(1), 96))
	_host_row.add_child(UiKit.primary_button("START", func() -> void: Online.client.start_room(_bots), 340, UiKit.GOOD))
	buttons.add_child(UiKit.with_sound(UiKit.button("LEAVE", func() -> void:
		Online.leave()
		_show_lobby({})
		_default_status(), 240), "ui_back"))
	return box


func _change_bots(by: int) -> void:
	var people: int = (_last_info.get("players", []) as Array).size()
	_bots = clampi(_bots + by, 0, NetProtocol.MAX_PLAYERS - people)
	_show_lobby(_last_info)


func _show_lobby(info: Dictionary) -> void:
	_last_info = info
	_home.visible = info.is_empty()
	_lobby.visible = not info.is_empty()
	if info.is_empty():
		_you.visible = true
		for s: SeatCard in _seats:
			s.set_player({})
		return
	var mode_name: String = MatchSetup.mode_name(GameSettings.PAINT_CAPTURE if int(info.get("mode", 0)) == NetProtocol.MODE_CAPTURE else GameSettings.PAINT_OFF)
	var players: Array = info.get("players", [])
	var queue: bool = info.get("queue", false)
	var hosting: bool = info.get("you_host", false)
	var seat_count: int = maxi(int(info.get("seats", NetProtocol.QUICK_DEFAULT)), players.size()) if queue else NetProtocol.MAX_PLAYERS
	var bot_seats: int = 0
	_host_row.visible = hosting
	# You already have a seat, and the art behind leaves its middle free for this
	_you.visible = not queue
	_on_status("")
	if queue:
		var wait: int = ceili(float(info.get("wait", 0.0)))
		_lobby_title.text = "FINDING PLAYERS"
		_lobby_note.text = "%s  •  %s  •  %s" % [mode_name, NetProtocol.size_name(seat_count), "starts in %d s or when full" % wait if wait > 0 else "starting"]
		# Bots take the empty seats one by one in the last seconds
		bot_seats = clampi(seat_count - players.size() - wait + 1, 0, seat_count - players.size())
	else:
		_lobby_title.text = "ROOM CODE  %s" % str(info.get("code", ""))
		_lobby_note.text = "%s  •  %d of %d players  •  %s" % [mode_name, players.size(), seat_count,
			"send friends the code, then press START" if hosting else "waiting for the host to start"]
		if hosting:
			_bots = clampi(_bots, 0, seat_count - players.size())
			bot_seats = _bots
			_bots_label.text = "%d BOT%s" % [_bots, "" if _bots == 1 else "S"]
	while _seats.size() < seat_count:
		var seat := SeatCard.new()
		_seats.append(seat)
		_seat_grid.add_child(seat)
	for i: int in _seats.size():
		var seat: SeatCard = _seats[i]
		seat.visible = i < seat_count
		seat.empty_text = "SEARCHING" if queue else "OPEN SEAT"
		if i < players.size():
			var p: Dictionary = players[i]
			seat.set_player({"name": str(p.get("name", "")), "character": str(p.get("character", "")),
				"look": PlayerLook.clean(p.get("look", {})),
				"host": bool(p.get("host", false)), "you": int(p.get("peer", -1)) == Online.client.peer_id})
		elif i < players.size() + bot_seats:
			seat.set_player({"name": "BOT", "bot": true})
		else:
			seat.set_player({})
