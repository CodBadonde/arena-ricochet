class_name UiKit
extends RefCounted
## Shared look for every screen: colours, theme and small widget helpers.
## Everything is built in code so screens stay easy to read and diff.

const BG: Color = Color("11161f")
const PANEL: Color = Color("1b2330")
const PANEL_LIGHT: Color = Color("263142")
const TEXT: Color = Color("eef3ff")
const TEXT_DIM: Color = Color("94a3bd")
const ACCENT: Color = Color("ffc23d")
const ACCENT_2: Color = Color("3fd0ff")
const DANGER: Color = Color("ff5a4f")
const GOOD: Color = Color("54e38e")

const FONT_PATH: String = "res://assets/fonts/RussoOne-Regular.ttf"

static var _font: Font
static var _theme: Theme


static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH)
	return _font


## Shared theme. Set it on every root Control: themes don't pass through
## plain Node or CanvasLayer parents.
static func theme() -> Theme:
	if _theme == null:
		_theme = make_theme()
	return _theme


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 34

	t.set_stylebox("normal", "Button", _box(PANEL_LIGHT, 18, ACCENT.darkened(0.6), 3))
	t.set_stylebox("hover", "Button", _box(PANEL_LIGHT.lightened(0.08), 18, ACCENT, 3))
	t.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.25), 18, ACCENT, 3))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _box(PANEL, 18, PANEL_LIGHT, 2))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", ACCENT)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)
	t.set_font_size("font_size", "Button", 38)

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 0)

	t.set_stylebox("panel", "PanelContainer", _box(Color(PANEL, 0.96), 26, PANEL_LIGHT, 3))
	t.set_stylebox("panel", "Panel", _box(Color(PANEL, 0.96), 26, PANEL_LIGHT, 3))

	# Large touch-friendly sliders
	t.set_stylebox("slider", "HSlider", _box(PANEL_LIGHT, 8, Color.TRANSPARENT, 0, 14))
	t.set_stylebox("grabber_area", "HSlider", _box(ACCENT_2.darkened(0.2), 8, Color.TRANSPARENT, 0, 14))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(ACCENT_2, 8, Color.TRANSPARENT, 0, 14))
	var grabber: Texture2D = _circle_texture(46, ACCENT_2, Color.WHITE)
	t.set_icon("grabber", "HSlider", grabber)
	t.set_icon("grabber_highlight", "HSlider", _circle_texture(50, Color.WHITE, ACCENT_2))
	t.set_icon("grabber_disabled", "HSlider", grabber)

	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	t.set_constant("separation", "VBoxContainer", 14)
	t.set_constant("separation", "HBoxContainer", 14)
	return t


static func _box(color: Color, radius: int, border: Color, border_w: int, height: int = -1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.anti_aliasing = true
	if height > 0:
		sb.content_margin_top = height / 2.0
		sb.content_margin_bottom = height / 2.0
		sb.content_margin_left = 0
		sb.content_margin_right = 0
	return sb


static func _circle_texture(size: int, fill: Color, ring: Color) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x - c, y - c).length()
			var col: Color = Color.TRANSPARENT
			if d <= c - 4.0:
				col = fill
			elif d <= c:
				col = ring
			if d > c - 1.0 and d <= c:
				col.a *= clampf(c - d + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func label(text: String, size: int = 34, color: Color = TEXT, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
	return l


static func button(text: String, callback: Callable, min_width: float = 360.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 96)
	b.pressed.connect(callback)
	return b


static func full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## Anchors `c` to a point of its parent (0..1 on each axis) and places it at
## `pos` (relative to that point) with `size`.
static func place(c: Control, anchor: Vector2, pos: Vector2, size: Vector2) -> Control:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y
	return c


static func dim_layer(alpha: float = 0.6) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(BG, alpha)
	full_rect(r)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func health_color(ratio: float) -> Color:
	if ratio > 0.6:
		return GOOD
	if ratio > 0.3:
		return ACCENT
	return DANGER
