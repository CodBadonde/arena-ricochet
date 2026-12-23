class_name UnlockGuide
extends Control
## "UNLOCK NEW HEROES" (D-082): the three ways to win a hero on the left, an
## arrow, and a fan of real hero cards from Common to Legendary on the right.
## Part of the guided tour, and behind the "?" on HEROES.

signal closed

## One of each rarity, worst to best, so the fan climbs to a Legendary.
const FAN: Array[String] = ["champ", "volt", "disco", "draco"]
const CARD := Vector2(270, 338)
const GUARD: float = 0.4

var _shown_at: float = 0.0


func _enter_tree() -> void:
	add_to_group("popup")


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shown_at = Time.get_ticks_msec() / 1000.0
	var back := Backdrop.new()
	UiKit.full_rect(back)
	add_child(back)
	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 22)
	margin.add_child(col)

	var title := UiKit.label("UNLOCK NEW HEROES", 104, UiKit.ACCENT, 24)
	title.add_theme_color_override("font_outline_color", Color("2a1300"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 34)
	col.add_child(row)
	var ways := VBoxContainer.new()
	ways.alignment = BoxContainer.ALIGNMENT_CENTER
	ways.add_theme_constant_override("separation", 16)
	row.add_child(ways)
	var delay: float = 0.15
	for way: Array in [
			["star", "LEVEL UP", "%d heroes are free on the level road" % EconomyCatalog.ROAD.size(), UiKit.ACCENT_2],
			["coin", "SAVE COINS", "Buy the one you want in the shop", UiKit.COIN],
			["trophy", "PLAY THE SEASON", "Pick a hero at tier %d" % pick_tier(), Color("c98bff")]]:
		var card: Control = _way(way[0], way[1], way[2], way[3])
		ways.add_child(card)
		UiKit.animate_in(card, delay, Vector2(-120, 0), 0.4)
		delay += 0.12
	var arrow := Arrow.new()
	arrow.custom_minimum_size = Vector2(150, 150)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(arrow)
	UiKit.animate_in(arrow, 0.5, Vector2(-60, 0), 0.3)
	row.add_child(_fan())

	var note := UiKit.label("Rarity is about looks and how hard they are to get. Every hero can win!", 32, UiKit.TEXT, 8)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	var go: Button = UiKit.primary_button("LET'S GO!", handle_back, 520, UiKit.GOOD)
	go.name = "LetsGo"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(go)
	UiKit.animate_in(title, 0.0, Vector2(0, -80), 0.4)
	UiKit.animate_in(go, 1.0, Vector2(0, 60), 0.35)
	Sound.play("reward", 0.8)


static func pick_tier() -> int:
	for tier: int in SeasonCatalog.PASS_FREE:
		if SeasonCatalog.PASS_FREE[tier]["kind"] == "pick":
			return tier
	return 0


func _way(art: String, heading: String, text: String, color: Color) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(700, 148)
	var skin: LobbyBox = LobbyBox.make(Color(color.darkened(0.55), 0.96), Color(color.darkened(0.82), 0.96), color, Vector2(22, 22), Vector2(22, 10))
	skin.glow = Color(color, 0.18)
	card.add_theme_stylebox_override("panel", skin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	card.add_child(row)
	var picture := Pile.new(GameArt.ui(art), 3 if art == "coin" else 1)
	picture.custom_minimum_size = Vector2(136, 120)
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(UiKit.label(heading, 44, color.lightened(0.35), 9))
	words.add_child(UiKit.label(text, 27, UiKit.TEXT, 6))
	return card


## Hero cards spread like a hand of cards; the best one lies on top.
func _fan() -> Control:
	var fan := Control.new()
	fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fan.custom_minimum_size = Vector2(880, 490)
	var middle: float = (FAN.size() - 1) / 2.0
	for i: int in FAN.size():
		var card: Control = _hero_card(FAN[i])
		var off: float = i - middle
		card.pivot_offset = Vector2(CARD.x / 2.0, CARD.y * 1.6)
		card.position = Vector2(440.0 + off * 168.0 - CARD.x / 2.0, 46.0 + off * off * 6.0)
		fan.add_child(card)
		var angle: float = off * 0.11
		if GameSettings.reduced_motion:
			card.rotation = angle
			continue
		# Dealt from the arrow, one after the other
		var home: Vector2 = card.position
		card.modulate.a = 0.0
		card.position = home + Vector2(-260, 40)
		card.rotation = -0.5
		var tw: Tween = card.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var wait: float = 0.6 + i * 0.13
		tw.tween_property(card, "modulate:a", 1.0, 0.12).set_delay(wait)
		tw.tween_property(card, "position", home, 0.42).set_delay(wait)
		tw.tween_property(card, "rotation", angle, 0.42).set_delay(wait)
		tw.tween_callback(Sound.play.bind("ui_select", 0.5)).set_delay(wait)
	return fan


func _hero_card(id: String) -> Control:
	var rarity: String = EconomyCatalog.rarity(id)
	var color: Color = EconomyCatalog.RARITY_COLORS[rarity]
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = CARD
	var back := Panel.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = UiKit.box(color.darkened(0.45), 24, color, 0)
	box.set_expand_margin_all(-10)
	box.shadow_color = Color(color, 0.45)
	box.shadow_size = 34
	back.add_theme_stylebox_override("panel", box)
	card.add_child(UiKit.full_rect(back))
	var art: TextureRect = GameArt.rect(GameArt.portrait(id))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	UiKit.full_rect(art)
	art.offset_left = 20
	art.offset_right = -20
	art.offset_top = 20
	art.offset_bottom = -66
	card.add_child(art)
	var frame: TextureRect = GameArt.rect(GameArt.card_frame(rarity))
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	card.add_child(UiKit.full_rect(frame))
	var name_label := UiKit.label(CharacterRoster.display_name(id), 34, Color.WHITE, 9)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.place(name_label, Vector2(0, 1), Vector2(0, -68), Vector2(CARD.x, 42))
	card.add_child(name_label)
	var tag := UiKit.label(rarity, 28, color.lightened(0.25), 8)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(tag, Vector2(0, 0), Vector2(0, -38), Vector2(CARD.x, 36))
	card.add_child(tag)
	return card


func handle_back() -> void:
	if is_queued_for_deletion() or Time.get_ticks_msec() / 1000.0 - _shown_at < GUARD:
		return
	closed.emit()
	queue_free()


## Deep blue with a warm light behind the cards, slow rays and faint stones.
class Backdrop extends Control:
	const TOP := Color("1d3f8f")
	const LOW := Color("0a1230")
	var _a: float = 0.0
	var _soft: Texture2D = HeroStage._radial_texture()

	func _process(delta: float) -> void:
		if not GameSettings.reduced_motion:
			_a += delta
			queue_redraw()

	func _draw() -> void:
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([TOP, TOP, LOW, LOW]))
		# Curling stones, faint, drifting down in a slanted grid
		var gap: float = 170.0
		var drift: float = fmod(_a * 14.0, gap)
		var y: float = -gap + drift
		while y < size.y + gap:
			var x: float = -gap + (y - drift) * 0.35
			while x < size.x + gap:
				draw_arc(Vector2(x, y), 38.0, 0.0, TAU, 32, Color(1, 1, 1, 0.045), 9.0, true)
				draw_circle(Vector2(x, y), 14.0, Color(1, 1, 1, 0.04), true, -1.0, true)
				x += gap
			y += gap
		var c := size * Vector2(0.68, 0.5)
		for i: int in 14:
			var a0: float = _a * 0.12 + TAU * i / 14.0
			var a1: float = a0 + TAU / 14.0 * 0.45
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0) * 1100.0, c + Vector2.from_angle(a1) * 1100.0]),
				PackedColorArray([Color(1, 0.85, 0.45, 0.16), Color(1, 0.85, 0.45, 0.0), Color(1, 0.85, 0.45, 0.0)]))
		draw_texture_rect(_soft, Rect2(c - Vector2(720, 520), Vector2(1440, 1040)), false, Color(1.0, 0.75, 0.3, 0.3))


