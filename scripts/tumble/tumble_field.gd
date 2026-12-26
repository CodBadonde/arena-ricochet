class_name TumbleField
extends Node2D
## Draws a TumbleBoard and plays back what each shot did (D-063): the wall, the
## launcher, the aim line, the flight, smashes, tumbles and the wall moving in.
## Presentation only: the board has already worked everything out.

## The shot has landed and its smashes have started; the HUD can catch up.
signal landed(result: Dictionary)
## Everything has been shown and the game is over.
signal finished

const SPEED: float = 2900.0
const RAIL: float = 26.0
## Where the next token waits.
const NEXT := Vector2(128.0, TumbleBoard.FIELD.y - 112.0)
const POP_GAP: float = 0.055
## Drawn size of a token strip's cell, so its round body fills a wall cell.
const CELL: float = TumbleBoard.SIZE * 0.98 / TokenFace.BODY_FILL
const GRAVITY: float = 3000.0
## The painted hall. HALL_ZERO is the point of it that sits on the field's corner,
## and HALL_SCALE makes its walls meet the top and bottom of the field.
const HALL_ZERO := Vector2(768.8, 212.0)
const HALL_SCALE: float = 0.9743
const TORCHES: Array[Vector2] = [Vector2(300, 205), Vector2(300, 1105)]
const FURNACE: Array[Vector2] = [Vector2(2350, 335), Vector2(2362, 660), Vector2(2350, 985), Vector2(2520, 660), Vector2(2500, 420), Vector2(2500, 920)]
const PRESS_W: float = 88.0

var board: TumbleBoard
var light: Color
var hero_id: String = "robo"

var aiming: bool = false
var aim_dir := Vector2.RIGHT
## How far the token is pulled back on the launcher, for slingshot shots.
var pull: float = 0.0
## True from the countdown until GO!: no shots, and nothing on the launcher.
var waiting: bool = false

var _tokens: Dictionary = {}  # cell -> {"k", "p", "v", "home", "wait", "mood", "mood_t", "pulse"}
var _pops: Array[Dictionary] = []
var _falls: Array[Dictionary] = []
var _flight: Dictionary = {}
var _trail: Array[Vector2] = []
var _busy: float = 0.0
var _slides: Array[Dictionary] = []  # waiting wall moves
var _ended: bool = false
var _t: float = 0.0
var _shake: float = 0.0
var _rail_glow: Array[float] = [0.0, 0.0]  # top, bottom
var _wall_kick: float = 0.0
var _load_t: float = 1.0  # 0 to 1 while the next token rolls onto the launcher
var _swap_t: float = 1.0
var _preview: Dictionary = {}
var _marked: Array[Vector2i] = []
var _fx: FxLayer
var _glow: Node2D
var _fire: Node2D
var _art: Node2D
var _front: Node2D
var _words: Node2D
var _soft: Texture2D
var _strips: Array[Texture2D] = []
# Held here: a texture only drawn once is gone again if nothing keeps it
var _hall: Texture2D
var _pad: Texture2D
var _press: Texture2D
var _coil: Texture2D
var _party: int = 0  # bursts left to celebrate a cleared wall
var _party_t: float = 0.0


func _init(p_board: TumbleBoard, p_light: Color, p_hero: String) -> void:
	board = p_board
	light = p_light
	hero_id = p_hero


func _ready() -> void:
	_soft = HeroStage._radial_texture()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id: String in board.kinds:
		_strips.append(GameArt.token_faces(id))
	_hall = load("res://assets/tumble/hall.jpg")
	_pad = load("res://assets/tumble/pad.png")
	_press = load("res://assets/tumble/press.jpg")
	_coil = load("res://assets/traps/tesla_coil.png")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var floor_art := Node2D.new()  # drawn once
	floor_art.draw.connect(_draw_floor.bind(floor_art))
	add_child(floor_art)
	_glow = _layer(_draw_glow)
	_glow.material = add
	_art = _layer(_draw_tokens)
	var machine := Node2D.new()  # drawn once, over the columns waiting their turn
	machine.draw.connect(_draw_machine.bind(machine))
	add_child(machine)
	_fire = _layer(_draw_fire)
	_fire.material = add
	add_child(_embers(add))
	_front = _layer(_draw_front)
	_fx = FxLayer.new()
	add_child(_fx)
	_words = Node2D.new()
	_words.z_index = 8
	add_child(_words)
	for cell: Vector2i in board.cells:
		_add_token(cell, board.cells[cell], (TumbleCatalog.START_COLUMNS - cell.x) * 0.05 + cell.y * 0.018)


func _layer(on_draw: Callable) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(on_draw)
	add_child(n)
	return n


## A token that rolls in from the right after `wait` seconds.
func _add_token(cell: Vector2i, kind: int, wait: float) -> void:
	var home: Vector2 = board.at(cell)
	_tokens[cell] = {"k": kind, "p": Vector2(TumbleBoard.FIELD.x + 80.0 + TumbleBoard.COLUMN * 2.0, home.y), "v": Vector2.ZERO,
		"home": home, "wait": wait, "mood": TokenFace.NORMAL, "mood_t": 0.0, "pulse": 0.0}


