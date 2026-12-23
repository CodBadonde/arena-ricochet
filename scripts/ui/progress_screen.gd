class_name ProgressScreen
extends Control
## Everything the player is working towards: daily and weekly challenges with
## Ricochet Drops, the level road, achievements and character mastery.

signal back_requested
signal tab_picked(id: String)
signal season_requested
## PLAY on the daily side game's card.
signal tumble_requested

const TABS: Array[String] = ["CHALLENGES", "LEVEL ROAD", "ACHIEVEMENTS", "MASTERY"]

const CHALLENGES: int = 0
const LEVEL_ROAD: int = 1
## Puts a red dot on the frame of a card, outside its content.
const CARD_CORNER := Vector2(-8, 2)

## The tab to open on. CHALLENGES is the MISSIONS screen, on its own; the others
## share the PROGRESS screen (D-054).
var first_tab: int = CHALLENGES

var _content: VBoxContainer
var _scroll: ScrollContainer
var _tab_buttons: Array[Button] = []
var _tab: int = 0


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	PlayerProfile.refresh()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_02().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.72))

	var margin: MarginContainer = UiKit.safe_margin()
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 18)
	margin.add_child(main)
	main.add_child(UiKit.screen_header("MISSIONS" if first_tab == CHALLENGES else "PROGRESS", func() -> void: back_requested.emit()))

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	# The season has a screen of its own; this is the way to it from PROGRESS
	var season: Button = UiKit.tabs(["SEASON"], func(_i: int) -> void: season_requested.emit(), 300)[0]
	season.name = "Season"
	season.toggle_mode = false
	RedDot.put(season, func() -> bool: return Attention.season(PlayerProfile.data) > 0)
	tab_row.add_child(season)
	_tab_buttons = UiKit.tabs(TABS, _show_tab, 300)
	for b: Button in _tab_buttons:
		tab_row.add_child(b)
	_tab_buttons[CHALLENGES].visible = false
	tab_row.visible = first_tab != CHALLENGES
	main.add_child(tab_row)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	_scroll.add_child(_content)

	show_tab(first_tab)
	UiKit.animate_in(main, 0.05, Vector2(0, 40))
	LobbyTabs.attach(self, margin, "missions" if first_tab == CHALLENGES else "progress", func(id: String) -> void: tab_picked.emit(id))


func show_tab(index: int) -> void:
	_tab_buttons[index].button_pressed = true
	_show_tab(index)


func _show_tab(index: int) -> void:
	_tab = index
	for c: Node in _content.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0
	match index:
		0:
			_build_challenges()
		1:
			_build_road()
		2:
			_build_achievements()
		3:
			_build_mastery()


static func _card(tint: Color = UiKit.PANEL_LIGHT) -> PanelContainer:
	return UiKit.framed_card(tint if tint != UiKit.PANEL_LIGHT else Color.WHITE)


static func _time_to_midnight() -> String:
	var t: Dictionary = Time.get_time_dict_from_system()
	var left: int = 86400 - (int(t["hour"]) * 3600 + int(t["minute"]) * 60 + int(t["second"]))
	return "%dh %02dm" % [left / 3600, (left % 3600) / 60]


# --- Challenges -----------------------------------------------------------------

func _build_challenges() -> void:
	var p: PlayerProgress = PlayerProfile.data
	_content.add_child(_tumble_card())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	_content.add_child(cols)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	left.name = "Dailies"
	cols.add_child(left)
	var rerolls: int = EconomyCatalog.FREE_REROLLS_PER_DAY - p.rerolls_used
	left.add_child(UiKit.label("DAILY  •  new in %s  •  %s" % [_time_to_midnight(),
		"%d re-roll%s left" % [rerolls, "" if rerolls == 1 else "s"] if rerolls > 0 else "re-roll used today"], 26, UiKit.ACCENT_2))
	for i: int in p.daily.size():
		left.add_child(_challenge_row(p.daily[i], EconomyCatalog.DAILY_COINS, i))

	# Ricochet Drops
	var drops := _card(UiKit.GOOD)
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 20)
	drops.add_child(drow)
	drow.add_child(GameArt.rect(GameArt.ui("drop_closed"), Vector2(112, 104)))
	var dtext := VBoxContainer.new()
	dtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dtext.add_theme_constant_override("separation", 0)
	dtext.add_child(UiKit.label("RICOCHET DROPS", 32, UiKit.GOOD, 6))
	var next_win: int = 0
	for w: int in EconomyCatalog.DROP_WINS:
		if p.wins_today < w:
			next_win = w
			break
	var drop_note: String = "Wins today: %d.  Next Drop at win %d." % [p.wins_today, next_win] if next_win > 0 else "All 3 Drops earned today. Back tomorrow."
	dtext.add_child(UiKit.label(drop_note, 22, UiKit.TEXT_DIM))
	drow.add_child(dtext)
	var open := UiKit.primary_button("OPEN (%d)" % p.drops_pending, _open_drops, 300, UiKit.GOOD)
	open.disabled = p.drops_pending <= 0
	open.custom_minimum_size.y = 90
	open.add_theme_font_size_override("font_size", 34)
	if p.drops_pending > 0:
		RedDot.put(open)
	drow.add_child(open)
	left.add_child(drops)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	cols.add_child(right)
	var done: int = p.weekly.filter(func(c: Dictionary) -> bool: return c["done"]).size()
	right.add_child(UiKit.label("WEEKLY  •  %d of %d  •  all five: +%d bonus%s" % [
		done, p.weekly.size(), EconomyCatalog.WEEKLY_SET_BONUS, "  (claimed)" if p.weekly_bonus_claimed else ""], 26, UiKit.ACCENT_2))
	for c: Dictionary in p.weekly:
		right.add_child(_challenge_row(c, EconomyCatalog.WEEKLY_COINS, -1))


