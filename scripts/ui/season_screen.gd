class_name SeasonScreen
extends Control
## The season (D-042). PASS: 50 tiers with free rewards to claim, and the paid
## track shown as a plan (nothing can be bought). RANK: your Trophies, what each
## rank pays, and how Trophies are won and lost.

signal back_requested
signal tab_picked(id: String)

enum Tab { PASS, RANK }

const COLUMN_W: float = 206.0
const COLUMN_GAP: int = 12

var _start_tab: int = Tab.PASS
var _content: Control
var _tab_buttons: Array[Button] = []
var _track: ScrollContainer


func _init(tab: int = Tab.PASS) -> void:
	_start_tab = tab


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
	main.add_theme_constant_override("separation", 16)
	margin.add_child(main)
	main.add_child(UiKit.screen_header(SeasonCatalog.season_name(PlayerProfile.data.season), func() -> void: back_requested.emit()))
	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_buttons = UiKit.tabs(["SEASON PASS", "RANK"], _show_tab, 340)
	RedDot.put(_tab_buttons[Tab.PASS], func() -> bool: return Attention.season(PlayerProfile.data) > 0)
	for b: Button in _tab_buttons:
		tab_row.add_child(b)
	main.add_child(tab_row)
	_content = MarginContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(_content)
	show_tab(_start_tab)
	UiKit.animate_in(main, 0.05, Vector2(0, 40))
	LobbyTabs.attach(self, margin, "progress", func(id: String) -> void: tab_picked.emit(id))


func show_tab(index: int) -> void:
	_tab_buttons[index].button_pressed = true
	_show_tab(index)


func _show_tab(index: int) -> void:
	_track = null
	for c: Node in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_content.add_child(_build_pass() if index == Tab.PASS else _build_rank())


static func ends_text() -> String:
	var days: int = SeasonCatalog.days_left(PlayerProfile.data.season, PlayerProfile.today())
	if days < 0:
		return "Season 1 starts at launch"
	return "Last day" if days <= 1 else "%d days left" % days


static func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# --- Pass ---------------------------------------------------------------------------

func _build_pass() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var tier: int = p.pass_tier()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)

	var head: PanelContainer = UiKit.framed_card(UiKit.ACCENT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	head.add_child(row)
	row.add_child(UiKit.label("TIER %d" % tier, 54, UiKit.ACCENT, 10))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 6)
	row.add_child(mid)
	var into: int = p.pass_xp - SeasonCatalog.total_xp(tier)
	var need: int = SeasonCatalog.tier_xp(tier + 1)
	var goal: String = "to tier %d" % (tier + 1)
	if tier >= SeasonCatalog.PASS_TIERS:
		into = into % SeasonCatalog.PASS_BONUS_XP
		need = SeasonCatalog.PASS_BONUS_XP
		goal = "to the next +%d Coins" % SeasonCatalog.PASS_BONUS_COINS
	mid.add_child(UiKit.label("%s / %s XP %s  •  XP comes from matches and challenges  •  %s" % [
		UiKit.thousands(into), UiKit.thousands(need), goal, ends_text()], 24, UiKit.TEXT))
	mid.add_child(UiKit.progress_bar(float(into) / float(need), UiKit.ACCENT, 22))
	if Attention.picks(p) > 0:
		var pick: Button = _action("PICK A HERO", _open_picker)
		RedDot.put(pick)
		row.add_child(pick)
	var waiting: Array[int] = p.unclaimed_tiers()
	if not waiting.is_empty():
		row.add_child(_action("CLAIM ALL (%d)" % waiting.size(), func() -> void: _claim(waiting)))
	box.add_child(head)

	var lanes := HBoxContainer.new()
	lanes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lanes.add_theme_constant_override("separation", 16)
	box.add_child(lanes)
	lanes.add_child(_lane_names())
	_track = ScrollContainer.new()
	_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lanes.add_child(_track)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", COLUMN_GAP)
	columns.mouse_filter = Control.MOUSE_FILTER_PASS
	_track.add_child(columns)
	for t: int in range(1, SeasonCatalog.PASS_TIERS + 1):
		columns.add_child(_column(t, tier))
	# Open on the first thing to claim, or where you are now
	var focus: int = waiting[0] if not waiting.is_empty() else tier + 1
	_scroll_to.call_deferred(_track, focus)
	return box