# --- Playing ------------------------------------------------------------------------

func can_fire() -> bool:
	return not waiting and not board.over and _flight.is_empty() and _busy <= 0.0


## The wall draws back into the machine for the countdown.
func draw_back() -> void:
	waiting = true
	for cell: Vector2i in _tokens:
		_tokens[cell]["wait"] = 0.02 * cell.x
		_tokens[cell]["home"] = Vector2(TumbleBoard.FIELD.x + 80.0 + TumbleBoard.COLUMN * 2.0, board.at(cell).y)


## On each count the press slams a third of the wall in, front columns first.
func slam_in(number: int) -> void:
	for cell: Vector2i in _tokens:
		var third: int = clampi(ceili((cell.x + 1) * 3.0 / TumbleCatalog.START_COLUMNS), 1, 3)
		if third == number:
			var tok: Dictionary = _tokens[cell]
			tok["home"] = board.at(cell)
			tok["wait"] = 0.012 * absf(cell.y - 4.0)
			tok["pulse"] = 1.0
			_feel(tok, TokenFace.HIT, 0.6)
	_shove(20.0)


## GO!: the first token rolls onto the launcher.
func open() -> void:
	waiting = false
	_load_t = 0.0
	_rail_glow = [1.0, 1.0]
	_shake = 24.0
	_fx.ring(TumbleBoard.LAUNCHER, light, 60.0, 420.0, 0.6, 22.0)


## Shows where a shot this way would go.
func set_aim(dir: Vector2, p_pull: float = 0.0) -> void:
	aiming = true
	aim_dir = TumbleBoard.clamp_aim(dir)
	pull = p_pull


func stop_aim() -> void:
	aiming = false
	pull = 0.0
	_preview = {}
	_marked.clear()


func fire() -> void:
	if not can_fire():
		return
	var result: Dictionary = board.shoot(aim_dir)
	stop_aim()
	_flight = {"r": result, "leg": 1, "p": TumbleBoard.LAUNCHER, "spin": 0.0}
	_trail.clear()
	_load_t = 0.0
	_shake = maxf(_shake, 14.0 if result["hero"] else 4.0)
	_fx.launch_puff(TumbleBoard.LAUNCHER, aim_dir, 1.0 if result["hero"] else 0.7, _shot_color(result))
	Sound.play_varied("launch", 0.9, 0.8 if result["hero"] else 1.1)
	if result["hero"]:
		Sound.play("ab_" + hero_id, 0.9)
	Haptics.launch(1.0 if result["hero"] else 0.5)


func swap() -> void:
	if can_fire() and board.swap():
		_swap_t = 0.0
		Sound.play("ui_select", 0.8, 1.2)
		Haptics.tick()


func hero_changed() -> void:
	_swap_t = 0.0
	if board.hero_loaded:
		_fx.ring(TumbleBoard.LAUNCHER, CharacterRoster.accent(hero_id), 40.0, 230.0, 0.5, 16.0)
		Sound.play("ab_power", 0.8)
		Haptics.ability()


func _shot_color(result: Dictionary) -> Color:
	return CharacterRoster.accent(hero_id) if result["hero"] else _color(result["kind"])


static func _color(kind: int) -> Color:
	return TumbleCatalog.GLOW[kind]


func _process(delta: float) -> void:
	_t += delta
	_load_t = minf(1.0, _load_t + delta * 4.5)
	_swap_t = minf(1.0, _swap_t + delta * 5.0)
	_wall_kick = move_toward(_wall_kick, 0.0, delta * 60.0)
	for i: int in 2:
		_rail_glow[i] = move_toward(_rail_glow[i], 0.0, delta * 2.6)
	_shake = 0.0 if GameSettings.reduced_motion else move_toward(_shake, 0.0, delta * 40.0)
	for n: Node2D in [_glow, _art, _front, _fx]:
		n.position = Vector2(sin(_t * 71.0), cos(_t * 57.0)) * _shake
	_fly(delta)
	_move_tokens(delta)
	_move_loose(delta)
	_update_preview()
	_celebrate(delta)
	_busy = maxf(0.0, _busy - delta)
	if board.over and not _ended and _flight.is_empty() and _busy <= 0.0 and _pops.is_empty() and _falls.is_empty():
		_ended = true
		finished.emit()
	for n: Node2D in [_glow, _art, _fire, _front]:
		n.queue_redraw()


func _fly(delta: float) -> void:
	if _flight.is_empty():
		return
	var points: PackedVector2Array = _flight["r"]["points"]
	var left: float = SPEED * (0.8 if _flight["r"]["hero"] else 1.0) * delta
	_flight["spin"] += delta * 16.0
	while left > 0.0:
		var to: Vector2 = points[_flight["leg"]]
		var gap: float = (_flight["p"] as Vector2).distance_to(to)
		if gap > left:
			_flight["p"] = (_flight["p"] as Vector2).move_toward(to, left)
			break
		left -= gap
		_flight["p"] = to
		_flight["leg"] += 1
		if _flight["leg"] >= points.size():
			_hit_on_the_way()
			_land()
			return
		_bounce(to)
	_trail.append(_flight["p"])
	if _trail.size() > 12:
		_trail.pop_front()
	_hit_on_the_way()


