class_name MainMenu
extends Node
## Title screen (D-052, from Conor's mock-up). Three zones over a living stone
## hall: who you are and what you own along the top; logo, BATTLE!, the mode
## picker and the free Drop on the left, your fighter in the middle, today's
## challenges and the season on the right; the tab bar along the bottom.

## BATTLE!, or the line that says what it starts: mode, arena and hero first.
signal setup_pressed
## The big button; everything else that starts a battle is `setup_pressed`.
signal battle_pressed
## Your avatar and name.
signal profile_pressed
signal settings_pressed
## A tab along the bottom (LobbyTabs.TABS).
signal tab_picked(id: String)
signal missions_pressed
signal fighter_pressed
signal season_pressed(tab: int)
## The login gifts: tapped, or opened by themselves on a new day.
signal gifts_pressed
## The weekend event's card.
signal event_pressed

## Whether today's gift may open by itself; screenshot tours switch it off.
static var offer_gifts: bool = true
static var _offered_on: String = ""  # once a day; after that it's the card and its dot

const LEFT_W: float = 640.0
const RIGHT_W: float = 420.0
const TOP_Y: float = 28.0
const TOP_H: float = 104.0
const HERO_W: float = 700.0
const PLATE_H: float = 182.0
## How far up the name plate the soles are: the name covers the feet.
const FEET_UP: float = 104.0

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
var _nav: LobbyTabs
var _version: Label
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
	_right.add_theme_constant_override("separation", 20)
	_nav = LobbyTabs.new("home")
	_nav.picked.connect(func(id: String) -> void: tab_picked.emit(id))
	_root.add_child(_nav)
	_version = UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1"), 16, Color(UiKit.TEXT_DIM, 0.7))
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_version)
	# The event's card needs the room: the count then leads to MISSIONS
	_show_missions = _missions_done() < PlayerProfile.data.daily.size() and not _event_shown()
	_refresh()
	_root.resized.connect(_place)
	_place()

	# Entrance: the fighter first, then everything slides in from its own side
	UiKit.animate_in(_hero, 0.05, Vector2(0, 60), 0.5)
	UiKit.animate_in(_top, 0.15, Vector2(0, -80))
	UiKit.animate_in(_left, 0.2, Vector2(-160, 0), 0.5)
	UiKit.animate_in(_right, 0.3, Vector2(160, 0), 0.5)
	UiKit.animate_in(_nav, 0.25, Vector2(0, 160), 0.5)
	Account.changed.connect(_ask_which_save)
	var ended: Dictionary = PlayerProfile.take_season_report()
	if not ended.is_empty():
		var popup := SeasonEndPopup.new(ended)
		popup.closed.connect(_show_waiting)
		_root.add_child(popup)
	else:
		get_tree().create_timer(0.9).timeout.connect(_show_waiting)


## New fighters, ranks, titles and borders the player hasn't been shown yet.
func _show_waiting() -> void:
	if not is_queued_for_deletion() and not _ask_which_save():
		var reveal: RewardReveal = RewardReveal.open_waiting(self)
		if reveal != null:
			reveal.closed.connect(func(action: String) -> void:
				if action == "open_drop":
					_open_drops()
				else:
					_after_reveal())
		else:
			_what_next()


## Google Play leads to another account than this phone's: the player picks one.
func _ask_which_save() -> bool:
	if Account.state != Account.State.CHOICE or Account.choice_put_off or not get_tree().get_nodes_in_group("popup").is_empty():
		return false
	_root.add_child(AccountChoice.new(Account.choice))
	return true


## The fighter, title or border may have been switched in the reveal.
func _after_reveal() -> void:
	_stage.set_character(GameSettings.player_character, true, PlayerProfile.skin_of(GameSettings.player_character))
	_refresh()
	_what_next()


## Today's login gift first (the guided tour shows a new player theirs), then the
## notification question on the way back.
func _what_next() -> void:
	var notices: PackedStringArray = Account.take_notices() if get_tree().get_nodes_in_group("popup").all(func(n: Node) -> bool: return n.is_queued_for_deletion()) else PackedStringArray()
	if not notices.is_empty():
		var popup := NoticePopup.new(notices)
		popup.closed.connect(_what_next, CONNECT_DEFERRED)
		_root.add_child(popup)
	elif offer_gifts and not Tour.due() and not Tour.is_running() and _offered_on != PlayerProfile.data.day and PlayerProfile.data.gift_ready() \
			and int(PlayerProfile.data.counters.get("matches", 0)) > 0:
		_offered_on = PlayerProfile.data.day
		gifts_pressed.emit()
	else:
		_ask_reminders()