## One big picture, or a few overlapping ones.
class Pile extends Control:
	var _tex: Texture2D
	var _count: int

	func _init(tex: Texture2D, count: int) -> void:
		_tex = tex
		_count = count
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		if _count == 1:
			_one(size / 2.0, minf(size.x, size.y))
			return
		for at: Vector2 in [Vector2(0.27, 0.66), Vector2(0.73, 0.66), Vector2(0.5, 0.36)]:
			_one(at * size, size.y * 0.62)

	func _one(at: Vector2, height: float) -> void:
		var full: Vector2 = _tex.get_size() * height / _tex.get_height()
		draw_texture_rect(_tex, Rect2(at - full / 2.0, full), false)


class Arrow extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if not GameSettings.reduced_motion:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var x: float = 8.0 * sin(_t * 4.0)
		var m: float = size.y / 2.0
		var pts := PackedVector2Array([Vector2(8 + x, m - 26), Vector2(76 + x, m - 26), Vector2(76 + x, m - 64),
			Vector2(142 + x, m), Vector2(76 + x, m + 64), Vector2(76 + x, m + 26), Vector2(8 + x, m + 26)])
		var edge: PackedVector2Array = pts.duplicate()
		edge.append(pts[0])
		draw_polyline(edge, Color("2a1300"), 16.0, true)
		draw_colored_polygon(pts, UiKit.ACCENT)
