class_name MainMenu
extends Node
## Title screen. Bots battle in the background (attract mode) behind the menu.
## Left: logo and buttons. Right: the player's current fighter and their record.

signal start_pressed
signal settings_pressed
signal progress_pressed
signal shop_pressed
signal online_pressed
signal quit_pressed

var _logo: Control
var _logo_top: Label
var _logo_bottom: Label
var _t: float = 0.0


func _ready() -> void:
	var attract := Match.new()
	attract.attract = true
	add_child(attract)

	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	var root: Control = UiKit.full_rect(Control.new())
	root.theme = UiKit.theme()
	ui.add_child(root)

	# Dark wash on the left for the logo and buttons, lighter on the right so the
	# battle stays visible, and a soft fade at the bottom.
	root.add_child(UiKit.dim_layer(0.25))
	var side_shade := TextureRect.new()
	side_shade.texture = UiKit.gradient_texture(
		[Color(UiKit.BG, 0.94), Color(UiKit.BG, 0.75), Color(UiKit.BG, 0.0)], [0.0, 0.42, 0.75], true)
	side_shade.stretch_mode = TextureRect.STRETCH_SCALE
	side_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(side_shade)
	root.add_child(side_shade)
	var bottom_shade := TextureRect.new()
	bottom_shade.texture = UiKit.gradient_texture([Color(UiKit.BG, 0.0), Color(UiKit.BG, 0.85)], [0.55, 1.0])
	bottom_shade.stretch_mode = TextureRect.STRETCH_SCALE
	bottom_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(bottom_shade)
	root.add_child(bottom_shade)

	# Left column: logo + buttons
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 22)
	col.anchor_top = 0.0
	col.anchor_bottom = 1.0
	col.offset_left = 120
	col.offset_right = 900
	root.add_child(col)

	# Conor's painted logo (D-035); the old text logo stays as a fallback
	var logo_tex: Texture2D = GameArt.ui("logo")
	if logo_tex != null:
		var logo_rect: TextureRect = GameArt.rect(logo_tex, Vector2(700, 318))
		logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_logo = logo_rect
		col.add_child(_logo)
	else:
		_logo = VBoxContainer.new()
		_logo.add_theme_constant_override("separation", -34)
		col.add_child(_logo)
		_logo_top = UiKit.label("ARENA", 120, UiKit.TEXT, 26)
		_logo_top.add_theme_color_override("font_outline_color", Color("0b0f16"))
		_logo.add_child(_logo_top)
		_logo_bottom = UiKit.label("RICOCHET", 150, UiKit.ACCENT, 30)
		_logo_bottom.add_theme_color_override("font_outline_color", Color("2a1300"))
		_logo.add_child(_logo_bottom)
	var sub := UiKit.label("AIM  •  LAUNCH  •  RICOCHET  •  SURVIVE", 28, UiKit.ACCENT_2, 8)
	col.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)

	var play: Button = UiKit.primary_button("PLAY", func() -> void: start_pressed.emit(), 560)
	play.custom_minimum_size.y = 132
	GameArt.style_button(play)
	play.add_theme_font_size_override("font_size", 64)
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var progress_text: String = "PROGRESS"
	PlayerProfile.refresh()
	if PlayerProfile.data.drops_pending > 0:
		progress_text = "PROGRESS  •  %d DROP%s" % [PlayerProfile.data.drops_pending, "" if PlayerProfile.data.drops_pending == 1 else "S"]
	var progress: Button = UiKit.button(progress_text, func() -> void: progress_pressed.emit(), 360)
	if PlayerProfile.data.drops_pending > 0:
		progress.add_theme_color_override("font_color", UiKit.GOOD)
	var shop: Button = UiKit.button("SHOP", func() -> void: shop_pressed.emit(), 180)
	row.add_child(progress)
	row.add_child(shop)
	col.add_child(row)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 20)
	var online: Button = UiKit.button("ONLINE", func() -> void: online_pressed.emit(), 250)
	online.add_theme_color_override("font_color", UiKit.ACCENT_2)
	var settings: Button = UiKit.button("SETTINGS", func() -> void: settings_pressed.emit(), 280)
	var quit: Button = UiKit.with_sound(UiKit.button("QUIT", func() -> void: quit_pressed.emit(), 200), "ui_back")
	row2.add_child(online)
	row2.add_child(settings)
	row2.add_child(quit)
	col.add_child(row2)

	var wallet := WalletBar.new()
	UiKit.place(wallet, Vector2(1, 0), Vector2(-700, 36), Vector2(620, 70))
	root.add_child(wallet)

	# Right: your fighter
	var fighter := _fighter_card()
	UiKit.place(fighter, Vector2(1.0, 0.5), Vector2(-660, -440), Vector2(560, 860))
	root.add_child(fighter)

	var version := UiKit.label("Test build %s" % ProjectSettings.get_setting("application/config/version", "0.1"), 22, UiKit.TEXT_DIM)
	UiKit.place(version, Vector2(1, 1), Vector2(-360, -56), Vector2(330, 40))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(version)

	# Entrance: logo drops in, then the rest slides in one after another
	UiKit.animate_in(_logo, 0.05, Vector2(0, -80), 0.6)
	UiKit.animate_in(sub, 0.25, Vector2(-60, 0))
	UiKit.animate_in(play, 0.35, Vector2(-120, 0))
	UiKit.animate_in(row, 0.45, Vector2(-120, 0))
	UiKit.animate_in(row2, 0.52, Vector2(-120, 0))
	UiKit.animate_in(wallet, 0.3, Vector2(0, -60))
	UiKit.animate_in(fighter, 0.4, Vector2(120, 0), 0.55)


