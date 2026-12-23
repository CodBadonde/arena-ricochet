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

## Gap kept between menus and the screen edge (rounded corners, camera hole,
## thumbs): left/right and top/bottom (D-040).
const SAFE_X: int = 104
const SAFE_Y: int = 44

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

	# Chunky arcade buttons: a darker "lip" under each one that flattens when pressed
	t.set_stylebox("normal", "Button", _button_box(PANEL_LIGHT, PANEL_LIGHT.darkened(0.45), Color(1, 1, 1, 0.08)))
	t.set_stylebox("hover", "Button", _button_box(PANEL_LIGHT.lightened(0.06), PANEL_LIGHT.darkened(0.45), Color(ACCENT, 0.7)))
	t.set_stylebox("pressed", "Button", _button_box(ACCENT, ACCENT.darkened(0.45), Color(1, 1, 1, 0.5), true))
	t.set_stylebox("hover_pressed", "Button", _button_box(ACCENT, ACCENT.darkened(0.45), Color(1, 1, 1, 0.5), true))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _box(PANEL, 18, PANEL_LIGHT, 2))
	# Conor's painted buttons (D-039): dark glass for normal, orange when
	# pressed or toggled on. Falls back to the flat boxes above if missing.
	var dark: StyleBox = GameArt.art_button_box("button_dark")
	if dark != null:
		t.set_stylebox("normal", "Button", dark)
		var hover: StyleBoxTexture = GameArt.art_button_box("button_dark") as StyleBoxTexture
		hover.modulate_color = Color(1.12, 1.12, 1.18)
		t.set_stylebox("hover", "Button", hover)
		var off: StyleBoxTexture = GameArt.art_button_box("button_dark") as StyleBoxTexture
		off.modulate_color = Color(0.6, 0.6, 0.65, 0.85)
		t.set_stylebox("disabled", "Button", off)
	var on: StyleBox = GameArt.art_button_box("button", true)
	if on != null:
		(on as StyleBoxTexture).modulate_color = Color.WHITE
		t.set_stylebox("pressed", "Button", on)
		t.set_stylebox("hover_pressed", "Button", on)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_hover_pressed_color", "Button", BG)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)
	t.set_font_size("font_size", "Button", 38)

	# On/off switches (settings): plain row, big pill switch on the right
	var row_box := StyleBoxEmpty.new()
	row_box.content_margin_left = 0
	row_box.content_margin_right = 0
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(state, "CheckButton", row_box)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(key, "CheckButton", TEXT)
	t.set_font_size("font_size", "CheckButton", 30)
	t.set_icon("checked", "CheckButton", _switch_texture(true))
	t.set_icon("unchecked", "CheckButton", _switch_texture(false))

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 0)

	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())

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


## Glassy dark panel with a soft drop shadow and a faint top highlight.
static func panel_box(tint: Color = PANEL_LIGHT, alpha: float = 0.94) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _box(Color(PANEL, alpha), 28, Color(tint, 0.9), 3)
	sb.border_width_top = 4
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 10)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	return sb


static func _button_box(fill: Color, lip: Color, rim: Color, pressed: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _box(fill, 20, rim, 2)
	# The darker "lip" under the button is a hard shadow offset downwards
	sb.shadow_color = lip
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 3 if pressed else 8)
	sb.content_margin_top = 18 if pressed else 12
	sb.content_margin_bottom = 10 if pressed else 18
	return sb


## The largest font size up to `from` at which `text` fits in `width`.
static func fit_size(text: String, from: int, width: float, smallest: int = 14) -> int:
	var fs: int = from
	while fs > smallest and font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	return fs


## Rounded flat box with a border (shared helper for custom styles).
static func box(color: Color, radius: int, border: Color, border_w: int) -> StyleBoxFlat:
	return _box(color, radius, border, border_w)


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


