class_name ButtonGlow
extends Control
## A soft light that breathes behind a button and flares when it is pressed.
## It fades out by itself on every side, so it has no edge.

var _color: Color
var _soft: Texture2D
var _t: float = 0.0
var _flare: float = 0.0


static func put(on: BaseButton, color: Color) -> void:
	var glow := ButtonGlow.new()
	glow._color = color
	glow._soft = HeroStage._radial_texture()
	glow.show_behind_parent = true
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(glow)
	on.add_child(glow)
	on.button_down.connect(func() -> void: glow._flare = 1.0)


func _process(delta: float) -> void:
	_t += delta
	_flare = maxf(0.0, _flare - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	var breath: float = 0.5 if GameSettings.reduced_motion else 0.5 + 0.5 * sin(_t * 2.4)
	var half: Vector2 = size * Vector2(0.72, 1.05) * (1.0 + 0.06 * breath + 0.15 * _flare)
	draw_texture_rect(_soft, Rect2(size / 2.0 - half, half * 2.0), false, Color(_color, 0.55 + 0.25 * breath + 0.2 * _flare))
