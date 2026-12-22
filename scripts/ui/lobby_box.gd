class_name LobbyBox
extends StyleBox
## The title screen's one panel shape (D-052): cut corners, a metal rim, a soft
## vertical gradient and, for buttons, a thick lip underneath. Drawn, not
## painted, so it stays sharp at any size.

## How much of each corner is cut away. A cut_y of half the height makes a point.
var cut := Vector2(18, 18)
var top: Color = Color("2b3550")
var bottom: Color = Color("151b2b")
var rim: Color = Color("6f7ea3")
var rim_width: float = 3.0
## Depth of the lip under the face; 0 for flat panels.
var lip: float = 0.0
var lip_color: Color = Color("0b0f19")
## Light around the shape; transparent for none.
var glow: Color = Color.TRANSPARENT
var glow_size: float = 14.0
## Shine across the upper half of the face.
var shine: float = 0.07
## Moves the face down onto its lip.
var pressed: bool = false


static func make(p_top: Color, p_bottom: Color, p_rim: Color, p_cut: Vector2 = Vector2(18, 18), margin: Vector2 = Vector2(22, 16)) -> LobbyBox:
	var b := LobbyBox.new()
	b.top = p_top
	b.bottom = p_bottom
	b.rim = p_rim
	b.cut = p_cut
	b.set_margins(margin)
	return b


## The dark navy panel everything sits on.
static func panel(margin: Vector2 = Vector2(22, 16)) -> LobbyBox:
	var b: LobbyBox = make(Color("28324cf2"), Color("121828f2"), Color("6b7a9e"), Vector2(18, 18), margin)
	return b


## The gold plate of the open tab and the CLAIM buttons.
static func gold(p_cut: Vector2, p_lip: float) -> LobbyBox:
	var b: LobbyBox = make(Color("ffd94a"), Color("f48a12"), Color("fff0a8"), p_cut)
	b.lip = p_lip
	b.lip_color = Color("8f3d06")
	b.shine = 0.2
	return b


## Uses this box for a button, with lighter and pressed versions.
func dress(b: Button) -> void:
	var hover: LobbyBox = held()
	hover.pressed = false
	hover.top = top.lightened(0.12)
	hover.bottom = bottom.lightened(0.08)
	hover.content_margin_top = content_margin_top
	hover.content_margin_bottom = content_margin_bottom
	b.add_theme_stylebox_override("normal", self)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", held())
	b.add_theme_stylebox_override("hover_pressed", held())


func set_margins(margin: Vector2) -> void:
	content_margin_left = margin.x
	content_margin_right = margin.x
	content_margin_top = margin.y
	content_margin_bottom = margin.y + lip


## This box as it looks held down.
func held() -> LobbyBox:
	var b: LobbyBox = duplicate() as LobbyBox
	for key: String in ["cut", "top", "bottom", "rim", "rim_width", "lip", "lip_color", "glow", "glow_size", "shine"]:
		b.set(key, get(key))
	b.pressed = true
	b.top = top.darkened(0.12)
	b.bottom = bottom.darkened(0.12)
	b.content_margin_top = content_margin_top + lip * 0.7
	b.content_margin_bottom = content_margin_bottom - lip * 0.7
	return b


static func shape(r: Rect2, c: Vector2) -> PackedVector2Array:
	c = Vector2(minf(c.x, r.size.x / 2.0), minf(c.y, r.size.y / 2.0))
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	var pts := PackedVector2Array([Vector2(a.x + c.x, a.y), Vector2(b.x - c.x, a.y), Vector2(b.x, a.y + c.y)])
	var pointed: bool = is_equal_approx(c.y, r.size.y / 2.0)  # the two side corners meet
	if not pointed:
		pts.append(Vector2(b.x, b.y - c.y))
	pts.append_array([Vector2(b.x - c.x, b.y), Vector2(a.x + c.x, b.y), Vector2(a.x, b.y - c.y)])
	if not pointed:
		pts.append(Vector2(a.x, a.y + c.y))
	return pts


func _fill(item: RID, pts: PackedVector2Array, r: Rect2, from: Color, to: Color) -> void:
	var cols := PackedColorArray()
	for p: Vector2 in pts:
		cols.append(from.lerp(to, clampf((p.y - r.position.y) / maxf(1.0, r.size.y), 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(item, pts, cols)


func _line(item: RID, pts: PackedVector2Array, col: Color, width: float) -> void:
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	loop.append(pts[1])  # overlaps the first edge, so the last corner is joined
	RenderingServer.canvas_item_add_polyline(item, loop, PackedColorArray([col]), width, true)


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var face: Rect2 = rect
	face.size.y -= lip
	if glow.a > 0.0:
		for i: int in 5:
			_line(item, shape(rect, cut), Color(glow, glow.a * 0.2), glow_size * 2.0 * (i + 1) / 5.0)
	if lip > 0.0:
		var under: Rect2 = rect
		under.position.y += lip * 0.5
		under.size.y -= lip * 0.5
		var pts: PackedVector2Array = shape(under, cut)
		_fill(item, pts, under, lip_color, lip_color)
		_line(item, pts, lip_color.darkened(0.55), 2.5)
	if pressed:
		face.position.y += lip * 0.7
	var outline: PackedVector2Array = shape(face, cut)
	_fill(item, outline, face, top, bottom)
	if shine > 0.0:
		var upper: Rect2 = face.grow(-rim_width * 1.5)
		upper.size.y *= 0.46
		_fill(item, shape(upper, cut * 0.8), upper, Color(1, 1, 1, shine * 1.6), Color(1, 1, 1, shine * 0.5))
	_line(item, outline, Color(0.02, 0.03, 0.06, 0.9), rim_width * 2.2)
	_line(item, shape(face.grow(-rim_width * 0.4), cut), rim, rim_width)