## Asks about notifications once there is something to come back for: after the
## first battle, never before the game has been seen (D-069). A new player is
## asked by the guided tour instead, right after the first daily gift.
func _ask_reminders() -> void:
	if not Tour.due() and not Tour.is_running() and int(PlayerProfile.data.counters.get("matches", 0)) > 0 and Reminders.should_ask() \
			and get_tree().get_nodes_in_group("popup").all(func(n: Node) -> bool: return n.is_queued_for_deletion()):
		_root.add_child(ReminderAsk.new())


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
	var side: float = LobbyTabs.side_space(view.x)
	var width: float = view.x - side * 2.0
	_rect(_top, Rect2(side, TOP_Y, width, TOP_H))
	_nav.fit(_root)
	var body_y: float = TOP_Y + TOP_H + 8.0
	var bottom: float = view.y - LobbyTabs.ROOM
	_rect(_left, Rect2(side, body_y, LEFT_W, bottom - body_y))
	_rect(_right, Rect2(side + width - RIGHT_W, body_y, RIGHT_W, bottom - body_y))
	# The fighter stands in the middle of what is left, a little right of centre
	var cx: float = (side + LEFT_W + side + width - RIGHT_W) / 2.0
	var hero_y: float = maxf(26.0, bottom - 1000.0)
	_rect(_hero, Rect2(cx - HERO_W / 2.0, hero_y, HERO_W, bottom - hero_y))
	var feet: float = _hero.size.y - FEET_UP
	_stage.position = Vector2.ZERO
	_stage.size = Vector2(HERO_W, feet / _stage.floor_at)
	_scene.spot = _hero.position + Vector2(HERO_W / 2.0, feet)
	_scene.front.position = Vector2.ZERO
	_rect(_version, Rect2(side + width - 300.0, view.y - 20.0, 300.0, 18.0))


func _rect(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


## Rebuilds everything that shows numbers.
func _refresh() -> void:
	for holder: Node in [_top, _right, _drop_holder]:
		for c: Node in holder.get_children():
			holder.remove_child(c)  # so the new ones keep their names
			c.queue_free()
	_top.add_child(UiKit.full_rect(_top_bar()))
	_drop_holder.add_child(_drop_card())
	if _event_shown():
		_right.add_child(_event_card())
	_right.add_theme_constant_override("separation", 14 if _event_shown() else 20)
	_right.add_child(_missions_card())
	_right.add_child(_season_card())
	if PlayerProfile.data.gifts_left():
		_right.add_child(_gifts_card())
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
	box.dress(b)
	b.add_theme_font_size_override("font_size", font_size)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, font_color)
	return b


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
	bar.add_child(_profile_panel())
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
	var money := Purse.new(32)
	money.add_theme_constant_override("separation", 26)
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
	RedDot.put(gear, Account.needs_attention)
	bar.add_child(gear)
	return bar


## Your avatar, name and title. The whole part opens PROFILE, where all three
## can be changed.
func _me() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var part := MarginContainer.new()  # lays the button over the row
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	part.add_child(row)
	var picture: Control = GameArt.avatar(p.avatar_id(), p.border, TOP_H)
	var edit := UiKit.label("EDIT", 15, UiKit.TEXT)
	var pill: StyleBoxFlat = UiKit.box(Color(UiKit.BG, 0.92), 9, UiKit.ACCENT_2, 2)
	pill.set_content_margin_all(1)
	edit.add_theme_stylebox_override("normal", pill)
	edit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(edit, Vector2(0.5, 1.0), Vector2(-28, -26), Vector2(56, 22))
	picture.add_child(edit)
	row.add_child(picture)
	row.add_child(_text_stack([UiKit.label(Online.player_name(), 32, UiKit.TEXT, 6),
		UiKit.label(PlayerProgress.title_text(p.title), 22, PlayerProgress.title_color(p.title), 5)], -2))
	var b := Button.new()
	b.name = "Profile"
	b.focus_mode = Control.FOCUS_NONE
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: profile_pressed.emit())
	part.add_child(b)
	RedDot.put(picture, func() -> bool: return Account.needs_attention() or Attention.looks(PlayerProfile.data) > 0, Vector2(12, 12))
	return part


## One plate for who you are: avatar, name and title, then your rank and
## Trophies, which open the RANK tab.
func _profile_panel() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var rank_col: Color = UiKit.readable(SeasonCatalog.rank_color(p.trophies))
	var skin: LobbyBox = LobbyBox.panel(Vector2(0, 0))
	skin.content_margin_left = 6
	skin.content_margin_right = 6
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", skin)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	plate.add_child(row)
	row.add_child(_me())
	var line := ColorRect.new()
	line.color = Color(rank_col, 0.45)
	line.custom_minimum_size = Vector2(3, 64)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var rank_name: String = SeasonCatalog.rank_name(p.trophies)
	var clear := LobbyBox.make(Color(rank_col, 0.16), Color(rank_col, 0.03), Color.TRANSPARENT, Vector2(14, 14))
	clear.rim_width = 0.0
	clear.shine = 0.0
	var b: Button = _box_button("", clear, 20, UiKit.TEXT, func() -> void: season_pressed.emit(SeasonScreen.Tab.RANK))
	b.name = "Rank"
	b.custom_minimum_size = Vector2(296, 88)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inside: HBoxContainer = _row_in(b, Vector2(8, 0))
	inside.add_child(RankBadge.new(p.trophies, 84.0))
	inside.add_child(_text_stack([UiKit.label(rank_name, 28 if rank_name.length() < 12 else 24, rank_col, 6),
		UiKit.label("%s TROPHIES" % UiKit.thousands(p.trophies), 20, UiKit.TEXT)]))
	row.add_child(b)
	return plate