## The daily side game: today's fighters, what it pays and PLAY.
func _tumble_card() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var day: int = TumbleCatalog.seed_of(PlayerProfile.today())
	var card := PanelContainer.new()
	var skin: LobbyBox = LobbyBox.make(Color("5a2f8cf5"), Color("241447f5"), UiKit.ACCENT if not p.tumble_paid else Color("8a76b8"), Vector2(20, 20), Vector2(26, 4))
	if not p.tumble_paid:
		skin.glow = Color(UiKit.ACCENT, 0.25)
	card.add_theme_stylebox_override("panel", skin)
	card.name = "TumbleCard"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	var pile := TumblePile.new(TumbleCatalog.kinds(day))
	row.add_child(pile)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(UiKit.label(TumbleCatalog.NAME, 36, UiKit.ACCENT, 10))
	text.add_child(UiKit.label("Match three to smash the wall. A new wall every day.", 22, UiKit.TEXT))
	if p.tumble_paid:
		text.add_child(UiKit.label("Coins earned today  •  best today %s  •  new wall in %s" % [UiKit.thousands(p.tumble_today), _time_to_midnight()], 22, UiKit.GOOD))
	else:
		var pays := HBoxContainer.new()
		pays.add_child(UiKit.label("Today's first go pays up to", 22, UiKit.TEXT))
		pays.add_child(UiKit.currency(TumbleCatalog.max_coins(), false, 24, UiKit.COIN))
		text.add_child(pays)
	var play := UiKit.primary_button("PLAY" if not p.tumble_paid else "PLAY AGAIN", func() -> void: tumble_requested.emit(), 320, UiKit.GOOD)
	play.name = "Tumble"
	play.custom_minimum_size.y = 88
	play.add_theme_font_size_override("font_size", 38)
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	RedDot.put(play, func() -> bool: return Attention.side_game(PlayerProfile.data) > 0)
	row.add_child(play)
	return card


