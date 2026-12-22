class_name MainMenu
extends Node
## Title screen (D-052, from Conor's mock-up). Three zones over a living stone
## hall: who you are and what you own along the top; logo, BATTLE!, the mode
## picker and the free Drop on the left, your fighter in the middle, today's
## challenges and the season on the right; the tab bar along the bottom.

## Solo battle with the last used mode, arena and bots.
signal battle_pressed
## Change what a solo battle is.
signal setup_pressed
## Online: true goes straight into the quick match queue, false opens the rooms.
signal online_pressed(quick: bool)
signal settings_pressed
signal missions_pressed
signal progress_pressed
signal shop_pressed
signal fighter_pressed
signal season_pressed(tab: int)

const CONTENT_W: float = 2060.0
const SIDE_MIN: float = 72.0
const LEFT_W: float = 640.0
const RIGHT_W: float = 420.0
const TOP_Y: float = 28.0
const TOP_H: float = 104.0
const NAV_H: float = 136.0
const NAV_GAP: float = 20.0
const HERO_W: float = 620.0
const PLATE_H: float = 190.0

const TOXIC: Color = Color("86ff2e")
const PLAY_MODES: Array[Array] = [["solo", "SOLO"], ["online", "ONLINE"], ["private", "PRIVATE MATCH"]]

var _logo: Control
var _t: float = 0.0
var _root: Control
var _scene: LobbyScene
var _hero: Control
var _stage: HeroStage
var _top: Control
var _left: VBoxContainer
var _right: VBoxContainer
var _nav: Control
var _version: Label
var _badge: PanelContainer  # Drops waiting, on the MISSIONS tab
var _mode_buttons: Dictionary = {}
var _mode_note: Button
var _drop_holder: Control
var _show_missions: bool = false


func _ready() -> void:
	PlayerProfile.refresh()
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	_root = UiKit.full_rect(Control.new())
	_root.theme = UiKit.theme()
	ui.add_child(_root)

	_scene = LobbyScene.new(CharacterRoster.accent(GameSettings.player_character))
	_root.add_child(_scene)
	_root.add_child(_shade(Control.PRESET_TOP_WIDE, 190.0, [Color(UiKit.BG, 0.9), Color(UiKit.BG, 0.0)]))
	_root.add_child(_shade(Control.PRESET_BOTTOM_WIDE, 230.0, [Color(UiKit.BG, 0.0), Color(UiKit.BG, 0.9)]))
	_build_hero()
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top)
	_left = _column()
	_build_left()
	_right = _column()
	_nav = _build_nav()
	_root.add_child(_nav)
	_version = UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1"), 16, Color(UiKit.TEXT_DIM, 0.7))
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_version)
	_show_missions = _missions_done() < PlayerProfile.data.daily.size()
	_refresh()
	_root.resized.connect(_place)
	_place()

	# Entrance: the fighter first, then everything slides in from its own side
	UiKit.animate_in(_hero, 0.05, Vector2(0, 60), 0.5)
	UiKit.animate_in(_top, 0.15, Vector2(0, -80))
	UiKit.animate_in(_left, 0.2, Vector2(-160, 0), 0.5)
	UiKit.animate_in(_right, 0.3, Vector2(160, 0), 0.5)
	UiKit.animate_in(_nav, 0.25, Vector2(0, 160), 0.5)
	var ended: Dictionary = PlayerProfile.take_season_report()
	if not ended.is_empty():
		_root.add_child(SeasonEndPopup.new(ended))


## What BATTLE! starts: ONLINE until the player picks something else (Conor).
## With no public server yet, bots fill the quick match after a short wait.
static func play_mode() -> String:
	return GameSettings.play_mode if GameSettings.play_mode != "" else "online"


# --- Layout -----------------------------------------------------------------------

