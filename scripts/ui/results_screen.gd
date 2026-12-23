class_name ResultsScreen
extends Control
## End-of-match screen: headline (with light rays on a win), podium of the top
## three, full standings with counting-up stats, match awards and next steps.
## Reads the finished SimWorld; never changes it.

signal choice_made(target: String)  # "rematch", "select" or "menu"

const MVP_INK := Color("2a1300")
const MVP_EDGE := Color(1.0, 0.93, 0.65, 0.7)

var world: SimWorld
var player: SimBody
## Body id -> avatar, border and title of the people in the match (PlayerLook).
var looks: Dictionary
## The arena already played the winner's fanfare.
var fanfare_played: bool = false
## A new player's first battle: one clear way on (D-082).
var first_battle: bool = false

var _t: float = 0.0
var _drop_button: Button
var _mvp: SimBody


func _init(p_world: SimWorld, p_player: SimBody, p_looks: Dictionary = {}, p_fanfare_played: bool = false) -> void:
	world = p_world
	player = p_player
	looks = p_looks
	fanfare_played = p_fanfare_played


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.84))

	var won: bool = world.winner == player
	var headline: String = "DRAW"
	var head_col: Color = UiKit.TEXT
	if won:
		headline = "VICTORY!"
		head_col = UiKit.ACCENT
	elif world.winner != null:
		headline = "%s WINS" % world.winner.display_name
		head_col = CharacterRoster.accent(world.winner.character_id)

	var ranked: Array[SimBody] = world.bodies.duplicate()
	ranked.sort_custom(func(a: SimBody, b: SimBody) -> bool:
		return (a.placement if a.placement > 0 else 99) < (b.placement if b.placement > 0 else 99))
	_mvp = _pick_mvp()

	# Layout (D-036, D-040, modelled on the big mobile PvP games): banner over a
	# lit podium on the left; your match on the right (summary and scoreboard
	# tabs, rewards, next steps). Two independent columns, so everything fits
	# the height of a phone.
	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 80)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 30)
	margin.add_child(body)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	body.add_child(left)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size.x = 760
	left.add_child(_banner(headline, head_col, won))
	left.add_child(stage)
	var rays := Rays.new()
	rays.color = Color(head_col, 0.14 if won else 0.06)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(rays, Vector2(0.5, 0.45), Vector2(-800, -800), Vector2(1600, 1600))
	stage.add_child(rays)
	var podium := Podium.new()
	podium.ranked = ranked
	podium.player = player
	podium.mvp = _mvp
	podium.looks = looks
	podium.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UiKit.full_rect(podium)
	stage.add_child(podium)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 860
	right.add_theme_constant_override("separation", 12)
	body.add_child(right)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 12)
	right.add_child(tab_row)
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", GameArt.panel_box())
	right.add_child(card)
	var summary: Control = _summary(ranked)
	var board: Control = _standings(ranked)
	card.add_child(summary)
	card.add_child(board)
	board.visible = false
	var tabs: Array[Button] = UiKit.tabs(["SUMMARY", "SCOREBOARD"], func(i: int) -> void:
		summary.visible = i == 0
		board.visible = i == 1, 250.0)
	for t: Button in tabs:
		t.custom_minimum_size.y = 64
		tab_row.add_child(t)
	tabs[0].button_pressed = true
	var report: Dictionary = PlayerProfile.last_report
	var rewards: Control = null
	if not report.is_empty() and report.get("character", "") == player.character_id:
		rewards = _rewards(report)
		right.add_child(rewards)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	if first_battle:
		if not won:
			buttons.add_child(UiKit.button("TRY AGAIN", func() -> void: choice_made.emit("rematch"), 300))
		var on: Button = UiKit.primary_button("CONTINUE", func() -> void: choice_made.emit("menu"), 460, UiKit.GOOD)
		on.name = "Continue"
		buttons.add_child(on)
	else:
		buttons.add_child(UiKit.primary_button("REMATCH", func() -> void: choice_made.emit("rematch"), 330))
		buttons.add_child(UiKit.button("HEROES", func() -> void: choice_made.emit("select"), 300))
		buttons.add_child(UiKit.with_sound(UiKit.button("MENU", func() -> void: choice_made.emit("menu"), 170), "ui_back"))
	for b: Button in buttons.get_children():
		b.custom_minimum_size.y = 104
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(buttons)

	if won and not GameSettings.reduced_motion:
		var confetti := Confetti.new()
		confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.full_rect(confetti)
		add_child(confetti)

	UiKit.animate_in(podium, 0.2, Vector2(0, 60), 0.5)
	UiKit.animate_in(tab_row, 0.3, Vector2(80, 0), 0.45)
	UiKit.animate_in(card, 0.35, Vector2(80, 0), 0.5)
	UiKit.animate_in(buttons, 0.8, Vector2(0, 60))
	if rewards != null:
		UiKit.animate_in(rewards, 1.1, Vector2(0, 50), 0.45)

	if rewards != null:  # after the banner and podium have landed
		get_tree().create_timer(2.2).timeout.connect(_show_waiting)
	Sound.duck(true, -14.0)
	if not fanfare_played:
		Sound.play("victory" if won else "defeat")
	if won:
		Haptics.pulse(120, 0.8)


