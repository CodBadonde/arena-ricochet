class_name MainMenu
extends Node
## Title screen (D-040, laid out like the leading mobile PvP games). Bots battle
## behind it. Top: who you are, your currencies, settings. Left: logo, PLAY and
## PLAY ONLINE. Right: today's challenges and Drops, and your fighter. Everything
## keeps UiKit.SAFE_X / SAFE_Y away from the screen edges.

signal start_pressed
signal settings_pressed
signal progress_pressed
signal shop_pressed
signal online_pressed
signal fighter_pressed
signal season_pressed(tab: int)

const CARD_H: float = 640.0

var _logo: Control
var _t: float = 0.0
var _side: HBoxContainer
var _root: Control


func _ready() -> void:
	PlayerProfile.refresh()
	var attract := Match.new()
	attract.attract = true
	add_child(attract)

	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	_root = UiKit.full_rect(Control.new())
	_root.theme = UiKit.theme()
	ui.add_child(_root)

	# Dark wash so the logo and cards read; the battle stays visible between them
	_root.add_child(UiKit.dim_layer(0.42))
	var side_shade := TextureRect.new()
	side_shade.texture = UiKit.gradient_texture(
		[Color(UiKit.BG, 0.92), Color(UiKit.BG, 0.6), Color(UiKit.BG, 0.0)], [0.0, 0.34, 0.62], true)
	side_shade.stretch_mode = TextureRect.STRETCH_SCALE
	side_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(side_shade)
	_root.add_child(side_shade)

	var margin: MarginContainer = UiKit.safe_margin()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var page := VBoxContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation", 0)
	margin.add_child(page)
	var top: Control = _top_bar()
	page.add_child(top)
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	var left: VBoxContainer = _left_column()
	body.add_child(left)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(gap)
	_side = HBoxContainer.new()
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_side.add_theme_constant_override("separation", 28)
	body.add_child(_side)
	_fill_side()

	var version := UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1"), 20, Color(UiKit.TEXT_DIM, 0.8))
	UiKit.place(version, Vector2(1, 1), Vector2(-UiKit.SAFE_X - 200, -50), Vector2(200, 28))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(version)

	# Entrance: logo drops in, then the rest slides in one after another
	UiKit.animate_in(top, 0.15, Vector2(0, -60))
	var i: int = 0
	for c: Node in left.get_children():
		UiKit.animate_in(c as CanvasItem, 0.05 + i * 0.1, Vector2(0, -80) if i == 0 else Vector2(-120, 0), 0.5)
		i += 1
	UiKit.animate_in(_side, 0.35, Vector2(120, 0), 0.55)
	var ended: Dictionary = PlayerProfile.take_season_report()
	if not ended.is_empty():
		_root.add_child(SeasonEndPopup.new(ended))


# --- Top bar ----------------------------------------------------------------------

func _top_bar() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 18)
	bar.custom_minimum_size.y = 104
	bar.add_child(GameArt.avatar(_main_fighter(), p.border, 104.0))
	var who := VBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", -2)
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(UiKit.label(Online.player_name(), 36, UiKit.TEXT, 8))
	who.add_child(UiKit.label(PlayerProgress.title_text(p.title), 24, UiKit.ACCENT, 6))
	bar.add_child(who)
	bar.add_child(_rank_button())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(gap)
	var wallet := WalletBar.new()
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(wallet)
	var gear := GearButton.new()
	gear.custom_minimum_size = Vector2(88, 88)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(func() -> void: settings_pressed.emit())
	bar.add_child(gear)
	return bar


## Your rank and Trophies; opens the RANK tab.
func _rank_button() -> Control:
	var trophies: int = PlayerProfile.data.trophies
	var b: Button = UiKit.button("", func() -> void: season_pressed.emit(SeasonScreen.Tab.RANK), 300)
	b.custom_minimum_size.y = 92
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	UiKit.full_rect(row)
	row.offset_left = 22
	row.offset_right = -22
	b.add_child(row)
	row.add_child(RankBadge.new(trophies, 72.0))
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -4)
	text.add_child(UiKit.label(SeasonCatalog.rank_name(trophies), 26, UiKit.readable(SeasonCatalog.rank_color(trophies)), 6))
	text.add_child(UiKit.label("%s TROPHIES" % UiKit.thousands(trophies), 20, UiKit.TEXT))
	row.add_child(text)
	return b


