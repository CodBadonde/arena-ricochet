class_name RewardReveal
extends Control
## Shows what the player just got (D-056): a page for each fighter, rank, title,
## border, skin and finished week, then everything else as tiles. Every reward here is
## already paid and saved, so skipping, leaving or closing the app loses nothing.
##
## Rewards are dictionaries: {"kind": "fighter", "id"}, {"kind": "rank",
## "trophies", "amount"}, {"kind": "weekly", "amount"}, {"kind": "title" | "border" | "skin", "item"}, {"kind":
## "coins" | "gems", "amount"} or {"kind": "drop", "amount"}. "why" is an
## optional line saying what earned it.

## "open_drop" when the player asked for the Drop, "" otherwise.
signal closed(action: String)

const LAYER: int = 15
## Ignores taps this long after a page appears, so one meant for the screen
## below doesn't close it.
const GUARD: float = 0.3

var _pages: Array[Dictionary] = []
var _all: Array[Dictionary] = []
var _lines: Array = []  # [text, amount] rows of a match report
var _index: int = -1
var _page: Control
var _shown_at: float = 0.0
var _soft: Texture2D


## Opens on top of everything on `host`'s screen.
static func open(host: Node, rewards: Array[Dictionary]) -> RewardReveal:
	var reveal := RewardReveal.new()
	reveal._all = rewards
	reveal._pages = rewards.filter(func(r: Dictionary) -> bool: return r["kind"] in PlayerProgress.BIG_REWARDS)
	return _put(host, reveal)


## Everything a match paid, as one list: [text, Coins] rows.
static func open_list(host: Node, lines: Array) -> RewardReveal:
	var reveal := RewardReveal.new()
	reveal._lines = lines
	return _put(host, reveal)


## Shows the big rewards the player hasn't seen yet. Null if there are none.
static func open_waiting(host: Node) -> RewardReveal:
	if Purse.covers > 0 or not host.is_inside_tree() or host.is_queued_for_deletion():
		return null
	var rewards: Array[Dictionary] = PlayerProfile.take_unseen()
	return open(host, rewards) if not rewards.is_empty() else null


## The same a moment later, once the popup that led here has gone.
static func open_waiting_soon(host: Node) -> void:
	var tw: Tween = host.create_tween()  # dies with the screen
	tw.tween_interval(0.1)
	tw.tween_callback(open_waiting.bind(host))


static func _put(host: Node, reveal: RewardReveal) -> RewardReveal:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.add_child(reveal)
	host.add_child(layer)
	return reveal


func _enter_tree() -> void:
	add_to_group("popup")
	Purse.cover(1, get_tree())


func _exit_tree() -> void:
	Purse.cover(-1, get_tree())


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_soft = HeroStage._radial_texture()
	add_child(UiKit.dim_layer(0.93))
	_next()


## Android's back button: on to the next page, like the main button.
func handle_back() -> void:
	_next()


func _ready_for_tap() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _shown_at >= GUARD


func _next() -> void:
	if _index >= 0 and not _ready_for_tap():
		return
	_index += 1
	if _index < _pages.size():
		_show_page(_big_page(_pages[_index]))
		_celebrate(true)
	elif _index == _pages.size() and (_pages.size() < _all.size() or not _lines.is_empty()):
		_show_page(_list_page() if not _lines.is_empty() else _tiles_page())
		_celebrate(false)
	else:
		_close("")


## Skips the pages left, but still says what they were.
func _skip() -> void:
	if not _ready_for_tap():
		return
	_index = _pages.size()
	_show_page(_tiles_page())


func _show_page(page: Control) -> void:
	_shown_at = Time.get_ticks_msec() / 1000.0
	if _page != null:
		_page.queue_free()
	_page = page
	add_child(page)


func _celebrate(big: bool) -> void:
	Sound.play("reward_big" if big else "reward", 0.85)
	Haptics.pulse(110 if big else 50, 0.9 if big else 0.6)


func _close(action: String) -> void:
	if is_queued_for_deletion():
		return
	Purse.from = size * Vector2(0.5, 0.45) if _all.any(func(r: Dictionary) -> bool: return int(r.get("amount", 0)) > 0 and r["kind"] != "drop") else Vector2.INF
	closed.emit(action)
	get_parent().queue_free()
	queue_free()


# --- Pages ------------------------------------------------------------------------

