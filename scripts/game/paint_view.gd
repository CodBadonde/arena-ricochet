class_name PaintView
extends Sprite2D
## Draws the floor paint grid (SimPaint) as one small texture stretched over the
## arena. Reads simulation state only; only changed cells are redrawn each frame.

const PAINT_ALPHA: float = 0.55

var paint: SimPaint
var colors: Dictionary = {}  # body id -> Color

var _image: Image
var _tex: ImageTexture


func setup(p_paint: SimPaint, body_colors: Dictionary) -> void:
	paint = p_paint
	for id: int in body_colors:
		colors[id] = Color(body_colors[id], PAINT_ALPHA)
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_image = Image.create_empty(paint.columns, paint.rows, false, Image.FORMAT_RGBA8)
	_image.fill(Color(0, 0, 0, 0))
	_tex = ImageTexture.create_from_image(_image)
	texture = _tex
	scale = Vector2.ONE * paint.cell_size
	_flush()


func _process(_delta: float) -> void:
	_flush()


func _flush() -> void:
	if paint == null or paint.dirty.is_empty():
		return
	var clear := Color(0, 0, 0, 0)
	for i: int in paint.take_dirty():
		var owner_id: int = paint.owners[i]
		_image.set_pixel(i % paint.columns, i / paint.columns, colors.get(owner_id, clear))
	_tex.update(_image)
