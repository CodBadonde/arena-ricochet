class_name CharacterSelect
extends Control
## Step 2 of the match setup (MatchSetup): pick a fighter. Left: the scrolling
## roster with a chunky scroll bar. Right: a stat card and NEXT.
## Locked characters (docs/ECONOMY.md) are greyed out and show their price or
## level; picking one turns NEXT into an UNLOCK button. Free-trial characters
## can be played.

## The player confirmed a playable fighter.
signal start_requested

const COLUMNS: int = 6
const TILE_SIZE: Vector2 = Vector2(168, 186)
const SCROLLBAR_WIDTH: int = 34
const CARD_WIDTH: float = 620.0
## Finger travel (px) after which a touch on a tile counts as a scroll, not a pick.
const TAP_SLOP: float = 18.0
const GREY_SHADER: String = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(g), c.rgb, 0.2) * 0.8, c.a);
}
"""

var _tiles: Dictionary = {}  # id -> Button
var _card: PanelContainer
var _preview: TokenPreview
var _name_label: Label
var _tagline: Label
var _ability_name: Label
var _grid_scroll: ScrollContainer
var _ability_text: Label
var _bars: Array[StatBar] = []
var _record_values: Dictionary = {}  # field -> Label
var _start: Button
var _picked: String = ""
var _badges: Dictionary = {}  # id -> Label
var _rarity_label: Label
var _mastery_label: Label
var _mastery_bar: ProgressBar
var _lock_note: Label
var _grey: ShaderMaterial
var _scroll_at_press: float = 0.0


func _ready() -> void:
	UiKit.full_rect(self)
	var body := HBoxContainer.new()
	UiKit.full_rect(body)
	body.add_theme_constant_override("separation", 34)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(body)

	# Left: the roster. Four rows show at once; swipe anywhere (tiles included)
	# or drag the scroll bar on the right for the rest.
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 22)
	var group := ButtonGroup.new()
	var i: int = 0
	for entry: Dictionary in CharacterRoster.CHARACTERS:
		var tile: Button = _make_tile(entry, group)
		grid.add_child(tile)
		_tiles[entry["id"]] = tile
		if i < 24:
			UiKit.animate_in(tile, 0.05 + 0.02 * i, Vector2(0, 30), 0.35)
		i += 1
	# Room above the first row so the FREE THIS WEEK / price badges aren't clipped
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 20)
	pad.add_theme_constant_override("margin_bottom", 10)
	pad.add_theme_constant_override("margin_left", 6)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_child(grid)
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_grid_scroll.custom_minimum_size.x = COLUMNS * TILE_SIZE.x + (COLUMNS - 1) * 14 + 28 + SCROLLBAR_WIDTH
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.add_child(pad)
	_style_scrollbar(_grid_scroll.get_v_scroll_bar())
	body.add_child(_grid_scroll)

	# Right: stat card and NEXT
	# A slim card (as before 0.1.43), so the stat bars don't stretch across the screen
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = CARD_WIDTH
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 18)
	body.add_child(right)
	_card = PanelContainer.new()
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_card)
	_card.add_child(_build_card())
	_start = UiKit.primary_button("NEXT", _on_start, CARD_WIDTH)
	right.add_child(_start)
	UiKit.animate_in(right, 0.15, Vector2(100, 0), 0.5)

	_select(GameSettings.player_character, false)


## A chunky, easy-to-grab scroll bar so it's obvious the list scrolls.
func _style_scrollbar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = SCROLLBAR_WIDTH
	var track: StyleBoxFlat = UiKit.box(Color(UiKit.BG, 0.85), SCROLLBAR_WIDTH / 2, Color(UiKit.ACCENT, 0.25), 2)
	track.content_margin_left = 6
	track.content_margin_right = 6
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	var states: Dictionary = {
		"grabber": UiKit.ACCENT,
		"grabber_highlight": UiKit.ACCENT.lightened(0.2),
		"grabber_pressed": UiKit.ACCENT.lightened(0.35),
	}
	for key: String in states:
		var g: StyleBoxFlat = UiKit.box(states[key], (SCROLLBAR_WIDTH - 12) / 2, Color(1, 1, 1, 0.5), 2)
		g.content_margin_top = 40  # keeps the grabber tall enough to see and grab
		bar.add_theme_stylebox_override(key, g)


func _make_tile(entry: Dictionary, group: ButtonGroup) -> Button:
	var id: String = entry["id"]
	var col: Color = entry["color"]
	var tile := Button.new()
	_tiles[id] = tile
	tile.toggle_mode = true
	tile.button_group = group
	tile.custom_minimum_size = TILE_SIZE
	# PASS lets a swipe that starts on a tile also reach the scroll list
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	tile.icon = CharacterRoster.texture(id)
	tile.expand_icon = true
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.text = entry["name"]
	tile.add_theme_font_size_override("font_size", 22)
	tile.add_theme_constant_override("icon_max_width", 128)
	tile.add_theme_color_override("font_color", col.lightened(0.2))
	tile.add_theme_color_override("font_hover_color", col.lightened(0.2))
	for key: String in ["font_pressed_color", "font_hover_pressed_color"]:
		tile.add_theme_color_override(key, Color.WHITE)
	var normal: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.85), 22, Color(col, 0.25), 2)
	normal.content_margin_top = 12
	normal.content_margin_bottom = 10
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	tile.add_theme_stylebox_override("normal", normal)
	tile.add_theme_stylebox_override("hover", normal)
	var picked: StyleBoxFlat = normal.duplicate()
	picked.bg_color = Color(col.darkened(0.35), 0.95)
	picked.border_color = col.lightened(0.4)
	picked.set_border_width_all(5)
	picked.shadow_color = Color(col, 0.55)
	picked.shadow_size = 18
	tile.add_theme_stylebox_override("pressed", picked)
	tile.add_theme_stylebox_override("hover_pressed", picked)
	tile.button_down.connect(func() -> void: _scroll_at_press = _grid_scroll.scroll_vertical)
	tile.pressed.connect(_on_tile_pressed.bind(id))
	var badge := UiKit.label("", 19, UiKit.TEXT, 5)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(badge, Vector2(0.5, 0.0), Vector2(-82, -16), Vector2(164, 32))
	tile.add_child(badge)
	_badges[id] = badge
	_update_tile(id)
	return tile


## A swipe that started on a tile scrolls the list; only a tap picks.
func _on_tile_pressed(id: String) -> void:
	if absf(_grid_scroll.scroll_vertical - _scroll_at_press) > TAP_SLOP:
		(_tiles[_picked] as Button).button_pressed = true
		return
	_select(id, true)


## Locked tiles are greyed out and keep a coloured badge saying how to get them.
func _update_tile(id: String) -> void:
	var p: PlayerProgress = PlayerProfile.data
	var tile: Button = _tiles.get(id, null)
	var badge: Label = _badges[id]
	badge.visible = true
	var col: Color = UiKit.TEXT
	if p.is_owned(id):
		badge.visible = false
	elif p.is_trial(id):
		badge.text = "FREE THIS WEEK"
		col = UiKit.GOOD
	elif EconomyCatalog.road_level(id) > 0:
		badge.text = "LEVEL %d" % EconomyCatalog.road_level(id)
		col = UiKit.ACCENT_2
	else:
		badge.text = UiKit.thousands(EconomyCatalog.price(id)) + " COINS"
		col = UiKit.COIN
	badge.add_theme_color_override("font_color", col)
	badge.add_theme_font_size_override("font_size", 19 if badge.text.length() <= 12 else 16)
	badge.add_theme_stylebox_override("normal", UiKit.box(Color(UiKit.BG, 0.92), 16, Color(col, 0.8), 2))
	if tile != null:
		if p.can_play(id):
			tile.material = null
		else:
			if _grey == null:
				var sh := Shader.new()
				sh.code = GREY_SHADER
				_grey = ShaderMaterial.new()
				_grey.shader = sh
			tile.material = _grey


func _build_card() -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	_preview = TokenPreview.new()
	_preview.custom_minimum_size = Vector2(190, 190)
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_preview)
	_name_label = UiKit.label("", 54, UiKit.ACCENT, 12)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name_label)
	_tagline = UiKit.label("", 26, UiKit.TEXT)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_tagline)
	_rarity_label = UiKit.label("", 20, UiKit.TEXT_DIM)
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_rarity_label)
	for stat: String in CharacterRoster.stats("rammer").keys():
		var bar := StatBar.new(stat)
		_bars.append(bar)
		box.add_child(bar)
	_ability_name = UiKit.label("", 24, UiKit.ACCENT, 8)
	_ability_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_ability_name)
	_ability_text = UiKit.label("", 20, UiKit.TEXT)
	_ability_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ability_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_text.custom_minimum_size.x = 420
	box.add_child(_ability_text)

	var record := HBoxContainer.new()
	record.alignment = BoxContainer.ALIGNMENT_CENTER
	record.add_theme_constant_override("separation", 28)
	for field: Array in [["matches", "MATCHES"], ["wins", "WINS"], ["kos", "KOs"], ["kd", "K/D"], ["best_hit", "BEST HIT"]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		var v := UiKit.label("0", 38)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(v)
		var k := UiKit.label(field[1], 18, UiKit.TEXT_DIM)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(k)
		record.add_child(cell)
		_record_values[field[0]] = v
	var mastery_row := HBoxContainer.new()
	mastery_row.add_theme_constant_override("separation", 12)
	_mastery_label = UiKit.label("", 20, UiKit.ACCENT)
	mastery_row.add_child(_mastery_label)
	_mastery_bar = UiKit.progress_bar(0.0, UiKit.ACCENT, 12) as ProgressBar
	_mastery_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mastery_row.add_child(_mastery_bar)
	box.add_child(mastery_row)
	var record_title := UiKit.label("YOUR RECORD", 20, UiKit.ACCENT_2)
	record_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 6
	box.add_child(gap2)
	box.add_child(record_title)
	box.add_child(record)
	return box


func _select(id: String, animate: bool = true) -> void:
	_picked = id
	if PlayerProfile.data.can_play(id):
		GameSettings.player_character = id
	(_tiles[id] as Button).button_pressed = true
	if _grid_scroll != null:
		_grid_scroll.ensure_control_visible.call_deferred(_tiles[id])
	_update_start()
	var rarity: String = EconomyCatalog.rarity(id)
	_rarity_label.text = rarity + ("  •  FREE THIS WEEK" if PlayerProfile.data.is_trial(id) else "")
	_rarity_label.add_theme_color_override("font_color", EconomyCatalog.RARITY_COLORS.get(rarity, UiKit.TEXT_DIM))
	var points: int = PlayerProfile.data.mastery_points(id)
	var mlevel: int = EconomyCatalog.mastery_level(points)
	_mastery_label.text = "MASTERY %d" % mlevel
	var lo: int = 0 if mlevel == 0 else EconomyCatalog.MASTERY_LEVELS[mlevel - 1]
	var hi: int = EconomyCatalog.MASTERY_LEVELS[mini(mlevel, EconomyCatalog.MASTERY_LEVELS.size() - 1)]
	_mastery_bar.value = 1.0 if mlevel >= 10 else float(points - lo) / float(maxi(1, hi - lo))
	var accent: Color = CharacterRoster.accent(id)
	_preview.set_character(id)
	_name_label.text = CharacterRoster.display_name(id)
	_name_label.add_theme_color_override("font_color", accent)
	_tagline.text = CharacterRoster.tagline(id)
	_ability_name.text = "%s  •  %s" % [CharacterAbility.display_name(id), CharacterAbility.trigger_name(id)]
	_ability_name.add_theme_color_override("font_color", accent.lightened(0.25))
	_ability_text.text = CharacterAbility.text(id)
	_card.add_theme_stylebox_override("panel", UiKit.panel_box(accent, 0.94))
	var stats: Dictionary = CharacterRoster.stats(id)
	var keys: Array = stats.keys()
	for i: int in _bars.size():
		_bars[i].set_value(stats[keys[i]], accent)
	var record: Dictionary = PlayerStats.for_character(id)
	record["kd"] = "%.1f" % PlayerStats.kd(id)
	for field: String in _record_values.keys():
		(_record_values[field] as Label).text = str(record[field])
	if animate:
		_name_label.pivot_offset = _name_label.size / 2.0
		_name_label.scale = Vector2(1.25, 1.25)
		var tw: Tween = _name_label.create_tween()
		tw.tween_property(_name_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## NEXT for playable characters; otherwise UNLOCK (Coins) or how to get it.
func _update_start() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var id: String = _picked
	_start.disabled = false
	if p.can_play(id):
		_start.text = "NEXT"
	elif EconomyCatalog.price(id) > 0:
		var cost: int = EconomyCatalog.price(id)
		if p.coins >= cost:
			_start.text = "UNLOCK  •  %s COINS" % UiKit.thousands(cost)
		else:
			_start.text = "NEED %s COINS" % UiKit.thousands(cost)
			_start.disabled = true
	else:
		_start.text = "UNLOCKS AT LEVEL %d" % EconomyCatalog.road_level(id)
		_start.disabled = true
	_start.add_theme_font_size_override("font_size", 46 if _start.text == "NEXT" else 34)


func _on_start() -> void:
	if PlayerProfile.data.can_play(_picked):
		start_requested.emit()
		return
	if PlayerProfile.unlock(_picked):
		Sound.play("victory", 0.7)
		Haptics.pulse(80, 0.8)
		_update_tile(_picked)
		_select(_picked, true)