func _big_page(r: Dictionary) -> Control:
	match r["kind"]:
		"weekly":
			return _weekly_page(r)
		"fighter":
			return _fighter_page(r)
		"rank":
			var badge := RankBadge.new(int(r["trophies"]), 330.0)
			badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var col: Color = SeasonCatalog.rank_color(int(r["trophies"]))
			return _item_page(r, "NEW RANK", badge, _name_of(r), UiKit.readable(col), "")
		"skin":
			var stage := HeroStage.new()
			stage.custom_minimum_size = Vector2(760, 560)
			stage.set_character(SkinCatalog.entry(r["item"])["hero"], true, r["item"])
			return _item_page(r, "NEW SKIN", stage, _name_of(r), EconomyCatalog.RARITY_COLORS[SkinCatalog.rarity(r["item"])], "")
		"border":
			var frame: Control = GameArt.avatar(PlayerProfile.data.avatar_id(), r["item"], 340.0)
			frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			return _item_page(r, "NEW BORDER", frame, _name_of(r), UiKit.readable(PlayerProgress.border_color(r["item"])), r["item"])
	# A title has no picture: show it as others will see it, under your avatar
	var who: Control = GameArt.avatar(PlayerProfile.data.avatar_id(), PlayerProfile.data.border, 280.0)
	who.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return _item_page(r, "NEW TITLE", who, _name_of(r), PlayerProgress.title_color(r["item"]), r["item"])


func _fighter_page(r: Dictionary) -> Control:
	var id: String = r["id"]
	var accent: Color = CharacterRoster.accent(id)
	var margin: MarginContainer = UiKit.safe_margin()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	margin.add_child(row)
	var stage := HeroStage.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	stage.set_character(id, true)
	var text := VBoxContainer.new()
	text.custom_minimum_size.x = 880
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 14)
	row.add_child(text)
	text.add_child(UiKit.label("NEW HERO", 40, UiKit.ACCENT_2, 10))
	text.add_child(UiKit.label(CharacterRoster.display_name(id), 120, accent.lightened(0.5), 22))
	var rarity: String = EconomyCatalog.rarity(id)
	var what: String = "%s  •  %s" % [rarity, CharacterRoster.role(id).to_upper()]
	if r.has("why"):
		what += "  •  %s" % r["why"]
	text.add_child(UiKit.label(what, 30, EconomyCatalog.RARITY_COLORS[rarity], 6))
	var ability := HBoxContainer.new()
	ability.add_theme_constant_override("separation", 22)
	ability.add_child(GameArt.rect(GameArt.ability_icon(id), Vector2(120, 120)))
	var does := VBoxContainer.new()
	does.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	does.alignment = BoxContainer.ALIGNMENT_CENTER
	does.add_theme_constant_override("separation", 0)
	does.add_child(UiKit.label(CharacterAbility.display_name(id).to_upper(), 34, accent.lightened(0.35), 6))
	var desc := UiKit.label(CharacterAbility.text(id), 26)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	does.add_child(desc)
	ability.add_child(does)
	text.add_child(ability)
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	text.add_child(gap)
	var use: Button = null
	if GameSettings.player_character != id:
		use = UiKit.with_sound(UiKit.button("USE HERO", func() -> void:
			if not _ready_for_tap():
				return
			GameSettings.player_character = id
			GameSettings.save_settings()
			_next(), 340), "ui_confirm")
	text.add_child(_buttons(use, BoxContainer.ALIGNMENT_BEGIN))
	UiKit.animate_in(text, 0.15, Vector2(90, 0), 0.4)
	return margin