## The headline on a slanted ribbon that slams in, with the placement below.
func _banner(headline: String, col: Color, won: bool) -> Control:
	var holder := VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", 0)
	var title_col: Color = col.lightened(0.3) if won else col.lightened(0.15)
	var ribbon: Control
	var banner_art: Texture2D = GameArt.results_art("banner_victory" if won else "banner_defeat")
	if banner_art != null:
		# Conor's winged gold (victory) or cracked iron (defeat) banner (D-039)
		var sign := Ribbon.new()
		sign.setup(banner_art, headline, Ribbon.BANNER, 78, title_col, Color(0, 0, 0, 0.9), 18)
		sign.custom_minimum_size = Vector2(760, 190)  # the art may reach a little further
		sign.art_width = 940.0
		ribbon = sign
	else:
		var flat := PanelContainer.new()
		var sb: StyleBoxFlat = UiKit.box(Color(col.darkened(0.6), 0.95), 10, col.lightened(0.2), 4)
		sb.skew = Vector2(0.22, 0.0)
		sb.content_margin_left = 90
		sb.content_margin_right = 90
		sb.content_margin_top = 0
		sb.content_margin_bottom = 4
		sb.shadow_color = Color(col, 0.45 if won else 0.2)
		sb.shadow_size = 28
		flat.add_theme_stylebox_override("panel", sb)
		var title := UiKit.label(headline, 88 if headline.length() <= 9 else 64, title_col, 18)
		title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		flat.add_child(title)
		ribbon = flat
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.add_child(ribbon)
	var sub_text: String = "PLACED #%d OF %d  •  %s" % [maxi(player.placement, 1), world.bodies.size(), _format_time(world.match_time)]
	if world.time_limit > 0.0 and world.time_left() <= 0.0:
		sub_text = "TIME UP: MOST FLOOR WINS  •  " + sub_text
	var sub := UiKit.label(sub_text, 26, UiKit.TEXT_DIM, 4)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(sub)
	ribbon.ready.connect(func() -> void:
		ribbon.pivot_offset = ribbon.size / 2.0
		ribbon.scale = Vector2(2.2, 2.2)
		ribbon.modulate.a = 0.0
		var tw: Tween = ribbon.create_tween().set_parallel(true)
		tw.tween_property(ribbon, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ribbon, "modulate:a", 1.0, 0.2), CONNECT_DEFERRED)
	UiKit.animate_in(sub, 0.3)
	return holder


## Most valuable player: damage, plus 30 a knockout, plus floor in Capture.
func _pick_mvp() -> SimBody:
	var best: SimBody = null
	var best_score: float = -1.0
	for b: SimBody in world.bodies:
		var score: float = _mvp_score(b)
		if score > best_score:
			best_score = score
			best = b
	return best


func _mvp_score(b: SimBody) -> float:
	var score: float = b.damage_dealt + 30.0 * b.eliminations
	if world.paint != null:
		score += world.coverage(b) * 300.0
	return score


