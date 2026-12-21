class_name GameArt
extends RefCounted
## Conor's painted art (D-035): full-body poses, portraits, ability icons and
## the UI kit (logo, currency, chests, frames). One place that knows the paths,
## caches the textures and falls back to the old token art if a file is missing.
##   assets/poses/<id>.png       full-body character art (character select, results)
##   assets/portraits/<id>.png   head-and-shoulders crop of the pose (tiles, cards)
##   assets/abilities/<id>.png   round ability icon (ability button, select, HUD)
##   assets/ui/<name>.png        logo, coin, gem, star, trophy, lock, drop_closed,
##                               drop_open, button, panel, frame_blue/purple/gold
## tools/art/ has the scripts that cut these from Conor's uploads.

static var _cache: Dictionary = {}


static func _load(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


static func pose(id: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/poses/%s.png" % id)
	return tex if tex != null else CharacterRoster.texture(id)


static func portrait(id: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/portraits/%s.png" % id)
	return tex if tex != null else CharacterRoster.texture(id)


static func ability_icon(id: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/abilities/%s.png" % id)
	return tex if tex != null else CharacterRoster.texture(id)


## UI art by name ("coin", "gem", "logo", ...). Null if missing.
static func ui(name: String) -> Texture2D:
	var tex: Texture2D = _load("res://assets/ui/%s.png" % name)
	if tex == null:
		tex = _load("res://assets/ui/%s.jpg" % name)
	return tex


## The painted frame for an avatar border cosmetic, or null for the plain one.
## Cold/steel borders use the blue frame, neon and magic ones the purple
## crystal frame, and fire, gold, mastery and achievement ones the gold frame.
static func frame_for_border(border_id: String) -> Texture2D:
	if border_id == "" or border_id == "border_none":
		return null
	for key: String in ["steel", "ice", "wall", "blue", "frost"]:
		if key in border_id:
			return ui("frame_blue")
	for key: String in ["neon", "void", "purple", "collector", "magic"]:
		if key in border_id:
			return ui("frame_purple")
	return ui("frame_gold")


## A TextureRect that keeps aspect and ignores input; the usual way to show art.
static func rect(tex: Texture2D, min_size: Vector2 = Vector2.ZERO) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = min_size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The painted orange button as a stylebox (stretches in the middle).
static func button_box(pressed: bool = false) -> StyleBox:
	var tex: Texture2D = ui("button")
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 44.0
	sb.texture_margin_right = 44.0
	sb.texture_margin_top = 38.0
	sb.texture_margin_bottom = 48.0
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 14 if not pressed else 22
	sb.content_margin_bottom = 26 if not pressed else 18
	if pressed:
		sb.modulate_color = Color(0.85, 0.85, 0.85)
	return sb


## The painted dark panel as a stylebox (metal rim, stretches in the middle).
static func panel_box(tint: Color = Color.WHITE) -> StyleBox:
	var tex: Texture2D = ui("panel")
	if tex == null:
		return UiKit.panel_box()
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_texture_margin_all(26.0)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 34
	sb.content_margin_bottom = 34
	sb.modulate_color = tint
	return sb


## The painted orange button art for the call to action.
static func style_button(b: Button) -> void:
	var normal: StyleBox = button_box()
	if normal == null:
		return
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", button_box(true))
	b.add_theme_stylebox_override("hover_pressed", button_box(true))
	var off: StyleBox = button_box()
	(off as StyleBoxTexture).modulate_color = Color(0.45, 0.45, 0.5, 0.9)
	b.add_theme_stylebox_override("disabled", off)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, Color("2a1300"))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.8))
	b.add_theme_color_override("font_outline_color", Color(1, 0.9, 0.6, 0.6))
	b.add_theme_constant_override("outline_size", 4)