func _bounce(at: Vector2) -> void:
	var top: bool = at.y < TumbleBoard.FIELD.y / 2.0
	_rail_glow[0 if top else 1] = 1.0
	_fx.dust(Vector2(at.x, 0.0 if top else TumbleBoard.FIELD.y), 0.7, Vector2.DOWN if top else Vector2.UP)
	Sound.play_varied("wall_stone", 0.8, 1.2)
	Haptics.pulse(18, 0.45)


## Your own fighter smashes tokens as it reaches them.
func _hit_on_the_way() -> void:
	if not _flight["r"]["hero"]:
		return
	for hit: Array in _flight["r"]["smashed"]:
		var tok: Dictionary = _tokens.get(hit[0], {})
		if tok.is_empty() or (tok["p"] as Vector2).distance_to(_flight["p"]) > TumbleBoard.HERO_TOUCH + 34.0:
			continue
		_tokens.erase(hit[0])
		_pops.append({"k": tok["k"], "p": tok["p"], "t": 0.0, "n": _pops.size()})
		_shake = maxf(_shake, 9.0)


func _land() -> void:
	var r: Dictionary = _flight["r"]
	var end: Vector2 = _flight["p"]
	_flight = {}
	_trail.clear()
	if r["hero"]:
		_wall_kick = 16.0
		_shake = 20.0
		_fx.elimination(end, CharacterRoster.accent(hero_id))
		Sound.play("fin_boom", 0.9)
		Haptics.knockout()
	else:
		_tokens[r["cell"]] = {"k": r["kind"], "p": end, "v": Vector2.ZERO, "home": _old_spot(r, r["cell"]), "wait": 0.0,
			"mood": TokenFace.LAUNCH, "mood_t": 0.5, "pulse": 1.0}
		_fx.ring(end, _color(r["kind"]), 30.0, 90.0, 0.28, 8.0)
		Sound.play_varied("tt_land", 0.9)
		Haptics.pulse(20, 0.5)
		for cell: Vector2i in _tokens:  # the wall shudders outwards from the hit
			var tok: Dictionary = _tokens[cell]
			var off: Vector2 = (tok["p"] as Vector2) - end
			var d: float = off.length()
			if d > 1.0 and d < 280.0:
				tok["v"] += off / d * 620.0 * (1.0 - d / 280.0)
				if d < 110.0:
					_feel(tok, TokenFace.HURT, 0.5)
	var time: float = _smash(r, end)
	if int(r["moved"]) > 0:
		_slides.append({"n": r["moved"], "missed": r["missed"], "t": time + (0.12 if r["missed"] else 0.25)})
		time += 0.55
	_busy = maxf(0.0, time - 0.12)
	landed.emit(r)
	if board.over:
		_busy = time + (1.7 if board.won else 0.7)
		_party = 9 if board.won else 0
		_party_t = time
		if not board.won:
			for cell: Vector2i in _tokens:
				_feel(_tokens[cell], TokenFace.HIT, 9.0)


## Where a cell was before the wall moved in this turn.
func _old_spot(r: Dictionary, cell: Vector2i) -> Vector2:
	var low: int = (cell.x + board.parity + int(r["moved"])) & 1
	return Vector2(TumbleBoard.FIELD.x - TumbleBoard.R - cell.x * TumbleBoard.COLUMN, TumbleBoard.R + cell.y * TumbleBoard.SIZE + TumbleBoard.R * low)


## Starts the smashes and tumbles of a landed shot. Returns how long they take.
func _smash(r: Dictionary, end: Vector2) -> float:
	var hits: Array = r["smashed"]
	if hits.is_empty():
		return 0.0
	var time: float = 0.0
	var middle := Vector2.ZERO
	for i: int in hits.size():
		middle += _old_spot(r, hits[i][0]) / hits.size()
		var tok: Dictionary = _tokens.get(hits[i][0], {})
		if tok.is_empty():  # your own fighter got there first
			continue
		_tokens.erase(hits[i][0])
		_pops.append({"k": tok["k"], "p": tok["p"], "t": time + 0.08, "n": i})
		time += POP_GAP
	var fell: Array = r["tumbled"]
	for i: int in fell.size():
		var tok: Dictionary = _tokens.get(fell[i][0], {})
		if tok.is_empty():
			continue
		_tokens.erase(fell[i][0])
		_falls.append({"k": tok["k"], "p": tok["p"], "v": Vector2(randf_range(-330, 120), randf_range(-620, -160)), "rot": 0.0,
			"w": randf_range(-9, 9), "t": time + 0.05 + 0.02 * i, "bounces": 0})
	if not fell.is_empty():
		get_tree().create_timer(time + 0.05).timeout.connect(func() -> void:
			Sound.play("tt_tumble", clampf(0.45 + 0.05 * fell.size(), 0.5, 1.0))
			_shake = maxf(_shake, minf(18.0, 5.0 + fell.size()))
			Haptics.pulse(120, 0.8))
	_word(middle.clamp(Vector2(260, 90), TumbleBoard.FIELD - Vector2(160, 90)), "+%s" % UiKit.thousands(r["score"]), 58, _shot_color(r).lightened(0.35), 0.05)
	var shout: String = _shout(r)
	if shout != "":
		_word(Vector2(TumbleBoard.FIELD.x * 0.42, TumbleBoard.FIELD.y * 0.36), shout, 118, UiKit.ACCENT, 0.14, 1.15)
	return time + (0.3 if not fell.is_empty() else 0.12)


