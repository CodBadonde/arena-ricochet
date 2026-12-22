class_name MainMenu
extends Node
## Title screen (D-051, laid out like the leading landscape PvP games). Bots
## battle behind it. Top: who you are, your currencies, settings. Middle: your
## main fighter, big, tap to change. Left: logo, daily challenges, SHOP and
## PROGRESS. Right, under the thumb: season, Drops, PLAY ONLINE and PLAY.
## On wide phones the layout stays CONTENT_W wide, so nothing drifts to the edges.

signal start_pressed
signal settings_pressed
signal progress_pressed
signal shop_pressed
signal online_pressed
signal fighter_pressed
signal season_pressed(tab: int)

const CONTENT_W: float = 1960.0
const COLUMN_W: float = 500.0
const COLUMN_H: float = 730.0
const TOP_BAR_H: float = 104.0
const HERO_W: float = 640.0

var _logo: Control
var _t: float = 0.0
var _margin: MarginContainer
var _right: VBoxContainer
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

	# Dark wash so the fighter and cards read; the battle only shimmers through
	_root.add_child(UiKit.dim_layer(0.6))
	var top_shade := TextureRect.new()
	top_shade.texture = UiKit.gradient_texture(
		[Color(UiKit.BG, 0.95), Color(UiKit.BG, 0.8), Color(UiKit.BG, 0.0)], [0.0, 0.5, 1.0])
	top_shade.stretch_mode = TextureRect.STRETCH_SCALE
	top_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_shade.offset_bottom = 260.0
	_root.add_child(top_shade)

	# The fighter goes under the columns, so its light can spill behind them
	var hero: Control = _hero()
	_root.add_child(hero)

	_margin = UiKit.safe_margin()
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)
	_root.resized.connect(_fit_width)
	_fit_width()
	var page := VBoxContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation", 0)
	_margin.add_child(page)
	var top: Control = _top_bar()
	page.add_child(top)
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	var left: VBoxContainer = _column()
	_fill_left(left)
	body.add_child(left)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(gap)
	_right = _column()
	body.add_child(_right)
	_fill_right()

	var version := UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1"), 20, Color(UiKit.TEXT_DIM, 0.8))
	UiKit.place(version, Vector2(1, 1), Vector2(-UiKit.SAFE_X - 200, -50), Vector2(200, 28))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(version)

	# Entrance: the fighter first, then the columns slide in from their sides
	UiKit.animate_in(hero, 0.05, Vector2(0, 60), 0.5)
	UiKit.animate_in(top, 0.15, Vector2(0, -60))
	UiKit.animate_in(left, 0.2, Vector2(-120, 0), 0.5)
	UiKit.animate_in(_right, 0.3, Vector2(120, 0), 0.5)
	var ended: Dictionary = PlayerProfile.take_season_report()
	if not ended.is_empty():
		_root.add_child(SeasonEndPopup.new(ended))


## Keeps the layout at most CONTENT_W wide, and always inside the safe margins.
func _fit_width() -> void:
	var side: int = maxi(UiKit.SAFE_X, int((_root.size.x - CONTENT_W) / 2.0))
	for key: String in ["margin_left", "margin_right"]:
		_margin.add_theme_constant_override(key, side)


func _column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size = Vector2(COLUMN_W, COLUMN_H)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 18)
	return col


# --- Top bar ----------------------------------------------------------------------

func _top_bar() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 18)
	bar.custom_minimum_size.y = TOP_BAR_H
	bar.add_child(GameArt.avatar(_main_fighter(), p.border, TOP_BAR_H))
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


# --- Left: logo, today, and the places to go ----------------------------------------

func _fill_left(col: VBoxContainer) -> void:
	var logo_tex: Texture2D = GameArt.ui("logo")
	if logo_tex != null:
		_logo = GameArt.rect(logo_tex, Vector2(COLUMN_W, 228))
	else:
		_logo = UiKit.label("ARENA\nRICOCHET", 90, UiKit.ACCENT, 22)
	col.add_child(_logo)
	col.add_child(_today_card())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	for entry: Array in [["SHOP", func() -> void: shop_pressed.emit()], ["PROGRESS", func() -> void: progress_pressed.emit()]]:
		var b: Button = UiKit.button(entry[0], entry[1], 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 32)
		row.add_child(b)
	col.add_child(row)


## Today's three challenges, without opening another screen.
func _today_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var card: PanelContainer = UiKit.framed_card(UiKit.ACCENT_2)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	card.add_child(box)
	box.add_child(_centered("DAILY CHALLENGES", 30, UiKit.ACCENT_2))
	for c: Dictionary in p.daily:
		var def: Dictionary = EconomyCatalog.challenge(c["id"])
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var name_label := UiKit.label(String(def["text"]), 22, UiKit.GOOD if c["done"] else UiKit.TEXT)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size.x = COLUMN_W - 70.0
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
	return card


# --- Right: season, Drops and the ways to play --------------------------------------