func _shade(preset: Control.LayoutPreset, height: float, colors: Array[Color]) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiKit.gradient_texture(colors, [0.0, 1.0])
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(preset)
	if preset == Control.PRESET_TOP_WIDE:
		r.offset_bottom = height
	else:
		r.offset_top = -height
	return r


func _column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	_root.add_child(col)
	return col


## Places the zones: inside the safe margins, at most CONTENT_W wide.
func _place() -> void:
	var view: Vector2 = _root.size
	var side: float = maxf(SIDE_MIN, (view.x - CONTENT_W) / 2.0)
	var width: float = view.x - side * 2.0
	_rect(_top, Rect2(side, TOP_Y, width, TOP_H))
	var nav_y: float = view.y - NAV_H - NAV_GAP
	_rect(_nav, Rect2(side, nav_y, width, NAV_H))
	var body_y: float = TOP_Y + TOP_H + 8.0
	var body_h: float = nav_y - 14.0 - body_y
	_rect(_left, Rect2(side, body_y, LEFT_W, body_h))
	_rect(_right, Rect2(side + width - RIGHT_W, body_y, RIGHT_W, body_h))
	# The fighter stands in the middle of what is left, a little right of centre
	var free_from: float = side + LEFT_W
	var cx: float = (free_from + side + width - RIGHT_W) / 2.0
	var top_y: float = maxf(66.0, nav_y - 980.0)
	_rect(_hero, Rect2(cx - HERO_W / 2.0, top_y, HERO_W, nav_y - 14.0 - top_y))
	var feet: float = _hero.size.y - PLATE_H + 6.0
	_stage.position = Vector2.ZERO
	_stage.size = Vector2(HERO_W, feet / _stage.floor_at)
	_scene.spot = _hero.position + Vector2(HERO_W / 2.0, feet)
	_rect(_version, Rect2(side + width - 300.0, view.y - 20.0, 300.0, 18.0))