# --- Left: logo, BATTLE!, how to play, the free Drop ----------------------------------

func _build_left() -> void:
	var logo_tex: Texture2D = GameArt.ui("logo")
	if logo_tex != null:
		_logo = GameArt.rect(logo_tex, Vector2(LEFT_W, 236))
	else:
		_logo = UiKit.label("SLAM\nSTONES", 90, UiKit.ACCENT, 22)
	_left.add_child(_logo)
	_left.add_child(_battle_button())
	_left.add_child(_mode_picker())
	_mode_note = _box_button("", LobbyBox.panel(Vector2(16, 4)), 25, UiKit.TEXT, func() -> void: setup_pressed.emit())
	_mode_note.name = "ModeNote"
	_mode_note.clip_text = true  # never widens the column
	_mode_note.custom_minimum_size = Vector2(LEFT_W - 60.0, 56)
	_mode_note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mode_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_mode_note.add_theme_constant_override("outline_size", 7)
	_left.add_child(_mode_note)
	_drop_holder = VBoxContainer.new()
	_drop_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_holder.custom_minimum_size.y = 136
	_left.add_child(_drop_holder)


func _battle_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: battle_pressed.emit())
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
	b.set_meta("sfx", "ui_start")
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
			lit.dress(b)
		else:
			var plain := StyleBoxEmpty.new()
			for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(key, plain)
	_mode_note.text = "%s   •   %s   ›" % [MatchSetup.mode_name(GameSettings.paint_mode), MatchSetup.arena_name(GameSettings.arena_id)]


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
	var chest := DropChest.new(ready_now)
	chest.opened.connect(_open_drops)
	var card: Button = _box_button("", box, 20, UiKit.TEXT, chest.poke)
	card.custom_minimum_size = Vector2(LEFT_W - 60.0, 112)
	card.name = "Drop"
	card.set_meta("sfx", "ui_confirm" if ready_now else "ui_select")
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	var row: HBoxContainer = _row_in(card, Vector2(14, 0), 18)
	row.offset_top = -34
	row.offset_right = -36
	row.offset_bottom = -2
	chest.custom_minimum_size.x = 170
	row.add_child(chest)
	var words: VBoxContainer = _text_stack([
		UiKit.label("%d DROP%s READY" % [p.drops_pending, "" if p.drops_pending == 1 else "S"] if ready_now else "FREE DROP", 32, TOXIC, 7),
		UiKit.label("Tap to open!" if ready_now else ("Win %d more match%s" % [next_win, "" if next_win == 1 else "es"] if next_win > 0 else "Next one tomorrow"), 24, UiKit.TEXT, 4)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_END
	words.custom_minimum_size.y = 108
	row.add_child(words)
	row.add_child(_drop_pips(p.wins_today))
	RedDot.put(card, func() -> bool: return Attention.drops(PlayerProfile.data) > 0, Vector2(22, 8))
	return card


## Today's Drops as three small lamps: lit for each one already won.
func _drop_pips(wins: int) -> Control:
	var pips := HBoxContainer.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.add_theme_constant_override("separation", 8)
	pips.size_flags_vertical = Control.SIZE_SHRINK_END
	pips.custom_minimum_size.y = 108
	for w: int in EconomyCatalog.DROP_WINS:
		var pip := Panel.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.custom_minimum_size = Vector2(22, 22)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_stylebox_override("panel", UiKit.box(TOXIC if wins >= w else Color(0, 0, 0, 0.5), 11, Color(TOXIC, 0.7), 2))
		pips.add_child(pip)
	return pips


func _open_drops() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(func() -> void:
		_refresh()
		get_tree().create_timer(0.1).timeout.connect(_show_waiting))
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
	_stage.pose_height = 0.95
	_stage.heroic = 0.1
	_hero.add_child(_stage)
	_stage.set_character(id, false, PlayerProfile.skin_of(id))
	_hero.add_sibling(_scene.front)  # motes that pass in front of the fighter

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
	plate.add_child(_centered(CharacterRoster.display_name(id), 58, UiKit.readable(accent).lightened(0.1), 18))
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
		if _event_shown():
			missions_pressed.emit()
			return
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
	arrow.visible = not _event_shown()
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
	RedDot.put(card, func() -> bool: return Attention.dailies(PlayerProfile.data) > 0, Vector2(-14, -6))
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
	var waiting: int = Attention.season(p)
	var card := PanelContainer.new()
	# Purple and gold, so it doesn't read as part of the navy challenges above
	var skin: LobbyBox = LobbyBox.make(Color("4a2f78f5"), Color("20143cf5"), Color("c79a3e"), Vector2(18, 18), Vector2(24, 14))
	if waiting > 0:
		skin.rim = UiKit.ACCENT
		skin.glow = Color(UiKit.ACCENT, 0.25)
	card.add_theme_stylebox_override("panel", skin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 10)
	head.add_child(GameArt.rect(GameArt.ui("trophy"), Vector2(44, 44)))
	head.add_child(UiKit.label("%s  •  TIER %d" % [SeasonCatalog.season_name(p.season), tier], 27, UiKit.ACCENT, 6))
	box.add_child(head)
	if waiting > 0:
		var claim: Button = _box_button("CLAIM %d REWARD%s" % [waiting, "" if waiting == 1 else "S"], LobbyBox.gold(Vector2(16, 16), 9.0), 30, Color("3a1700"),
			func() -> void: season_pressed.emit(SeasonScreen.Tab.PASS))
		claim.custom_minimum_size.y = 84
		box.add_child(claim)
		RedDot.put(card, func() -> bool: return Attention.season(PlayerProfile.data) > 0, Vector2(-14, -4))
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


## The weekend event: all weekend, and between weekends once the login gifts are
## done and there is room. Not before the guided tour has shown the rest.
func _event_shown() -> bool:
	var p: PlayerProgress = PlayerProfile.data
	return p.tour_done and (p.event_on() or not p.gifts_left())


func _event_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var on: bool = p.event_on()
	var waiting: int = p.event_rewards_ready().size()
	var box: LobbyBox = LobbyBox.make(Color("7a5316f5"), Color("2a180bf5"), UiKit.ACCENT if on else Color("8a6a35"))
	if on:
		box.glow = Color(UiKit.ACCENT, 0.3)
	var card: Button = _box_button("", box, 20, UiKit.TEXT, func() -> void: event_pressed.emit())
	card.name = "Event"
	card.custom_minimum_size.y = 120
	card.set_meta("sfx", "ui_confirm")
	var row: HBoxContainer = _row_in(card, Vector2(14, 0), 14)
	var crown: TextureRect = GameArt.rect(GameArt.ui("crown"), Vector2(122, 100))
	crown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crown)
	var line: String = "Opens on Friday"
	if waiting > 0:
		line = "%d REWARD%s READY!" % [waiting, "" if waiting == 1 else "S"]
	elif on:
		line = EventScreen.time_left()
	row.add_child(_text_stack([UiKit.label("WEEKEND EVENT", 19, UiKit.TEXT, 4), UiKit.label(EventCatalog.TITLE, 35, UiKit.ACCENT, 7),
		UiKit.label(line, 23, UiKit.GOOD if waiting > 0 else UiKit.TEXT, 4)], -2))
	RedDot.put(card, func() -> bool: return Attention.event(PlayerProfile.data) > 0, Vector2(6, 6))
	return card


## Today's login gift, or the next one and how long it takes.
func _gifts_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var day: int = p.gifts_claimed + 1
	var gift: Dictionary = LoginGifts.gift(day, p)
	var ready_now: bool = p.gift_ready()
	var box: LobbyBox = LobbyBox.make(Color("28324cf2"), Color("121828f2"), UiKit.GOOD if ready_now else Color("6b7a9e"))
	if ready_now:
		box.glow = Color(UiKit.GOOD, 0.3)
	var card: Button = _box_button("", box, 20, UiKit.TEXT, func() -> void: gifts_pressed.emit())
	card.name = "Gifts"
	card.custom_minimum_size.y = 116
	card.set_meta("sfx", "ui_confirm" if ready_now else "ui_click")
	var row: HBoxContainer = _row_in(card, Vector2(12, 0), 10)
	var art := GiftScreen.GiftArt.new(gift, GiftScreen.KIND_COLORS[gift["kind"]], ready_now)
	art.custom_minimum_size = Vector2(112, 104)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	row.add_child(_text_stack([UiKit.label("DAILY GIFTS", 29, UiKit.TEXT, 6),
		UiKit.label("DAY %d IS READY!" % day if ready_now else "Day %d in %s" % [day, GiftScreen.time_left()], 23, UiKit.GOOD if ready_now else UiKit.TEXT, 4)], 0))
	RedDot.put(card, func() -> bool: return Attention.gifts(PlayerProfile.data) > 0, Vector2(6, 6))
	return card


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