static func _switch_texture(on: bool) -> Texture2D:
	var w: int = 104
	var h: int = 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r: float = h / 2.0
	var track: Color = ACCENT_2 if on else PANEL_LIGHT.lightened(0.1)
	var knob_x: float = w - r if on else r
	for y: int in h:
		for x: int in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var cx: float = clampf(px.x, r, w - r)
			var d_track: float = px.distance_to(Vector2(cx, r))
			var col := Color.TRANSPARENT
			var a_track: float = clampf(r - d_track, 0.0, 1.0)
			if a_track > 0.0:
				col = Color(track, a_track)
			var d_knob: float = px.distance_to(Vector2(knob_x, r))
			var a_knob: float = clampf(r - 5.0 - d_knob, 0.0, 1.0)
			if a_knob > 0.0:
				col = col.blend(Color(Color.WHITE, a_knob))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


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


## The main call to action on a screen: filled with `color`, dark text.
static func primary_button(text: String, callback: Callable, min_width: float = 420.0, color: Color = ACCENT) -> Button:
	var b: Button = button(text, callback, min_width)
	b.custom_minimum_size.y = 112
	b.add_theme_font_size_override("font_size", 46)
	var normal: StyleBoxFlat = _button_box(color, color.darkened(0.5), Color(1, 1, 1, 0.55))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", _button_box(color.lightened(0.1), color.darkened(0.5), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _button_box(color.darkened(0.1), color.darkened(0.5), Color.WHITE, true))
	b.add_theme_stylebox_override("hover_pressed", _button_box(color.darkened(0.1), color.darkened(0.5), Color.WHITE, true))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, BG)
	if color == ACCENT:
		GameArt.style_button(b)  # Conor's painted button (D-035)
	elif color == GOOD:
		_green_art(b)  # Conor's painted green button (D-039)
	b.set_meta("sfx", "ui_confirm")
	return b


static func _green_art(b: Button) -> void:
	var normal: StyleBox = GameArt.art_button_box("button_green", false, 1.0)
	if normal == null:
		return
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", GameArt.art_button_box("button_green", true, 1.0))
	b.add_theme_stylebox_override("hover_pressed", GameArt.art_button_box("button_green", true, 1.0))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, Color("0d2a00"))
	b.add_theme_color_override("font_outline_color", Color(0.8, 1, 0.6, 0.55))
	b.add_theme_constant_override("outline_size", 4)


## Sets which sound a button makes ("ui_click" by default, "" for none).
static func with_sound(b: Button, sfx_name: String) -> Button:
	b.set_meta("sfx", sfx_name)
	return b


## Press feedback for every button in the app (main.gd hooks this up for each
## new Button): squash on touch, spring back on release, click sound and a
## light vibration tick.
static func add_press_feedback(b: BaseButton) -> void:
	if b.has_meta("_feedback"):
		return
	b.set_meta("_feedback", true)
	var spring_back := func() -> void:
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size / 2.0
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		Haptics.tick()
		# A press that turns into a scroll never gets a button_up
		var list: ScrollContainer = TouchScroll.list_of(b)
		if list != null and not list.scroll_started.is_connected(spring_back):
			list.scroll_started.connect(spring_back, CONNECT_ONE_SHOT))
	b.button_up.connect(spring_back)
	b.pressed.connect(func() -> void:
		var sfx: String = b.get_meta("sfx", "ui_select" if b.toggle_mode else "ui_click")
		if sfx != "":
			Sound.play(sfx))


## Slides and fades `c` in from `offset` after `delay` (screen entrance animation).
static func animate_in(c: CanvasItem, delay: float, offset: Vector2 = Vector2(0, 40), time: float = 0.45) -> Tween:
	if GameSettings.reduced_motion:
		offset = Vector2.ZERO
	c.modulate.a = 0.0
	var tw: Tween = c.create_tween()
	tw.tween_interval(delay)
	if c is Control:
		var ctl: Control = c as Control
		tw.tween_callback(func() -> void:
			ctl.pivot_offset = ctl.size / 2.0
			ctl.position += offset)
		tw.tween_property(ctl, "position", -offset, time).as_relative().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(ctl, "modulate:a", 1.0, time * 0.6)
	else:
		tw.tween_property(c, "modulate:a", 1.0, time)
	return tw


## A vertical gradient as a texture (for backdrops and vignettes).
static func gradient_texture(colors: Array[Color], offsets: Array[float], horizontal: bool = false) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 256
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 0) if horizontal else Vector2(0, 1)
	return tex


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


## The same hue, lifted until it can be read as text on a dark panel.
static func readable(color: Color) -> Color:
	var out: Color = color
	while out.get_luminance() < 0.6:
		out = out.lerp(Color.WHITE, 0.12)
	return out