func _shout(r: Dictionary) -> String:
	var n: int = r["smashed"].size()
	var fell: int = r["tumbled"].size()
	if board.won:
		return "WALL SMASHED!"
	if fell >= 12:
		return "AVALANCHE!"
	if fell >= 5:
		return "TUMBLE!"
	if n >= 9:
		return "MEGA SMASH!"
	if n >= 6:
		return "BIG SMASH!"
	return "STREAK x%d" % r["streak"] if int(r["streak"]) in [3, 5] else ""


## Text that jumps up at a spot and drifts away.
func _word(at: Vector2, text: String, size: int, color: Color, delay: float, stay: float = 0.6) -> void:
	var l: Label = UiKit.label(text, size, color, size / 4)
	l.theme = UiKit.theme()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1000, size * 1.4)
	l.pivot_offset = l.size / 2.0
	l.position = at - l.size / 2.0
	l.scale = Vector2.ZERO
	_words.add_child(l)
	var tw: Tween = l.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 46.0, stay)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(stay - 0.3)
	tw.tween_callback(l.queue_free)


static func _feel(tok: Dictionary, mood: int, seconds: float) -> void:
	tok["mood"] = mood
	tok["mood_t"] = seconds


func _move_tokens(delta: float) -> void:
	for s: Dictionary in _slides:
		s["t"] -= delta
		if s["t"] <= 0.0:
			_slide(s)
	_slides = _slides.filter(func(s: Dictionary) -> bool: return s["t"] > 0.0)
	delta = minf(delta, 0.033)  # keeps the springs steady after a slow frame
	for cell: Vector2i in _tokens:
		var tok: Dictionary = _tokens[cell]
		tok["mood_t"] = maxf(0.0, tok["mood_t"] - delta)
		tok["pulse"] = move_toward(tok["pulse"], 0.0, delta * 4.0)
		if tok["wait"] > 0.0:
			tok["wait"] -= delta
			continue
		tok["v"] += (((tok["home"] as Vector2) - tok["p"]) * 340.0 - tok["v"] * 25.0) * delta
		tok["p"] += tok["v"] * delta


## The blocks shove everything along, and the new columns follow.
func _slide(s: Dictionary) -> void:
	var n: int = s["n"]
	var moved: Dictionary = {}
	for cell: Vector2i in _tokens:
		var to: Vector2i = cell + Vector2i(n, 0)
		var tok: Dictionary = _tokens[cell]
		tok["home"] = board.at(to)
		tok["wait"] = 0.012 * cell.x
		if s["missed"]:
			_feel(tok, TokenFace.HIT, 1.3)  # they enjoy that
		moved[to] = tok
	_tokens = moved
	for c: int in n:
		for r: int in TumbleBoard.ROWS:
			var cell := Vector2i(c, r)
			if board.cells.has(cell):
				_add_token(cell, board.cells[cell], (n - 1 - c) * 0.05 + absf(r - 4.0) * 0.012)
	_shove(10.0)
	Sound.play("tt_push", 0.95)
	Haptics.pulse(140, 0.8)


## The press lurches forward.
func _shove(shake: float) -> void:
	_wall_kick = 34.0
	_shake = maxf(_shake, shake)
	for r: int in 5:
		_fx.dust(Vector2(TumbleBoard.FIELD.x - 6.0, (r + 0.5) * TumbleBoard.FIELD.y / 5.0), 0.8, Vector2.LEFT)