func _challenge_row(c: Dictionary, reward: int, reroll_index: int) -> Control:
	var def: Dictionary = EconomyCatalog.challenge(c["id"])
	var card := _card(UiKit.GOOD if c["done"] else UiKit.PANEL_LIGHT)
	if reroll_index >= 0:
		card.name = "Daily%d" % reroll_index
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	# Star lights up when done, so progress reads without reading
	var star: TextureRect = GameArt.rect(GameArt.ui("star"), Vector2(58, 58))
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not c["done"]:
		star.modulate = Color(0.4, 0.42, 0.5, 0.8)
	row.add_child(star)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 6)
	var name_label := UiKit.label(String(def["text"]), 28, UiKit.GOOD if c["done"] else UiKit.TEXT)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(name_label)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 12)
	var bar: Control = UiKit.progress_bar(float(c["progress"]) / float(def["target"]), UiKit.GOOD if c["done"] else UiKit.ACCENT, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(bar)
	bar_row.add_child(UiKit.label("DONE" if c["done"] else "%s / %s" % [UiKit.thousands(int(c["progress"])), UiKit.thousands(int(def["target"]))], 22, UiKit.TEXT_DIM))
	text.add_child(bar_row)
	row.add_child(text)
	row.add_child(UiKit.currency(reward, false, 28, UiKit.COIN if not c["done"] else UiKit.TEXT_DIM))
	if reroll_index >= 0 and not c["done"] and PlayerProfile.data.can_reroll():
		var b: Button = UiKit.button("RE-ROLL", _ask_reroll.bind(reroll_index), 170)
		b.name = "Reroll%d" % reroll_index
		b.custom_minimum_size.y = 72
		b.add_theme_font_size_override("font_size", 24)
		row.add_child(b)
	if reroll_index >= 0 and not c["done"]:
		RedDot.put(card, Callable(), CARD_CORNER)
	return card


func _ask_reroll(index: int) -> void:
	var popup := RerollPopup.new(index)
	popup.closed.connect(_rerolled.bind(index))
	add_child(popup)


## Rebuilds the list where it stands; only the swapped challenge moves.
func _rerolled(swapped: bool, index: int) -> void:
	var at: int = _scroll.scroll_vertical
	for c: Node in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_build_challenges()
	_scroll.set_deferred("scroll_vertical", at)
	if swapped:
		var card: Control = _content.find_child("Daily%d" % index, true, false)
		UiKit.animate_in(card, 0.05, Vector2(90, 0), 0.4)


func _open_drops() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(func() -> void:
		_show_tab(_tab)
		RewardReveal.open_waiting_soon(self))
	add_child(popup)


# --- Level road -------------------------------------------------------------------

func _build_road() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var head := UiKit.label("LEVEL %d  •  %s / %s XP to the next level  •  XP comes from every match and challenge" % [
		p.level, UiKit.thousands(p.xp), UiKit.thousands(p.xp_needed())], 26, UiKit.ACCENT_2)
	_content.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.name = "Road"  # the guided tour points at these (TourSteps)
	_content.add_child(grid)
	for lv: int in range(2, EconomyCatalog.MAX_LEVEL + 1):
		var reached: bool = p.level >= lv
		var next: bool = p.level + 1 == lv
		var card := _card(UiKit.GOOD if reached else (UiKit.ACCENT if next else UiKit.PANEL_LIGHT))
		card.custom_minimum_size = Vector2(272, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var title := UiKit.label("LEVEL %d" % lv, 26, UiKit.GOOD if reached else (UiKit.ACCENT if next else UiKit.TEXT_DIM))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		var road_id: String = EconomyCatalog.ROAD.get(lv, "")
		if road_id != "":
			var icon := TextureRect.new()
			icon.texture = GameArt.portrait(road_id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(0, 96)
			if not reached:
				icon.modulate = Color(0.6, 0.6, 0.65)
			box.add_child(icon)
			var n := UiKit.label(CharacterRoster.display_name(road_id), 26, UiKit.readable(CharacterRoster.accent(road_id)), 6)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(n)
		else:
			var spacer := Control.new()
			spacer.custom_minimum_size.y = 28
			box.add_child(spacer)
			box.add_child(UiKit.currency(EconomyCatalog.level_coins(lv), false, 34, UiKit.COIN if not reached else UiKit.TEXT_DIM))
			var spacer2 := Control.new()
			spacer2.custom_minimum_size.y = 28
			box.add_child(spacer2)
		var state := UiKit.label("GOT IT" if reached else ("NEXT" if next else ""), 20, UiKit.GOOD if reached else UiKit.ACCENT)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(state)
		grid.add_child(card)


# --- Achievements -----------------------------------------------------------------

func _build_achievements() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var total: int = 0
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		total += p.tiers_claimed(a["id"])
	_content.add_child(UiKit.label("%d of %d tiers earned  •  bronze +%d, silver +%d, gold +%d Coins  •  these titles and borders can't be bought" % [
		total, EconomyCatalog.ACHIEVEMENTS.size() * 3, EconomyCatalog.ACHIEVEMENT_COINS[0],
		EconomyCatalog.ACHIEVEMENT_COINS[1], EconomyCatalog.ACHIEVEMENT_COINS[2]], 26, UiKit.ACCENT_2))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(grid)
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		var t: int = p.tiers_claimed(a["id"])
		var card := _card(EconomyCatalog.TIER_COLORS[t - 1] if t > 0 else UiKit.PANEL_LIGHT)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.x = 840
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)
		# Conor's painted badge, dark until the first tier is earned
		var badge: TextureRect = GameArt.rect(GameArt.achievement_badge(a["id"]), Vector2(104, 104))
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if t == 0:
			badge.modulate = Color(0.6, 0.62, 0.7, 0.9)
		row.add_child(badge)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 4)
		row.add_child(text)
		var head := HBoxContainer.new()
		head.add_child(UiKit.label(String(a["name"]).to_upper(), 30, UiKit.TEXT, 4))
		head.add_child(UiKit.label(String(a["group"]), 18, UiKit.TEXT_DIM))
		text.add_child(head)
		var value: int = p.stat_value(a["stat"])
		var target: int = int(a["tiers"][mini(t, 2)])
		var bar_row := HBoxContainer.new()
		var bar: Control = UiKit.progress_bar(1.0 if t >= 3 else float(value) / float(target), EconomyCatalog.TIER_COLORS[mini(t, 2)], 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar_row.add_child(bar)
		bar_row.add_child(UiKit.label("COMPLETE" if t >= 3 else "%s / %s" % [UiKit.thousands(value), UiKit.thousands(target)], 20, UiKit.TEXT_DIM))
		text.add_child(bar_row)
		var prizes := HBoxContainer.new()
		prizes.add_theme_constant_override("separation", 24)
		for i: int in 3:
			var prize: String = a.get(EconomyCatalog.TIER_ITEMS[i], "")
			if prize != "":
				prizes.add_child(UiKit.label("%s: %s %s" % [EconomyCatalog.TIER_NAMES[i], EconomyCatalog.item(prize)["name"],
					PlayerProgress.item_type(prize).to_upper()], 18, UiKit.GOOD if p.has_item(prize) else EconomyCatalog.TIER_COLORS[i]))
		if prizes.get_child_count() > 0:
			text.add_child(prizes)
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 8)
		for i: int in 3:
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(30, 30)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var col: Color = EconomyCatalog.TIER_COLORS[i] if i < t else Color(EconomyCatalog.TIER_COLORS[i], 0.18)
			pip.add_theme_stylebox_override("panel", UiKit.box(col, 15, Color(EconomyCatalog.TIER_COLORS[i], 0.8), 2))
			pips.add_child(pip)
		row.add_child(pips)
		grid.add_child(card)


# --- Mastery -----------------------------------------------------------------------

func _build_mastery() -> void:
	_content.add_child(UiKit.label("Play a hero to master them  •  +%d Coins a level  •  level 5 title, level 8 border, level 10 master title" % EconomyCatalog.MASTERY_LEVEL_COINS, 26, UiKit.ACCENT_2))
	var p: PlayerProgress = PlayerProfile.data
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(grid)
	var ids: Array[String] = CharacterRoster.ids()
	var roster: Array[String] = CharacterRoster.ids()
	ids.sort_custom(func(a: String, b: String) -> bool:
		if p.mastery_points(a) != p.mastery_points(b):
			return p.mastery_points(a) > p.mastery_points(b)
		return roster.find(a) < roster.find(b))
	for id: String in ids:
		var points: int = p.mastery_points(id)
		var lv: int = EconomyCatalog.mastery_level(points)
		var card := _card(CharacterRoster.accent(id) if lv > 0 else UiKit.PANEL_LIGHT)
		card.custom_minimum_size = Vector2(272, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var icon := TextureRect.new()
		icon.texture = GameArt.portrait(id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(0, 96)
		if not p.can_play(id):
			icon.modulate = Color(0.55, 0.55, 0.6)
		box.add_child(icon)
		var n := UiKit.label(CharacterRoster.display_name(id), 24, UiKit.readable(CharacterRoster.accent(id)), 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(n)
		var l := UiKit.label("MASTERY %d" % lv, 22, UiKit.ACCENT if lv > 0 else UiKit.TEXT_DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		var lo: int = 0 if lv == 0 else EconomyCatalog.MASTERY_LEVELS[lv - 1]
		var hi: int = EconomyCatalog.MASTERY_LEVELS[mini(lv, 9)]
		box.add_child(UiKit.progress_bar(1.0 if lv >= 10 else float(points - lo) / float(maxi(1, hi - lo)), CharacterRoster.accent(id), 10))
		grid.add_child(card)


## Today's fighters in a small honeycomb, for the side game's card.
class TumblePile extends Control:
	var _ids: Array[String]

	func _init(ids: Array[String]) -> void:
		_ids = ids
		custom_minimum_size = Vector2(262, 108)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var across: float = 60.0
		for i: int in 7:
			var top: bool = i < 4
			var at := Vector2(38.0 + (i if top else i - 4 + 0.5) * across, 28.0 if top else 28.0 + across * 0.87)
			var strip: Texture2D = GameArt.token_faces(_ids[i % _ids.size()])
			var cell := Vector2(across, across) / TokenFace.BODY_FILL
			draw_texture_rect_region(strip, Rect2(at - cell / 2.0, cell), TokenFace.region(strip.get_size(), [0, 2, 3, 0, 1, 4, 2][i]))
