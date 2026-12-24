class_name CrownView
extends Node2D
## The crown of Crown Rush (D-097): on the floor or on its holder's head, with
## light under it so it can be found at a glance, and a gold ring around the
## holder that fills up to the win. Reads the simulation; never changes it. This
## node lies under the tokens, the crown itself above them.

const ON_FLOOR: float = 108.0  # width
const ON_HEAD: float = 88.0
const RING: float = 27.0  # outside the token's own rings
const HOP_TIME: float = 0.28

var world: SimWorld
var views: Dictionary = {}  # body id -> TokenView
## Set for the winner's moment: wears it whoever had it last.
var champion: TokenView
var speed: float = 1.0

var _sprite: Sprite2D
var _soft: Texture2D
var _t: float = 0.0
var _hop: float = 1.0  # 0 just changed hands .. 1 arrived
var _from: Vector2 = Vector2.ZERO
var _from_width: float = ON_FLOOR


func _ready() -> void:
	material = Brush.material()
	_soft = HeroStage._radial_texture()
	_sprite = Sprite2D.new()
	_sprite.texture = GameArt.ui("crown")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.z_index = 4  # over the tokens, under their names
	add_child(_sprite)
	_sprite.position = world.crown.position
	world.crown.taken.connect(func(_body: SimBody, _lost: SimBody) -> void: _start_hop())
	world.crown.dropped.connect(func(_point: Vector2) -> void: _start_hop())


func _start_hop() -> void:
	_from = _sprite.position
	_from_width = _sprite.scale.x * _sprite.texture.get_width()
	_hop = 1.0 if GameSettings.reduced_motion else 0.0


func wearer() -> TokenView:
	return champion if champion != null else views.get(world.crown.holder)


func _process(delta: float) -> void:
	_t += delta * speed
	_hop = minf(1.0, _hop + delta * speed / HOP_TIME)
	var on: TokenView = wearer()
	for v: TokenView in views.values():
		v.tag_lift = 18.0 if v == on else 0.0
	var spot: Vector2 = world.crown.position
	var width: float = ON_FLOOR
	if on != null:
		width = ON_HEAD * on.grown()
		spot = on.position + Vector2(0, -on.body.radius * 1.02 * on.grown())
	elif not GameSettings.reduced_motion:
		spot.y += sin(_t * 3.0) * 5.0
	var k: float = ease(_hop, 0.5)
	_sprite.position = _from.lerp(spot, k) - Vector2(0, sin(_hop * PI) * 70.0)
	_sprite.scale = Vector2.ONE * lerpf(_from_width, width, k) / _sprite.texture.get_width()
	queue_redraw()


func _draw() -> void:
	if champion != null:
		return
	var pulse: float = 0.5 if GameSettings.reduced_motion else 0.5 + 0.5 * sin(_t * 4.0)
	var on: TokenView = wearer()
	var at: Vector2 = on.position if on != null else world.crown.position
	var glow: float = (190.0 if on != null else 210.0) + 14.0 * pulse
	draw_texture_rect(_soft, Rect2(at - Vector2(glow, glow), Vector2(glow, glow) * 2.0), false, Color(1.0, 0.78, 0.25, 0.75))
	if on == null:
		Brush.ring(self, at, 70.0 + 8.0 * pulse, Color(1.0, 0.85, 0.4, 0.85), 5.0)
		return
	var r: float = on.body.radius + RING
	var part: float = clampf(on.body.crown_time / world.tuning.crown_goal, 0.0, 1.0)
	Brush.ring(self, at, r, Color(0.12, 0.07, 0.0, 0.6), 11.0)
	Brush.arc(self, at, r, -PI / 2.0, -PI / 2.0 + TAU * part, UiKit.ACCENT.lightened(0.25 * pulse), 8.0)