## All five weekly challenges done: they tick off one by one, then the bonus lands.
func _weekly_page(r: Dictionary) -> Control:
	var page: Control = UiKit.full_rect(Control.new())
	if not GameSettings.reduced_motion:
		var confetti := ResultsScreen.Confetti.new()
		confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(UiKit.full_rect(confetti))
	var box: VBoxContainer = _column()
	page.add_child(box)
	_centered(box, "WEEK COMPLETE!", 96, UiKit.ACCENT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 90)
	box.add_child(row)
	var trophy: TextureRect = GameArt.rect(GameArt.ui("trophy"), Vector2(360, 360))
	var glow := Glow.new(UiKit.ACCENT, _soft)
	glow.add_child(trophy)
	row.add_child(glow)
	var list := VBoxContainer.new()
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 14)
	row.add_child(list)
	var ticks: Tween = page.create_tween()
	ticks.tween_interval(0.45)
	for entry: Dictionary in EconomyCatalog.WEEKLY:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 20)
		var tick: TextureRect = GameArt.rect(GameArt.icon("check"), Vector2(54, 54))
		tick.modulate.a = 0.0
		line.add_child(tick)
		line.add_child(UiKit.label(String(entry["text"]).to_upper(), 34, UiKit.TEXT, 6))
		list.add_child(line)
		ticks.tween_callback(Sound.play.bind("challenge_done", 0.7))
		ticks.tween_callback(Haptics.tick)
		ticks.tween_property(tick, "modulate:a", 1.0, 0.16)
	var bonus := HBoxContainer.new()
	bonus.alignment = BoxContainer.ALIGNMENT_CENTER
	bonus.add_theme_constant_override("separation", 20)
	bonus.add_child(UiKit.label("WEEKLY BONUS", 40, UiKit.ACCENT_2, 8))
	bonus.add_child(UiKit.currency(int(r["amount"]), false, 64, UiKit.COIN))
	bonus.modulate.a = 0.0
	box.add_child(bonus)
	ticks.tween_callback(Sound.play.bind("coins", 0.9))
	ticks.tween_property(bonus, "modulate:a", 1.0, 0.25)
	_centered(box, "Five new challenges every Monday.", 26, UiKit.TEXT_DIM)
	box.add_child(_buttons(null))
	_land(trophy)
	return page


func _item_page(r: Dictionary, heading: String, art: Control, name_text: String, color: Color, equip_id: String) -> Control:
	var box: VBoxContainer = _column()
	_centered(box, heading, 44, UiKit.ACCENT_2)
	var glow := Glow.new(color, _soft)
	glow.add_child(art)
	box.add_child(glow)
	_centered(box, name_text, 84, color)
	if int(r.get("amount", 0)) > 0:
		box.add_child(UiKit.currency(int(r["amount"]), false, 48, UiKit.COIN))
	if r.has("why"):
		_centered(box, r["why"], 28, UiKit.TEXT)
	var p: PlayerProgress = PlayerProfile.data
	var equip: Button = null
	if equip_id != "" and not equip_id in [p.title, p.border]:
		equip = UiKit.with_sound(UiKit.button("EQUIP", func() -> void:
			if _ready_for_tap():
				PlayerProfile.equip(equip_id)
				_next(), 300), "ui_confirm")
	box.add_child(_buttons(equip))
	_land(art)
	return box


## Everything at once: after the pages, or straight away when they are skipped.
func _tiles_page() -> Control:
	var box: VBoxContainer = _column()
	_centered(box, "YOU GOT", 64, UiKit.ACCENT)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.custom_minimum_size.x = 1500
	flow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	flow.add_theme_constant_override("h_separation", 20)
	flow.add_theme_constant_override("v_separation", 20)
	var tiles: Array[Dictionary] = PlayerProgress.merge_rewards(_all)
	for r: Dictionary in tiles:
		flow.add_child(_tile(r))
	if tiles.size() > 10:  # more than two rows: let it scroll
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(1530, 600)
		scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(flow)
		box.add_child(scroll)
	else:
		box.add_child(flow)
	var drop: Button = null
	if tiles.any(func(r: Dictionary) -> bool: return r["kind"] == "drop"):
		drop = UiKit.with_sound(UiKit.button("OPEN DROP", func() -> void:
			if _ready_for_tap():
				_close("open_drop"), 340), "ui_confirm")
	box.add_child(_buttons(drop))
	return box