func _fill_right() -> void:
	for c: Node in _right.get_children():
		c.queue_free()
	_right.add_child(_season_button())
	_right.add_child(_drop_card())
	var online: Button = UiKit.primary_button("PLAY ONLINE", func() -> void: online_pressed.emit(), COLUMN_W, UiKit.GOOD)
	online.custom_minimum_size.y = 126
	online.add_theme_font_size_override("font_size", 46)
	_right.add_child(online)
	var play: Button = UiKit.primary_button("PLAY", func() -> void: start_pressed.emit(), COLUMN_W)
	play.custom_minimum_size.y = 164
	play.add_theme_font_size_override("font_size", 76)
	_right.add_child(play)


## The season pass: your tier and how many rewards are waiting.
func _season_button() -> Button:
	var p: PlayerProgress = PlayerProfile.data
	var waiting: int = p.unclaimed_tiers().size() + p.fighter_picks
	var text: String = "SEASON %d  •  TIER %d" % [p.season, p.pass_tier()]
	if waiting > 0:
		text = "SEASON %d  •  %d TO CLAIM" % [p.season, waiting]
	var b: Button = UiKit.button(text, func() -> void: season_pressed.emit(SeasonScreen.Tab.PASS), COLUMN_W)
	b.add_theme_font_size_override("font_size", 32)
	b.add_theme_color_override("font_color", UiKit.GOOD if waiting > 0 else UiKit.ACCENT)
	return b


## The Drops you can open now, or how to get the next one.
func _drop_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var ready_now: bool = p.drops_pending > 0
	var card: PanelContainer = UiKit.framed_card(UiKit.GOOD if ready_now else UiKit.ACCENT_2)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	var chest: TextureRect = GameArt.rect(GameArt.ui("drop_closed"), Vector2(180, 172))
	chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chest)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var next_win: int = 0
	for w: int in EconomyCatalog.DROP_WINS:
		if p.wins_today < w:
			next_win = w - p.wins_today
			break
	if ready_now:
		words.add_child(_centered("%d DROP%s READY" % [p.drops_pending, "" if p.drops_pending == 1 else "S"], 28, UiKit.GOOD))
		var open: Button = UiKit.primary_button("OPEN", _open_drops, 0, UiKit.GOOD)
		open.custom_minimum_size.y = 92
		open.add_theme_font_size_override("font_size", 36)
		words.add_child(open)
		var tw: Tween = chest.create_tween().set_loops()
		tw.tween_callback(func() -> void: chest.pivot_offset = chest.size / 2.0)
		tw.tween_interval(1.4)
		for a: float in [0.09, -0.09, 0.06, 0.0]:
			tw.tween_property(chest, "rotation", a, 0.07)
	else:
		words.add_child(UiKit.label("FREE DROP", 32, UiKit.GOOD, 6))
		words.add_child(UiKit.label("in %d more win%s" % [next_win, "" if next_win == 1 else "s"] if next_win > 0 else "Next one tomorrow", 24, UiKit.TEXT))
		chest.modulate = Color(0.75, 0.75, 0.8)
	return card


func _open_drops() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(_fill_right)
	_root.add_child(popup)


func _centered(text: String, size: int, color: Color, outline: int = 6) -> Label:
	var l := UiKit.label(text, size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The player's main (most played); before any match, the selected fighter.
func _main_fighter() -> String:
	var id: String = PlayerStats.most_played()
	return id if id != "" else GameSettings.player_character


## Your main, full size in the middle of the screen. Tapping it, or CHANGE,
## opens the fighter select.
func _hero() -> Control:
	var id: String = _main_fighter()
	var accent: Color = CharacterRoster.accent(id)
	var record: Dictionary = PlayerStats.for_character(id)
	var hero := VBoxContainer.new()
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_theme_constant_override("separation", 0)
	hero.anchor_left = 0.5
	hero.anchor_right = 0.5
	hero.anchor_bottom = 1.0
	hero.offset_left = -HERO_W / 2.0
	hero.offset_right = HERO_W / 2.0
	hero.offset_top = UiKit.SAFE_Y + TOP_BAR_H - 10.0
	hero.offset_bottom = -UiKit.SAFE_Y
	var stage := HeroStage.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero.add_child(stage)
	stage.set_character(id, false)
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.pressed.connect(func() -> void: fighter_pressed.emit())
	UiKit.full_rect(tap)
	stage.add_child(tap)
	hero.add_child(_centered(CharacterRoster.display_name(id), 60, accent.lightened(0.3), 14))
	hero.add_child(_centered("%s  •  MASTERY %d  •  %d WINS  •  %d KOs" % [
		"YOUR MAIN" if PlayerStats.most_played() != "" else "YOUR FIGHTER",
		PlayerProfile.data.mastery_level_of(id), record["wins"], record["kos"]], 22, UiKit.TEXT))
	var space := Control.new()
	space.custom_minimum_size.y = 12
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(space)
	var change: Button = UiKit.button("CHANGE", func() -> void: fighter_pressed.emit(), 300)
	change.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	change.custom_minimum_size.y = 80
	change.add_theme_font_size_override("font_size", 28)
	hero.add_child(change)
	return hero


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