func _rect(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


## Rebuilds everything that shows numbers.
func _refresh() -> void:
	for holder: Node in [_top, _right, _drop_holder]:
		for c: Node in holder.get_children():
			c.queue_free()
	_top.add_child(UiKit.full_rect(_top_bar()))
	_drop_holder.add_child(_drop_card())
	_right.add_child(_missions_card())
	_right.add_child(_season_card())
	var drops: int = PlayerProfile.data.drops_pending
	_badge.visible = drops > 0
	for c: Node in _badge.get_children():
		c.queue_free()
	_badge.add_child(_centered(str(drops), 24, Color.WHITE, 0))
	_show_mode()


# --- Shared bits ------------------------------------------------------------------

func _centered(text: String, size: int, color: Color, outline: int = 6) -> Label:
	var l := UiKit.label(text, size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _icon(name: String, px: float) -> TextureRect:
	return GameArt.rect(GameArt.icon(name), Vector2(px, px))


## A button in the lobby's own shape.
func _box_button(text: String, box: LobbyBox, font_size: int, font_color: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	_dress(b, box)
	b.add_theme_font_size_override("font_size", font_size)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, font_color)
	return b


func _dress(b: Button, box: LobbyBox) -> void:
	var hover: LobbyBox = box.held()
	hover.pressed = false
	hover.top = box.top.lightened(0.12)
	hover.bottom = box.bottom.lightened(0.08)
	hover.set_margins(Vector2(box.content_margin_left, box.content_margin_top))
	b.add_theme_stylebox_override("normal", box)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", box.held())
	b.add_theme_stylebox_override("hover_pressed", box.held())


static func _gold(cut: Vector2, lip: float) -> LobbyBox:
	var box: LobbyBox = LobbyBox.make(Color("ffd94a"), Color("f48a12"), Color("fff0a8"), cut)
	box.lip = lip
	box.lip_color = Color("8f3d06")
	box.shine = 0.2
	return box


## Fills a button or panel with a row that ignores touches.
func _row_in(parent: Control, margin: Vector2 = Vector2(20, 0), gap: int = 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)
	UiKit.full_rect(row)
	row.offset_left = margin.x
	row.offset_right = -margin.x
	row.offset_top = margin.y
	row.offset_bottom = -margin.y
	parent.add_child(row)
	return row


func _text_stack(lines: Array[Label], gap: int = -4) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", gap)
	for l: Label in lines:
		box.add_child(l)
	return box


# --- Top bar ------------------------------------------------------------------------

func _top_bar() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 16)
	bar.add_child(GameArt.avatar(GameSettings.player_character, p.border, TOP_H))
	bar.add_child(_text_stack([UiKit.label(Online.player_name(), 34, UiKit.TEXT, 8),
		UiKit.label(PlayerProgress.title_text(p.title), 24, UiKit.ACCENT, 6)], -2))
	bar.add_child(_rank_button())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(gap)

	var level := HBoxContainer.new()
	level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level.add_theme_constant_override("separation", 8)
	level.add_child(GameArt.rect(GameArt.ui("star"), Vector2(56, 56)))
	var stack: VBoxContainer = _text_stack([UiKit.label("LEVEL %d" % p.level, 26, UiKit.ACCENT_2, 6)], 2)
	var xp: Control = UiKit.progress_bar(float(p.xp) / float(p.xp_needed()), UiKit.ACCENT_2, 14)
	xp.custom_minimum_size.x = 140
	stack.add_child(xp)
	level.add_child(stack)
	bar.add_child(level)
	var purse := PanelContainer.new()
	purse.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(20, 6)))
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	purse.custom_minimum_size.y = 76
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", 26)
	money.add_child(UiKit.currency(p.coins, false, 32))
	money.add_child(UiKit.currency(p.gems, true, 32))
	purse.add_child(money)
	bar.add_child(purse)
	var gear: Button = _box_button("", LobbyBox.panel(), 20, UiKit.TEXT, func() -> void: settings_pressed.emit())
	gear.custom_minimum_size = Vector2(88, 88)
	gear.name = "Gear"
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gear_icon: TextureRect = _icon("gear", 60)
	UiKit.full_rect(gear_icon)
	gear_icon.offset_left = 13
	gear_icon.offset_top = 13
	gear_icon.offset_right = -13
	gear_icon.offset_bottom = -13
	gear.add_child(gear_icon)
	bar.add_child(gear)
	return bar


## Your rank and Trophies; opens the RANK tab.
func _rank_button() -> Control:
	var trophies: int = PlayerProfile.data.trophies
	var rank_name: String = SeasonCatalog.rank_name(trophies)
	var b: Button = _box_button("", LobbyBox.panel(), 20, UiKit.TEXT, func() -> void: season_pressed.emit(SeasonScreen.Tab.RANK))
	b.custom_minimum_size = Vector2(310, 92)
	b.name = "Rank"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row: HBoxContainer = _row_in(b, Vector2(16, 0))
	row.add_child(RankBadge.new(trophies, 80.0))
	row.add_child(_text_stack([UiKit.label(rank_name, 28 if rank_name.length() < 12 else 24, UiKit.readable(SeasonCatalog.rank_color(trophies)), 6),
		UiKit.label("%s TROPHIES" % UiKit.thousands(trophies), 20, UiKit.TEXT)]))
	return b


# --- Left: logo, BATTLE!, how to play, the free Drop ----------------------------------

