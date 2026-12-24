class_name MatchLobby
extends Control
## The whole-screen lobby before an online match (D-086). It shows whatever the
## server last said (NetProtocol.S_LOBBY): looking for players, a private room,
## the hero picks, and a last look at everyone. Two players face each other,
## three or four stand side by side, more stand in two rows. You are always first.

signal left

const TOP: float = 148.0
const TRAY_HEIGHT: float = 252.0
const ROOM_HEIGHT: float = 112.0
const EDGE: float = 28.0
const GAP: float = 18.0
const VERSUS_GAP: float = 96.0

var info: Dictionary = {}

var _phase: String = ""
var _left: float = 0.0  # seconds on the clock
var _span: float = 1.0  # what the clock started at
var _bots: int = 2
var _last_tick: int = -1
var _seats: Array[LobbySeat] = []
var _people: int = 0
var _backdrop: TextureRect
var _seat_layer: Control
var _versus: Label
var _clock: LobbyClock
var _title: Label
var _note: Label
var _head: HBoxContainer
var _arena_name: Label
var _mode_name: Label
var _arena_pic: TextureRect
var _tray: HeroTray
var _host_row: HBoxContainer
var _bots_label: Label


func _ready() -> void:
	UiKit.full_rect(self)
	_backdrop = TextureRect.new()
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(_backdrop)
	add_child(_backdrop)
	add_child(UiKit.dim_layer(0.55))
	_seat_layer = Control.new()
	_seat_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_seat_layer)
	add_child(_seat_layer)
	_versus = UiKit.label("VS", 120, UiKit.ACCENT, 30)
	_versus.add_theme_color_override("font_outline_color", Color("2a1300"))
	_versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_versus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_versus.size = Vector2(260, 160)
	_versus.pivot_offset = _versus.size / 2.0
	add_child(_versus)
	_build_header()
	_build_host_row()
	_tray = HeroTray.new()
	_tray.picked.connect(func(id: String, lock: bool) -> void:
		Online.client.send_pick(id, lock, PlayerProfile.skin_of(id))
		_show_seats())
	add_child(_tray)
	resized.connect(_layout)
	_layout()


func _build_header() -> void:
	var leave: Button = UiKit.with_sound(UiKit.button("LEAVE", func() -> void: left.emit(), 220), "ui_back")
	leave.name = "Leave"
	leave.position = Vector2(UiKit.SAFE_X, 36)
	leave.custom_minimum_size.y = 84
	add_child(leave)
	_head = HBoxContainer.new()
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 24)
	UiKit.place(_head, Vector2(0.5, 0), Vector2(-600, 18), Vector2(1200, 116))
	add_child(_head)
	_clock = LobbyClock.new()
	_head.add_child(_clock)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -4)
	_head.add_child(words)
	_title = UiKit.label("", 58, UiKit.ACCENT, 14)
	_title.add_theme_color_override("font_outline_color", Color("2a1300"))
	_note = UiKit.label("", 25, UiKit.TEXT, 6)
	for l: Label in [_title, _note]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(l)
	# Where and how we play, top right
	var where := HBoxContainer.new()
	where.alignment = BoxContainer.ALIGNMENT_END
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	where.add_theme_constant_override("separation", 14)
	UiKit.place(where, Vector2(1, 0), Vector2(-UiKit.SAFE_X - 480, 30), Vector2(480, 96))
	add_child(where)
	var arena_box := VBoxContainer.new()
	arena_box.alignment = BoxContainer.ALIGNMENT_CENTER
	arena_box.add_theme_constant_override("separation", 0)
	where.add_child(arena_box)
	_mode_name = UiKit.label("", 24, UiKit.ACCENT_2, 6)
	_arena_name = UiKit.label("", 28, UiKit.TEXT, 6)
	for l: Label in [_mode_name, _arena_name]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		arena_box.add_child(l)
	_arena_pic = GameArt.rect(null, Vector2(164, 92))
	_arena_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	where.add_child(_arena_pic)


func _build_host_row() -> void:
	_host_row = HBoxContainer.new()
	_host_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_host_row.add_theme_constant_override("separation", 18)
	add_child(_host_row)
	_host_row.add_child(UiKit.button("-", _change_bots.bind(-1), 100))
	_bots_label = UiKit.label("", 36, UiKit.TEXT, 6)
	_bots_label.custom_minimum_size.x = 170
	_bots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bots_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_host_row.add_child(_bots_label)
	_host_row.add_child(UiKit.button("+", _change_bots.bind(1), 100))
	var start: Button = UiKit.primary_button("PICK HEROES", func() -> void: Online.client.start_room(_bots), 460, UiKit.GOOD)
	start.name = "StartRoom"
	_host_row.add_child(start)


func _change_bots(by: int) -> void:
	_bots += by
	show_info(info)


# --- What the server says ------------------------------------------------------------------