func _scroll_to(track: ScrollContainer, tier: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(track):
		track.scroll_horizontal = roundi((tier - 2) * (COLUMN_W + COLUMN_GAP))


func _action(text: String, callback: Callable) -> Button:
	var b: Button = UiKit.primary_button(text, callback, 330, UiKit.GOOD)
	b.custom_minimum_size.y = 90
	b.add_theme_font_size_override("font_size", 32)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _lane_names() -> Control:
	var names := VBoxContainer.new()
	names.custom_minimum_size.x = 226
	names.add_theme_constant_override("separation", 10)
	var free: PanelContainer = UiKit.framed_card(UiKit.GOOD)
	free.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var free_text := _center(UiKit.label("FREE", 40, UiKit.GOOD, 8))
	free_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	free.add_child(free_text)
	names.add_child(free)
	var gap := Control.new()
	gap.custom_minimum_size.y = 52
	names.add_child(gap)
	var paid: PanelContainer = UiKit.framed_card(Color("b06bff"))
	paid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	var lock: TextureRect = GameArt.rect(GameArt.ui("lock"), Vector2(56, 56))
	box.add_child(lock)
	box.add_child(_center(UiKit.label("PREMIUM", 32, Color("cfa6ff"), 8)))
	var note := _center(UiKit.label("Not on sale yet. Looks only, never power.", 19, UiKit.TEXT))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	paid.add_child(box)
	names.add_child(paid)
	return names


func _column(t: int, tier: int) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var reached: bool = t <= tier
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = COLUMN_W
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_PASS

	var reward: Dictionary = SeasonCatalog.free_reward(t)
	var claimable: bool = p.can_claim(t)
	var top: Control
	if reward.is_empty():
		top = Control.new()
		top.mouse_filter = Control.MOUSE_FILTER_PASS
	else:
		top = UiKit.framed_card(UiKit.GOOD if claimable else (UiKit.PANEL_LIGHT if reached else Color.WHITE))
		top.mouse_filter = Control.MOUSE_FILTER_PASS
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 6)
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		top.add_child(box)
		box.add_child(_reward_icon(reward))
		box.add_child(_center(UiKit.label(_reward_text(reward), 22, UiKit.TEXT, 4)))
		if claimable:
			var b: Button = UiKit.primary_button("CLAIM", func() -> void: _claim([t]), 0, UiKit.GOOD)
			b.custom_minimum_size.y = 64
			b.add_theme_font_size_override("font_size", 26)
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			box.add_child(b)
			RedDot.put(top, Callable(), ProgressScreen.CARD_CORNER)
		elif reached:
			box.add_child(_center(UiKit.label("CLAIMED", 20, UiKit.GOOD)))
			top.modulate = Color(0.72, 0.72, 0.78)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(top)

	var node := PanelContainer.new()
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.custom_minimum_size.y = 52
	var tint: Color = UiKit.ACCENT if reached else (UiKit.ACCENT_2 if t == tier + 1 else UiKit.PANEL_LIGHT)
	var sb: StyleBoxFlat = UiKit.box(tint if reached else UiKit.PANEL, 26, tint, 3)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	node.add_theme_stylebox_override("panel", sb)
	node.add_child(_center(UiKit.label(str(t), 28, UiKit.BG if reached else UiKit.TEXT)))
	col.add_child(node)

	var bottom: Control
	if SeasonCatalog.PASS_PAID_PLAN.has(t):
		bottom = UiKit.framed_card(Color("b06bff"))
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		bottom.add_child(box)
		var lock: TextureRect = GameArt.rect(GameArt.ui("lock"), Vector2(60, 60))
		box.add_child(lock)
		var plan := _center(UiKit.label(SeasonCatalog.PASS_PAID_PLAN[t], 21, UiKit.TEXT, 4))
		plan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(plan)
		box.add_child(_center(UiKit.label("PLANNED", 17, UiKit.TEXT_DIM)))
		bottom.modulate = Color(0.8, 0.8, 0.86)
	else:
		bottom = Control.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_PASS
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(bottom)
	return col


func _reward_icon(reward: Dictionary) -> Control:
	var px := Vector2(96, 96)
	match reward["kind"]:
		"coins":
			return GameArt.rect(UiKit.coin_texture(), px)
		"gems":
			return GameArt.rect(UiKit.gem_texture(), px)
		"drop":
			return GameArt.rect(GameArt.ui("drop_closed"), px)
		"border":
			var holder: Control = GameArt.avatar(PlayerProfile.data.avatar_id(), SeasonCatalog.pass_border(PlayerProfile.data.season), 110.0)
			holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			return holder
		"pick":
			return GameArt.rect(GameArt.portrait("alien"), px)
	return GameArt.rect(GameArt.ui("star"), px)


static func _reward_text(reward: Dictionary) -> String:
	match reward["kind"]:
		"coins":
			return "%s COINS" % UiKit.thousands(int(reward["amount"]))
		"gems":
			return "%d GEMS" % int(reward["amount"])
		"drop":
			return "FREE DROP"
		"pick":
			return "RARE OR EPIC\nHERO"
		"title":
			return "TITLE\n%s" % SeasonCatalog.item_name(SeasonCatalog.pass_title(PlayerProfile.data.season))
		"border":
			return "BORDER"
	return ""