func _move_loose(delta: float) -> void:
	for p: Dictionary in _pops:
		p["t"] -= delta
		if p["t"] <= 0.0:
			_burst(p["p"], p["k"], p["n"])
	_pops = _pops.filter(func(p: Dictionary) -> bool: return p["t"] > 0.0)
	var ground: float = TumbleBoard.FIELD.y - TumbleBoard.R
	for f: Dictionary in _falls:
		f["t"] -= delta
		if f["t"] > 0.0:
			continue
		f["v"].y += GRAVITY * delta
		f["p"] += f["v"] * delta
		f["rot"] += f["w"] * delta
		if f["p"].y > ground and f["v"].y > 0.0:
			f["p"].y = ground
			f["bounces"] += 1
			_rail_glow[1] = 1.0
			if f["bounces"] >= 2:
				_burst(f["p"], f["k"], 4)
				_word(f["p"] - Vector2(0, 40), "+%d" % TumbleCatalog.POINTS_TUMBLE, 34, Color.WHITE, 0.0, 0.4)
			else:
				f["v"] = Vector2(f["v"].x * 0.8, -absf(f["v"].y) * 0.42)
				_fx.dust(Vector2(f["p"].x, TumbleBoard.FIELD.y), 0.5, Vector2.UP)
				Sound.play_varied("tt_land", 0.5, 0.8)
	_falls = _falls.filter(func(f: Dictionary) -> bool: return f["bounces"] < 2)


func _burst(at: Vector2, kind: int, n: int) -> void:
	var col: Color = _color(kind)
	_fx.sparks(at, col, CharacterRoster.accent(board.kinds[kind]), 0.36)
	_fx.ring(at, col, 20.0, 120.0, 0.35, 12.0)
	_shake = maxf(_shake, minf(12.0, 3.0 + n))
	Sound.play("tt_pop", 0.75, 0.85 + 0.07 * mini(n, 14))
	Haptics.pulse(16, 0.5)


## Bursts all over the field once the wall is gone.
func _celebrate(delta: float) -> void:
	if _party <= 0:
		return
	_party_t -= delta
	if _party_t <= 0.0:
		_party_t = 0.16
		_party -= 1
		var at := Vector2(randf_range(480, TumbleBoard.FIELD.x - 80), randf_range(100, TumbleBoard.FIELD.y - 100))
		_fx.elimination(at, _color(_party % board.kinds.size()))
		Sound.play("tt_pop", 0.8, 1.0 + 0.1 * (9 - _party))


## Which tokens the aimed shot would smash, so they can brace themselves.
func _update_preview() -> void:
	_marked.clear()
	if not aiming or not can_fire():
		_preview = {}
		return
	_preview = board.trace(aim_dir)
	if board.hero_loaded:
		_marked.assign(_preview["hits"])
	else:
		var group: Array[Vector2i] = board.group(_preview["cell"], board.current)
		if group.size() >= 3:
			_marked = group


# --- Drawing ----------------------------------------------------------------------------

## A spot of the painted hall, in field coordinates.
static func _in_hall(at: Vector2) -> Vector2:
	return (at - HALL_ZERO) * HALL_SCALE


func _draw_floor(on: Node2D) -> void:
	var f: Vector2 = TumbleBoard.FIELD
	var hall := Rect2(_in_hall(Vector2.ZERO), _hall.get_size() * HALL_SCALE)
	on.draw_texture_rect(_hall, hall, false, Color(0.86, 0.86, 0.9))
	# On squarish screens the hall ends before the screen does, so it fades out
	var night := Color(TumbleScreen.NIGHT, 0.0)
	_shade(on, Rect2(hall.position, Vector2(hall.size.x, 70)), TumbleScreen.NIGHT, night, false)
	_shade(on, Rect2(hall.position.x, hall.end.y - 70, hall.size.x, 70), night, TumbleScreen.NIGHT, false)
	# The floor steps back behind the tokens
	on.draw_rect(Rect2(Vector2.ZERO, f), Color(0.02, 0.02, 0.06, 0.14))
	_shade(on, Rect2(f.x - 620, 0, 620, f.y), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, 0.45), true)
	_shade(on, Rect2(0, 0, f.x, 90), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), false)


## The machine behind the press, so new columns come out from under it.
func _draw_machine(on: Node2D) -> void:
	var from := Vector2(TumbleBoard.FIELD.x + PRESS_W / 2.0, 0.0)
	var wide: float = _hall.get_size().x - HALL_ZERO.x - from.x / HALL_SCALE
	var part := Rect2(HALL_ZERO + from / HALL_SCALE, Vector2(wide, TumbleBoard.FIELD.y / HALL_SCALE))
	on.draw_texture_rect_region(_hall, Rect2(from, part.size * HALL_SCALE), part)


## Torches and furnace flicker, and the furnace roars when the press moves.
func _draw_fire() -> void:
	for i: int in TORCHES.size():
		var lick: float = 0.75 + 0.15 * sin(_t * 9.0 + i * 2.0) + 0.1 * sin(_t * 23.0 + i)
		_blob(_in_hall(TORCHES[i]), 210.0 * lick, Color(1.0, 0.5, 0.15, 0.5 * lick), _fire)
	var roar: float = clampf(_wall_kick / 34.0, 0.0, 1.0)
	for i: int in FURNACE.size():
		var beat: float = 0.5 + 0.5 * sin(_t * (2.2 + 0.3 * i) + i * 1.7)
		_blob(_in_hall(FURNACE[i]), 150.0 + 70.0 * roar, Color(1.0, 0.36, 0.08, 0.16 + 0.16 * beat + 0.5 * roar), _fire)