func show_info(news: Dictionary) -> void:
	var before: String = _phase
	info = news
	_phase = str(info.get("phase", "room"))
	if _phase != before:
		_enter_phase()
	var players: Array = info.get("players", [])
	_people = players.size()
	match _phase:
		"queue":
			_set_clock(float(info.get("wait", 0.0)), NetProtocol.quick_wait(_seat_count()))
			_title.text = "FINDING PLAYERS"
			_note.text = "%d of %d here. Bots take the seats left over." % [mini(_people, _seat_count()), _seat_count()]
		"room":
			_title.text = "ROOM CODE  %s" % str(info.get("code", ""))
			var hosting: bool = info.get("you_host", false)
			_host_row.visible = hosting
			_bots = clampi(_bots, 1 if _people < 2 else 0, NetProtocol.MAX_PLAYERS - _people)
			_bots_label.text = "%d BOT%s" % [_bots, "" if _bots == 1 else "S"]
			_note.text = "Send friends the code, then pick heroes together." if hosting else "The host starts the hero picks."
		"pick":
			_set_clock(float(info.get("time", 0.0)), NetProtocol.PICK_TIME)
			var mine: Dictionary = _my_entry()
			var taken: Array[String] = []
			for p: Dictionary in players:
				if p.get("locked", false):
					taken.append(str(p.get("character", "")))
			_tray.update_picks(taken, str(mine.get("character", "")), mine.get("locked", false))
			var waiting: int = players.filter(func(p: Dictionary) -> bool: return not p.get("locked", false)).size()
			_title.text = "PICK YOUR HERO" if not mine.get("locked", false) else "LOCKED IN!"
			_note.text = "Only one of each hero. First to lock in gets it." if not mine.get("locked", false) else "Waiting for %d more." % waiting
		"ready":
			_set_clock(float(info.get("time", 0.0)), NetProtocol.READY_TIME)
			_title.text = "GET READY!"
			_note.text = MatchSetup.MODES[1 if _capture() else 0]["win"]
	_show_seats()


## The connection dropped during the picks; our seat is kept for now.
func show_reconnecting() -> void:
	_title.text = "RECONNECTING"
	_note.text = "Your seat is kept."


func _enter_phase() -> void:
	_last_tick = -1
	var known: bool = _phase in ["pick", "ready"]
	var arena: String = str(info.get("arena", "random"))
	_backdrop.texture = load(ArenaLayout.by_id(arena).background_path) if known else GameArt.ui("matchmaking")
	_arena_pic.visible = known
	_arena_pic.texture = _backdrop.texture if known else null
	_arena_name.visible = _phase != "queue"
	_arena_name.text = MatchSetup.arena_name(arena)
	_mode_name.text = "%s  •  %s" % [MatchSetup.MODES[1 if _capture() else 0]["name"], NetProtocol.size_name(_seat_count())] if _phase != "room" \
			else String(MatchSetup.MODES[1 if _capture() else 0]["name"])
	_clock.visible = _phase != "room"
	_host_row.visible = false
	if _phase == "pick":
		_tray.show()
		UiKit.animate_in(_tray, 0.0, Vector2(0, 120), 0.4)
		Sound.play("match_found", 0.9)
	elif _phase == "ready":
		Sound.play("match_found", 0.9, 1.12)
		Haptics.pulse(40, 0.6)
	_tray.visible = _phase == "pick"
	_layout()


func _capture() -> bool:
	return int(info.get("mode", 0)) == NetProtocol.MODE_CAPTURE


func _my_entry() -> Dictionary:
	for p: Dictionary in info.get("players", []):
		if not p.get("bot", false) and int(p.get("peer", -1)) == Online.client.peer_id:
			return p
	return {}


## Seats on show: what the match will have, or all of a private room's.
func _seat_count() -> int:
	match _phase:
		"queue":
			return int(info.get("seats", NetProtocol.QUICK_DEFAULT))
		"room":
			return NetProtocol.MAX_PLAYERS
	return (info.get("players", []) as Array).size()


func _show_seats() -> void:
	var players: Array = (info.get("players", []) as Array).duplicate()
	var me: Dictionary = _my_entry()
	if not me.is_empty():
		players.erase(me)
		players.push_front(me)
	var count: int = _seat_count()
	if _seats.size() != count:
		while _seats.size() < count:
			var seat := LobbySeat.new()
			_seats.append(seat)
			_seat_layer.add_child(seat)
			seat.tapped.connect(func(who: Dictionary) -> void: add_child(PlayerCard.new(PlayerLook.tag_of(who["look"]), who["name"], who["look"])))
		while _seats.size() > count:
			(_seats.pop_back() as LobbySeat).queue_free()
		_layout()
	var bots: int = _bots if _phase == "room" and info.get("you_host", false) else 0
	if _phase == "queue":  # they arrive one by one in the last seconds
		bots = clampi(count - players.size() - ceili(_left) + 1, 0, count - players.size())
	for i: int in count:
		_seats[i].show_status = _phase == "pick"
		_seats[i].empty_text = "SEARCHING" if _phase == "queue" else "OPEN SEAT"
		if i < players.size():
			_seats[i].set_player(_seat_info(players[i], players[i] == me))
		elif i < players.size() + bots:
			_seats[i].set_player({"name": "BOT", "bot": true})
		else:
			_seats[i].set_player({})


