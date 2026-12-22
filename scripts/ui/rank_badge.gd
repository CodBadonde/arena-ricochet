class_name RankBadge
extends Control
## Conor's painted badge for a rank (D-049), with one pip per division (III, II,
## I) on a small plate at its foot. Dimmed for a rank not reached yet.

var trophies: int = 0
var dimmed: bool = false


func _init(p_trophies: int, size_px: float, p_dimmed: bool = false) -> void:
	trophies = p_trophies
	dimmed = p_dimmed
	custom_minimum_size = Vector2(size_px, size_px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var side: float = minf(size.x, size.y)
	var art: Texture2D = GameArt.rank_badge(SeasonCatalog.RANKS[SeasonCatalog.rank_index(trophies)]["id"])
	if art != null:
		draw_texture_rect(art, Rect2(c - Vector2.ONE * side / 2.0, Vector2.ONE * side), false,
			Color(0.42, 0.45, 0.55, 0.75) if dimmed else Color.WHITE)
	var d: int = SeasonCatalog.division(trophies)
	if d < 0 or dimmed:
		return
	var gap: float = side * 0.14
	var at := Vector2(c.x, c.y + side * 0.42)
	var plate: StyleBoxFlat = UiKit.box(Color(0.04, 0.05, 0.09, 0.9), roundi(side * 0.07), Color(SeasonCatalog.rank_color(trophies), 0.9), maxi(1, roundi(side * 0.012)))
	var half := Vector2(side * 0.24, side * 0.07)
	draw_style_box(plate, Rect2(at - half, half * 2.0))
	for i: int in SeasonCatalog.DIVISIONS:
		draw_circle(at + Vector2((i - 1) * gap, 0), side * 0.042, Color.WHITE if i <= d else Color(1, 1, 1, 0.22), true, -1.0, true)
