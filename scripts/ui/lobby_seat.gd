class_name LobbySeat
extends Control
## One player's place in the match lobby (D-086): a slanted banner in their
## hero's colour, the whole hero standing in it, and a plate with the player's
## avatar, border, name and title. Free seats pulse while the game looks for
## someone. Heroes are never cut off at the sides or the top: they may stand a
## little out of the banner. In the small banners (5 or more players) the plate
## hides their legs.

enum Status { NONE, CHOOSING, LOCKED }

const LEAN: float = 26.0
const RAYS: int = 9

## {"name", "character" ("" = none yet), "look", "you", "host", "bot", "status"}; empty = free seat.
var who: Dictionary = {}
var empty_text: String = "SEARCHING"
## Says who is locked in and who is still choosing.
var show_status: bool = true
## Where MatchLobby wants this seat; it glides there.
var target: Rect2

## The player was tapped; only for people who can be reported.
signal tapped(info: Dictionary)

var _t: float = 0.0
var _pop: float = 0.0  # 1 -> 0 after someone sits down or locks in
var _in: float = 1.0  # 0 -> 1 while a new hero steps in
var _placed: bool = false
static var _glow: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _glow == null:
		_glow = HeroStage._radial_texture()


func set_player(info: Dictionary) -> void:
	if info == who:
		return
	var joined: bool = not info.is_empty() and str(info.get("name", "")) != str(who.get("name", ""))
	var locked: bool = info.get("status", 0) == Status.LOCKED and who.get("status", 0) != Status.LOCKED
	if str(info.get("character", "")) != str(who.get("character", "")):
		_in = 1.0 if GameSettings.reduced_motion else 0.0
	who = info
	mouse_filter = Control.MOUSE_FILTER_STOP if _can_open() else Control.MOUSE_FILTER_IGNORE
	if locked:
		_pop = 1.0
		Sound.play("lock_in", 0.9 if info.get("you", false) else 0.5)
	elif joined:
		_pop = 0.6
		Sound.play("ui_confirm", 0.8)


func _can_open() -> bool:
	return not who.get("you", false) and PlayerLook.tag_of(who.get("look", {})) != ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.is_pressed() and _can_open():
		tapped.emit(who)


func place(rect: Rect2) -> void:
	target = rect
	if not _placed or GameSettings.reduced_motion:
		_placed = true
		position = rect.position
		size = rect.size


func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 2.2)
	_in = minf(1.0, _in + delta * 3.5)
	var k: float = 1.0 - exp(-10.0 * delta)
	position = position.lerp(target.position, k)
	size = size.lerp(target.size, k)
	queue_redraw()


## Small banners show the hero from the knees up.
func _is_small() -> bool:
	return size.y < 420.0


func _plate_height() -> float:
	return clampf(size.y * 0.19, 84.0, 124.0)


func _banner(grow: float = 0.0) -> PackedVector2Array:
	return PackedVector2Array([Vector2(LEAN - grow, -grow), Vector2(size.x + grow, -grow),
		Vector2(size.x - LEAN + grow, size.y + grow), Vector2(-grow, size.y + grow)])


func _outline(points: PackedVector2Array, color: Color, width: float) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	closed.append(points[1])
	draw_polyline(closed, color, width, true)


func _draw() -> void:
	var k: float = 1.0 + 0.05 * sin(_pop * PI)
	draw_set_transform(size / 2.0 * (1.0 - k), 0.0, Vector2.ONE * k)
	if who.is_empty():
		_draw_free()
		return
	var id: String = str(who.get("character", ""))
	var you: bool = who.get("you", false)
	var status: int = who.get("status", Status.NONE)
	var accent: Color = CharacterRoster.accent(id) if id != "" else UiKit.ACCENT_2.darkened(0.2)
	var edge: Color = UiKit.ACCENT if you else accent.lightened(0.15)
	_draw_banner(accent, status)
	for ring: Array in [[16.0, 0.10], [10.0, 0.16]]:
		_outline(_banner(4.0), Color(edge, float(ring[1]) * (1.6 if status == Status.LOCKED or you else 1.0)), ring[0])
	_outline(_banner(), edge if status != Status.CHOOSING or you else Color(edge, 0.55), 6.0 if you else 4.0)
	var foot: float = size.y - _plate_height()
	if id != "":
		_draw_hero(id, foot, status == Status.CHOOSING and not you)
	else:
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)
		_center_text("?", foot * 0.5 + foot * 0.17, int(foot * 0.46), Color(1, 1, 1, 0.16 + 0.16 * pulse))
	_draw_plate(foot, you)
	_draw_hero_name(id, foot, accent)
	_draw_tags(status, you)
	if _pop > 0.0:
		draw_colored_polygon(_banner(), Color(1, 1, 1, 0.55 * _pop))