func _build_left() -> void:
	var logo_tex: Texture2D = GameArt.ui("logo")
	if logo_tex != null:
		_logo = GameArt.rect(logo_tex, Vector2(LEFT_W, 236))
	else:
		_logo = UiKit.label("ARENA\nRICOCHET", 90, UiKit.ACCENT, 22)
	_left.add_child(_logo)
	_left.add_child(_battle_button())
	_left.add_child(_mode_picker())
	_mode_note = Button.new()
	_mode_note.flat = true
	_mode_note.name = "ModeNote"
	_mode_note.focus_mode = Control.FOCUS_NONE
	_mode_note.clip_text = true  # never widens the column
	_mode_note.custom_minimum_size.y = 48
	_mode_note.add_theme_font_size_override("font_size", 20)
	_mode_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_mode_note.add_theme_constant_override("outline_size", 7)
	for key: String in ["normal", "hover", "pressed"]:
		_mode_note.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	_mode_note.pressed.connect(func() -> void:
		if play_mode() == "solo":
			setup_pressed.emit()
		else:
			online_pressed.emit(false))
	_left.add_child(_mode_note)
	_drop_holder = VBoxContainer.new()
	_drop_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_holder.custom_minimum_size.y = 136
	_left.add_child(_drop_holder)


func _battle_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_battle)
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var plate := StyleBoxTexture.new()  # Conor's painted plate
		plate.texture = GameArt.ui("button_battle")
		if key == "hover":
			plate.modulate_color = Color(1.08, 1.08, 1.08)
		elif key != "normal":
			plate.modulate_color = Color(0.84, 0.84, 0.84)
		b.add_theme_stylebox_override(key, plate)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.custom_minimum_size = Vector2(LEFT_W, 168)
	b.set_meta("sfx", "ui_confirm")
	b.name = "Battle"
	var fx := BattleGlow.new()
	fx.show_behind_parent = true
	UiKit.full_rect(fx)
	b.add_child(fx)
	var row: HBoxContainer = _row_in(b, Vector2(40, 0), 24)
	row.offset_bottom = -18
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_icon("battle", 104))
	var text: Label = UiKit.label("BATTLE!", 92, Color("3a1700"), 8)
	text.add_theme_color_override("font_outline_color", Color(1, 0.93, 0.6, 0.55))
	var slanted := FontVariation.new()
	slanted.base_font = UiKit.font()
	slanted.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
	text.add_theme_font_override("font", slanted)
	row.add_child(text)
	b.button_down.connect(func() -> void: row.position.y += 12.0)
	b.button_up.connect(func() -> void: row.position.y -= 12.0)
	var gleam := Gleam.new()
	UiKit.full_rect(gleam)
	b.add_child(gleam)
	return b


## Starts whatever the mode picker says. A fighter whose free week has ended
## can't fight, so that opens HEROES instead.
func _battle() -> void:
	if not PlayerProfile.data.can_play(GameSettings.player_character):
		fighter_pressed.emit()
		return
	match play_mode():
		"solo":
			battle_pressed.emit()
		"online":
			online_pressed.emit(true)
		_:
			online_pressed.emit(false)


func _mode_picker() -> Control:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", LobbyBox.make(Color("222b42f5"), Color("121828f5"), Color("6b7a9e"), Vector2(24, 999), Vector2(6, 6)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	holder.add_child(row)
	for m: Array in PLAY_MODES:
		var id: String = m[0]
		var b: Button = _box_button(m[1], LobbyBox.panel(), 27, UiKit.TEXT, func() -> void:
			GameSettings.play_mode = id
			GameSettings.save_settings()
			_show_mode())
		b.custom_minimum_size.y = 68
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.5 if id == "private" else 1.0
		b.set_meta("sfx", "ui_select")
		b.name = id.capitalize()
		_mode_buttons[id] = b
		row.add_child(b)
	return holder