# --- Left: logo and the ways to play -------------------------------------------------

func _left_column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	var logo_tex: Texture2D = GameArt.ui("logo")
	if logo_tex != null:
		_logo = GameArt.rect(logo_tex, Vector2(600, 273))
	else:
		_logo = UiKit.label("ARENA\nRICOCHET", 110, UiKit.ACCENT, 26)
	col.add_child(_logo)
	var play: Button = UiKit.primary_button("PLAY", func() -> void: start_pressed.emit(), 600)
	play.custom_minimum_size.y = 136
	play.add_theme_font_size_override("font_size", 66)
	col.add_child(play)
	var online: Button = UiKit.primary_button("PLAY ONLINE", func() -> void: online_pressed.emit(), 600, UiKit.GOOD)
	online.custom_minimum_size.y = 116
	online.add_theme_font_size_override("font_size", 46)
	col.add_child(online)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	for entry: Array in [["SHOP", func() -> void: shop_pressed.emit()], ["PROGRESS", func() -> void: progress_pressed.emit()]]:
		var b: Button = UiKit.button(entry[0], entry[1], 290)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	col.add_child(_season_button())
	col.add_child(row)
	return col


## The season pass: your tier and how many rewards are waiting.
func _season_button() -> Button:
	var p: PlayerProgress = PlayerProfile.data
	var waiting: int = p.unclaimed_tiers().size() + p.fighter_picks
	var text: String = "SEASON %d  •  TIER %d" % [p.season, p.pass_tier()]
	if waiting > 0:
		text = "SEASON %d  •  %d TO CLAIM" % [p.season, waiting]
	var b: Button = UiKit.button(text, func() -> void: season_pressed.emit(SeasonScreen.Tab.PASS), 600)
	b.custom_minimum_size.y = 88
	b.add_theme_font_size_override("font_size", 32)
	b.add_theme_color_override("font_color", UiKit.GOOD if waiting > 0 else UiKit.ACCENT)
	return b


# --- Right: today and your fighter -------------------------------------------------

func _fill_side() -> void:
	for c: Node in _side.get_children():
		c.queue_free()
	_side.add_child(_today_card())
	_side.add_child(_fighter_card())


## Today's three challenges and the Drops, without opening another screen.
func _today_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var card: PanelContainer = UiKit.framed_card(UiKit.ACCENT_2)
	card.custom_minimum_size = Vector2(430, CARD_H)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	box.add_child(_centered("DAILY CHALLENGES", 30, UiKit.ACCENT_2))
	for c: Dictionary in p.daily:
		var def: Dictionary = EconomyCatalog.challenge(c["id"])
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var name_label := UiKit.label(String(def["text"]), 22, UiKit.GOOD if c["done"] else UiKit.TEXT)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size.x = 360
		row.add_child(name_label)
		var line := HBoxContainer.new()
		var bar: Control = UiKit.progress_bar(float(c["progress"]) / float(def["target"]), UiKit.GOOD if c["done"] else UiKit.ACCENT, 14)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		if c["done"]:
			line.add_child(UiKit.label("DONE", 22, UiKit.GOOD))
		else:
			line.add_child(UiKit.currency(EconomyCatalog.DAILY_COINS, false, 22, UiKit.COIN))
		row.add_child(line)
		box.add_child(row)
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(push)

	var drop_row := HBoxContainer.new()
	drop_row.add_theme_constant_override("separation", 14)
	var chest: TextureRect = GameArt.rect(GameArt.ui("drop_closed"), Vector2(124, 118))
	drop_row.add_child(chest)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drop_row.add_child(words)
	box.add_child(drop_row)
	var ready_now: bool = p.drops_pending > 0
	var next_win: int = 0
	for w: int in EconomyCatalog.DROP_WINS:
		if p.wins_today < w:
			next_win = w - p.wins_today
			break
	words.add_child(UiKit.label("%d DROP%s READY" % [p.drops_pending, "" if p.drops_pending == 1 else "S"] if ready_now else "FREE DROP", 28, UiKit.GOOD, 6))
	var note: String = "Tap to see what is inside" if ready_now else (
		"in %d more win%s" % [next_win, "" if next_win == 1 else "s"] if next_win > 0 else "Next one tomorrow")
	words.add_child(UiKit.label(note, 20, UiKit.TEXT))
	if ready_now:
		var open: Button = UiKit.primary_button("OPEN", _open_drops, 0, UiKit.GOOD)
		open.custom_minimum_size.y = 88
		open.add_theme_font_size_override("font_size", 36)
		box.add_child(open)
		var tw: Tween = chest.create_tween().set_loops()
		tw.tween_callback(func() -> void: chest.pivot_offset = chest.size / 2.0)
		tw.tween_interval(1.4)
		for a: float in [0.09, -0.09, 0.06, 0.0]:
			tw.tween_property(chest, "rotation", a, 0.07)
	else:
		chest.modulate = Color(0.75, 0.75, 0.8)
	return card


