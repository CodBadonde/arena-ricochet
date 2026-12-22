class_name RankBadge
extends Control
## A rank's shield: drawn in the rank's colour with Conor's trophy on it, and
## one pip per division (I, II, III). Dimmed for a rank not reached yet.

var trophies: int = 0
var dimmed: bool = false


func _init(p_trophies: int, size_px: float, p_dimmed: bool = false) -> void:
	trophies = p_trophies
	dimmed = p_dimmed
	custom_minimum_size = Vector2(size_px, size_px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _shield(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p: Vector2 in [Vector2(0, -1.0), Vector2(0.45, -0.84), Vector2(0.86, -0.78), Vector2(0.84, 0.05),
			Vector2(0.62, 0.52), Vector2(0, 1.0), Vector2(-0.62, 0.52), Vector2(-0.84, 0.05), Vector2(-0.86, -0.78), Vector2(-0.45, -0.84)]:
		pts.append(c + p * r)
	return pts


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = minf(size.x, size.y) * 0.48
	var col: Color = SeasonCatalog.rank_color(trophies)
	if dimmed:
		col = col.lerp(Color("4a5568"), 0.6)
	draw_colored_polygon(_shield(c + Vector2(0, r * 0.06), r), Color(0, 0, 0, 0.5))
	draw_colored_polygon(_shield(c, r), col.lightened(0.35))
	draw_colored_polygon(_shield(c, r * 0.9), col.darkened(0.45))
	# Top half a little lighter, so the shield reads as metal and not a flat shape
	var inner: PackedVector2Array = _shield(c, r * 0.8)
	var shades := PackedColorArray()
	for p: Vector2 in inner:
		shades.append(col.darkened(0.05).lerp(col.darkened(0.5), clampf((p.y - c.y) / (r * 1.6) + 0.5, 0.0, 1.0)))
	draw_polygon(inner, shades)
	# Polygons have no smoothing of their own: soft lines hide the stepped edges
	for edge: Array in [[_shield(c, r * 0.99), col.lightened(0.35)], [_shield(c, r * 0.9), col.darkened(0.45)]]:
		var line: PackedVector2Array = edge[0]
		line.append(line[0])
		draw_polyline(line, edge[1], maxf(1.5, r * 0.025), true)
	var trophy: Texture2D = GameArt.ui("trophy")
	if trophy != null:
		var w: float = r * 1.02
		var h: float = w * trophy.get_height() / trophy.get_width()
		draw_texture_rect(trophy, Rect2(c - Vector2(w / 2.0, h / 2.0 + r * 0.12), Vector2(w, h)), false,
			Color(0.55, 0.55, 0.6, 0.8) if dimmed else Color.WHITE)
	var d: int = SeasonCatalog.division(trophies)
	if d < 0 or dimmed:
		return
	for i: int in SeasonCatalog.DIVISIONS:
		var at: Vector2 = c + Vector2((i - 1) * r * 0.27, r * 0.56 + (r * 0.1 if i == 1 else 0.0))
		draw_circle(at, r * 0.11, Color(0, 0, 0, 0.6), true, -1.0, true)
		draw_circle(at, r * 0.08, Color.WHITE if i <= d else Color(1, 1, 1, 0.2), true, -1.0, true)