func _embers(add: CanvasItemMaterial) -> CPUParticles2D:
	var embers := CPUParticles2D.new()
	embers.texture = _soft
	embers.material = add
	embers.amount = Graphics.sparks(30)
	embers.lifetime = 8.0
	embers.preprocess = 8.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(1200, 480)
	embers.position = Vector2(560, 560)
	embers.direction = Vector2(-0.3, -1)
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 20.0
	embers.initial_velocity_max = 80.0
	embers.scale_amount_min = 0.03
	embers.scale_amount_max = 0.07
	embers.color_ramp = LobbyScene._ramp([Color(light, 0), Color(light.lightened(0.3), 0.8), Color(light, 0.5), Color(light, 0)])
	return embers


static func _shade(on: Node2D, r: Rect2, from: Color, to: Color, across: bool) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	on.draw_polygon(pts, PackedColorArray([from, to, to, from] if across else [from, from, to, to]))


func _blob(at: Vector2, radius: float, col: Color, on: Node2D = _glow) -> void:
	on.draw_texture_rect(_soft, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


func _draw_glow() -> void:
	for cell: Vector2i in _tokens:
		var tok: Dictionary = _tokens[cell]
		var lit: float = 0.42 + 0.5 * tok["pulse"]
		if _marked.has(cell):
			lit = 1.0 + 0.25 * sin(_t * 14.0)
		_blob(tok["p"], 76.0 if lit < 0.9 else 96.0, Color(_color(tok["k"]), minf(1.0, lit)))
	for p: Dictionary in _pops:
		_blob(p["p"], 110.0, _color(p["k"]))
	for f: Dictionary in _falls:
		_blob(f["p"], 76.0, Color(_color(f["k"]), 0.5))
	# The launcher
	var col: Color = CharacterRoster.accent(hero_id) if board.hero_loaded else light
	_blob(TumbleBoard.LAUNCHER, 190.0 + 12.0 * sin(_t * 3.0), Color(col, 0.75))
	_blob(NEXT, 100.0, Color(light, 0.35))
	# The flying token's tail
	if not _flight.is_empty():
		var c: Color = _shot_color(_flight["r"])
		var big: float = 1.5 if _flight["r"]["hero"] else 1.0
		for i: int in _trail.size():
			var k: float = float(i + 1) / _trail.size()
			_blob(_trail[i], (30.0 + 62.0 * k) * big, Color(c, 0.65 * k))
		_blob(_flight["p"], 130.0 * big, c)


func _draw_token(on: Node2D, kind: int, at: Vector2, face: int, size: float = 1.0, turn: float = 0.0, tint: Color = Color.WHITE) -> void:
	_draw_strip(on, _strips[kind], at, face, size, turn, tint)


static func _draw_strip(on: Node2D, strip: Texture2D, at: Vector2, face: int, size: float, turn: float, tint: Color = Color.WHITE) -> void:
	var half := Vector2(CELL, CELL) * size / 2.0
	if turn == 0.0:
		on.draw_texture_rect_region(strip, Rect2(at - half, half * 2.0), TokenFace.region(strip.get_size(), face), tint)
		return
	on.draw_set_transform(at, turn)
	on.draw_texture_rect_region(strip, Rect2(-half, half * 2.0), TokenFace.region(strip.get_size(), face), tint)
	on.draw_set_transform(Vector2.ZERO)


## How the whole wall feels when nothing is happening to a token.
func _mood(cell: Vector2i) -> int:
	if _marked.has(cell):
		return TokenFace.HURT
	if board.reserve == 0 and _tokens.size() <= 14:
		return TokenFace.LOW
	return TokenFace.HIT if cell.x >= TumbleCatalog.LIMIT - 2 else TokenFace.NORMAL


func _draw_tokens() -> void:
	# By fighter, so the renderer can draw each picture in one go
	for k: int in board.kinds.size():
		for cell: Vector2i in _tokens:
			var tok: Dictionary = _tokens[cell]
			if tok["k"] != k:
				continue
			var at: Vector2 = tok["p"]
			var size: float = 1.0 + 0.14 * sin(tok["pulse"] * PI)
			if _marked.has(cell):
				at += Vector2(sin(_t * 60.0 + cell.y), cos(_t * 53.0 + cell.x)) * 2.2
				size = 1.05
			_draw_token(_art, k, at, tok["mood"] if tok["mood_t"] > 0.0 else _mood(cell), size, clampf(tok["v"].x * 0.0006, -0.6, 0.6))
	for p: Dictionary in _pops:
		var k: float = clampf(1.0 - p["t"] / 0.12, 0.0, 1.0)
		_draw_token(_art, p["k"], p["p"], TokenFace.KO, 1.0 + 0.22 * k, 0.0, Color.WHITE.lerp(Color(2.2, 2.2, 2.2), k))
	for f: Dictionary in _falls:
		_draw_token(_art, f["k"], f["p"], TokenFace.KO, 1.0, f["rot"])


func _draw_front() -> void:
	_draw_line_of_no_return()
	_draw_launcher()
	if not _preview.is_empty():
		_draw_aim()
	if not _flight.is_empty():
		if _flight["r"]["hero"]:
			_draw_strip(_front, GameArt.token_faces(hero_id, PlayerProfile.skin_of(hero_id)), _flight["p"], TokenFace.LAUNCH, 1.3, _flight["spin"])
		else:
			_draw_token(_front, _flight["r"]["kind"], _flight["p"], TokenFace.LAUNCH, 1.0, _flight["spin"])
	_draw_press()
	_draw_rails()


## The iron face that shoves the wall along.
func _draw_press() -> void:
	var f: Vector2 = TumbleBoard.FIELD
	var x: float = f.x - _wall_kick
	_shade(_front, Rect2(x - 30.0, 0, 30.0, f.y), Color(0, 0, 0, 0), Color(0, 0, 0, 0.65), true)
	_front.draw_texture_rect(_press, Rect2(x, -RAIL / 2.0, PRESS_W, f.y + RAIL), false)
	_shade(_front, Rect2(x + PRESS_W, 0, 36.0, f.y), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0), true)