func _open_drops() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(_fill_side)
	_root.add_child(popup)


func _centered(text: String, size: int, color: Color, outline: int = 6) -> Label:
	var l := UiKit.label(text, size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The player's main (most played); before any match, the selected fighter.
func _main_fighter() -> String:
	var id: String = PlayerStats.most_played()
	return id if id != "" else GameSettings.player_character


func _fighter_card() -> Control:
	var id: String = _main_fighter()
	var accent: Color = CharacterRoster.accent(id)
	var p: PlayerProgress = PlayerProfile.data
	var card: PanelContainer = UiKit.framed_card(accent)
	card.custom_minimum_size = Vector2(400, CARD_H)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(_centered("YOUR MAIN" if PlayerStats.most_played() != "" else "YOUR FIGHTER", 22, UiKit.TEXT_DIM, 4))
	var stage := HeroStage.new()
	stage.custom_minimum_size = Vector2(320, 300)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	box.add_child(stage)
	stage.set_character(id, false)
	box.add_child(_centered(CharacterRoster.display_name(id), 50, accent.lightened(0.3), 12))
	box.add_child(_centered("MASTERY %d" % p.mastery_level_of(id), 22, UiKit.ACCENT))
	var record: Dictionary = PlayerStats.for_character(id)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 30)
	for entry: Array in [["WINS", str(record["wins"])], ["KOs", str(record["kos"])], ["K/D", "%.1f" % PlayerStats.kd(id)]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		cell.add_child(_centered(entry[1], 34, UiKit.TEXT))
		cell.add_child(_centered(entry[0], 17, UiKit.TEXT_DIM, 0))
		stats.add_child(cell)
	box.add_child(stats)
	var change: Button = UiKit.button("CHANGE", func() -> void: fighter_pressed.emit(), 0)
	change.custom_minimum_size.y = 76
	change.add_theme_font_size_override("font_size", 28)
	box.add_child(change)
	return card


## Round-cornered settings button with a drawn gear (the font has no gear).
class GearButton extends Button:
	func _draw() -> void:
		var c: Vector2 = size / 2.0 - Vector2(0, 3)
		var r: float = size.y * 0.2
		var col: Color = UiKit.BG if button_pressed or is_pressed() else UiKit.TEXT
		for i: int in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			draw_line(c + d * r * 0.9, c + d * r * 1.55, col, r * 0.52, true)
		draw_arc(c, r * 0.8, 0.0, TAU, 40, col, r * 0.62, true)


func _process(delta: float) -> void:
	_t += delta
	# Gentle idle motion on the logo
	if _logo == null or _logo.modulate.a < 0.99:
		return
	_logo.pivot_offset = _logo.size / 2.0
	_logo.rotation = sin(_t * 1.3) * 0.012
	_logo.scale = Vector2.ONE * (1.0 + 0.018 * sin(_t * 2.1))