## SUMMARY tab: your fighter and placement, your numbers as big tiles, the MVP
## and the match awards.
func _summary(ranked: Array[SimBody]) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var accent: Color = CharacterRoster.accent(player.character_id)

	var you := HBoxContainer.new()
	you.add_theme_constant_override("separation", 18)
	var medal := Medal.new()
	medal.place = maxi(player.placement, 1)
	medal.custom_minimum_size = Vector2(110, 110)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	you.add_child(medal)
	var portrait: TextureRect = GameArt.rect(GameArt.portrait(player.character_id, _skin(player)), Vector2(120, 120))
	you.add_child(portrait)
	var who := VBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", -4)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(UiKit.label("YOUR MATCH", 20, UiKit.TEXT_DIM))
	who.add_child(UiKit.label(CharacterRoster.display_name(player.character_id), 46, accent.lightened(0.3), 8))
	you.add_child(who)
	if _mvp == player:
		you.add_child(_mvp_tag())
	box.add_child(you)

	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 12)
	var stats: Array = [
		["DAMAGE", float(player.damage_dealt), "%d"],
		["HITS", float(player.hits_landed), "%d"],
		["KOs", float(player.eliminations), "%d"],
		["BIGGEST HIT", float(player.biggest_hit), "%d"],
	]
	if world.paint != null:
		stats.append(["FLOOR", world.coverage(player) * 100.0, "%.0f%%"])
	var i: int = 0
	for st: Array in stats:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tb: StyleBoxFlat = UiKit.box(Color(accent.darkened(0.75), 0.9), 16, Color(accent, 0.6), 2)
		tb.content_margin_top = 18
		tb.content_margin_bottom = 16
		tile.add_theme_stylebox_override("panel", tb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		var n: Label = _count_label(st[1], Color.WHITE, 0.6 + i * 0.12, 60, st[2])
		n.add_theme_constant_override("outline_size", 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var k := UiKit.label(st[0], 17, accent.lightened(0.4))
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(k)
		tile.add_child(v)
		tiles.add_child(tile)
		UiKit.animate_in(tile, 0.5 + i * 0.1, Vector2(0, 30), 0.35)
		i += 1
	box.add_child(tiles)

	if _mvp != null and _mvp != player:
		var mvp_row := HBoxContainer.new()
		mvp_row.alignment = BoxContainer.ALIGNMENT_CENTER
		mvp_row.add_theme_constant_override("separation", 14)
		mvp_row.add_child(_mvp_tag())
		mvp_row.add_child(_picture(_mvp, 72.0))
		mvp_row.add_child(UiKit.label(_mvp.display_name, UiKit.fit_size(_mvp.display_name, 30, 250.0), CharacterRoster.accent(_mvp.character_id).lightened(0.3), 6))
		mvp_row.add_child(UiKit.label("%d DMG  •  %d KOs" % [_mvp.damage_dealt, _mvp.eliminations], 22, UiKit.TEXT_DIM))
		box.add_child(mvp_row)
	box.add_child(_awards())
	return box


func _skin(b: SimBody) -> String:
	return PlayerLook.skin_for(looks.get(b.id, {}), b.character_id)


## A person's avatar in their border; a bot's fighter.
func _picture(b: SimBody, side: float) -> Control:
	var look: Dictionary = looks.get(b.id, {})
	var out: Control = GameArt.rect(GameArt.portrait(b.character_id, _skin(b)), Vector2(side, side)) if look.is_empty() \
		else GameArt.avatar(look["avatar"], look["border"], side)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return out


func _mvp_tag() -> Control:
	var art: Texture2D = GameArt.results_art("tag_mvp")
	if art != null:
		# Conor's gold ribbon with the star on the left (D-039)
		var sign := Ribbon.new()
		sign.setup(art, "MVP", Ribbon.MVP, 30, MVP_INK, MVP_EDGE, 4)
		sign.custom_minimum_size = Vector2(200, 61)
		sign.art_width = 200.0
		sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return sign
	var tag := UiKit.label("MVP", 30, MVP_INK, 0)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sb: StyleBoxFlat = UiKit.box(UiKit.ACCENT, 10, Color.WHITE, 3)
	sb.skew = Vector2(0.2, 0)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.shadow_color = Color(UiKit.ACCENT, 0.6)
	sb.shadow_size = 14
	tag.add_theme_stylebox_override("normal", sb)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tag


func _process(delta: float) -> void:
	_t += delta


static func _format_time(seconds: float) -> String:
	var s: int = roundi(seconds)
	return "%d:%02d" % [s / 60, s % 60]


func _standings(ranked: Array[SimBody]) -> Control:
	var with_paint: bool = world.paint != null
	var headers: Array[String] = ["#", "PLAYER", "DAMAGE", "HITS", "KOs", "BIGGEST HIT"]
	if with_paint:
		headers.append("FLOOR")
	var grid := GridContainer.new()
	grid.columns = headers.size()
	grid.add_theme_constant_override("h_separation", 26)
	var big: bool = ranked.size() <= 6
	grid.add_theme_constant_override("v_separation", 12 if big else 4)
	for h: String in headers:
		grid.add_child(UiKit.label(h, 22, UiKit.TEXT_DIM))
	var row: int = 0
	for b: SimBody in ranked:
		var mine: bool = b == player
		var col: Color = UiKit.ACCENT if mine else UiKit.TEXT
		var cells: Array[Control] = []
		var fs: int = 30 if big else 25
		var place := UiKit.label(str(b.placement) if b.placement > 0 else "-", fs, col)
		cells.append(place)
		var who := HBoxContainer.new()
		who.add_theme_constant_override("separation", 10)
		var is_person: bool = looks.has(b.id)
		who.add_child(_picture(b, fs + (36.0 if is_person else 20.0)))
		var nm := UiKit.label(("YOU" if is_person else "YOU (%s)" % CharacterRoster.display_name(b.character_id)) if mine else b.display_name, fs, col)
		if not mine:
			nm.add_theme_color_override("font_color", CharacterRoster.accent(b.character_id).lightened(0.25))
		if is_person:
			# Who they are, then which fighter they played
			var names := VBoxContainer.new()
			names.alignment = BoxContainer.ALIGNMENT_CENTER
			names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			names.add_theme_constant_override("separation", -6)
			nm.add_theme_font_size_override("font_size", UiKit.fit_size(nm.text, fs, 200.0 if with_paint else 260.0))
			names.add_child(nm)
			var title: String = PlayerLook.title_of(looks[b.id])
			if title != "":
				names.add_child(UiKit.label(title, 17, PlayerProgress.title_color(looks[b.id]["title"])))
			who.add_child(names)
			var fighter: TextureRect = GameArt.rect(GameArt.portrait(b.character_id, _skin(b)), Vector2(fs + 16, fs + 16))
			fighter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			who.add_child(fighter)
		else:
			who.add_child(nm)
		cells.append(who)
		var delay: float = 0.45 + row * 0.08
		cells.append(_count_label(b.damage_dealt, col, delay, fs))
		cells.append(_count_label(b.hits_landed, col, delay, fs))
		cells.append(_count_label(b.eliminations, col, delay, fs))
		cells.append(_count_label(b.biggest_hit, col, delay, fs))
		if with_paint:
			cells.append(_count_label(world.coverage(b) * 100.0, col, delay, fs, "%.1f%%"))
		for c: Control in cells:
			grid.add_child(c)
			UiKit.animate_in(c, delay, Vector2(40, 0), 0.3)
		row += 1
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(grid)
	scroll.add_child(center)
	return scroll


## A number that counts up from zero once its row appears.
func _count_label(value: float, col: Color, delay: float, font_size: int, fmt: String = "%d") -> Label:
	var l := UiKit.label(fmt % 0.0 if fmt != "%d" else "0", font_size, col)
	var tw: Tween = l.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float) -> void:
		l.text = (fmt % v) if fmt != "%d" else str(roundi(v)), 0.0, value, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return l


func _awards() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var picks: Array = [
		["HEAVIEST HIT", func(b: SimBody) -> float: return b.biggest_hit, "%d"],
		["MOST DAMAGE", func(b: SimBody) -> float: return b.damage_dealt, "%d"],
		["MOST KOs", func(b: SimBody) -> float: return float(b.eliminations), "%d"],
	]
	if world.paint != null:
		picks.append(["FLOOR BOSS", func(b: SimBody) -> float: return world.coverage(b) * 100.0, "%.1f%%"])
	var i: int = 0
	for pick: Array in picks:
		var best: SimBody = null
		var best_v: float = 0.0
		for b: SimBody in world.bodies:
			var v: float = (pick[1] as Callable).call(b)
			if v > best_v + 0.001:
				best_v = v
				best = b
		if best == null:
			continue
		var chip := _award_chip(pick[0], best, (pick[2] as String) % best_v)
		row.add_child(chip)
		UiKit.animate_in(chip, 0.9 + i * 0.12, Vector2(0, 40), 0.4)
		i += 1
	return row


func _award_chip(title: String, b: SimBody, value: String) -> Control:
	var accent: Color = CharacterRoster.accent(b.character_id)
	var chip := PanelContainer.new()
	var style: StyleBoxFlat = UiKit.panel_box(accent, 0.9)
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.content_margin_left = 18
	style.content_margin_right = 22
	chip.add_theme_stylebox_override("panel", style)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	chip.add_child(h)
	var icon := TextureRect.new()
	icon.texture = GameArt.portrait(b.character_id, _skin(b))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(64, 64)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.add_child(UiKit.label(title, 18, UiKit.ACCENT_2))
	v.add_child(UiKit.label("YOU" if b == player else b.display_name, 26 if b == player else UiKit.fit_size(b.display_name, 26, 160.0), accent.lightened(0.25)))
	v.add_child(UiKit.label(value, 22, UiKit.TEXT))
	h.add_child(v)
	return chip


## Slowly turning light rays behind the headline.
class Rays extends Control:
	var color: Color = Color(1, 1, 1, 0.1)
	var _a: float = 0.0

	func _process(delta: float) -> void:
		_a += delta * 0.15
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = size.x * 0.5
		var count: int = 16
		for i: int in count:
			var a0: float = _a + TAU * i / count
			var a1: float = a0 + TAU / count * 0.45
			var pts := PackedVector2Array([c, c + Vector2.from_angle(a0) * r, c + Vector2.from_angle(a1) * r])
			var cols := PackedColorArray([color, Color(color, 0.0), Color(color, 0.0)])
			draw_polygon(pts, cols)


## Painted sign with its lettering on the plate. The banner and the MVP ribbon
## are painted at a slant, so the text is turned to run along them, centred on
## the plate and shrunk if a long name would not fit.
class Ribbon extends Control:
	## Text centre and width as fractions of the art, and the slant in radians.
	const BANNER: Dictionary = {"at": Vector2(0.5, 0.5), "width": 0.56, "angle": -0.085}
	const MVP: Dictionary = {"at": Vector2(0.6, 0.46), "width": 0.5, "angle": -0.105}
	var art_width: float = 0.0
	var _args: Array = []

	func setup(art: Texture2D, text: String, plate: Dictionary, font_size: int, ink: Color, edge: Color, edge_size: int) -> void:
		_args = [art, text, plate, font_size, ink, edge, edge_size]
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		paint.callv([self, size / 2.0, art_width] + _args)

	static func paint(on: CanvasItem, centre: Vector2, width: float, art: Texture2D, text: String, plate: Dictionary, font_size: int, ink: Color, edge: Color, edge_size: int) -> void:
		var box := Vector2(width, width * art.get_height() / art.get_width())
		on.draw_texture_rect(art, Rect2(centre - box / 2.0, box), false)
		var font: Font = UiKit.font()
		var fs: int = font_size
		var room: float = box.x * float(plate["width"])
		while fs > 16 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 2
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		on.draw_set_transform(centre - box / 2.0 + box * (plate["at"] as Vector2), float(plate["angle"]))
		var from := Vector2(-tw / 2.0, fs * 0.36)
		if edge_size > 0:
			on.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge_size, edge)
		on.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		on.draw_set_transform(Vector2.ZERO)