static func health_color(ratio: float) -> Color:
	if ratio > 0.6:
		return GOOD
	if ratio > 0.3:
		return ACCENT
	return DANGER


# --- Economy widgets -------------------------------------------------------------

const COIN: Color = Color("ffc23d")
const GEM: Color = Color("4fe3ff")

static var _coin_tex: Texture2D
static var _gem_tex: Texture2D


## Small round gold coin icon.
static func coin_texture() -> Texture2D:
	if _coin_tex == null:
		_coin_tex = GameArt.ui("coin")
	if _coin_tex == null:
		_coin_tex = _circle_texture(44, COIN, COIN.darkened(0.45))
	return _coin_tex


## Small cyan diamond icon.
static func gem_texture() -> Texture2D:
	if _gem_tex == null:
		_gem_tex = GameArt.ui("gem")
	if _gem_tex == null:
		var s: int = 44
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		var c: float = (s - 1) / 2.0
		for y: int in s:
			for x: int in s:
				var d: float = absf(x - c) + absf(y - c) * 1.2
				var col := Color.TRANSPARENT
				if d <= c - 4.0:
					col = GEM.lightened(0.25) if y < c else GEM
				elif d <= c:
					col = GEM.darkened(0.5)
				img.set_pixel(x, y, col)
		_gem_tex = ImageTexture.create_from_image(img)
	return _gem_tex


## Icon + amount, e.g. a coin and "3,000".
static func currency(amount: int, gems: bool = false, size: int = 30, color: Color = TEXT) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := TextureRect.new()
	icon.texture = gem_texture() if gems else coin_texture()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(size, size) * 1.3
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var l := label(thousands(amount), size, color, 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


## 12345 -> "12,345"
static func thousands(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## A thin horizontal progress bar (0..1).
static func progress_bar(ratio: float, color: Color, height: float = 14.0) -> Control:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = clampf(ratio, 0.0, 1.0)
	bar.custom_minimum_size = Vector2(0, height)
	bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.45), int(height / 2.0), Color.TRANSPARENT, 0, int(height)))
	bar.add_theme_stylebox_override("fill", _box(color, int(height / 2.0), Color.TRANSPARENT, 0, int(height)))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


## Tab buttons in a row; calls on_pick(index). Returns the buttons.
static func tabs(names: Array, on_pick: Callable, min_width: float = 260.0) -> Array[Button]:
	var group := ButtonGroup.new()
	var out: Array[Button] = []
	for i: int in names.size():
		var b := Button.new()
		b.text = names[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(min_width, 80)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(on_pick.bind(i))
		out.append(b)
	return out


## A card in Conor's painted metal frame (D-040), lightly washed with `tint`.
static func framed_box(tint: Color = Color.WHITE, scale: float = 0.55, wash: float = 0.4) -> StyleBox:
	var sb: StyleBoxTexture = GameArt.slice("panel", Vector4(26, 26, 26, 26), scale)
	if sb == null:
		return panel_box(tint)
	# Tinted over white so the navy stays dark and only the frame takes the colour
	sb.modulate_color = Color.WHITE.lerp(tint, wash) * 1.25
	sb.modulate_color.a = 0.97
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	return sb


static func framed_card(tint: Color = Color.WHITE) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", framed_box(tint))
	return card


## The margins every full-screen menu uses.
static func safe_margin() -> MarginContainer:
	var margin := MarginContainer.new()
	full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, SAFE_X)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SAFE_Y)
	return margin


## The standard screen header: BACK, the wallet on the right, and a title in the
## middle of the screen whatever the width of the two sides.
static func screen_header(title_text: String, on_back: Callable, short_wallet: bool = false) -> Control:
	var header := MarginContainer.new()  # lays its children over each other
	var title := label(title_text, 58, ACCENT, 14)
	title.name = "Title"
	title.add_theme_color_override("font_outline_color", Color("2a1300"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var sides := HBoxContainer.new()
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sides.add_child(with_sound(button("BACK", on_back, 200), "ui_back"))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sides.add_child(gap)
	sides.add_child(WalletBar.new(short_wallet))
	header.add_child(sides)
	return header