func _show_mode() -> void:
	var now: String = play_mode()
	for id: String in _mode_buttons:
		var b: Button = _mode_buttons[id]
		if id == now:
			var lit: LobbyBox = LobbyBox.make(Color("4f9a1c"), Color("1d4a0c"), TOXIC, Vector2(22, 999), Vector2(8, 4))
			lit.glow = Color(TOXIC, 0.3)
			lit.glow_size = 9.0
			lit.shine = 0.12
			_dress(b, lit)
		else:
			var plain := StyleBoxEmpty.new()
			for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(key, plain)
	match now:
		"solo":
			_mode_note.text = "%s   ›  CHANGE" % _solo_text()
		"online":
			_mode_note.text = "WORLDWIDE SERVERS OPEN SOON. BOTS FILL IN FOR NOW" if Online.uses_own_phone() else "QUICK MATCH, UP TO %d PLAYERS   ›  MORE" % NetProtocol.QUICK_SEATS
		_:
			_mode_note.text = "FRIENDS ON YOUR WI-FI, WITH A ROOM CODE" if Online.uses_own_phone() else "PLAY WITH FRIENDS, WITH A ROOM CODE"


## "ELIMINATION  •  LAVA FORGE  •  3 BOTS": what a solo battle will be.
static func _solo_text() -> String:
	var mode_name: String = "CAPTURE" if GameSettings.paint_mode == GameSettings.PAINT_CAPTURE else "ELIMINATION"
	var arena: String = "RANDOM ARENA"
	for a: Dictionary in ArenaLayout.ARENAS:
		if a["id"] == GameSettings.arena_id:
			arena = String(a["name"]).to_upper()
	return "%s  •  %s  •  %d BOT%s" % [mode_name, arena, GameSettings.opponent_count, "" if GameSettings.opponent_count == 1 else "S"]


## The Drops you can open now, or how to get the next one.
func _drop_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var ready_now: bool = p.drops_pending > 0
	var next_win: int = 0
	for w: int in EconomyCatalog.DROP_WINS:
		if p.wins_today < w:
			next_win = w - p.wins_today
			break
	var box: LobbyBox = LobbyBox.make(Color("28324cf2"), Color("121828f2"), TOXIC if ready_now else Color("6b7a9e"), Vector2(30, 999))
	if ready_now:
		box.glow = Color(TOXIC, 0.3)
	var card: Button = _box_button("", box, 20, UiKit.TEXT, _open_drops if ready_now else func() -> void: missions_pressed.emit())
	card.custom_minimum_size = Vector2(LEFT_W - 100.0, 112)
	card.name = "Drop"
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	var row: HBoxContainer = _row_in(card, Vector2(12, -14), 18)
	row.offset_right = -36
	var chest: TextureRect = GameArt.rect(GameArt.ui("drop_closed"), Vector2(160, 140))
	row.add_child(chest)
	var words: VBoxContainer = _text_stack([
		UiKit.label("%d DROP%s READY" % [p.drops_pending, "" if p.drops_pending == 1 else "S"] if ready_now else "FREE DROP", 32, TOXIC, 7),
		UiKit.label("Tap the chest to open" if ready_now else ("In %d more win%s" % [next_win, "" if next_win == 1 else "s"] if next_win > 0 else "Next one tomorrow"), 24, UiKit.TEXT, 4)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	if ready_now:
		var tw: Tween = chest.create_tween().set_loops()
		tw.tween_callback(func() -> void: chest.pivot_offset = chest.size / 2.0)
		tw.tween_interval(1.4)
		for a: float in [0.09, -0.09, 0.06, 0.0]:
			tw.tween_property(chest, "rotation", a, 0.07)
	return card


func _open_drops() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(_refresh)
	_root.add_child(popup)


# --- Middle: your fighter --------------------------------------------------------------

## The selected fighter, standing on the circle painted in the room. Tapping it opens HEROES.
func _build_hero() -> void:
	var id: String = GameSettings.player_character
	var accent: Color = CharacterRoster.accent(id)
	_hero = Control.new()
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hero)
	_stage = HeroStage.new()
	_stage.spotlight = false
	_stage.floor_tilt = 0.18  # as flat as the painted circle
	_hero.add_child(_stage)
	_stage.set_character(id, false)

	var shade := GameArt.rect(HeroStage._radial_texture())  # keeps the name readable over the lit floor
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.modulate = Color(0, 0, 0, 0.8)
	shade.anchor_left = 0.5
	shade.anchor_right = 0.5
	shade.anchor_top = 1.0
	shade.anchor_bottom = 1.0
	shade.offset_left = -270
	shade.offset_right = 270
	shade.offset_top = -PLATE_H - 10.0
	shade.offset_bottom = 0
	_hero.add_child(shade)
	var plate := VBoxContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_constant_override("separation", -4)
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_left = -230
	plate.offset_right = 230
	plate.offset_top = -PLATE_H
	plate.alignment = BoxContainer.ALIGNMENT_END
	_hero.add_child(plate)
	plate.add_child(_centered(CharacterRoster.display_name(id), 60, UiKit.readable(accent).lightened(0.1), 16))
	plate.add_child(_centered("MASTERY %d" % PlayerProfile.data.mastery_level_of(id), 26, UiKit.ACCENT, 8))
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", LobbyBox.make(Color("1c2436f2"), Color("0e1420f2"), UiKit.readable(accent), Vector2(16, 16), Vector2(14, 6)))
	plate.add_child(card)
	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stats)
	var record: Dictionary = PlayerStats.for_character(id)
	for entry: Array in [["WINS", str(record["wins"])], ["KOs", str(record["kos"])], ["K/D", "%.1f" % PlayerStats.kd(id)]]:
		var cell: VBoxContainer = _text_stack([_centered(entry[1], 34, UiKit.TEXT), _centered(entry[0], 18, UiKit.TEXT_DIM, 0)], -6)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(cell)

	var tap := Button.new()
	tap.flat = true
	tap.name = "Fighter"
	tap.focus_mode = Control.FOCUS_NONE
	tap.pressed.connect(func() -> void: fighter_pressed.emit())
	UiKit.full_rect(tap)
	_hero.add_child(tap)


