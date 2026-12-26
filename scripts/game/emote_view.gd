class_name EmoteView
extends Node2D
## Pops emote stickers over fighters' heads (D-040). They follow the fighter,
## stay inside the arena and spring in and out. Presentation only.

const SIZE: float = 132.0

var layout: ArenaLayout
var views: Dictionary = {}  # body id -> TokenView
var player: SimBody

var _drawn: bool = false
var _live: Dictionary = {}  # body id -> {"index": int, "t": float}


func _ready() -> void:
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_emote(body: SimBody, index: int) -> void:
	_live[body.id] = {"index": index, "t": 0.0}


func _process(delta: float) -> void:
	for id: int in _live.keys():
		_live[id]["t"] = float(_live[id]["t"]) + delta
		if float(_live[id]["t"]) >= Emotes.SHOW_TIME:
			_live.erase(id)
	if not _live.is_empty() or _drawn:
		queue_redraw()
	_drawn = not _live.is_empty()


func _draw() -> void:
	for id: int in _live:
		var view: TokenView = views.get(id)
		if not is_instance_valid(view) or not view.body.alive:
			continue
		if view.body.is_hidden() and view.body != player:
			continue  # never give away a vanished fighter
		var sheet: Texture2D = GameArt.emotes(view.body.character_id)
		if sheet == null:
			continue
		var t: float = _live[id]["t"]
		var pop: float = _back_out(clampf(t / 0.28, 0.0, 1.0))
		var out: float = clampf((Emotes.SHOW_TIME - t) / 0.2, 0.0, 1.0)
		var s: float = SIZE * pop * out
		if s < 1.0:
			continue
		# Beside the head, on whichever side has room, clear of the health bar
		var r: float = view.body.radius
		var right: bool = view.position.x < layout.bounds.end.x - r - SIZE
		var at: Vector2 = view.position + Vector2((r + SIZE * 0.42) * (1.0 if right else -1.0), -r - SIZE * 0.2)
		at.y = maxf(at.y, layout.bounds.position.y + SIZE * 0.4)
		draw_set_transform(at, sin(t * 7.0) * 0.07 * out)
		draw_circle(Vector2(0, s * 0.44), s * 0.3, Color(0, 0, 0, 0.18))
		draw_texture_rect_region(sheet, Rect2(-s / 2.0, -s / 2.0, s, s),
			Emotes.region(sheet.get_size(), int(_live[id]["index"])))
	draw_set_transform(Vector2.ZERO)


static func _back_out(x: float) -> float:
	var c: float = 1.9
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)