## Coins or Gems from one tier fly straight to your balance; anything else, or
## CLAIM ALL, is shown first.
func _claim(tiers: Array) -> void:
	var got: Array[Dictionary] = []
	Purse.cover(1, get_tree())  # the balance moves after the reveal
	for t: int in tiers:
		var reward: Dictionary = PlayerProfile.claim_tier(t)
		if not reward.is_empty():
			reward["why"] = "SEASON TIER %d" % t
			got.append(reward)
	Purse.from = get_global_mouse_position()
	Purse.cover(-1, get_tree())
	if got.is_empty():
		return
	var scroll: int = _track.scroll_horizontal
	_show_tab(Tab.PASS)
	if tiers.size() == 1:
		_keep_scroll.call_deferred(_track, scroll)
	var pick: bool = got.any(func(r: Dictionary) -> bool: return r["kind"] == "pick")
	got = got.filter(func(r: Dictionary) -> bool: return r["kind"] != "pick")
	if got.is_empty():
		_open_picker()
		return
	if got.size() == 1 and got[0]["kind"] in ["coins", "gems"]:
		Haptics.pulse(50, 0.6)
		if pick:
			_open_picker()
		return
	RewardReveal.open(self, got).closed.connect(func(action: String) -> void:
		if action == "open_drop":
			_open_drop()
		elif pick:
			_open_picker())


func _open_drop() -> void:
	var popup := DropPopup.new()
	popup.closed.connect(func() -> void:
		_show_tab(Tab.PASS)
		RewardReveal.open_waiting_soon(self))
	add_child(popup)


## Claiming one reward must not move the track under the player's thumb.
func _keep_scroll(track: ScrollContainer, value: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(track):
		track.scroll_horizontal = value


func _open_picker() -> void:
	var popup := FighterPickPopup.new()
	popup.closed.connect(func(picked: String) -> void:
		_show_tab(Tab.PASS)
		if picked != "":
			RewardReveal.open(self, [{"kind": "fighter", "id": picked}] as Array[Dictionary]))
	add_child(popup)


# --- Rank ----------------------------------------------------------------------------

func _build_rank() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var col: Color = SeasonCatalog.rank_color(p.trophies)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)

	var you: PanelContainer = UiKit.framed_card(col)
	you.custom_minimum_size.x = 640
	row.add_child(you)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	you.add_child(box)
	var badge := RankBadge.new(p.trophies, 270.0)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(badge)
	box.add_child(_center(UiKit.label(SeasonCatalog.rank_name(p.trophies), 58, UiKit.readable(col), 12)))
	box.add_child(_center(UiKit.label("%s TROPHIES" % UiKit.thousands(p.trophies), 34, UiKit.TEXT, 6)))
	var step: Array[int] = SeasonCatalog.step_range(p.trophies)
	if step[1] > step[0]:
		box.add_child(UiKit.progress_bar(float(p.trophies - step[0]) / float(step[1] - step[0]), col, 20))
		box.add_child(_center(UiKit.label("%d more for %s" % [step[1] - p.trophies, SeasonCatalog.rank_name(step[1])], 26, UiKit.TEXT)))
	box.add_child(_center(UiKit.label("Best this season %s  •  Best ever %s" % [
		UiKit.thousands(p.season_best), UiKit.thousands(p.best_trophies)], 22, UiKit.TEXT_DIM)))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	var reached: int = SeasonCatalog.rank_index(p.season_best)
	for i: int in range(SeasonCatalog.RANKS.size() - 1, -1, -1):
		right.add_child(_rank_row(i, i == reached, i <= reached))
	var info := UiKit.label(rules_text(p.season), 22, UiKit.TEXT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(info)
	return row


static func rules_text(season: int) -> String:
	var out: Array[String] = ["%s." % ends_text(),
		"Every battle you fight in earns Trophies and none are ever taken away. A win pays far more, and 8-player wins pay the most."]
	out.append("Only online quick matches count, and from Platinum they count less when bots fill the seats." if Online.servers_open()
		else "Solo battles count until our servers open. After that, only online quick matches do.")
	if SeasonCatalog.is_first_season(season):
		out.append("Every battle pays 25% more this season.")
	out.append("Play %d ranked battles to earn your best rank's reward." % SeasonCatalog.SEASON_REWARD_BATTLES)
	out.append("Season 1 starts everyone at zero." if season == 0 else "The next season starts %d ranks lower, but not below Silver." % SeasonCatalog.RESET_RANKS)
	return " ".join(out)


func _rank_row(i: int, current: bool, reached: bool) -> Control:
	var rank: Dictionary = SeasonCatalog.RANKS[i]
	var from: int = int(rank["from"])
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.92), 16, rank["color"] if current else UiKit.PANEL_LIGHT, 4 if current else 2)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	row.add_child(RankBadge.new(from, 64.0, not reached))
	var n := UiKit.label(rank["name"], 32, UiKit.readable(rank["color"]) if reached else UiKit.TEXT_DIM, 6)
	n.custom_minimum_size.x = 250
	row.add_child(n)
	var need := UiKit.label("%s+" % UiKit.thousands(from), 26, UiKit.TEXT_DIM)
	need.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(need)
	if i >= SeasonCatalog.SEASON_TITLE_RANK:
		row.add_child(UiKit.label("SEASON TITLE  +", 22, UiKit.TEXT_DIM))
	row.add_child(UiKit.currency(int(rank["season"]), false, 28, UiKit.COIN))
	return card