# --- Right: today's challenges and the season ---------------------------------------------

func _missions_done() -> int:
	return PlayerProfile.data.daily.filter(func(c: Dictionary) -> bool: return c["done"]).size()


## Today's challenges: a count you can open up into the full list.
func _missions_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var done: int = _missions_done()
	var all_done: bool = done >= p.daily.size()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(24, 16)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(_icon("flag", 44))
	head.add_child(UiKit.label("DAILY CHALLENGES", 29, UiKit.TEXT, 6))
	box.add_child(head)

	var count_box: LobbyBox = LobbyBox.make(Color("0e1420"), Color("0e1420"), Color(TOXIC if all_done else UiKit.ACCENT, 0.5), Vector2(10, 10))
	count_box.shine = 0.0
	count_box.rim_width = 2.0
	var count: Button = _box_button("", count_box, 20, UiKit.TEXT, func() -> void:
		_show_missions = not _show_missions
		_refresh())
	count.custom_minimum_size.y = 62
	count.name = "Count"
	var row: HBoxContainer = _row_in(count, Vector2(16, 0), 10)
	if all_done:
		row.add_child(_icon("check", 40))
	var text := UiKit.label("%d/%d COMPLETE" % [done, p.daily.size()], 28, TOXIC if all_done else UiKit.TEXT, 5)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	var arrow := Chevron.new()
	arrow.up = _show_missions
	row.add_child(arrow)
	box.add_child(count)

	if _show_missions:
		for c: Dictionary in p.daily:
			box.add_child(_mission_row(c))
	else:
		var weekly_done: int = p.weekly.filter(func(c: Dictionary) -> bool: return c["done"]).size()
		box.add_child(_centered("WEEKLY  %d/%d" % [weekly_done, p.weekly.size()], 24, UiKit.TEXT))
		box.add_child(UiKit.progress_bar(float(weekly_done) / float(maxi(1, p.weekly.size())), UiKit.ACCENT, 14))
		var bonus := HBoxContainer.new()
		bonus.alignment = BoxContainer.ALIGNMENT_CENTER
		bonus.add_child(UiKit.label("BONUS PAID" if p.weekly_bonus_claimed else "FINISH ALL FOR", 20, UiKit.TEXT_DIM))
		bonus.add_child(UiKit.currency(EconomyCatalog.WEEKLY_SET_BONUS, false, 26, UiKit.COIN))
		box.add_child(bonus)
	var all: Button = _box_button("VIEW ALL  ›", LobbyBox.panel(), 24, UiKit.ACCENT_2, func() -> void: missions_pressed.emit())
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		all.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	all.custom_minimum_size.y = 48
	all.name = "ViewAll"
	box.add_child(all)
	return card