func _seat_info(p: Dictionary, you: bool) -> Dictionary:
	var hero: String = str(p.get("character", ""))
	var status: int = LobbySeat.Status.NONE
	var look: Dictionary = {} if p.get("bot", false) else PlayerLook.clean(p.get("look", {}))
	if _phase in ["pick", "ready"]:
		status = LobbySeat.Status.LOCKED if p.get("locked", false) else LobbySeat.Status.CHOOSING
		if you and status == LobbySeat.Status.CHOOSING:
			hero = _tray.hero  # at once, without waiting for the server
			look["skin"] = PlayerProfile.skin_of(hero)
	return {"name": str(p.get("name", "")), "character": hero, "look": look, "you": you, "bot": p.get("bot", false),
		"host": p.get("host", false) and not bool(info.get("quick", false)), "status": status}


# --- Layout and clock ------------------------------------------------------------------------

func _layout() -> void:
	if _tray == null:
		return
	_tray.position = Vector2(UiKit.SAFE_X, size.y - TRAY_HEIGHT - EDGE)
	_tray.size = Vector2(size.x - 2.0 * UiKit.SAFE_X, TRAY_HEIGHT)
	_host_row.position = Vector2(UiKit.SAFE_X, size.y - ROOM_HEIGHT - EDGE)
	_host_row.size = Vector2(size.x - 2.0 * UiKit.SAFE_X, ROOM_HEIGHT)
	var bottom: float = size.y - EDGE
	if _phase == "pick":
		bottom -= TRAY_HEIGHT + GAP + 6.0
	elif _phase == "room" and info.get("you_host", false):
		bottom -= ROOM_HEIGHT + GAP
	var area := Rect2(UiKit.SAFE_X, TOP + 22.0, size.x - 2.0 * UiKit.SAFE_X, bottom - TOP - 22.0)
	var spots: Array[Rect2] = seat_rects(_seats.size(), area)
	for i: int in _seats.size():
		_seats[i].place(spots[i])
	_versus.visible = _seats.size() == 2
	_versus.position = area.get_center() - _versus.size / 2.0


## Where `count` seats go: one row for up to four, else two, the shorter row centred.
static func seat_rects(count: int, area: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if count <= 0:
		return out
	var rows: int = 1 if count <= 4 else 2
	var across: int = ceili(count / float(rows))
	var gap: float = VERSUS_GAP if count == 2 else GAP
	var seat := Vector2((area.size.x - gap * (across - 1)) / across, (area.size.y - (GAP + 10.0) * (rows - 1)) / rows)
	for i: int in count:
		var row: int = i / across
		var in_row: int = mini(across, count - row * across)
		var start: float = area.position.x + (area.size.x - in_row * seat.x - (in_row - 1) * gap) / 2.0
		out.append(Rect2(Vector2(start + (i % across) * (seat.x + gap), area.position.y + row * (seat.y + GAP + 10.0)), seat))
	return out


func _set_clock(seconds: float, span: float) -> void:
	_span = maxf(span, 0.1)
	if absf(seconds - _left) > 0.4 or seconds > _left:
		_left = seconds


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	_clock.seconds = _left
	_clock.share = clampf(_left / _span, 0.0, 1.0)
	_clock.urgent = _phase == "pick" and _left <= 5.5
	if not GameSettings.reduced_motion:
		_versus.scale = Vector2.ONE * (1.0 + 0.05 * sin(Time.get_ticks_msec() / 1000.0 * 3.0))
	var tick: int = ceili(_left)
	if tick != _last_tick:
		_last_tick = tick
		var counting: bool = _phase == "ready" or (_phase == "pick" and tick <= 5)
		if counting and tick > 0 and is_visible_in_tree():
			Sound.play("count", 0.7)
			if _phase == "pick" and not _my_entry().get("locked", false):
				Haptics.tick()


## The seconds left, in a ring that runs out.
class LobbyClock:
	extends Control

	var seconds: float = 0.0
	var share: float = 1.0
	var urgent: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(112, 112)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var col: Color = UiKit.DANGER if urgent else UiKit.ACCENT
		var beat: float = 1.0 + (0.12 * (seconds - floorf(seconds)) if urgent and not GameSettings.reduced_motion else 0.0)
		draw_circle(c, 52.0, Color(0.03, 0.045, 0.075, 0.95))
		draw_arc(c, 48.0, 0.0, TAU, 64, Color(1, 1, 1, 0.12), 9.0, true)
		if share > 0.0:
			draw_arc(c, 48.0, -PI / 2.0, -PI / 2.0 + TAU * share, 64, col, 9.0, true)
		var fs: int = int(52 * beat)
		draw_string(UiKit.font(), Vector2(0, c.y + fs * 0.36), str(ceili(seconds)), HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col if urgent else Color.WHITE)