## Iron rails where the hall's walls meet the floor, with a strip of light that
## flares when hit. Shots bounce exactly here.
func _draw_rails() -> void:
	var f: Vector2 = TumbleBoard.FIELD
	var wide: float = f.x + PRESS_W + 28.0
	for i: int in 2:
		var top: bool = i == 0
		var y: float = -RAIL if top else f.y
		var hot: float = _rail_glow[i]
		_front.draw_rect(Rect2(-14, y - 3, wide, RAIL + 6), Color("0c0d13"))
		_shade(_front, Rect2(-11, y, wide - 6.0, RAIL), Color("6b6a70"), Color("2b2a31"), false)
		_front.draw_rect(Rect2(-11, y + 1, wide - 6.0, 3), Color("b98d4a"))
		_front.draw_rect(Rect2(-11, y + RAIL - 4, wide - 6.0, 3), Color("7a5a2c"))
		for k: int in int((wide - 40.0) / 116.0) + 1:
			var bolt := Vector2(18.0 + k * 116.0, y + RAIL / 2.0)
			_front.draw_circle(bolt, 6.5, Color("15141a"))
			_front.draw_circle(bolt - Vector2(1, 1), 4.5, Color("a39d98"))
		var edge: float = 0.0 if top else f.y
		_front.draw_line(Vector2(0, edge), Vector2(f.x, edge), Color(light, 0.2 + 0.45 * hot), 10.0 + 14.0 * hot)
		_front.draw_line(Vector2(0, edge), Vector2(f.x, edge), light.lightened(0.45 + 0.5 * hot), 3.0 + 4.0 * hot)


## The line the wall must not reach: a crackling beam that wakes up as it gets near.
func _draw_line_of_no_return() -> void:
	var x: float = TumbleBoard.line_x()
	var near: float = clampf((board.front_column() - 7.0) / 4.0, 0.0, 1.0)
	var beat: float = 0.5 + 0.5 * sin(_t * (3.0 + 7.0 * near))
	var col := Color(1.0, 0.25, 0.2)
	var a: float = 0.3 + 0.35 * near + 0.3 * near * beat
	var y: float = 58.0
	while y < TumbleBoard.FIELD.y - 58.0:
		_front.draw_line(Vector2(x, y), Vector2(x, y + 16.0), Color(col, a), 5.0)
		y += 30.0
	if near > 0.0:
		var pts := PackedVector2Array()
		for i: int in 24:
			pts.append(Vector2(x + randf_range(-9, 9) * near, 48.0 + i * (TumbleBoard.FIELD.y - 96.0) / 23.0))
		_front.draw_polyline(pts, Color(col, 0.35 * near), 9.0)
		_front.draw_polyline(pts, Color(1, 0.8, 0.75, 0.8 * near), 2.5)
		_shade(_front, Rect2(0, 0, x, TumbleBoard.FIELD.y), Color(col, 0.0), Color(col, 0.16 * near * beat), true)
	for end: float in [30.0, TumbleBoard.FIELD.y - 30.0]:
		_front.draw_texture_rect(_coil, Rect2(x - 36.0, end - 36.0, 72, 72), false, Color(1.0, 0.75, 0.72))


