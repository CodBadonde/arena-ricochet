class_name EmoteButton
extends Control
## The round emote button (bottom-right) and its six-face picker (D-040).
## Drawn only: Match passes touches in, so it works while the other thumb aims.

const FACE: float = 136.0
const PAD: float = 14.0
## The picker closes by itself after this long.
const OPEN_TIME: float = 5.0

var character_id: String = "rammer"
var open: bool = false

var _cooldown: float = 0.0
var _open_for: float = 0.0
var _k: float = 0.0  # 0 closed .. 1 open
var _press: float = 0.0
## Fades while a fighter is underneath (set by MatchHud).
var fade: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_press = maxf(0.0, _press - delta * 4.0)
	if open:
		_open_for += delta
		if _open_for > OPEN_TIME:
			open = false
	_k = move_toward(_k, 1.0 if open else 0.0, delta * 7.0)
	queue_redraw()


## Handles a touch. Returns {"used": bool, "emote": int} where emote is -1
## unless a face was picked.
func touch(screen_pos: Vector2) -> Dictionary:
	if not visible:
		return {"used": false, "emote": -1}
	var at: Vector2 = screen_pos - global_position
	if Rect2(Vector2.ZERO, size).grow(14.0).has_point(at):
		_press = 1.0
		open = not open and _cooldown <= 0.0
		_open_for = 0.0
		return {"used": true, "emote": -1}
	if open:
		for i: int in Emotes.COUNT:
			if _face_rect(i).grow(PAD / 2.0).has_point(at):
				open = false
				_cooldown = Emotes.COOLDOWN
				return {"used": true, "emote": i}
		open = false  # a touch elsewhere closes the picker and still aims
	return {"used": false, "emote": -1}


## The picker opens up and to the left of the button.
func _panel_rect() -> Rect2:
	var s := Vector2(Emotes.COLUMNS * FACE + (Emotes.COLUMNS + 1) * PAD, 2.0 * FACE + 3.0 * PAD)
	return Rect2(Vector2(size.x - s.x, -s.y - 18.0), s)


func _face_rect(i: int) -> Rect2:
	var p: Rect2 = _panel_rect()
	return Rect2(p.position + Vector2(PAD + (i % Emotes.COLUMNS) * (FACE + PAD), PAD + (i / Emotes.COLUMNS) * (FACE + PAD)), Vector2(FACE, FACE))


func _draw() -> void:
	var sheet: Texture2D = GameArt.emotes(character_id)
	if sheet == null:
		return
	var c: Vector2 = size / 2.0
	var r: float = minf(size.x, size.y) / 2.0 * (1.0 - 0.08 * _press)
	var usable: bool = _cooldown <= 0.0
	var a: float = maxf(fade, _k)
	draw_circle(c, r, Color(0.05, 0.07, 0.12, 0.8 * a))
	var f: float = r * 1.35
	draw_texture_rect_region(sheet, Rect2(c - Vector2(f, f) / 2.0, Vector2(f, f)),
		Emotes.region(sheet.get_size(), Emotes.LAUGH), Color(1, 1, 1, a) if usable else Color(0.5, 0.5, 0.55, 0.8 * a))
	var ring: Texture2D = GameArt.ui("ability_ring")
	if ring != null:
		draw_texture_rect(ring, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a))
	if not usable:
		draw_arc(c, r * 0.865, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - _cooldown / Emotes.COOLDOWN), 48, Color(UiKit.ACCENT_2, a), r * 0.11, true)
	if _k <= 0.01:
		return
	var p: Rect2 = _panel_rect()
	var ease_k: float = 1.0 - pow(1.0 - _k, 3.0)
	draw_set_transform(p.end * (1.0 - ease_k), 0.0, Vector2.ONE * ease_k)
	draw_style_box(UiKit.box(Color(UiKit.BG, 0.92), 26, Color(UiKit.ACCENT_2, 0.7), 3), p)
	for i: int in Emotes.COUNT:
		var fr: Rect2 = _face_rect(i)
		draw_style_box(UiKit.box(Color(1, 1, 1, 0.07), 20, Color.TRANSPARENT, 0), fr)
		draw_texture_rect_region(sheet, fr.grow(-4.0), Emotes.region(sheet.get_size(), i))
	draw_set_transform(Vector2.ZERO)