func _mission_row(c: Dictionary) -> Control:
	var def: Dictionary = EconomyCatalog.challenge(c["id"])
	var col: Color = TOXIC if c["done"] else UiKit.ACCENT
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var name_label := UiKit.label(String(def["text"]), 20, TOXIC if c["done"] else UiKit.TEXT)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size.x = RIGHT_W - 50.0
	row.add_child(name_label)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var bar: Control = UiKit.progress_bar(float(c["progress"]) / float(def["target"]), col, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	if c["done"]:
		line.add_child(UiKit.label("DONE", 20, TOXIC))
	else:
		line.add_child(UiKit.currency(EconomyCatalog.DAILY_COINS, false, 20, UiKit.COIN))
	row.add_child(line)
	return row


## The season pass: the next reward, or CLAIM REWARD when some are waiting.
func _season_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var tier: int = p.pass_tier()
	var waiting: int = p.unclaimed_tiers().size() + p.fighter_picks
	var card := PanelContainer.new()
	var skin: LobbyBox = LobbyBox.panel(Vector2(24, 14))
	if waiting > 0:
		skin.rim = UiKit.ACCENT
		skin.glow = Color(UiKit.ACCENT, 0.25)
	card.add_theme_stylebox_override("panel", skin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(_centered("SEASON %d  •  TIER %d" % [p.season, tier], 27, UiKit.ACCENT))
	if waiting > 0:
		var claim: Button = _box_button("CLAIM %d REWARD%s" % [waiting, "" if waiting == 1 else "S"], _gold(Vector2(16, 16), 9.0), 30, Color("3a1700"),
			func() -> void: season_pressed.emit(SeasonScreen.Tab.PASS))
		claim.custom_minimum_size.y = 84
		box.add_child(claim)
		return card
	if tier < SeasonCatalog.PASS_TIERS:
		var from: int = SeasonCatalog.total_xp(tier)
		var need: int = SeasonCatalog.total_xp(tier + 1) - from
		box.add_child(UiKit.progress_bar(float(p.pass_xp - from) / float(need), UiKit.ACCENT, 14))
		box.add_child(_centered("Next reward in %s XP" % UiKit.thousands(need - (p.pass_xp - from)), 20, UiKit.TEXT, 0))
	else:
		box.add_child(_centered("Every tier finished", 20, UiKit.TEXT, 0))
	var open: Button = Button.new()
	open.flat = true
	open.name = "Season"
	open.focus_mode = Control.FOCUS_NONE
	open.pressed.connect(func() -> void: season_pressed.emit(SeasonScreen.Tab.PASS))
	card.add_child(open)
	return card


# --- Tab bar -------------------------------------------------------------------------------

func _build_nav() -> Control:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 8)
	var tabs: Array[Array] = [
		["home", "HOME", func() -> void: pass],
		["heroes", "HEROES", func() -> void: fighter_pressed.emit()],
		["missions", "MISSIONS", func() -> void: missions_pressed.emit()],
		["shop", "SHOP", func() -> void: shop_pressed.emit()],
		["progress", "PROGRESS", func() -> void: progress_pressed.emit()],
	]
	for t: Array in tabs:
		var here: bool = t[0] == "home"
		var skin: LobbyBox = _gold(Vector2(20, 20), 10.0) if here else LobbyBox.make(Color("323d59"), Color("171e30"), Color("7a89ad"), Vector2(20, 20))
		skin.lip = 10.0
		if here:
			skin.glow = Color(UiKit.ACCENT, 0.22)
		var b: Button = _box_button("", skin, 20, UiKit.TEXT, t[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var box: VBoxContainer = _text_stack([], -2)
		UiKit.full_rect(box)
		box.offset_bottom = -12
		var pic: TextureRect = _icon(t[0], 66)
		box.add_child(pic)
		box.add_child(_centered(t[1], 27, UiKit.TEXT, 9))
		b.add_child(box)
		b.name = String(t[1]).capitalize()
		if t[0] == "missions":
			_badge = PanelContainer.new()
			_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dot := StyleBoxFlat.new()
			dot.bg_color = Color("e8232f")
			dot.border_color = Color.WHITE
			dot.set_border_width_all(3)
			dot.set_corner_radius_all(22)
			_badge.add_theme_stylebox_override("panel", dot)
			_badge.custom_minimum_size = Vector2(44, 44)
			_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_badge.offset_left = -58
			_badge.offset_right = -14
			_badge.offset_top = -8
			_badge.offset_bottom = 36
			b.add_child(_badge)
		bar.add_child(b)
	return bar


## Light spilling out from behind BATTLE!, pulsing slowly.
class BattleGlow extends Control:
	var _t: float = 0.0
	var _soft: Texture2D = HeroStage._radial_texture()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var k: float = 0.5 + 0.5 * sin(_t * 2.4)
		var grow := Vector2(150, 150) * (0.85 + 0.2 * k)
		var edge: PackedVector2Array = LobbyBox.shape(Rect2(Vector2.ZERO, size), Vector2(57, 999))
		edge.append_array([edge[0], edge[1]])
		for i: int in 5:
			draw_polyline(edge, Color(1.0, 0.5, 0.08, 0.07 + 0.05 * k), 6.0 * (i + 1), true)
		draw_texture_rect(_soft, Rect2(-grow, size + grow * 2.0), false, Color(1.0, 0.5, 0.08, 0.7 + 0.3 * k))


## A streak of light that crosses BATTLE! every few seconds.
class Gleam extends Control:
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t = fmod(_t + delta, 3.6)
		queue_redraw()

	func _draw() -> void:
		var k: float = _t / 0.8
		if k > 1.0:
			return
		var x: float = lerpf(70.0, size.x - 130.0, k)
		var col := Color(1, 1, 0.85, 0.5 * sin(k * PI))
		var y0: float = 8.0
		var y1: float = size.y - 26.0
		var clear := Color(col, 0.0)
		draw_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x + 34, y0), Vector2(x + 4, y1), Vector2(x - 30, y1)]), PackedColorArray([clear, col, col, clear]))
		draw_polygon(PackedVector2Array([Vector2(x + 34, y0), Vector2(x + 68, y0), Vector2(x + 38, y1), Vector2(x + 4, y1)]), PackedColorArray([col, clear, clear, col]))


## The open or close arrow on the challenges count.
class Chevron extends Control:
	var up: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(30, 30)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var d: float = -7.0 if up else 7.0
		var c: Vector2 = size / 2.0
		draw_polyline(PackedVector2Array([c + Vector2(-11, -d), c + Vector2(0, d), c + Vector2(11, -d)]), UiKit.ACCENT_2, 5.0, true)


func _process(delta: float) -> void:
	_t += delta
	# Gentle idle motion on the logo
	if _logo == null or _left.modulate.a < 0.99:
		return
	_logo.pivot_offset = _logo.size / 2.0
	_logo.rotation = sin(_t * 1.3) * 0.010
	_logo.scale = Vector2.ONE * (1.0 + 0.014 * sin(_t * 2.1))
