class_name AbilityButton
extends Control
## The round signature-ability button (bottom-left, opposite the pause button).
## Drawn only: Match handles the touch itself so it works while the other
## thumb is holding the aim joystick (multi-touch).

var world: SimWorld
var body: SimBody

var _font: Font
var _time: float = 0.0
var _press: float = 0.0
var _was_ready: bool = false


func _ready() -> void:
	_font = UiKit.font()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_time += delta
	if body == null:
		visible = false
		return
	_press = maxf(0.0, _press - delta * 4.0)
	var ready: bool = body != null and body.ability_ready() and not body.armed
	if ready and not _was_ready and body.alive:
		_press = 0.6  # little pop when it becomes ready
		if _time > 1.0:
			Sound.play("ability_ready", 0.8)
	_was_ready = ready
	visible = body != null and body.alive and world.tuning.abilities_enabled
	queue_redraw()


## True if a touch at `screen_pos` hits the button.
func hit(screen_pos: Vector2) -> bool:
	return visible and get_global_rect().grow(20.0).has_point(screen_pos)


func pressed() -> void:
	_press = 1.0


func _draw() -> void:
	if body == null:
		return
	var accent: Color = CharacterRoster.accent(body.character_id)
	var c: Vector2 = Vector2(size.x / 2.0, size.x / 2.0)
	var r: float = size.x / 2.0 - 12.0
	r *= 1.0 - 0.08 * _press
	var charge: float = body.ability_charge()
	var usable: bool = world.can_use_ability(body)
	var ready: bool = body.ability_ready() and not body.armed
	draw_circle(c, r + 8.0, Color(0, 0, 0, 0.55))
	# Conor's painted ability icon fills the button, dimmed while charging
	var tex: Texture2D = GameArt.ability_icon(body.character_id)
	var icon: float = r * 2.0
	var tint: Color = Color(1, 1, 1, 1) if ready else Color(0.42, 0.42, 0.48, 0.85)
	draw_texture_rect(tex, Rect2(c - Vector2(icon, icon) / 2.0, Vector2(icon, icon)), false, tint)
	if not ready:
		# Charge fills up from the bottom over the dimmed icon
		var fill_h: float = icon * charge
		draw_texture_rect_region(tex, Rect2(c.x - icon / 2.0, c.y + icon / 2.0 - fill_h, icon, fill_h),
			Rect2(0, tex.get_height() * (1.0 - charge), tex.get_width(), tex.get_height() * charge), Color(1, 1, 1, 0.9))
	# Charge ring: Conor's metal ring (D-039) with the charge glowing in its groove
	var ring: Texture2D = GameArt.ui("ability_ring")
	if ring != null:
		var outer: float = r + 12.0
		draw_texture_rect(ring, Rect2(c - Vector2(outer, outer), Vector2(outer, outer) * 2.0), false)
		var groove: float = outer * 0.865
		if charge > 0.0:
			draw_arc(c, groove, -PI / 2.0, -PI / 2.0 + TAU * charge, 64, Color(accent.lightened(0.2), 0.95), outer * 0.11, true)
	else:
		draw_arc(c, r + 2.0, 0.0, TAU, 64, Color(1, 1, 1, 0.15), 10.0, true)
		if charge > 0.0:
			draw_arc(c, r + 2.0, -PI / 2.0, -PI / 2.0 + TAU * charge, 64, accent, 10.0, true)
	if body.armed:
		var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
		draw_arc(c, r + 14.0 + pulse * 4.0, 0.0, TAU, 64, Color(UiKit.ACCENT, 0.9), 6.0, true)
	elif ready:
		var pulse2: float = 0.5 + 0.5 * sin(_time * 5.0)
		draw_arc(c, r + 12.0 + pulse2 * 6.0, 0.0, TAU, 64, Color(accent, 0.35 + 0.4 * pulse2 if usable else 0.25), 4.0, true)
	# Status text in the middle
	var text: String
	if body.armed:
		text = "ARMED"
	elif not ready:
		text = str(ceili(body.ability_wait))
	elif usable:
		text = "GO"
	else:
		text = "WAIT" if CharacterAbility.trigger(body.character_id) == CharacterAbility.FLIGHT else "STOP"
	var size_px: int = 44 if text.length() <= 2 else 30
	_text(c + Vector2(0, size_px * 0.35), text, size_px, Color.WHITE)
	# Name underneath
	_text(Vector2(c.x, size.y - 6.0), CharacterAbility.display_name(body.character_id), 22, accent.lightened(0.3))


func _text(center: Vector2, text: String, px: int, col: Color) -> void:
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pos: Vector2 = Vector2(center.x - w / 2.0, center.y)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0, 0, 0, 0.9))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