func _fighter_card() -> Control:
	# Feature the player's main (most played) character; before any match is
	# played, show the selected fighter instead.
	var main_id: String = PlayerStats.most_played()
	var best_id: String = PlayerStats.best_kd()
	var heading: String = "YOUR MAIN  •  MOST PLAYED"
	if main_id == "":
		main_id = GameSettings.player_character
		heading = "YOUR FIGHTER"
	elif best_id == main_id:
		heading = "YOUR MAIN  •  BEST K/D"
	var id: String = main_id
	var accent: Color = CharacterRoster.accent(id)
	var card := PanelContainer.new()
	var p: PlayerProgress = PlayerProfile.data
	var card_box: StyleBoxFlat = UiKit.panel_box(accent, 0.72)
	if p.border != "border_none":
		# The equipped avatar border (shop, achievements or mastery)
		card_box.border_color = PlayerProgress.border_color(p.border)
		card_box.set_border_width_all(8)
		card_box.shadow_color = Color(card_box.border_color, 0.45)
	card.add_theme_stylebox_override("panel", card_box)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := UiKit.label(heading, 24, UiKit.TEXT_DIM)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var preview := HeroStage.new()
	preview.custom_minimum_size = Vector2(440, 430)
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(preview)
	preview.set_character(id, false)
	# The equipped avatar border with the fighter's portrait (D-039)
	var avatar: Control = GameArt.avatar(id, p.border, 128.0)
	UiKit.place(avatar, Vector2(0, 0), Vector2(-4, -4), Vector2(128, 128))
	preview.add_child(avatar)
	var name_label := UiKit.label(CharacterRoster.display_name(id), 60, accent, 12)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var player_title := UiKit.label(PlayerProgress.title_text(p.title), 26, UiKit.ACCENT, 6)
	player_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(player_title)
	var tag := UiKit.label("MASTERY %d  •  %s" % [p.mastery_level_of(id), CharacterRoster.tagline(id)], 22, UiKit.TEXT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tag)

	var record: Dictionary = PlayerStats.for_character(id)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 30)
	var cells: Array = [
		["MATCHES", str(record["matches"])],
		["WINS", str(record["wins"])],
		["KOs", str(record["kos"])],
		["K/D", "%.1f" % PlayerStats.kd(id)],
	]
	for entry: Array in cells:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		var v := UiKit.label(entry[1], 40, UiKit.TEXT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(v)
		var k := UiKit.label(entry[0], 18, UiKit.TEXT_DIM)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(k)
		stats.add_child(cell)
	box.add_child(stats)

	# A different character has the better K/D: give it a line of its own.
	if best_id != "" and best_id != id:
		var best_line := HBoxContainer.new()
		best_line.alignment = BoxContainer.ALIGNMENT_CENTER
		best_line.add_theme_constant_override("separation", 10)
		best_line.add_child(UiKit.label("BEST K/D", 20, UiKit.TEXT_DIM))
		best_line.add_child(UiKit.label(CharacterRoster.display_name(best_id), 26, CharacterRoster.accent(best_id), 6))
		best_line.add_child(UiKit.label("%.1f" % PlayerStats.kd(best_id), 26, UiKit.TEXT))
		box.add_child(best_line)
	return card


func _process(delta: float) -> void:
	_t += delta
	# Gentle idle motion on the logo
	if _logo == null or _logo.modulate.a < 0.99:
		return
	_logo.pivot_offset = _logo.size / 2.0
	_logo.rotation = sin(_t * 1.3) * 0.012
	_logo.scale = Vector2.ONE * (1.0 + 0.018 * sin(_t * 2.1))
