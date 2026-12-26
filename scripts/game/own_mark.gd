class_name OwnMark
extends Node2D
## "This one is you", all match long and in every mode (D-099): blue light and a
## white and blue ring under the player's own token, and an arrow over its name.
## Nothing else in a battle uses this blue ring. Reads the token's view; never
## changes it. This node lies under the tokens, the arrow above them.

const COLOR: Color = UiKit.ACCENT_2
const GLOW: float = 88.0  # how far the light reaches past the token
const RING: float = 26.0  # outside the ready ring
const WIDTH: float = 8.0

var view: TokenView

var _soft: Texture2D
var _arrow: Node2D
var _t: float = 0.0


func _ready() -> void:
	material = Brush.material()
	process_priority = 1  # after the tokens have moved, or it trails behind them
	_soft = HeroStage._radial_texture()
	_arrow = Node2D.new()
	_arrow.z_index = 7  # over the names
	_arrow.material = material
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)


func _process(delta: float) -> void:
	# The winner's moment has its own light, and a knocked out token flies off alone
	visible = view.body.alive and view.show_tag
	if not visible:
		return
	_t += delta * view.speed_scale
	position = view.position
	modulate.a = maxf(view.modulate.a, 0.6)  # Vanish hides you from others, not from yourself
	var bob: float = 0.0 if GameSettings.reduced_motion else 9.0 * absf(sin(_t * 4.0))
	var side: float = 1.0 if view.tag_below() else -1.0
	_arrow.position = Vector2(0, view.tag_edge() + side * (8.0 + bob))
	_arrow.scale.y = -side
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 if GameSettings.reduced_motion else 0.5 + 0.5 * sin(_t * 4.0)
	var r: float = view.body.radius
	var reach: float = r + GLOW + 8.0 * pulse
	draw_texture_rect(_soft, Rect2(Vector2(-reach, -reach), Vector2(reach, reach) * 2.0), false, Color(COLOR, 0.9))
	Brush.ring(self, Vector2.ZERO, r + RING, Color(0.0, 0.05, 0.12, 0.7), WIDTH + 7.0)
	Brush.ring(self, Vector2.ZERO, r + RING, COLOR.lerp(Color.WHITE, 0.35 + 0.4 * pulse), WIDTH)


## Points down at the name, drawn with the tip at the origin.
func _draw_arrow() -> void:
	Brush.triangle(_arrow, Vector2(0, 5), Vector2(-33, -34), Vector2(33, -34), Color(0.0, 0.05, 0.12, 0.9))
	Brush.triangle(_arrow, Vector2(0, -3), Vector2(-24, -29), Vector2(24, -29), COLOR.lightened(0.25))
