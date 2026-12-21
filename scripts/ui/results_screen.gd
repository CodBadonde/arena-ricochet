class_name ResultsScreen
extends Control
## End-of-match screen: headline (with light rays on a win), podium of the top
## three, full standings with counting-up stats, match awards and next steps.
## Reads the finished SimWorld; never changes it.

signal choice_made(target: String)  # "rematch", "select" or "menu"

var world: SimWorld
var player: SimBody

var _t: float = 0.0
var _drop_button: Button


func _init(p_world: SimWorld, p_player: SimBody) -> void:
	world = p_world
	player = p_player


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.dim_layer(0.8))

	var won: bool = world.winner == player
	var headline: String = "DRAW"
	var head_col: Color = UiKit.TEXT
	if won:
		headline = "VICTORY!"
		head_col = UiKit.ACCENT
	elif world.winner != null:
		headline = "%s WINS" % world.winner.display_name
		head_col = CharacterRoster.accent(world.winner.character_id)

	var rays := Rays.new()
	rays.color = Color(head_col, 0.16 if won else 0.07)
	UiKit.place(rays, Vector2(0.5, 0.0), Vector2(-700, -560), Vector2(1400, 1400))
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rays)

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 60)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	margin.add_child(main)

	var title := UiKit.label(headline, 104, head_col, 18)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(title)
	var sub_text: String = "You placed #%d of %d  •  %s" % [maxi(player.placement, 1), world.bodies.size(), _format_time(world.match_time)]
	if world.time_limit > 0.0 and world.time_left() <= 0.0:
		sub_text = "Time up: most floor captured wins  •  " + sub_text
	var sub := UiKit.label(sub_text, 28, UiKit.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(sub)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 30)
	main.add_child(body)

	var ranked: Array[SimBody] = world.bodies.duplicate()
	ranked.sort_custom(func(a: SimBody, b: SimBody) -> bool:
		return (a.placement if a.placement > 0 else 99) < (b.placement if b.placement > 0 else 99))

	var podium := Podium.new()
	podium.ranked = ranked
	podium.player = player
	podium.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	podium.custom_minimum_size = Vector2(620, 0)
	podium.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(podium)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 16)
	body.add_child(right)
	var table_panel := PanelContainer.new()
	table_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(table_panel)
	table_panel.add_child(_standings(ranked))
	right.add_child(_awards())
	var report: Dictionary = PlayerProfile.last_report
	var rewards: Control = null
	if not report.is_empty() and report.get("character", "") == player.character_id:
		rewards = _rewards(report)
		right.add_child(rewards)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	buttons.add_child(UiKit.primary_button("REMATCH", func() -> void: choice_made.emit("rematch"), 420))
	buttons.add_child(UiKit.button("CHARACTERS", func() -> void: choice_made.emit("select"), 360))
	buttons.add_child(UiKit.with_sound(UiKit.button("MENU", func() -> void: choice_made.emit("menu"), 260), "ui_back"))
	main.add_child(buttons)

	title.pivot_offset = Vector2(900, 60)
	title.scale = Vector2(2.2, 2.2)
	title.modulate.a = 0.0
	var tw: Tween = title.create_tween().set_parallel(true)
	tw.tween_property(title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(title, "modulate:a", 1.0, 0.2)
	UiKit.animate_in(sub, 0.25)
	UiKit.animate_in(podium, 0.2, Vector2(-80, 0), 0.5)
	UiKit.animate_in(right, 0.3, Vector2(80, 0), 0.5)
	UiKit.animate_in(buttons, 0.7, Vector2(0, 60))
	if rewards != null:
		UiKit.animate_in(rewards, 1.1, Vector2(0, 50), 0.45)

	Sound.duck(true, -14.0)
	Sound.play("victory" if won else "defeat")
	if won:
		Haptics.pulse(120, 0.8)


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
	grid.add_theme_constant_override("h_separation", 34)
	var big: bool = ranked.size() <= 6
	grid.add_theme_constant_override("v_separation", 12 if big else 4)
	for h: String in headers:
		grid.add_child(UiKit.label(h, 22, UiKit.TEXT_DIM))
	var row: int = 0
	for b: SimBody in ranked:
		var mine: bool = b == player
		var col: Color = UiKit.ACCENT if mine else UiKit.TEXT
		var cells: Array[Control] = []
		var fs: int = 34 if big else 29
		var place := UiKit.label(str(b.placement) if b.placement > 0 else "-", fs, col)
		cells.append(place)
		var who := HBoxContainer.new()
		who.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.texture = GameArt.portrait(b.character_id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(fs + 20, fs + 20)
		who.add_child(icon)
		var nm := UiKit.label(("YOU (%s)" % CharacterRoster.display_name(b.character_id)) if mine else b.display_name, fs, col)
		if not mine:
			nm.add_theme_color_override("font_color", CharacterRoster.accent(b.character_id).lightened(0.25))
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
	icon.texture = GameArt.portrait(b.character_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(64, 64)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.add_child(UiKit.label(title, 18, UiKit.ACCENT_2))
	v.add_child(UiKit.label("YOU" if b == player else b.display_name, 26, accent.lightened(0.25)))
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


## Top three on stepped blocks: 2nd, 1st, 3rd. Blocks rise in, tokens drop on top.
class Podium extends Control:
	var ranked: Array[SimBody] = []
	var player: SimBody
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var font: Font = UiKit.font()
		var slots: Array[int] = [1, 0, 2]  # index into ranked, left to right
		var heights: Array[float] = [0.36, 0.5, 0.26]
		var w: float = size.x / 3.0
		var base_y: float = size.y - 10.0
		for s: int in 3:
			var idx: int = slots[s]
			if idx >= ranked.size():
				continue
			var b: SimBody = ranked[idx]
			var accent: Color = CharacterRoster.accent(b.character_id)
			var k: float = clampf((_t - 0.35 - s * 0.12) / 0.45, 0.0, 1.0)
			k = 1.0 - pow(1.0 - k, 3.0)
			var h: float = size.y * heights[s] * k
			var x: float = s * w + 8.0
			var block := Rect2(x, base_y - h, w - 16.0, h)
			draw_rect(block, Color(accent.darkened(0.55), 0.95))
			draw_rect(Rect2(block.position, Vector2(block.size.x, 10.0)), accent)
			var place_txt: String = str(idx + 1)
			var trophy: Texture2D = GameArt.ui("trophy")
			if idx == 0 and trophy != null and h > 200.0:
				# The winner's block carries Conor's trophy instead of a plain "1"
				var ts: float = minf(w * 0.55, 150.0) * (1.0 + 0.03 * sin(_t * 2.5))
				draw_texture_rect(trophy, Rect2(block.get_center().x - ts / 2.0, base_y - h + 30.0, ts, ts), false)
			elif h > 90.0:
				draw_string(font, Vector2(x, base_y - h + 96.0), place_txt, HORIZONTAL_ALIGNMENT_CENTER, w - 16.0, 84, Color(1, 1, 1, 0.85))
			# The fighter's full-body art drops onto its block (D-035)
			var tk: float = clampf((_t - 0.7 - s * 0.12) / 0.35, 0.0, 1.0)
			if tk <= 0.0:
				continue
			var bounce: float = absf(sin(tk * PI * 1.5)) * (1.0 - tk) * 60.0
			var pose: Texture2D = GameArt.pose(b.character_id)
			var ph: float = size.y * (0.46 if idx == 0 else 0.4)
			var pw: float = ph * pose.get_width() / pose.get_height()
			if pw > w * 1.05:
				pw = w * 1.05
				ph = pw * pose.get_height() / pose.get_width()
			var feet := Vector2(x + (w - 16.0) / 2.0, base_y - h + 8.0 - bounce)
			var c := Vector2(feet.x, feet.y - ph * 0.55)
			if idx == 0:
				draw_circle(c, ph * 0.42 + sin(_t * 3.0) * 6.0, Color(accent, 0.22))
			draw_set_transform(Vector2(feet.x, feet.y - 2.0), 0.0, Vector2(1.0, 0.25))
			draw_circle(Vector2.ZERO, pw * 0.42, Color(0, 0, 0, 0.45))
			draw_set_transform(Vector2.ZERO)
			var breathe: float = 1.0 + 0.012 * sin(_t * 2.3 + s)
			draw_texture_rect(pose, Rect2(feet.x - pw / 2.0, feet.y - ph * breathe, pw, ph * breathe), false)
			var label: String = "YOU" if b == player else b.display_name
			var ly: float = feet.y - ph - 14.0
			draw_string_outline(font, Vector2(x, ly), label, HORIZONTAL_ALIGNMENT_CENTER, w - 16.0, 30, 8, Color(0, 0, 0, 0.9))
			draw_string(font, Vector2(x, ly), label, HORIZONTAL_ALIGNMENT_CENTER, w - 16.0, 30,
				UiKit.ACCENT if b == player else accent.lightened(0.3))


## Coins, XP and anything unlocked by this match (docs/ECONOMY.md, Phase A).
func _rewards(report: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = UiKit.panel_box(UiKit.GOOD, 0.92)
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	col.add_child(row)

	# Coins with the breakdown underneath
	var coins := VBoxContainer.new()
	coins.add_theme_constant_override("separation", 0)
	var total := UiKit.currency(int(report["coins_total"]), false, 40, UiKit.COIN)
	total.alignment = BoxContainer.ALIGNMENT_BEGIN
	(total.get_child(1) as Label).text = "+" + UiKit.thousands(int(report["coins_total"]))
	coins.add_child(total)
	var parts: Array[String] = []
	for line: Array in report["coins"]:
		parts.append("%s %d" % [line[0], line[1]])
	if report.get("capped", false):
		parts.append("DAILY MATCH CAP REACHED")
	var breakdown := UiKit.label("  •  ".join(parts), 17, UiKit.TEXT_DIM)
	coins.add_child(breakdown)
	coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(coins)

	# Level and XP bar (animates from before to after)
	var p: PlayerProgress = PlayerProfile.data
	var lvl := VBoxContainer.new()
	lvl.add_theme_constant_override("separation", 4)
	lvl.custom_minimum_size.x = 300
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

	# Everything else this match unlocked, on one line
	var events: Array[String] = []
	for key: String in ["level_rewards", "challenges", "achievements"]:
		for line: String in report[key]:
			events.append(line)
	if not events.is_empty():
		var shown: Array[String] = events.slice(0, 3)
		var text: String = "  •  ".join(shown) + ("  •  +%d MORE" % (events.size() - 3) if events.size() > 3 else "")
		var ev := UiKit.label(text, 19, UiKit.GOOD)
		ev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(ev)
	return panel


func _open_drop() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(func() -> void:
		if PlayerProfile.data.drops_pending <= 0 and is_instance_valid(_drop_button):
			_drop_button.hide())
	add_child(popup)

