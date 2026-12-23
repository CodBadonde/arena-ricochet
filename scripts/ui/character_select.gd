class_name CharacterSelect
extends Control
## Step 2 of the match setup (MatchSetup): pick a fighter (D-035 art pass).
##   Left:   HeroStage, the full-body art in a spotlight, with the name on top.
##   Middle: the fighter's card: ability (painted icon), stats, mastery, record,
##           and NEXT on the painted button.
##   Right:  the roster, portrait tiles in a scrolling grid with a chunky bar.
## Locked characters (docs/ECONOMY.md) are greyed out with a padlock and show
## their price or level; picking one turns NEXT into an UNLOCK button.
## Free-trial characters can be played.

## The token used in battle stands beside the hero, in the look on show.
##
## Heroes with skins (D-071) have a SKIN tag on their tile and a card per look down
## the left edge of the stage. A tap puts on an owned one or shows one to buy; NEXT
## turns into GET THIS SKIN while it isn't owned.

## The player confirmed a playable fighter.
signal start_requested

const COLUMNS: int = 4
const TILE_SIZE: Vector2 = Vector2(146, 172)
const TILE_GAP: int = 14
const SCROLLBAR_WIDTH: int = 30
const CARD_WIDTH: float = 560.0
const TOKEN_SIZE: float = 150.0
const SKIN_CARD: Vector2 = Vector2(156, 190)
## Finger travel (px) after which a touch on a tile counts as a scroll, not a pick.
const TAP_SLOP: float = 18.0
const GREY_SHADER: String = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	// Lift the darks so a locked fighter is dimmed, not a black shape
	COLOR = vec4(pow(mix(vec3(g), c.rgb, 0.45), vec3(0.75)) * 0.72, c.a);
}
"""

var _tiles: Dictionary = {}  # id -> Button
var _tile_art: Dictionary = {}  # id -> TextureRect (portrait)
var _locks: Dictionary = {}  # id -> TextureRect (padlock)
var _stage: HeroStage
var _name_label: Label
var _role_label: Label
var _tagline: Label
var _card: PanelContainer
var _ability_icon: TextureRect
var _ability_name: Label
var _ability_trigger: Label
var _ability_text: Label
var _grid_scroll: ScrollContainer
var _bars: Array[StatBar] = []
var _record_values: Dictionary = {}  # field -> Label
var _start: Button
## Text on the confirm button for playable fighters ("NEXT" in match setup,
## "CONFIRM" in the online fighter screen).
var confirm_text: String = "NEXT"
var _picked: String = ""
var _skin: String = ""  # shown on the stage, owned or not
var _skin_list: VBoxContainer
var _token: TextureRect  # what the hero looks like in battle, in the skin on show
var _badges: Dictionary = {}  # id -> Label
var _progress: Dictionary = {}  # id -> ProgressBar, how close a locked fighter is
var _filter: String = ""  # a rarity, or "" for all
var _owned_grid: GridContainer
var _locked_grid: GridContainer
var _owned_title: Label
var _locked_title: Label
var _chips: Dictionary = {}  # rarity or "" -> Button
var _unlock_box: VBoxContainer
var _unlock_label: Label
var _unlock_bar: ProgressBar
var _record_box: Control
var _mastery_row: Control
var _rarity_label: Label
var _mastery_label: Label
var _mastery_bar: ProgressBar
var _grey: ShaderMaterial
var _scroll_at_press: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	UiKit.full_rect(self)
	var body := HBoxContainer.new()
	UiKit.full_rect(body)
	body.add_theme_constant_override("separation", 22)
	add_child(body)

	# Left: the hero stage with the name over the floor
	var stage_box := Control.new()
	stage_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_box.custom_minimum_size.x = 520
	body.add_child(stage_box)
	_stage = HeroStage.new()
	UiKit.full_rect(_stage)
	_stage.offset_bottom = -96
	stage_box.add_child(_stage)
	_skin_list = VBoxContainer.new()
	_skin_list.add_theme_constant_override("separation", 12)
	UiKit.place(_skin_list, Vector2.ZERO, Vector2(4, 6), Vector2(SKIN_CARD.x, 0))
	stage_box.add_child(_skin_list)
	_token = GameArt.rect(null)
	_token.name = "BattleToken"
	UiKit.place(_token, Vector2(1, 1), Vector2(-TOKEN_SIZE - 4, -TOKEN_SIZE - 262), Vector2(TOKEN_SIZE, TOKEN_SIZE))
	stage_box.add_child(_token)
	var in_battle := UiKit.label("IN BATTLE", 20, UiKit.ACCENT, 6)
	in_battle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(in_battle, Vector2(1, 1), Vector2(-TOKEN_SIZE - 4, -264), Vector2(TOKEN_SIZE, 28))
	stage_box.add_child(in_battle)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -10)
	name_box.alignment = BoxContainer.ALIGNMENT_END
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(name_box)
	stage_box.add_child(name_box)
	_name_label = UiKit.label("", 104, Color.WHITE, 22)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_constant_override("shadow_offset_y", 8)
	_name_label.add_theme_constant_override("shadow_offset_x", 0)
	name_box.add_child(_name_label)
	_role_label = UiKit.label("", 30, UiKit.TEXT, 8)
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_box.add_child(_role_label)

	# Middle: the fighter's card and NEXT
	var middle := VBoxContainer.new()
	middle.custom_minimum_size.x = CARD_WIDTH
	middle.add_theme_constant_override("separation", 14)
	body.add_child(middle)
	_card = PanelContainer.new()
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.add_theme_stylebox_override("panel", GameArt.panel_box())
	middle.add_child(_card)
	_card.add_child(_build_card())
	_start = UiKit.primary_button("NEXT", _on_start, CARD_WIDTH)
	GameArt.style_button(_start)
	middle.add_child(_start)

	# Right: the roster. Swipe anywhere (tiles included) or drag the bar.
	# Owned fighters first, the ones still to win below, best rarity last.
	var roster := VBoxContainer.new()
	roster.add_theme_constant_override("separation", 10)
	roster.name = "Roster"
	body.add_child(roster)
	roster.add_child(_build_chips())
	var lists := VBoxContainer.new()
	lists.add_theme_constant_override("separation", 8)
	_owned_title = _section_title(UiKit.TEXT)
	_locked_title = _section_title(UiKit.TEXT_DIM)
	_owned_grid = _new_grid()
	_locked_grid = _new_grid()
	for c: Control in [_owned_title, _owned_grid, _locked_title, _locked_grid]:
		lists.add_child(c)
	var group := ButtonGroup.new()
	var i: int = 0
	for entry: Dictionary in _sorted_roster():
		var tile: Button = _make_tile(entry, group)
		_grid_for(entry["id"]).add_child(tile)
		if i < 20:
			UiKit.animate_in(tile, 0.05 + 0.025 * i, Vector2(40, 0), 0.35)
		i += 1
	_update_lists()
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 10)
	pad.add_theme_constant_override("margin_left", 6)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_child(lists)
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_grid_scroll.custom_minimum_size.x = COLUMNS * TILE_SIZE.x + (COLUMNS - 1) * TILE_GAP + 22 + SCROLLBAR_WIDTH
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.add_child(pad)
	_style_scrollbar(_grid_scroll.get_v_scroll_bar())
	roster.add_child(_grid_scroll)

	UiKit.animate_in(middle, 0.12, Vector2(0, 60), 0.5)
	UiKit.animate_in(name_box, 0.2, Vector2(0, 40), 0.45)
	_select(GameSettings.player_character, false)


func _process(delta: float) -> void:
	_t += delta
	# The picked tile's border breathes; the ability icon bobs gently
	if _picked != "" and _tiles.has(_picked):
		var tile: Button = _tiles[_picked]
		var sb: StyleBoxFlat = tile.get_theme_stylebox("pressed") as StyleBoxFlat
		if sb != null:
			sb.shadow_size = int(14 + 8 * sin(_t * 4.0))
	if _ability_icon != null:
		_ability_icon.pivot_offset = _ability_icon.size / 2.0
		_ability_icon.rotation = sin(_t * 1.6) * 0.05
		_ability_icon.scale = Vector2.ONE * (1.0 + 0.03 * sin(_t * 2.4))


func _new_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", TILE_GAP)
	grid.add_theme_constant_override("v_separation", TILE_GAP)
	return grid


func _section_title(col: Color) -> Label:
	var l: Label = UiKit.label("", 26, col, 6)
	l.custom_minimum_size.y = 38
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Lowest rarity first, so the list climbs to the Legendaries. Inside a rarity,
## level-road fighters come in the order they unlock.
func _sorted_roster() -> Array:
	var list: Array = CharacterRoster.CHARACTERS.duplicate()
	var key := func(entry: Dictionary) -> int:
		var id: String = entry["id"]
		return EconomyCatalog.RARITIES.find(EconomyCatalog.rarity(id)) * 10000 \
				+ EconomyCatalog.road_level(id) * 100 + CharacterRoster.CHARACTERS.find(entry)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return key.call(a) < key.call(b))
	return list


func _grid_for(id: String) -> GridContainer:
	return _owned_grid if PlayerProfile.data.is_owned(id) else _locked_grid


## ALL and one button per rarity, each with how many of it the player has.
func _build_chips() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for rarity: String in [""] + EconomyCatalog.RARITIES:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 74)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(_set_filter.bind(rarity))
		UiKit.add_press_feedback(b)
		_chips[rarity] = b
		row.add_child(b)
	return row


func _set_filter(rarity: String) -> void:
	_filter = rarity
	_grid_scroll.scroll_vertical = 0
	_update_lists()
	Sound.play("ui_select", 0.5)


## Moves tiles to the right list, applies the filter and counts.
func _update_lists() -> void:
	var have: Dictionary = {"": 0}
	var total: Dictionary = {"": 0}
	for id: String in _tiles:
		var tile: Button = _tiles[id]
		var rarity: String = EconomyCatalog.rarity(id)
		tile.visible = _filter == "" or _filter == rarity
		if tile.get_parent() != _grid_for(id):
			tile.reparent(_grid_for(id), false)
		for key: String in ["", rarity]:
			total[key] = int(total.get(key, 0)) + 1
			have[key] = int(have.get(key, 0)) + (1 if PlayerProfile.data.is_owned(id) else 0)
	_owned_title.text = "YOUR HEROES  %d / %d" % [have[_filter], total[_filter]]
	_locked_title.text = "STILL TO UNLOCK  %d" % (total[_filter] - have[_filter])
	_owned_grid.visible = have[_filter] > 0
	_locked_title.visible = have[_filter] < total[_filter]
	_locked_grid.visible = _locked_title.visible
	for key: String in _chips:
		var b: Button = _chips[key]
		var col: Color = EconomyCatalog.RARITY_COLORS.get(key, UiKit.TEXT)
		b.text = "%s\n%d/%d" % ["ALL" if key == "" else key, have[key], total[key]]
		var on: bool = key == _filter
		var sb: StyleBoxFlat = UiKit.box(col if on else Color(col.darkened(0.75), 0.92), 14, col, 3)
		sb.set_content_margin_all(4)
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, sb)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, UiKit.BG if on else col.lightened(0.25))


## 0..1: how close the player is to a locked fighter.
func _closeness(id: String) -> float:
	var p: PlayerProgress = PlayerProfile.data
	if p.hero_price(id) > 0:
		return clampf(float(p.coins) / p.hero_price(id), 0.0, 1.0)
	return clampf(float(p.level) / maxi(1, EconomyCatalog.road_level(id)), 0.0, 1.0)


## A chunky, easy-to-grab scroll bar so it's obvious the list scrolls.
func _style_scrollbar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = SCROLLBAR_WIDTH
	var track: StyleBoxFlat = UiKit.box(Color(UiKit.BG, 0.85), SCROLLBAR_WIDTH / 2, Color(UiKit.ACCENT, 0.25), 2)
	track.content_margin_left = 5
	track.content_margin_right = 5
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	var states: Dictionary = {
		"grabber": UiKit.ACCENT,
		"grabber_highlight": UiKit.ACCENT.lightened(0.2),
		"grabber_pressed": UiKit.ACCENT.lightened(0.35),
	}
	for key: String in states:
		var g: StyleBoxFlat = UiKit.box(states[key], (SCROLLBAR_WIDTH - 10) / 2, Color(1, 1, 1, 0.5), 2)
		g.content_margin_top = 40  # keeps the grabber tall enough to see and grab
		bar.add_theme_stylebox_override(key, g)


## One roster tile: the painted portrait, the name on a dark strip, a padlock
## and a price/level badge when locked.
func _make_tile(entry: Dictionary, group: ButtonGroup) -> Button:
	var id: String = entry["id"]
	var col: Color = entry["color"]
	var tile := Button.new()
	_tiles[id] = tile
	tile.toggle_mode = true
	tile.button_group = group
	tile.custom_minimum_size = TILE_SIZE
	tile.clip_contents = false
	# PASS lets a swipe that starts on a tile also reach the scroll list
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	var frame_tex: Texture2D = GameArt.card_frame(EconomyCatalog.rarity(id))
	if frame_tex != null:
		col = EconomyCatalog.RARITY_COLORS[EconomyCatalog.rarity(id)]
	var normal: StyleBoxFlat = UiKit.box(Color(col.darkened(0.55), 0.95), 20, Color(col, 0.45), 3)
	normal.set_content_margin_all(0)
	var picked: StyleBoxFlat = UiKit.box(Color(col.darkened(0.35), 1.0), 20, Color.WHITE, 5)
	picked.set_content_margin_all(0)
	picked.shadow_color = Color(col.lightened(0.2), 0.8)
	picked.shadow_size = 18
	if frame_tex != null:
		# The rarity card frame (D-039) is the tile's rim; the box behind it
		# only fills the window and glows when picked.
		normal.border_width_left = 0
		normal.border_width_top = 0
		normal.border_width_right = 0
		normal.border_width_bottom = 0
		normal.set_expand_margin_all(-8)
		picked.set_border_width_all(0)
		picked.set_expand_margin_all(-8)
		picked.shadow_size = 26
		picked.shadow_color = Color(col.lightened(0.35), 0.95)
	tile.add_theme_stylebox_override("normal", normal)
	tile.add_theme_stylebox_override("hover", normal)
	tile.add_theme_stylebox_override("pressed", picked)
	tile.add_theme_stylebox_override("hover_pressed", picked)

	# Portrait fills the tile above the name strip
	var art: TextureRect = GameArt.rect(GameArt.portrait(id))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(art)
	art.clip_contents = true
	tile.add_child(art)
	_tile_art[id] = art
	if frame_tex != null:
		art.offset_left = 12
		art.offset_right = -12
		art.offset_top = 12
		art.offset_bottom = -38
		var frame: TextureRect = GameArt.rect(frame_tex)
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		UiKit.full_rect(frame)
		tile.add_child(frame)
		var name_label := UiKit.label(entry["name"], 20 if String(entry["name"]).length() <= 6 else 17, Color.WHITE, 6)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.place(name_label, Vector2(0, 1), Vector2(0, -38), Vector2(TILE_SIZE.x, 24))
		tile.add_child(name_label)
	else:
		art.offset_left = 5
		art.offset_right = -5
		art.offset_top = 5
		art.offset_bottom = -36
		var strip := Panel.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("panel", _strip_box(col))
		UiKit.place(strip, Vector2(0, 1), Vector2(4, -42), Vector2(TILE_SIZE.x - 8, 38))
		tile.add_child(strip)
		var name_label := UiKit.label(entry["name"], 22 if String(entry["name"]).length() <= 6 else 19, Color.WHITE, 6)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.place(name_label, Vector2(0, 1), Vector2(0, -42), Vector2(TILE_SIZE.x, 38))
		tile.add_child(name_label)

	var lock: TextureRect = GameArt.rect(GameArt.ui("lock"))
	UiKit.place(lock, Vector2(1, 0), Vector2(-46, 6), Vector2(38, 45))
	tile.add_child(lock)
	_locks[id] = lock

	var looks: Array[String] = SkinCatalog.available(id)
	if not looks.is_empty():
		var tag := UiKit.label("SKIN" if looks.size() == 1 else "%d SKINS" % looks.size(), 16, UiKit.BG, 0)
		tag.name = "SkinTag"
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag_box: StyleBoxFlat = UiKit.box(EconomyCatalog.RARITY_COLORS[SkinCatalog.rarity(looks.back())], 8, Color.WHITE, 2)
		tag_box.content_margin_left = 8
		tag_box.content_margin_right = 8
		tag_box.content_margin_top = 1
		tag_box.content_margin_bottom = 1
		tag.add_theme_stylebox_override("normal", tag_box)
		UiKit.place(tag, Vector2.ZERO, Vector2(2, 2), Vector2(0, 26))
		tile.add_child(tag)

	tile.button_down.connect(func() -> void: _scroll_at_press = _grid_scroll.scroll_vertical)
	tile.pressed.connect(_on_tile_pressed.bind(id))
	var badge := UiKit.label("", 17, UiKit.TEXT, 5)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# How to get it sits just above the name, over a bar that fills as the
	# player gets closer, so the frame and the face stay clear.
	var bar: ProgressBar = UiKit.progress_bar(0.0, UiKit.COIN, 28) as ProgressBar
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(bar, Vector2(0.5, 1.0), Vector2(-60, -69), Vector2(120, 28))
	tile.add_child(bar)
	_progress[id] = bar
	UiKit.place(badge, Vector2(0.5, 1.0), Vector2(-60, -69), Vector2(120, 28))
	tile.add_child(badge)
	_badges[id] = badge
	_update_tile(id)
	return tile


func _strip_box(col: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = UiKit.box(Color(col.darkened(0.75), 0.92), 0, Color.TRANSPARENT, 0)
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.border_width_top = 3
	sb.border_color = Color(col, 0.9)
	return sb


## A swipe that started on a tile scrolls the list; only a tap picks.
func _on_tile_pressed(id: String) -> void:
	if absf(_grid_scroll.scroll_vertical - _scroll_at_press) > TAP_SLOP:
		(_tiles[_picked] as Button).button_pressed = true
		return
	_select(id, true)


## Locked tiles are greyed out with a padlock and a coloured badge saying how
## to get them.
func _update_tile(id: String) -> void:
	var p: PlayerProgress = PlayerProfile.data
	var art: TextureRect = _tile_art.get(id, null)
	if art != null:
		art.texture = GameArt.portrait(id, p.skin_of(id))
	var badge: Label = _badges[id]
	var bar: ProgressBar = _progress[id]
	badge.visible = not p.is_owned(id)
	bar.visible = badge.visible
	var col: Color = UiKit.COIN
	bar.value = _closeness(id)
	if p.is_trial(id):
		badge.text = "FREE NOW"
		col = UiKit.GOOD
		bar.value = 1.0
	elif EconomyCatalog.road_level(id) > 0:
		badge.text = "LEVEL %d" % EconomyCatalog.road_level(id)
		col = UiKit.ACCENT_2
	elif p.coins >= p.hero_price(id):
		badge.text = "UNLOCK"
		col = UiKit.GOOD
	else:
		badge.text = UiKit.thousands(p.hero_price(id))
	badge.add_theme_font_size_override("font_size", 19)
	badge.add_theme_color_override("font_color", Color.WHITE)
	bar.add_theme_stylebox_override("background", UiKit.box(Color(UiKit.BG, 0.92), 10, Color(col, 0.9), 2))
	var fill: StyleBoxFlat = UiKit.box(col.darkened(0.35), 10, Color.TRANSPARENT, 0)
	fill.set_content_margin_all(0)  # margins would make the bar look fuller than it is
	bar.add_theme_stylebox_override("fill", fill)
	var playable: bool = p.can_play(id)
	(_locks[id] as Control).visible = not playable
	if art != null:
		if playable:
			art.material = null
		else:
			if _grey == null:
				var sh := Shader.new()
				sh.code = GREY_SHADER
				_grey = ShaderMaterial.new()
				_grey.shader = sh
			art.material = _grey


func _build_card() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.alignment = BoxContainer.ALIGNMENT_CENTER

	_tagline = UiKit.label("", 28, UiKit.TEXT, 6)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_tagline)
	_rarity_label = UiKit.label("", 20, UiKit.TEXT_DIM, 4)
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rarity_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_rarity_label)

	# Ability: the painted icon with its name, how to trigger it and what it does
	var ability := HBoxContainer.new()
	ability.add_theme_constant_override("separation", 18)
	_ability_icon = GameArt.rect(null, Vector2(150, 150))
	_ability_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ability.add_child(_ability_icon)
	var ab_text := VBoxContainer.new()
	ab_text.add_theme_constant_override("separation", 2)
	ab_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ab_text.alignment = BoxContainer.ALIGNMENT_CENTER
	ability.add_child(ab_text)
	_ability_name = UiKit.label("", 34, UiKit.ACCENT, 8)
	ab_text.add_child(_ability_name)
	_ability_trigger = UiKit.label("", 18, UiKit.BG)
	_ability_trigger.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ab_text.add_child(_ability_trigger)
	_ability_text = UiKit.label("", 21, UiKit.TEXT)
	_ability_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_text.custom_minimum_size.x = 300
	ab_text.add_child(_ability_text)
	box.add_child(ability)

	for stat: String in CharacterRoster.stats("rammer").keys():
		var bar := StatBar.new(stat)
		bar.custom_minimum_size.y = 44
		_bars.append(bar)
		box.add_child(bar)

	var mastery_row := HBoxContainer.new()
	mastery_row.add_theme_constant_override("separation", 12)
	var star: TextureRect = GameArt.rect(GameArt.ui("star"), Vector2(40, 40))
	mastery_row.add_child(star)
	_mastery_label = UiKit.label("", 22, UiKit.ACCENT, 4)
	mastery_row.add_child(_mastery_label)
	_mastery_bar = UiKit.progress_bar(0.0, UiKit.ACCENT, 12) as ProgressBar
	_mastery_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mastery_row.add_child(_mastery_bar)
	box.add_child(mastery_row)
	_mastery_row = mastery_row

	var record := HBoxContainer.new()
	record.alignment = BoxContainer.ALIGNMENT_CENTER
	record.add_theme_constant_override("separation", 26)
	for field: Array in [["matches", "MATCHES"], ["wins", "WINS"], ["kos", "KOs"], ["kd", "K/D"], ["best_hit", "BEST HIT"]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		var v := UiKit.label("0", 36, Color.WHITE, 4)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(v)
		var k := UiKit.label(field[1], 16, UiKit.TEXT_DIM)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(k)
		record.add_child(cell)
		_record_values[field[0]] = v
	box.add_child(record)
	_record_box = record

	# Shown instead of mastery and record until the fighter is unlocked
	_unlock_box = VBoxContainer.new()
	_unlock_box.add_theme_constant_override("separation", 10)
	_unlock_label = UiKit.label("", 28, UiKit.TEXT, 5)
	_unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_box.add_child(_unlock_label)
	_unlock_bar = UiKit.progress_bar(0.0, UiKit.COIN, 26) as ProgressBar
	_unlock_box.add_child(_unlock_bar)
	box.add_child(_unlock_box)
	return box


## A locked fighter's card says how to get it and how close the player is.
func _update_unlock(id: String) -> void:
	var p: PlayerProgress = PlayerProfile.data
	var locked: bool = not p.is_owned(id)
	_unlock_box.visible = locked
	_mastery_row.visible = not locked
	_record_box.visible = not locked
	if not locked:
		return
	_unlock_bar.value = _closeness(id)
	var cost: int = p.hero_price(id)
	if cost > 0:
		_unlock_label.text = "%s / %s COINS" % [UiKit.thousands(p.coins), UiKit.thousands(cost)]
		if p.is_deal(id):
			_unlock_label.text = "%s / %s  •  %d%% OFF TODAY" % [UiKit.thousands(p.coins), UiKit.thousands(cost), EconomyCatalog.HERO_OF_DAY_DISCOUNT]
		# A longer line would push the roster off a 16:9 screen
		_unlock_label.add_theme_font_size_override("font_size", UiKit.fit_size(_unlock_label.text, 26, CARD_WIDTH - 100))
	else:
		_unlock_label.text = "FREE AT LEVEL %d  •  YOU ARE %d" % [EconomyCatalog.road_level(id), p.level]


func _select(id: String, animate: bool = true) -> void:
	var changed: bool = id != _picked
	_picked = id
	if PlayerProfile.data.can_play(id):
		GameSettings.player_character = id
	_skin = PlayerProfile.skin_of(id)
	(_tiles[id] as Button).button_pressed = true
	if _grid_scroll != null:
		_grid_scroll.ensure_control_visible.call_deferred(_tiles[id])
	_update_start()
	var accent: Color = CharacterRoster.accent(id)
	_stage.set_character(id, animate, _skin)
	_fill_skins()
	var rarity: String = EconomyCatalog.rarity(id)
	_rarity_label.text = rarity + ("  •  FREE THIS WEEK" if PlayerProfile.data.is_trial(id) else "")
	_rarity_label.add_theme_color_override("font_color", UiKit.BG)
	_rarity_label.add_theme_constant_override("outline_size", 0)
	var ribbon: StyleBoxFlat = UiKit.box(EconomyCatalog.RARITY_COLORS[rarity], 12, Color.WHITE, 2)
	ribbon.content_margin_left = 22
	ribbon.content_margin_right = 22
	ribbon.content_margin_top = 3
	ribbon.content_margin_bottom = 3
	_rarity_label.add_theme_stylebox_override("normal", ribbon)
	_update_unlock(id)
	var points: int = PlayerProfile.data.mastery_points(id)
	var mlevel: int = EconomyCatalog.mastery_level(points)
	_mastery_label.text = "MASTERY %d" % mlevel
	var lo: int = 0 if mlevel == 0 else EconomyCatalog.MASTERY_LEVELS[mlevel - 1]
	var hi: int = EconomyCatalog.MASTERY_LEVELS[mini(mlevel, EconomyCatalog.MASTERY_LEVELS.size() - 1)]
	_mastery_bar.value = 1.0 if mlevel >= 10 else float(points - lo) / float(maxi(1, hi - lo))

	_name_label.text = CharacterRoster.display_name(id)
	_name_label.add_theme_color_override("font_outline_color", accent.darkened(0.7))
	_name_label.add_theme_color_override("font_shadow_color", Color(accent.darkened(0.4), 0.9))
	_name_label.add_theme_color_override("font_color", accent.lightened(0.55))
	_show_look()
	_tagline.text = "“%s”" % CharacterRoster.tagline(id)

	_ability_icon.texture = GameArt.ability_icon(id)
	_ability_name.text = CharacterAbility.display_name(id).to_upper()
	_ability_name.add_theme_color_override("font_color", accent.lightened(0.35))
	_ability_trigger.text = CharacterAbility.trigger_name(id).to_upper()
	var pill: StyleBoxFlat = UiKit.box(accent.lightened(0.2), 12, Color.TRANSPARENT, 0)
	pill.content_margin_left = 12
	pill.content_margin_right = 12
	pill.content_margin_top = 3
	pill.content_margin_bottom = 3
	_ability_trigger.add_theme_stylebox_override("normal", pill)
	_ability_text.text = CharacterAbility.text(id)
	var card_box: StyleBox = GameArt.panel_box(Color.WHITE.lerp(accent.lightened(0.3), 0.25))
	_card.add_theme_stylebox_override("panel", card_box)

	var stats: Dictionary = CharacterRoster.stats(id)
	var keys: Array = stats.keys()
	for i: int in _bars.size():
		_bars[i].set_value(stats[keys[i]], accent)
	var record: Dictionary = PlayerStats.for_character(id)
	record["kd"] = "%.1f" % PlayerStats.kd(id)
	for field: String in _record_values.keys():
		(_record_values[field] as Label).text = str(record[field])
	if animate and changed:
		_pop(_name_label, 1.3)
		_pop(_ability_icon, 1.35)
		_pop(_token, 1.4)
		Sound.play("ui_select", 0.5)


## The token in battle, and the hero's role or the name of the skin on show.
func _show_look() -> void:
	_token.texture = GameArt.token_icon(_picked, _skin)
	if _skin == "":
		_role_label.text = CharacterRoster.role(_picked).to_upper()
		_role_label.add_theme_color_override("font_color", CharacterRoster.accent(_picked).lightened(0.3))
	else:
		_role_label.text = "%s  •  %s SKIN" % [SkinCatalog.display_name(_skin), SkinCatalog.rarity(_skin)]
		_role_label.add_theme_color_override("font_color", EconomyCatalog.RARITY_COLORS[SkinCatalog.rarity(_skin)])


# --- Skins ---------------------------------------------------------------------------

## The original look first, then the hero's skins, each a card with its picture,
## name and what a tap does. Nothing for heroes without any.
func _fill_skins() -> void:
	for c: Node in _skin_list.get_children():
		_skin_list.remove_child(c)
		c.queue_free()
	var skins: Array[String] = SkinCatalog.available(_picked)
	if skins.is_empty():
		return
	var heading := UiKit.label("SKINS", 28, UiKit.ACCENT, 8)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skin_list.add_child(heading)
	for id: String in [""] + skins:
		_skin_list.add_child(_look_card(id))


func _look_card(id: String) -> Button:
	var p: PlayerProgress = PlayerProfile.data
	var owned: bool = id == "" or p.has_item(id)
	var worn: bool = p.skin_of(_picked) == id
	var rim: Color = EconomyCatalog.RARITY_COLORS[EconomyCatalog.rarity(_picked) if id == "" else SkinCatalog.rarity(id)]
	var shown: bool = id == _skin
	var b := Button.new()
	b.name = "Skin_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = SKIN_CARD
	var style: StyleBoxFlat = UiKit.box(Color(rim.darkened(0.7), 0.95), 16, Color.WHITE if shown else Color(rim, 0.8), 6 if shown else 3)
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(key, style)
	var art: TextureRect = GameArt.rect(GameArt.portrait(_picked, id))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	UiKit.full_rect(art)
	art.offset_left = 7
	art.offset_right = -7
	art.offset_top = 7
	art.offset_bottom = -64
	b.add_child(art)
	var token: TextureRect = GameArt.rect(GameArt.token_icon(_picked, id))
	UiKit.place(token, Vector2(1, 1), Vector2(-76, -134), Vector2(74, 74))
	b.add_child(token)
	var look: String = "ORIGINAL" if id == "" else SkinCatalog.display_name(id)
	var title := UiKit.label(look, UiKit.fit_size(look, 20, SKIN_CARD.x - 14, 13), Color.WHITE, 5)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(title, Vector2(0, 1), Vector2(0, -64), Vector2(SKIN_CARD.x, 28))
	b.add_child(title)
	if owned:
		var state := UiKit.label("WEARING" if worn else "TAP TO WEAR", 17, UiKit.GOOD if worn else UiKit.ACCENT_2, 4)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.place(state, Vector2(0, 1), Vector2(0, -35), Vector2(SKIN_CARD.x, 26))
		b.add_child(state)
	else:
		var price: HBoxContainer = UiKit.currency(SkinCatalog.price(id), false, 20)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.place(price, Vector2(0, 1), Vector2(0, -38), Vector2(SKIN_CARD.x, 30))
		b.add_child(price)
		var lock: TextureRect = GameArt.rect(GameArt.ui("lock"))
		UiKit.place(lock, Vector2(1, 0), Vector2(-42, 6), Vector2(36, 43))
		b.add_child(lock)
	b.pressed.connect(_try_skin.bind(id))
	return b


## Shows a skin on the stage, and puts it on if it is owned.
func _try_skin(id: String) -> void:
	if id == _skin:
		return
	_skin = id
	if id == "" or PlayerProfile.data.has_item(id):
		PlayerProfile.wear_skin(_picked, id)
		_update_tile(_picked)
	_stage.set_character(_picked, true, id)
	_show_look()
	_pop(_token, 1.4)
	_update_start()
	_fill_skins.call_deferred()  # not while the tapped button is still busy
	Sound.play("ui_select", 0.5)


func _open_skin() -> void:
	var skin: String = _skin
	var popup := SkinPopup.new(skin)
	popup.closed.connect(func(bought: bool) -> void:
		if not bought:
			return
		_update_tile(_picked)
		_select(_picked, false)
		RewardReveal.open(self, [{"kind": "skin", "item": skin}] as Array[Dictionary]))
	var layer := CanvasLayer.new()  # over the header and tabs around this page
	layer.layer = 14
	popup.tree_exited.connect(layer.queue_free)
	layer.add_child(popup)
	add_child(layer)


func _pop(c: Control, from: float) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(from, from)
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## NEXT for playable characters; otherwise UNLOCK (Coins) or how to get it.
func _update_start() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var id: String = _picked
	_start.disabled = false
	if _trying_on():
		_start.text = "GET THIS SKIN"
	elif p.can_play(id):
		_start.text = confirm_text
	elif p.hero_price(id) > 0:
		var cost: int = p.hero_price(id)
		if p.coins >= cost:
			_start.text = "UNLOCK  •  %s COINS" % UiKit.thousands(cost)
		else:
			_start.text = "%s MORE COINS TO GO" % UiKit.thousands(cost - p.coins)
			_start.disabled = true
	else:
		_start.text = "UNLOCKS AT LEVEL %d" % EconomyCatalog.road_level(id)
		_start.disabled = true
	_start.add_theme_font_size_override("font_size", 50 if _start.text == confirm_text else 32)


## A playable hero shown in a skin that isn't owned yet.
func _trying_on() -> bool:
	return _skin != "" and PlayerProfile.data.can_play(_picked) and not PlayerProfile.data.has_item(_skin)


func _on_start() -> void:
	if _trying_on():
		_open_skin()
		return
	if PlayerProfile.data.can_play(_picked):
		start_requested.emit()
		return
	if PlayerProfile.unlock(_picked):
		for id: String in _tiles:
			_update_tile(id)  # the Coins just spent change every bar
		_update_lists()
		_stage.character_id = ""  # replay the entrance for the freshly unlocked fighter
		_stage.set_character(_picked, true)
		_select(_picked, true)
		RewardReveal.open(self, [{"kind": "fighter", "id": _picked}] as Array[Dictionary])