func _draw_launcher() -> void:
	var at: Vector2 = TumbleBoard.LAUNCHER
	_front.draw_set_transform(at, _t * 0.25)
	_front.draw_texture_rect(_pad, Rect2(-105, -105, 210, 210), false)
	_front.draw_set_transform(NEXT, -_t * 0.2)
	_front.draw_texture_rect(_pad, Rect2(-68, -68, 136, 136), false, Color(0.75, 0.75, 0.8))
	_front.draw_set_transform(Vector2.ZERO)
	var font: Font = UiKit.font()
	_front.draw_string_outline(font, NEXT + Vector2(-60, 92), "NEXT", HORIZONTAL_ALIGNMENT_CENTER, 120, 26, 8, Color.BLACK)
	_front.draw_string(font, NEXT + Vector2(-60, 92), "NEXT", HORIZONTAL_ALIGNMENT_CENTER, 120, 26, UiKit.TEXT)
	_draw_misses()
	if waiting or (board.over and _flight.is_empty()):
		return
	# After a shot the next token rolls up; after a swap the two change places
	var k: float = 1.0 - pow(1.0 - minf(_load_t, _swap_t), 3.0)
	var from: Vector2 = NEXT if _swap_t < 1.0 or _load_t < 1.0 else at
	var spot: Vector2 = from.lerp(at, k)
	if not _flight.is_empty():
		_draw_next(1.0)
		return
	if aiming and pull > 0.0:
		spot -= aim_dir * 46.0 * pull
		for side: float in [-1.0, 1.0]:  # the two bands of the sling
			var post: Vector2 = at + aim_dir.orthogonal() * 84.0 * side
			_front.draw_line(post, spot, Color(0, 0, 0, 0.6), 15.0, true)
			_front.draw_line(post, spot, light.lightened(0.2), 8.0, true)
	var ready_face: int = TokenFace.LAUNCH if aiming else TokenFace.NORMAL
	if board.hero_loaded:
		_draw_strip(_front, GameArt.token_faces(hero_id, PlayerProfile.skin_of(hero_id)), at if pull <= 0.0 else spot, TokenFace.LAUNCH, 1.3 * (0.6 + 0.4 * k), 0.0)
	else:
		_draw_token(_front, board.current, spot, ready_face, 1.08, (1.0 - k) * -2.6)
	_draw_next(_swap_t)


func _draw_next(k: float) -> void:
	if not board.over:
		_draw_token(_front, board.next, NEXT, TokenFace.NORMAL, 0.72 * (0.5 + 0.5 * k))


## Lamps above the launcher: misses left before the wall moves in.
func _draw_misses() -> void:
	var n: int = board.misses_allowed()
	var font: Font = UiKit.font()
	var at := Vector2(TumbleBoard.LAUNCHER.x, 92.0)
	var low: bool = board.misses_left <= 1 and not board.over
	var col: Color = UiKit.DANGER if low else UiKit.ACCENT
	_front.draw_string_outline(font, at + Vector2(-120, -26), "MISSES LEFT", HORIZONTAL_ALIGNMENT_CENTER, 240, 24, 8, Color.BLACK)
	_front.draw_string(font, at + Vector2(-120, -26), "MISSES LEFT", HORIZONTAL_ALIGNMENT_CENTER, 240, 24, UiKit.TEXT)
	for i: int in n:
		var p: Vector2 = at + Vector2((i - (n - 1) / 2.0) * 40.0, 6.0)
		var on: bool = i < board.misses_left
		_front.draw_circle(p, 16.0, Color(0, 0, 0, 0.75))
		if on:
			var beat: float = 0.7 + 0.3 * sin(_t * 9.0) if low else 1.0
			_front.draw_circle(p, 11.5, Color(col, beat))
			_front.draw_circle(p - Vector2(3, 4), 3.5, Color(1, 1, 1, 0.8))
		else:
			_front.draw_circle(p, 11.5, Color(1, 1, 1, 0.1))


## Dots that run along the exact path, a flash at each bounce and the token's
## shadow where it will stop.
func _draw_aim() -> void:
	var points: PackedVector2Array = _preview["points"]
	var hero: bool = board.hero_loaded
	var col: Color = CharacterRoster.accent(hero_id) if hero else _color(board.current)
	var bright: Color = col.lightened(0.45)
	var gap: float = 38.0
	var run: float = gap - fmod(_t * 150.0, gap)
	var gone: float = 0.0
	for i: int in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var length: float = a.distance_to(b)
		_front.draw_line(a, b, Color(0, 0, 0, 0.28), 60.0 if hero else 13.0)
		_front.draw_line(a, b, Color(col, 0.3), 46.0 if hero else 6.0)
		while run < length:
			if gone + run > 96.0:  # clear of the launcher
				var p: Vector2 = a.lerp(b, run / length)
				_front.draw_circle(p, 10.5, Color(0, 0, 0, 0.6))
				_front.draw_circle(p, 7.5, bright)
			run += gap
		run -= length
		gone += length
		if i < points.size() - 1:
			_front.draw_circle(b, 15.0, Color(bright, 0.9))
			_front.draw_circle(b, 8.0, Color.WHITE)
	if hero:
		return
	var home: Vector2 = board.at(_preview["cell"])
	_draw_token(_front, board.current, home, TokenFace.LAUNCH, 1.0, 0.0, Color(1, 1, 1, 0.6))
	_front.draw_arc(home, TumbleBoard.R - 1.0, 0.0, TAU, 40, Color(0, 0, 0, 0.6), 9.0, true)
	_front.draw_arc(home, TumbleBoard.R - 1.0, 0.0, TAU, 40, UiKit.GOOD if not _marked.is_empty() else bright, 5.0, true)
