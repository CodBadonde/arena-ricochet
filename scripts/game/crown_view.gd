class_name CrownView
extends Node2D
## The crown of Crown Rush (D-097): on the floor or on its holder's head, with
## light under it so it can be found at a glance. The holder shines (D-099): turning
## rays, gold light over the stone, a gold trail and a ring that fills up to the win. Reads the simulation; never changes it. This
## node lies under the tokens, the crown itself above them.

const ON_FLOOR: float = 108.0  # width
const ON_HEAD: float = 112.0
const RING: float = 27.0  # outside the token's own rings
const RING_MINE: float = 43.0  # outside the ring that marks your own token
const RAYS: int = 12
const RAY: float = 270.0  # length, from the middle of the token
const HOP_TIME: float = 0.28

var world: SimWorld
var views: Dictionary = {}  # body id -> TokenView
## Set for the winner's moment: wears it whoever had it last.
var champion: TokenView
var speed: float = 1.0

var _sprite: Sprite2D
var _shine: Sprite2D  # gold light over the holder, so the stone itself lights up
var _shown_on: TokenView
var _rays: Node2D  # added light on the floor around the holder
var _soft: Texture2D
var _t: float = 0.0
var _hop: float = 1.0  # 0 just changed hands .. 1 arrived
var _from: Vector2 = Vector2.ZERO
var _from_width: float = ON_FLOOR


func _ready() -> void:
	material = Brush.material()
	process_priority = 1  # after the tokens have moved, or it trails behind them
	_soft = HeroStage._radial_texture()
	_sprite = Sprite2D.new()
	_sprite.texture = GameArt.ui("crown")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.z_index = 4  # over the tokens, under their names
	add_child(_sprite)
	_sprite.position = world.crown.position
	_shine = Sprite2D.new()
	_shine.texture = _soft
	_shine.z_index = 3
	_shine.modulate = Color(1.0, 0.75, 0.25, 0.55)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine.material = add
	_shine.visible = false
	add_child(_shine)
	_rays = Node2D.new()
	_rays.material = add
	_rays.show_behind_parent = true
	_rays.draw.connect(_draw_rays)
	add_child(_rays)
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
		v.tag_lift = 34.0 if v == on else 0.0
		v.show_name = v == on or v.is_player
	if on != _shown_on:
		if _shown_on != null:
			_shown_on.reset_trail()
		if on != null:
			on.tint_trail(UiKit.ACCENT, 0.85)
		_shown_on = on
	_shine.visible = on != null and champion == null
	_rays.visible = _shine.visible
	if _shine.visible:
		_shine.position = on.position
		_rays.position = on.position
		_shine.scale = Vector2.ONE * (on.body.radius * 3.2 / _soft.get_width())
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
	if _rays.visible:
		_rays.queue_redraw()


func _draw() -> void:
	if champion != null:
		return
	var pulse: float = 0.5 if GameSettings.reduced_motion else 0.5 + 0.5 * sin(_t * 4.0)
	var on: TokenView = wearer()
	var at: Vector2 = on.position if on != null else world.crown.position
	if on == null:
		var glow: float = 210.0 + 14.0 * pulse
		draw_texture_rect(_soft, Rect2(at - Vector2(glow, glow), Vector2(glow, glow) * 2.0), false, Color(1.0, 0.78, 0.25, 0.75))
		Brush.ring(self, at, 70.0 + 8.0 * pulse, Color(1.0, 0.85, 0.4, 0.85), 5.0)
		return
	var r: float = on.body.radius + (RING_MINE if on.is_player else RING)
	var part: float = clampf(on.body.crown_time / world.tuning.crown_goal, 0.0, 1.0)
	Brush.ring(self, at, r, Color(0.2, 0.11, 0.0, 0.85), 17.0)
	Brush.ring(self, at, r, Color(0.78, 0.5, 0.08), 11.0)
	Brush.arc(self, at, r, -PI / 2.0, -PI / 2.0 + TAU * part, Color(1.0, 0.95, 0.65).lerp(Color.WHITE, pulse), 11.0)


## A pool of light, and wedges that fade out to nothing at their far end.
func _draw_rays() -> void:
	var pulse: float = 0.5 if GameSettings.reduced_motion else 0.5 + 0.5 * sin(_t * 4.0)
	var glow: float = 250.0 + 20.0 * pulse
	_rays.draw_texture_rect(_soft, Rect2(Vector2(-glow, -glow), Vector2(glow, glow) * 2.0), false, Color(1.0, 0.68, 0.18, 0.95))
	var turn: float = 0.0 if GameSettings.reduced_motion else _t * 0.5
	var near := Color(1.0, 0.86, 0.4, 0.75)
	var far := Color(1.0, 0.8, 0.3, 0.0)
	for i: int in RAYS:
		var a: float = turn + TAU * i / RAYS
		var length: float = RAY if i % 2 == 0 else RAY * 0.8
		var left: Vector2 = Vector2.from_angle(a - 0.11) * length
		var right: Vector2 = Vector2.from_angle(a + 0.11) * length
		_rays.draw_primitive(PackedVector2Array([Vector2.ZERO, left, right]), PackedColorArray([near, far, far]), PackedVector2Array())