## Top three on stepped, lit blocks: 2nd, 1st, 3rd (D-036). Spotlights sweep
## down, blocks rise, the fighters' full-body art drops on with a bounce. Each
## block carries a medal (trophy for the winner) and the name; YOU and MVP tags
## float over the heads.
class Podium extends Control:
	const MEDALS: Array[Color] = [Color("ffcf40"), Color("cfd8e3"), Color("e08a4a")]
	## Where the round plate sits on each painted podium (fraction of height).
	const PLATE_Y: Array[float] = [0.5, 0.48, 0.45]
	## Width of a painted podium as a share of the stage height, and the distance
	## between podium centres in podium widths (just over 1: almost touching).
	const BLOCK_WIDTH: float = 0.3354
	const SPACING: float = 1.03
	## The stone top is seen at a slant; soles stand this far down from the top
	## edge of the picture (fraction of the podium's width).
	const TOP_DEPTH: float = 0.074
	var ranked: Array[SimBody] = []
	var player: SimBody
	var mvp: SimBody
	var looks: Dictionary = {}
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var font: Font = UiKit.font()
		var slots: Array[int] = [1, 0, 2]  # index into ranked, left to right
		var heights: Array[float] = [0.25, 0.34, 0.18]
		var bw: float = minf(size.x / 3.0 / SPACING, size.y * BLOCK_WIDTH)
		var w: float = bw * SPACING
		var left: float = (size.x - w * 3.0) / 2.0
		var base_y: float = size.y - 4.0
		for s: int in [0, 2, 1]:  # the winner last, in front of the others
			var idx: int = slots[s]
			if idx >= ranked.size():
				continue
			var b: SimBody = ranked[idx]
			var accent: Color = CharacterRoster.accent(b.character_id)
			var cx: float = left + s * w + w / 2.0
			# Spotlight from above
			var light_k: float = clampf((_t - 0.1 - s * 0.1) / 0.5, 0.0, 1.0)
			var light_a: float = (0.22 if idx == 0 else 0.13) * light_k * (0.85 + 0.15 * sin(_t * 2.0 + s))
			var top_w: float = w * 0.12
			var bot_w: float = w * 0.55
			draw_polygon(PackedVector2Array([Vector2(cx - top_w, 0), Vector2(cx + top_w, 0), Vector2(cx + bot_w, base_y), Vector2(cx - bot_w, base_y)]),
				PackedColorArray([Color(accent.lightened(0.5), light_a), Color(accent.lightened(0.5), light_a), Color(accent, 0.0), Color(accent, 0.0)]))

			# Block rises out of the floor
			var k: float = clampf((_t - 0.35 - s * 0.12) / 0.45, 0.0, 1.0)
			k = 1.0 - pow(1.0 - k, 3.0)
			var block_art: Texture2D = GameArt.results_art("podium_%d" % (idx + 1))
			var h: float = size.y * heights[s] * k
			var block := Rect2(cx - bw / 2.0, base_y - h, bw, h)
			if block_art != null:
				# Conor's painted podium (D-039): same width for all three so the
				# art's own heights give gold > silver > bronze.
				var full_h: float = bw * block_art.get_height() / block_art.get_width()
				h = full_h * k
				block = Rect2(cx - bw / 2.0, base_y - h, bw, h)
				if h > 1.0:
					draw_texture_rect_region(block_art, block, Rect2(0, 0, block_art.get_width(), block_art.get_height() * k))
				if k >= 1.0:
					var plate_c := Vector2(cx, block.position.y + full_h * PLATE_Y[idx])
					var plate_r: float = bw * 0.19
					var badge: Texture2D = GameArt.ui("trophy") if idx == 0 else GameArt.results_art("medal_%d" % (idx + 1))
					if badge != null:
						var bh: float = plate_r * 2.0 * (1.0 + 0.03 * sin(_t * 2.5))
						var bwid: float = bh * badge.get_width() / badge.get_height()
						draw_texture_rect(badge, Rect2(plate_c.x - bwid / 2.0, plate_c.y - bh / 2.0, bwid, bh), false)
						if idx > 0:
							var nfs: int = int(bh * 0.3)
							draw_string_outline(font, Vector2(plate_c.x - bwid / 2.0, plate_c.y - bh * 0.1 + nfs * 0.36), str(idx + 1), HORIZONTAL_ALIGNMENT_CENTER, bwid, nfs, 6, Color(0, 0, 0, 0.6))
							draw_string(font, Vector2(plate_c.x - bwid / 2.0, plate_c.y - bh * 0.1 + nfs * 0.36), str(idx + 1), HORIZONTAL_ALIGNMENT_CENTER, bwid, nfs, Color.WHITE)
					var name_text: String = "YOU" if b == player else b.display_name
					if looks.has(b.id):
						var plate_h: float = 80.0
						NamePlate.paint(self, Rect2(cx - w / 2.0 + 4.0, minf(plate_c.y + plate_r + 8.0, base_y + 24.0 - plate_h), w - 8.0, plate_h),
							looks[b.id], name_text, UiKit.ACCENT if b == player else accent.lightened(0.35))
						name_text = ""
					var nlfs: int = 28 if name_text.length() <= 8 else 22
					var ny: float = minf(plate_c.y + plate_r + nlfs + 18.0, base_y - 10.0)
					draw_string_outline(font, Vector2(block.position.x, ny), name_text, HORIZONTAL_ALIGNMENT_CENTER, bw, nlfs, 9, Color(0, 0, 0, 0.92))
					draw_string(font, Vector2(block.position.x, ny), name_text, HORIZONTAL_ALIGNMENT_CENTER, bw, nlfs,
						UiKit.ACCENT if b == player else accent.lightened(0.35))
			else:
				_draw_flat_block(font, block, b, idx, cx, w, h, base_y, accent)

			# The fighter drops onto the block
			var tk: float = clampf((_t - 0.7 - s * 0.12) / 0.35, 0.0, 1.0)
			if tk <= 0.0:
				continue
			var bounce: float = absf(sin(tk * PI * 1.5)) * (1.0 - tk) * 60.0
			var pose: Texture2D = GameArt.pose(b.character_id, PlayerLook.skin_for(looks.get(b.id, {}), b.character_id))
			var ph: float = size.y * (0.55 if idx == 0 else 0.47)
			var pw: float = ph * pose.get_width() / pose.get_height()
			if pw > w * 1.1:
				pw = w * 1.1
				ph = pw * pose.get_height() / pose.get_width()
			# Body over the middle of the podium, soles on the stone (D-041)
			var anchor: Vector2 = CharacterRoster.pose_anchor(b.character_id)
			var feet := Vector2(cx, base_y - h + (bw * TOP_DEPTH if block_art != null else 6.0) - bounce)
			var breathe: float = 1.0 + 0.012 * sin(_t * 2.3 + s)
			var tall: float = ph * breathe
			draw_texture_rect(pose, Rect2(feet.x - pw * anchor.x, feet.y - tall * anchor.y, pw, tall), false)

			# Tags over the head
			var tag_y: float = feet.y - ph * anchor.y - 10.0
			# YOU and MVP share one row, so they stay clear of the banner
			var both: bool = b == mvp and b == player
			if b == mvp:
				var mvp_art: Texture2D = GameArt.results_art("tag_mvp")
				if mvp_art != null:
					var tsz := Vector2(200.0, 200.0 * mvp_art.get_height() / mvp_art.get_width())
					Ribbon.paint(self, Vector2(cx + (52.0 if both else 0.0), tag_y - tsz.y / 2.0), tsz.x, mvp_art, "MVP", Ribbon.MVP, 30, MVP_INK, MVP_EDGE, 4)
					if not both:
						tag_y -= tsz.y + 8.0
				else:
					_tag(font, Vector2(cx + (52.0 if both else 0.0), tag_y), "MVP", UiKit.ACCENT, Color("2a1300"))
					if not both:
						tag_y -= 50.0
			if b == player:
				_tag(font, Vector2(cx - (106.0 if both else 0.0), tag_y - (10.0 if both else 0.0)), "YOU", UiKit.ACCENT_2, UiKit.BG)

	func _draw_flat_block(font: Font, block: Rect2, b: SimBody, idx: int, cx: float, w: float, h: float, base_y: float, accent: Color) -> void:
		var bx: float = block.position.x
		draw_rect(block, Color(accent.darkened(0.62), 0.97))
		draw_rect(Rect2(block.position, Vector2(block.size.x, 12.0)), accent.lightened(0.15))
		draw_rect(Rect2(block.position + Vector2(0, 12), Vector2(block.size.x, 6.0)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(block.position.x, block.position.y, 6.0, h), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(block.end.x - 6.0, block.position.y, 6.0, h), Color(0, 0, 0, 0.25))
		if h > 120.0:
			# Medal (trophy for the winner) and the name on the block's face
			var face_y: float = base_y - h + 30.0
			var trophy: Texture2D = GameArt.ui("trophy")
			if idx == 0 and trophy != null:
				var ts: float = minf(w * 0.42, h * 0.48) * (1.0 + 0.03 * sin(_t * 2.5))
				draw_texture_rect(trophy, Rect2(cx - ts / 2.0, face_y, ts, ts), false)
				face_y += ts + 8.0
			else:
				var mr: float = minf(w * 0.13, h * 0.22)
				var mc := Vector2(cx, face_y + mr)
				draw_circle(mc + Vector2(0, 4), mr, Color(0, 0, 0, 0.4))
				draw_circle(mc, mr, MEDALS[idx])
				draw_circle(mc, mr * 0.78, MEDALS[idx].darkened(0.2))
				var num: String = str(idx + 1)
				var fs: int = int(mr * 1.3)
				draw_string(font, Vector2(cx - mr, mc.y + fs * 0.36), num, HORIZONTAL_ALIGNMENT_CENTER, mr * 2.0, fs, Color.WHITE)
				face_y += mr * 2.0 + 10.0
			var label: String = "YOU" if b == player else b.display_name
			var lfs: int = 30 if label.length() <= 8 else 24
			if face_y + lfs < base_y - 4.0:
				draw_string_outline(font, Vector2(bx, face_y + lfs), label, HORIZONTAL_ALIGNMENT_CENTER, block.size.x, lfs, 8, Color(0, 0, 0, 0.9))
				draw_string(font, Vector2(bx, face_y + lfs), label, HORIZONTAL_ALIGNMENT_CENTER, block.size.x, lfs,
					UiKit.ACCENT if b == player else accent.lightened(0.35))

	func _tag(font: Font, at: Vector2, text: String, fill: Color, ink: Color) -> void:
		var fs: int = 28
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36.0
		var r := Rect2(at.x - tw / 2.0, at.y - 40.0, tw, 40.0)
		var skew: float = 8.0
		var pts := PackedVector2Array([r.position + Vector2(skew, 0), Vector2(r.end.x + skew, r.position.y),
			r.end - Vector2(skew, 0), Vector2(r.position.x - skew, r.end.y)])
		draw_colored_polygon(pts, fill)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 3.0, true)
		draw_string(font, Vector2(r.position.x, r.end.y - 9.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, ink)


## Round medal with your placement (gold, silver, bronze, then steel).
class Medal extends Control:
	var place: int = 1

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) / 2.0 - 2.0
		var art: Texture2D = GameArt.results_art("medal_%d" % place) if place <= 3 else null
		if art != null:
			# Conor's painted medal; the number sits on the round face
			var mh: float = size.y
			var mw: float = mh * art.get_width() / art.get_height()
			draw_texture_rect(art, Rect2(c.x - mw / 2.0, 0, mw, mh), false)
			var afont: Font = UiKit.font()
			var afs: int = int(mw * 0.36)
			var face_y: float = mh * 0.42
			draw_string_outline(afont, Vector2(c.x - mw / 2.0, face_y + afs * 0.36), "#%d" % place, HORIZONTAL_ALIGNMENT_CENTER, mw, afs, 8, Color(0, 0, 0, 0.55))
			draw_string(afont, Vector2(c.x - mw / 2.0, face_y + afs * 0.36), "#%d" % place, HORIZONTAL_ALIGNMENT_CENTER, mw, afs, Color.WHITE)
			return
		var col: Color = Podium.MEDALS[place - 1] if place <= 3 else Color("7f8ea3")
		draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.4))
		draw_circle(c, r, col)
		draw_circle(c, r * 0.8, col.darkened(0.22))
		var font: Font = UiKit.font()
		var text: String = "#%d" % place
		var fs: int = int(r * 0.95)
		draw_string(font, Vector2(c.x - r, c.y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE)


## Confetti in the medal colours that rains down after a win.
class Confetti extends Control:
	const COUNT: int = 140
	var _bits: Array[Dictionary] = []
	var _t: float = 0.0

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var cols: Array[Color] = [UiKit.ACCENT, UiKit.ACCENT_2, UiKit.GOOD, Color("ff5ad1"), Color.WHITE]
		for i: int in COUNT:
			_bits.append({"x": rng.randf(), "delay": rng.randf_range(0.2, 2.6), "speed": rng.randf_range(260.0, 520.0),
				"sway": rng.randf_range(20.0, 70.0), "spin": rng.randf_range(-8.0, 8.0), "col": cols[i % cols.size()],
				"w": rng.randf_range(10.0, 18.0), "phase": rng.randf() * TAU})

	func _process(delta: float) -> void:
		_t += delta
		if _t > 7.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		for bit: Dictionary in _bits:
			var t: float = _t - float(bit["delay"])
			if t <= 0.0:
				continue
			var y: float = -30.0 + t * float(bit["speed"])
			if y > size.y + 30.0:
				continue
			var x: float = float(bit["x"]) * size.x + sin(t * 3.0 + float(bit["phase"])) * float(bit["sway"])
			var w: float = float(bit["w"])
			var flip: float = absf(cos(t * float(bit["spin"])))
			draw_set_transform(Vector2(x, y), t * float(bit["spin"]) * 0.5, Vector2(1.0, maxf(0.15, flip)))
			draw_rect(Rect2(-w / 2.0, -w * 0.3, w, w * 0.6), bit["col"])
		draw_set_transform(Vector2.ZERO)


## Coins, XP and anything unlocked by this match (docs/ECONOMY.md, Phase A).
func _rewards(report: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = UiKit.panel_box(UiKit.GOOD, 0.92)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	col.add_child(row)

	# Coins, level and the Drop side by side; the details get full-width lines below
	var total := UiKit.currency(int(report["coins_total"]), false, 40, UiKit.COIN)
	total.alignment = BoxContainer.ALIGNMENT_BEGIN
	(total.get_child(1) as Label).text = "+" + UiKit.thousands(int(report["coins_total"]))
	total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(total)
	var parts: Array[String] = []
	for line: Array in report["coins"]:
		parts.append("%s %d" % [line[0], line[1]])
	if report.get("capped", false):
		parts.append("DAILY MATCH CAP REACHED")
	# Level and XP bar (animates from before to after)
	var p: PlayerProgress = PlayerProfile.data
	var lvl := VBoxContainer.new()
	lvl.add_theme_constant_override("separation", 4)
	lvl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var level_up: bool = p.level > int(report["level_before"])
	lvl.add_child(UiKit.label(("LEVEL UP!  %d" if level_up else "LEVEL %d") % p.level + "   +%d XP" % int(report["xp"]), 24, UiKit.ACCENT if level_up else UiKit.ACCENT_2, 4))
	var bar := UiKit.progress_bar(0.0 if level_up else float(report["xp_before"]) / float(EconomyCatalog.xp_for_level(p.level)), UiKit.ACCENT_2, 16) as ProgressBar
	lvl.add_child(bar)
	var tw: Tween = bar.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(bar, "value", float(p.xp) / float(p.xp_needed()), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var mastery_text: String = "%s MASTERY %d" % [CharacterRoster.display_name(player.character_id), int(report["mastery_after"])]
	lvl.add_child(UiKit.label(mastery_text, 18, UiKit.TEXT_DIM))
	row.add_child(lvl)

	if p.drops_pending > 0:
		var open: Button = UiKit.primary_button("OPEN DROP%s" % ("" if p.drops_pending == 1 else " (%d)" % p.drops_pending), _open_drop, 300, UiKit.GOOD)
		open.custom_minimum_size.y = 84
		open.add_theme_font_size_override("font_size", 30)
		open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(open)
		_drop_button = open
		if int(report["drops"]) > 0:
			var pulse: Tween = open.create_tween().set_loops()
			pulse.tween_property(open, "modulate", Color(1.25, 1.25, 1.25), 0.5)
			pulse.tween_property(open, "modulate", Color.WHITE, 0.5)

	# Everything else this match unlocked
	var events: Array[String] = []
	for key: String in ["rank_rewards", "level_rewards", "challenges", "achievements"]:
		for line: String in report[key]:
			events.append(line)
	# ALL REWARDS lists the Coins line by line too, so there's no need for both
	if events.is_empty() or report.get("capped", false):
		var breakdown := UiKit.label("  •  ".join(parts), 20, UiKit.TEXT_DIM)
		breakdown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(breakdown)
	col.add_child(SeasonResult.new(report))
	if not report.get("tiers", []).is_empty() or String(report.get("nearest", "")) != "":
		col.add_child(AchievementLine.new(report))
	if not events.is_empty():
		col.add_child(_events_row(report, events))
		if not report["challenges"].is_empty():
			var tick: Tween = panel.create_tween()
			tick.tween_interval(1.6)
			tick.tween_callback(Sound.play.bind("challenge_done", 0.7))
	return panel


## What else the match paid: the first line, and a button to the full list.
func _events_row(report: Dictionary, events: Array[String]) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	# A finished challenge is what the player set out to do, so it goes first
	var first: String = report["challenges"][0] if not report["challenges"].is_empty() else events[0]
	row.add_child(GameArt.rect(GameArt.icon("check"), Vector2(34, 34)))
	var l := UiKit.label(first, 22, UiKit.GOOD, 4)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(l)
	var lines: Array = report["coins"].duplicate()
	for text: String in events:
		lines.append(PlayerProgress.split_line(text))
	var all: Button = UiKit.button("ALL %d REWARDS  ›" % lines.size(), func() -> void: RewardReveal.open_list(self, lines), 330)
	all.custom_minimum_size.y = 60
	all.add_theme_font_size_override("font_size", 24)
	row.add_child(all)
	return row


func _show_waiting() -> void:
	if is_inside_tree():
		RewardReveal.open_waiting(self)


func _open_drop() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(func() -> void:
		if PlayerProfile.data.drops_pending <= 0 and is_instance_valid(_drop_button):
			_drop_button.hide()
		RewardReveal.open_waiting_soon(self))
	add_child(popup)