func _tile(r: Dictionary) -> Control:
	var card: PanelContainer = UiKit.framed_card(UiKit.ACCENT)
	card.custom_minimum_size = Vector2(280, 270)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var px := Vector2(140, 140)
	var art: Control
	match r["kind"]:
		"fighter":
			art = GameArt.rect(GameArt.portrait(r["id"]), px)
		"rank":
			art = RankBadge.new(int(r["trophies"]), 140.0)
		"skin":
			art = GameArt.rect(GameArt.portrait(SkinCatalog.entry(r["item"])["hero"], r["item"]), px)
		"weekly":
			art = GameArt.rect(GameArt.ui("trophy"), px)
		"border":
			art = GameArt.avatar(PlayerProfile.data.avatar_id(), r["item"], 140.0)
		"gems":
			art = GameArt.rect(UiKit.gem_texture(), px)
		"drop":
			art = GameArt.rect(GameArt.ui("drop_closed"), px)
		"title":
			art = GameArt.rect(GameArt.ui("star"), px)
		_:
			art = GameArt.rect(UiKit.coin_texture(), px)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(art)
	var l: Label = _centered(box, _name_of(r), 26, UiKit.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return card


static func _name_of(r: Dictionary) -> String:
	match r["kind"]:
		"weekly":
			return "WEEK COMPLETE"
		"pick":
			return "RARE HERO"
		"fighter":
			return CharacterRoster.display_name(r["id"])
		"rank":
			return SeasonCatalog.RANKS[SeasonCatalog.rank_index(int(r["trophies"]))]["name"]
		"title":
			return PlayerProgress.title_text(r["item"])
		"skin":
			return SkinCatalog.display_name(r["item"])
		"border":
			return "%s BORDER" % PlayerProgress.border_name(r["item"])
		"gems":
			return "%d GEMS" % int(r["amount"])
		"drop":
			return "FREE DROP" if int(r["amount"]) == 1 else "%d FREE DROPS" % int(r["amount"])
	return "%s COINS" % UiKit.thousands(int(r["amount"]))


## The match report: one row for each thing that paid.
func _list_page() -> Control:
	var box: VBoxContainer = _column()
	_centered(box, "MATCH REWARDS", 56, UiKit.ACCENT)
	var card: PanelContainer = UiKit.framed_card(UiKit.GOOD)
	card.custom_minimum_size = Vector2(1300, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(card)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	var total: int = 0
	for line: Array in _lines:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := UiKit.label(line[0], 30)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if int(line[1]) > 0:
			total += int(line[1])
			row.add_child(UiKit.currency(int(line[1]), false, 30, UiKit.COIN))
		rows.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(560.0, _lines.size() * 48.0)
	var clear := MarginContainer.new()  # keeps the numbers off the scroll bar
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear.add_theme_constant_override("margin_right", 24)
	clear.add_child(rows)
	scroll.add_child(clear)
	card.add_child(scroll)
	var sum := HBoxContainer.new()
	sum.alignment = BoxContainer.ALIGNMENT_CENTER
	sum.add_child(UiKit.label("TOTAL", 40, UiKit.TEXT, 8))
	sum.add_child(UiKit.currency(total, false, 46, UiKit.COIN))
	box.add_child(sum)
	box.add_child(_buttons(null))
	return box


# --- Bits -------------------------------------------------------------------------

func _column() -> VBoxContainer:
	var box := VBoxContainer.new()
	UiKit.full_rect(box)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	return box


func _centered(box: Container, text: String, size_px: int, color: Color) -> Label:
	var l := UiKit.label(text, size_px, color, 12 if size_px > 40 else 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


## The green button in the same place on every page, an extra one beside it,
## and SKIP while there is more than one page to go.
func _buttons(extra: Button, align: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_CENTER) -> Control:
	var row := HBoxContainer.new()
	row.alignment = align
	row.add_theme_constant_override("separation", 20)
	var left: int = _pages.size() - _index - 1
	row.add_child(UiKit.primary_button("CONTINUE" if left > 0 or not _lines.is_empty() else "COLLECT", _next, 360, UiKit.GOOD))
	if extra != null:
		extra.custom_minimum_size.y = 112
		row.add_child(extra)
	if left > 0:
		var skip: Button = UiKit.button("SKIP", _skip, 170)
		skip.custom_minimum_size.y = 112
		row.add_child(skip)
	return row


## The prize drops into place once.
func _land(art: Control) -> void:
	if GameSettings.reduced_motion:
		return
	art.pivot_offset = art.custom_minimum_size / 2.0
	art.scale = Vector2(0.3, 0.3)
	var tw: Tween = art.create_tween()
	tw.tween_property(art, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Soft light behind a prize, brightest as it lands.
class Glow extends CenterContainer:
	var _color: Color
	var _tex: Texture2D
	var _t: float = 0.0

	func _init(color: Color, tex: Texture2D) -> void:
		_color = color
		_tex = tex
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 1.0:
			set_process(false)

	func _draw() -> void:
		var k: float = minf(_t, 1.0)
		var r: float = size.y * (0.75 + 0.55 * k)
		draw_texture_rect(_tex, Rect2(size / 2.0 - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_color, 0.95 - 0.5 * k))
