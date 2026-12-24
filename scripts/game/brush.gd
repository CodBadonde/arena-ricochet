class_name Brush
extends RefCounted
## Cheap circles, rings, arcs and lines for the battle (D-095). Godot turns every
## draw_circle, draw_arc and antialiased draw_line into its own mesh and its own
## draw call; a busy moment had over 1,500 of them, too many for a cheaper phone.
## Here each shape is one square that a shader rounds off, and shapes drawn one
## after another go to the graphics chip together. Edges stay smooth at any size.
##
## The canvas item needs `material = Brush.material()`. Its other drawing (text,
## pictures, polygons) is not affected.

## The shape is packed into UV, which is all a drawn picture can carry besides its
## colour: whole steps of 4 hold the settings, the rest is the place in the square.
const SHADER: String = "
shader_type canvas_item;
void fragment() {
	if (UV.x > 8.0) {
		vec2 kind = floor(UV / 4.0);
		vec2 q = (UV - kind * 4.0 - 1.5) * 2.0 - 1.0;
		vec2 px = max(fwidth(q), vec2(0.00001));
		if (kind.y > 600.5) {
			COLOR.a *= clamp((1.0 - abs(q.y)) / px.y, 0.0, 1.0);
		} else {
			float d = length(q);
			float aa = max(px.x, px.y);
			float inner = (kind.x - 4.0) / 1000.0;
			float mask = clamp((1.0 - d) / aa, 0.0, 1.0);
			if (inner > 0.0) {
				mask *= clamp((d - inner) / aa + 0.5, 0.0, 1.0);
			}
			if (kind.y > 4.5) {
				float turn = abs(atan(q.y, q.x));
				float part = (kind.y - 4.0) / 500.0 * PI;
				if (kind.y > 504.5) {
					float each = TAU / (kind.y - 504.0);
					turn = abs(mod(turn + each * 0.5, each) - each * 0.5);
					part = each * 0.25;
				}
				mask *= clamp((part - turn) * d / aa + 0.5, 0.0, 1.0);
			}
			COLOR.a *= mask;
		}
	}
}
"
const TEX_SIZE: float = 4.0
const LINE: int = 601
## Godot's own smooth lines fade out just past their width; this matches them.
const FEATHER: float = 1.2

static var _material: ShaderMaterial
static var _white: ImageTexture


static func material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = SHADER
		_material = ShaderMaterial.new()
		_material.shader = shader
		var img := Image.create_empty(int(TEX_SIZE), int(TEX_SIZE), false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	return _material


static func disc(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if radius > 0.0:
		radius += FEATHER * 0.25
		_stamp(on, Rect2(at.x - radius, at.y - radius, radius * 2.0, radius * 2.0), 4, 4, color)


## `width` is centred on `radius`, as in draw_arc.
static func ring(on: CanvasItem, at: Vector2, radius: float, color: Color, width: float) -> void:
	width += FEATHER
	var outer: float = radius + width * 0.5
	if outer > 0.0:
		_stamp(on, Rect2(at.x - outer, at.y - outer, outer * 2.0, outer * 2.0), _hole(radius, width), 4, color)


## Part of a ring. Leaves the canvas item's drawing transform reset.
static func arc(on: CanvasItem, at: Vector2, radius: float, from: float, to: float, color: Color, width: float) -> void:
	var part: float = clampf((to - from) / TAU, 0.0, 1.0)
	if part < 0.001:
		return
	if part > 0.999:
		ring(on, at, radius, color, width)
		return
	_turned(on, at, (from + to) * 0.5, radius, 4 + clampi(roundi(part * 500.0), 1, 499), color, width)


## A ring of `count` dashes with gaps as long as the dashes; the first starts at `from`.
static func dashes(on: CanvasItem, at: Vector2, radius: float, count: int, from: float, color: Color, width: float) -> void:
	_turned(on, at, from + TAU / count * 0.25, radius, 504 + count, color, width)


## Leaves the canvas item's drawing transform reset.
static func line(on: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var along: Vector2 = to - from
	var length: float = along.length()
	if length < 0.01:
		return
	on.draw_set_transform(from, along.angle())
	_stamp(on, Rect2(0.0, -(width + FEATHER) * 0.5, length, width + FEATHER), 4, LINE, color)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


## Triangles drawn one after another share a draw call.
static func triangle(on: CanvasItem, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	on.draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([color, color, color]), PackedVector2Array())


static func _turned(on: CanvasItem, at: Vector2, angle: float, radius: float, shape: int, color: Color, width: float) -> void:
	width += FEATHER
	var outer: float = radius + width * 0.5
	if outer <= 0.0:
		return
	on.draw_set_transform(at, angle)
	_stamp(on, Rect2(-outer, -outer, outer * 2.0, outer * 2.0), _hole(radius, width), shape, color)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _hole(radius: float, width: float) -> int:
	return 4 + clampi(roundi((radius - width * 0.5) / (radius + width * 0.5) * 1000.0), 0, 999)


static func _stamp(on: CanvasItem, rect: Rect2, hole: int, shape: int, color: Color) -> void:
	on.draw_texture_rect_region(_white, rect, Rect2((hole * 4.0 + 1.5) * TEX_SIZE, (shape * 4.0 + 1.5) * TEX_SIZE, TEX_SIZE, TEX_SIZE), color, false, false)