func _draw_free() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.0 - position.x * 0.004)
	draw_colored_polygon(_banner(), Color(UiKit.BG, 0.72))
	_outline(_banner(), Color(UiKit.ACCENT_2, 0.25 + 0.4 * pulse), 3.0)
	_center_text("?", size.y * 0.5 + minf(size.y * 0.1, 50.0), int(minf(size.y * 0.42, 220.0)), Color(1, 1, 1, 0.1 + 0.16 * pulse))
	_center_text(empty_text, size.y - 30.0, 26, Color(UiKit.TEXT, 0.55 + 0.4 * pulse))


func _center_text(text: String, y: float, fs: int, color: Color) -> void:
	draw_string(UiKit.font(), Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, color)


## The hero's colour from top to bottom, light turning behind them.
func _draw_banner(accent: Color, status: int) -> void:
	var shape: PackedVector2Array = _banner()
	var bright: float = 0.0 if status == Status.CHOOSING else 0.12
	var top: Color = accent.darkened(0.62 - bright)
	var low: Color = Color("0b0f17").lerp(accent, 0.1 + bright)
	draw_polygon(shape, PackedColorArray([Color(top, 0.96), Color(top, 0.96), Color(low, 0.96), Color(low, 0.96)]))
	var mid := Vector2(size.x * 0.5, size.y * 0.42)
	if not _is_small():
		for i: int in RAYS:
			var a: float = _t * 0.1 + TAU * i / RAYS
			var far: float = size.length()
			var ray := PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.12) * far, mid + Vector2.from_angle(a + 0.12) * far])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(ray, shape):
				draw_colored_polygon(part, Color(accent.lightened(0.3), 0.10 + bright * 0.5))
	var r: float = minf(size.x, size.y) * 0.5
	draw_texture_rect(_glow, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(accent.lightened(0.2), 0.45 + bright * 2.0))


func _draw_hero(id: String, foot: float, dimmed: bool) -> void:
	var tex: Texture2D = GameArt.pose(id, PlayerLook.skin_for(who.get("look", {}), id))
	var full: Vector2 = tex.get_size()
	var small: bool = _is_small()
	# The share of the picture that shows above the plate
	var shown: float = 0.62 if small else 1.0
	var h: float = foot * (1.07 if small else 1.03) / shown
	h = minf(h, size.x * (0.86 if small else 1.04) * full.y / full.x)
	shown = minf(1.0, foot * 1.07 / h) if small else 1.0
	h *= 1.0 + HeroStage.BREATH * sin(_t * 1.7 + position.x)
	var w: float = full.x * h / full.y
	var spare: float = maxf(0.0, (size.x - w) / 2.0)
	var middle: float = size.x * (0.64 if small else 0.5)
	var x: float = middle - w / 2.0 + clampf((0.5 - CharacterRoster.pose_anchor(id).x) * w, -spare, spare)
	if small:
		x = minf(x, size.x + 6.0 - w)
	x += (1.0 - HeroStage._ease_out(_in)) * size.x * 0.25
	if not small:
		draw_set_transform(Vector2(size.x * 0.5, foot - 4.0), 0.0, Vector2(1.0, 0.2))
		draw_circle(Vector2.ZERO, minf(size.x * 0.4, h * 0.36), Color(0, 0, 0, 0.45))
		draw_set_transform(Vector2.ZERO)
	var tint: Color = Color(0.42, 0.46, 0.56, 0.95) if dimmed else Color.WHITE
	tint.a *= clampf(_in * 2.0, 0.0, 1.0)
	draw_texture_rect_region(tex, Rect2(x, foot + 2.0 - h * shown, w, h * shown), Rect2(0, 0, full.x, full.y * shown), tint)


## Avatar in its border, name and title: who is playing, whatever hero they take.
func _draw_plate(foot: float, you: bool) -> void:
	var lean: float = LEAN * (size.y - foot) / size.y
	draw_colored_polygon(PackedVector2Array([Vector2(lean, foot), Vector2(size.x - LEAN + lean, foot),
		Vector2(size.x - LEAN, size.y), Vector2(0, size.y)]), Color(0.03, 0.04, 0.07, 0.94))
	draw_line(Vector2(lean, foot), Vector2(size.x - LEAN + lean, foot), Color(UiKit.ACCENT if you else Color.WHITE, 0.55), 3.0, true)
	var tall: float = size.y - foot
	var side: float = tall * 1.18
	var box := Rect2(16.0, size.y - side - 2.0, side, side)
	var bot: bool = who.get("bot", false)
	if bot:
		draw_texture_rect(GameArt.ui("coach"), box.grow(-side * 0.17), false)
		draw_texture_rect(GameArt.frame_for_border(PlayerLook.NO_BORDER), box, false, Color(0.75, 0.8, 0.9))
	else:
		GameArt.draw_avatar(self, who.get("look", {}), box)
	var look: Dictionary = who.get("look", {})
	var left: float = box.end.x + 6.0
	var room: float = size.x - LEAN - 6.0 - left
	var title: String = "COMPUTER" if bot else PlayerLook.title_of(look)
	var title_color: Color = UiKit.TEXT_DIM if bot else PlayerProgress.title_color(String(look.get("title", "")))
	var player_name: String = str(who.get("name", ""))
	var name_size: int = UiKit.fit_size(player_name, int(tall * 0.38), room, 16)
	var title_size: int = UiKit.fit_size(title, int(tall * 0.27), room, 14)
	var y: float = foot + tall * (0.46 if title != "" else 0.63)
	draw_string(UiKit.font(), Vector2(left, y), player_name, HORIZONTAL_ALIGNMENT_LEFT, room, name_size, UiKit.ACCENT if you else UiKit.TEXT)
	draw_string(UiKit.font(), Vector2(left, foot + tall * 0.82), title, HORIZONTAL_ALIGNMENT_LEFT, room, title_size, title_color)


func _draw_hero_name(id: String, foot: float, accent: Color) -> void:
	if id == "":
		return
	var hero: String = CharacterRoster.display_name(id)
	var fs: int = UiKit.fit_size(hero, 40 if _is_small() else int(clampf(size.x * 0.16, 56.0, 100.0)), size.x * (0.5 if _is_small() else 0.86))
	var at := Vector2(LEAN + 8.0, 92.0) if _is_small() else Vector2(0, foot - 20.0)
	var how: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if _is_small() else HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(UiKit.font(), at + Vector2(0, 4), hero, how, size.x, fs, 18, Color(0, 0, 0, 0.8))
	draw_string(UiKit.font(), at, hero, how, size.x, fs, accent.lightened(0.5))


func _draw_tags(status: int, you: bool) -> void:
	var x: float = LEAN + 10.0
	if you:
		x = _tag("YOU", x, UiKit.ACCENT, UiKit.BG)
	if who.get("host", false):
		x = _tag("HOST", x, UiKit.ACCENT_2, UiKit.BG)
	if not show_status:
		return
	# In small banners it goes under the hero's name, clear of the hero
	x = LEAN + 4.0 if _is_small() else -1.0
	var y: float = 108.0 if _is_small() else 12.0
	if status == Status.LOCKED:
		_tag("LOCKED IN", x, UiKit.GOOD, UiKit.BG, y)
	elif status == Status.CHOOSING and not you:
		_tag("CHOOSING" + ".".repeat(1 + int(_t * 2.5) % 3), x, Color(0, 0, 0, 0.65), UiKit.TEXT, y)


## A small pill; from the right edge if `x` is negative. Returns
## where the next one goes.
func _tag(text: String, x: float, color: Color, text_color: Color, y: float = 12.0) -> float:
	var steady: String = "CHOOSING..." if text.begins_with("CHOOSING") else text  # so the pill doesn't wobble
	var w: float = UiKit.font().get_string_size(steady, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 26.0
	var box := Rect2(x if x >= 0.0 else size.x - w - 14.0, y, w, 36.0)
	draw_style_box(UiKit.box(color, 12, Color.TRANSPARENT, 0), box)
	draw_string(UiKit.font(), box.position + Vector2(13, 26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, text_color)
	return box.end.x + 8.0
