class_name GiftScreen
extends Control
## DAILY GIFTS (D-081, D-084): the 14 login gifts as a row of cards, with the last
## day's free skin always in view on the right. Claimed days are ticked off,
## today's card glows and can be tapped anywhere, and the next one shows how
## long it takes. Gifts and amounts: LoginGifts.

## Today's gift has been claimed, shown and closed (an opened Drop too).
signal claimed
signal back_requested

## About how wide a card is; see _fit_cards.
const CARD_W: float = 292.0
const PRIZE_W: float = 440.0
const TAG_H: float = 58.0
const GAP: int = 18
## Top and bottom of each kind's card.
const CARD_COLORS: Dictionary = {
	"coins": [Color("b8731a"), Color("3d1f0c")], "gems": [Color("a8236f"), Color("360c33")],
	"drop": [Color("6236b8"), Color("1c1044")], "skin": [Color("2377c9"), Color("0c1f4d")], "pick": [Color("1c8f86"), Color("08323a")],
}
const KIND_COLORS: Dictionary = {"coins": Color("ffb52e"), "gems": Color("ff4fb0"), "drop": Color("a45cff"), "skin": Color("45a8ff"), "pick": Color("3fe0c8")}

## The last day's gift as first shown, so the card keeps showing the skin once
## it has been claimed (LoginGifts would then offer the next one).
var _last_gift: Dictionary = {}
var _strip: ScrollContainer
var _cards: HBoxContainer
var _prize_slot: MarginContainer
var _note: MarginContainer
var _clock: Label
var _main: VBoxContainer
var _busy: bool = false
var _card_w: float = CARD_W


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	PlayerProfile.refresh()
	_last_gift = LoginGifts.gift(LoginGifts.DAYS, PlayerProfile.data)
	_build_backdrop()
	var margin: MarginContainer = UiKit.safe_margin()
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 10)
	margin.add_child(_main)
	_main.add_child(UiKit.screen_header("DAILY GIFTS", func() -> void: back_requested.emit()))
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 12)
	line.add_child(UiKit.label("A NEW GIFT EVERY DAY", 30, UiKit.ACCENT_2, 8))
	line.add_child(UiKit.label("you play, for %d days" % LoginGifts.DAYS, 30, UiKit.TEXT, 8))
	_main.add_child(line)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", GAP + 8)
	_main.add_child(row)
	_strip = ScrollContainer.new()
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	row.add_child(_strip)
	_cards = HBoxContainer.new()
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation", GAP)
	_strip.add_child(_cards)
	_prize_slot = MarginContainer.new()
	_prize_slot.custom_minimum_size.x = PRIZE_W
	row.add_child(_prize_slot)
	_note = MarginContainer.new()
	_note.custom_minimum_size.y = 74
	_main.add_child(_note)
	_rebuild()
	_strip.resized.connect(_fit_cards)
	UiKit.animate_in(_main, 0.05, Vector2(0, 40))
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.autostart = true
	tick.timeout.connect(_tick)
	add_child(tick)


## The title screen's hall at night, with light falling on the cards.
func _build_backdrop() -> void:
	var bg := TextureRect.new()
	bg.texture = GameArt.ui("lobby")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.85, 0.75, 1.0)
	add_child(UiKit.full_rect(bg))
	var shade := TextureRect.new()
	shade.texture = UiKit.gradient_texture([Color("0b0a1ecc"), Color("1a103a66"), Color("0b0a1ed9")], [0.0, 0.5, 1.0])
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(UiKit.full_rect(shade))


# --- Building ---------------------------------------------------------------------

func _rebuild() -> void:
	for holder: Node in [_cards, _prize_slot, _note]:
		for c: Node in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	_clock = null
	for day: int in range(1, LoginGifts.DAYS):
		_cards.add_child(_card(day))
	_prize_slot.add_child(_card(LoginGifts.DAYS))
	_note.add_child(_note_box())
	_tick()
	_scroll_to_next.call_deferred(false)


## Cards as wide as it takes to end the row on half a card, which shows there is
## more to the right.
func _fit_cards() -> void:
	var pitch: float = _strip.size.x / (maxf(1.0, roundf(_strip.size.x / (CARD_W + GAP) - 0.45)) + 0.45)
	if is_equal_approx(_card_w, pitch - GAP):
		return
	_card_w = pitch - GAP
	for c: Node in _cards.get_children():
		(c as Control).custom_minimum_size.x = _card_w
	_scroll_to_next.call_deferred(false)


## Puts the next gift second from the left, so the last one claimed shows too.
func _scroll_to_next(glide: bool) -> void:
	await get_tree().process_frame
	var goal: int = roundi(maxf(0.0, PlayerProfile.data.gifts_claimed - 1.0) * (_card_w + GAP))
	if glide and not GameSettings.reduced_motion:
		create_tween().tween_property(_strip, "scroll_horizontal", goal, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_strip.scroll_horizontal = goal


func _card(day: int) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var last: bool = day == LoginGifts.DAYS
	var gift: Dictionary = _last_gift if last else LoginGifts.gift(day, p)
	var taken: bool = day <= p.gifts_claimed
	var next: bool = day == p.gifts_claimed + 1
	var ready_now: bool = next and p.gift_ready()
	var tint: Color = KIND_COLORS[gift["kind"]]
	var faces: Array = CARD_COLORS[gift["kind"]]

	var col := VBoxContainer.new()
	col.name = "Day%d" % day
	col.custom_minimum_size.x = PRIZE_W if last else _card_w
	col.add_theme_constant_override("separation", 6)
	col.add_child(_tag(next, ready_now, "THE BIG ONE" if last else ("FREE HERO" if gift["kind"] == "pick" and not taken else "")))
	var skin: LobbyBox = LobbyBox.make(faces[0], faces[1], tint.lerp(Color.WHITE, 0.25), Vector2(26, 26), Vector2(14, 14))
	if taken:
		skin.top = skin.top.darkened(0.55)
		skin.bottom = skin.bottom.darkened(0.45)
		skin.rim = Color("5c6684")
	if last or (gift["kind"] == "pick" and not taken):
		skin.rim = UiKit.ACCENT
		skin.rim_width = 4.0
	if ready_now:
		skin.rim = UiKit.GOOD
		skin.rim_width = 5.0
		skin.glow = Color(UiKit.GOOD, 0.35)
		skin.glow_size = 8.0
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", skin)
	col.add_child(card)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(_centered("DAY %d" % day, 44 if last else 36, UiKit.ACCENT if last else UiKit.TEXT, 10))
	var art := GiftArt.new(gift, tint, ready_now or (last and not taken))
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(art)
	if gift["kind"] == "skin":
		var hero: String = CharacterRoster.display_name(SkinCatalog.entry(gift["item"])["hero"])
		box.add_child(_centered(SkinCatalog.display_name(gift["item"]), 42, tint.lightened(0.35), 12))
		box.add_child(_centered("%s SKIN AND TOKEN" % hero, 25, UiKit.TEXT, 7))
	else:
		box.add_child(_centered(RewardReveal._name_of(gift), 31, UiKit.TEXT, 9))
		if gift["kind"] == "pick":
			box.add_child(_centered("YOU CHOOSE", 25, UiKit.ACCENT, 7))
	if ready_now:
		box.add_child(_claim_plate())
		_make_tappable(card)
	elif taken:
		box.modulate = Color(0.5, 0.52, 0.62)
		card.add_child(_tick_mark(day == p.gifts_claimed))
	return col


## What sits above a card: TODAY, the time to go, `special`, or nothing.
func _tag(next: bool, ready_now: bool, special: String) -> Control:
	if not next and special == "":
		var gap := Control.new()
		gap.custom_minimum_size.y = TAG_H
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return gap
	var tag := PanelContainer.new()
	tag.custom_minimum_size.y = TAG_H
	var skin: LobbyBox = LobbyBox.make(Color("0e1426f5"), Color("0a0e1cf5"), UiKit.GOOD if ready_now else (UiKit.ACCENT_2 if next else UiKit.ACCENT), Vector2(16, 16), Vector2(10, 4))
	tag.add_theme_stylebox_override("panel", skin)
	var l: Label = _centered("TODAY'S GIFT" if ready_now else ("" if next else special), 26, UiKit.GOOD if ready_now else (UiKit.ACCENT_2 if next else UiKit.ACCENT), 5)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if next and not ready_now:
		_clock = l
	tag.add_child(l)
	return tag


func _claim_plate() -> Control:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.custom_minimum_size.y = 92
	var green: StyleBox = GameArt.art_button_box("button_green", false, 1.0)
	plate.add_theme_stylebox_override("panel", green if green != null else UiKit.box(UiKit.GOOD, 20, Color.WHITE, 2))
	var l: Label = _centered("CLAIM", 40, Color("0d2a00"), 4)
	l.add_theme_color_override("font_outline_color", Color(0.8, 1, 0.6, 0.55))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(l)
	return plate


## The whole card is the button. It is a clear one on top, so it moves the card itself.
func _make_tappable(card: Control) -> void:
	var b := Button.new()
	b.name = "Claim"
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("sfx", "ui_confirm")
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	var press := func(to: float, time: float) -> void:
		card.pivot_offset = card.size / 2.0
		card.create_tween().tween_property(card, "scale", Vector2(to, to), time)
	b.button_down.connect(press.bind(0.95, 0.06))
	b.button_up.connect(press.bind(1.0, 0.16))
	b.pressed.connect(_claim)
	card.add_child(b)
	RedDot.put(card, Callable(), Vector2(2, 2))


func _tick_mark(newest: bool) -> Control:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tick: TextureRect = GameArt.rect(GameArt.icon("check"), Vector2(150, 150))
	holder.add_child(tick)
	if newest and _busy and not GameSettings.reduced_motion:
		tick.pivot_offset = Vector2(75, 75)
		tick.scale = Vector2(2.4, 2.4)
		tick.modulate.a = 0.0
		var tw: Tween = tick.create_tween()
		tw.tween_interval(0.15)
		tw.tween_property(tick, "modulate:a", 1.0, 0.08)
		tw.parallel().tween_property(tick, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return holder


func _note_box() -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var parts: Array = [["COME BACK TOMORROW", UiKit.ACCENT], ["for day %d. Miss a day? Your next gift waits for you." % (p.gifts_claimed + 1), UiKit.TEXT]]
	if not p.gifts_left():
		parts = [["ALL %d GIFTS COLLECTED!" % LoginGifts.DAYS, UiKit.ACCENT]]
	elif p.gift_ready():
		parts = [["YOUR DAY %d GIFT IS READY!" % (p.gifts_claimed + 1), UiKit.GOOD], ["Tap the card to claim it.", UiKit.TEXT]]
	for part: Array in parts:
		row.add_child(UiKit.label(part[0], 30, part[1], 8))
	return row


static func _centered(text: String, size_px: int, color: Color, outline: int) -> Label:
	var l: Label = UiKit.label(text, size_px, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# --- Claiming and the clock -----------------------------------------------------------

func _claim() -> void:
	if _busy:
		return
	_busy = true
	var p: PlayerProgress = PlayerProfile.data
	if LoginGifts.gift(p.gifts_claimed + 1, p)["kind"] != "pick":
		_take("")
		return
	var popup := FighterPickPopup.new()
	popup.heading = "PICK YOUR FREE RARE HERO"
	popup.options = LoginGifts.hero_options(p)
	popup.unlock = func(_id: String) -> bool: return true  # _take unlocks them
	popup.closed.connect(func(picked: String) -> void:
		if picked == "":
			_busy = false  # LATER: the gift stays on its card
		else:
			_take(picked))
	add_child(popup)


func _take(hero: String) -> void:
	var day: int = PlayerProfile.data.gifts_claimed + 1
	Purse.cover(1, get_tree())  # the balance moves after the reveal
	var reward: Dictionary = PlayerProfile.claim_gift(hero)
	if not reward.is_empty():
		reward["why"] = "DAY %d GIFT" % day
		if reward["kind"] == "skin":
			reward["why"] += "  •  %s IS WEARING IT NOW" % CharacterRoster.display_name(SkinCatalog.entry(reward["item"])["hero"])
		var got: Array[Dictionary] = [reward]
		RewardReveal.open(self, got).closed.connect(_after_reveal)
	Purse.cover(-1, get_tree())
	if reward.is_empty():
		_busy = false
		_rebuild()


func _after_reveal(action: String) -> void:
	if action == "open_drop":
		var popup := DropPopup.new()
		popup.closed.connect(_done)
		add_child(popup)
	else:
		_done()


func _done() -> void:
	var before: int = _strip.scroll_horizontal
	_rebuild()
	_busy = false
	_tick()
	_strip.set_deferred("scroll_horizontal", before)
	_scroll_to_next.call_deferred(true)
	claimed.emit()
	RewardReveal.open_waiting_soon(self)  # levels and titles a Drop led to


## Counts down to midnight, and swaps in the new gift when the day turns.
func _tick() -> void:
	if _clock == null or _busy:
		return
	PlayerProfile.refresh()
	if PlayerProfile.data.gift_ready():
		_rebuild()
		return
	_clock.text = "IN " + time_left()


## Until the next local midnight: "7h 12m", or "12m 5s" in the last hour.
static func time_left() -> String:
	var now: Dictionary = Time.get_time_dict_from_system()
	var s: int = 86400 - int(now["hour"]) * 3600 - int(now["minute"]) * 60 - int(now["second"])
	if s >= 3600:
		return "%dh %dm" % [s / 3600, s % 3600 / 60]
	return "%dm %ds" % [s / 60, s % 60]


## A gift's picture: a pile of Coins or Gems that grows with the amount, a Drop,
## three of the heroes to pick from or the hero in their new skin, over soft light. `live` adds turning rays.
class GiftArt extends Control:
	## Where each piece of a pile sits, in picture sizes from the middle, back to front.
	const PILE: Array[Vector2] = [Vector2(0, -0.42), Vector2(-0.52, -0.1), Vector2(0.52, -0.1), Vector2(0, 0.12), Vector2(-0.8, 0.34), Vector2(0.8, 0.34), Vector2(-0.3, 0.46), Vector2(0.34, 0.5)]
	const RAYS: int = 12
	const PICK_HEROES: Array[String] = ["jester", "volt", "toxic"]  # the last one in front

	var _tint: Color
	var _live: bool
	var _tex: Texture2D
	var _crowd: Array[Texture2D] = []
	var _token: Texture2D  # a skin changes this too
	var _spots: Array[Vector2] = [Vector2.ZERO]
	var _piece: float = 0.86  # of the shorter side
	var _t: float = 0.0
	var _soft: Texture2D = HeroStage._radial_texture()

	func _init(gift: Dictionary, tint: Color, live: bool) -> void:
		_tint = tint
		_live = live
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var amount: int = int(gift.get("amount", 1))
		match gift["kind"]:
			"coins":
				_tex = UiKit.coin_texture()
				_pile(8 if amount >= 500 else (6 if amount >= 250 else 4))
			"gems":
				_tex = UiKit.gem_texture()
				_pile(4 if amount >= 30 else 3)
			"drop":
				_tex = GameArt.ui("drop_closed")
				if amount > 1:
					_spots = [Vector2(-0.3, -0.24), Vector2(0.24, 0.18)]
					_piece = 0.66
			"pick":
				for id: String in PICK_HEROES:
					_crowd.append(GameArt.pose(id))
			"skin":
				_token = GameArt.token_icon(SkinCatalog.entry(gift["item"])["hero"], gift["item"])
				_tex = GameArt.pose(SkinCatalog.entry(gift["item"])["hero"], gift["item"])
				_piece = 1.0

	func _pile(count: int) -> void:
		var at: Array[Vector2] = []
		match count:
			3:
				at.assign([PILE[0], Vector2(-0.45, 0.25), Vector2(0.45, 0.25)])
			4:
				at.assign(PILE.slice(0, 4))
			6:
				at.assign(PILE.slice(0, 6))
			_:
				at.assign(PILE)
		_spots = at
		_piece = 0.46 if count <= 4 else 0.4

	func _ready() -> void:
		clip_contents = false
		set_process(_live and not GameSettings.reduced_motion)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var mid: Vector2 = size / 2.0
		var short: float = minf(size.x, size.y)
		var r: float = short * 0.62  # stays off the next card
		draw_texture_rect(_soft, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_tint, 0.75 if _live else 0.45))
		if _live:
			var clear := Color(_tint.lightened(0.4), 0.0)
			for i: int in RAYS:
				var a: float = TAU * i / RAYS + _t * 0.25
				var tip: float = short * 0.6
				draw_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.11) * tip, mid + Vector2.from_angle(a + 0.11) * tip]),
					PackedColorArray([Color(_tint.lightened(0.4), 0.42), clear, clear]))
		var bob: float = sin(_t * 2.2) * short * 0.012
		for i: int in _crowd.size():
			var front: bool = i == _crowd.size() - 1
			var room: float = minf(size.y, size.x * 1.65)
			var tall: float = room * (0.66 if front else 0.56)
			var who: Texture2D = _crowd[i]
			var area: Vector2 = who.get_size() * (tall / who.get_height())
			var foot: Vector2 = mid + Vector2([-0.24, 0.24, 0.0][i] * size.x, room * (0.5 if front else 0.06))
			draw_texture_rect(who, Rect2(foot - Vector2(area.x / 2.0, area.y - bob), area), false, Color.WHITE if front else Color(0.78, 0.82, 0.92))
		if _tex == null:
			return
		var box: Vector2 = Vector2.ONE * short * _piece
		if _spots.size() == 1:
			box = size * _piece  # a tall hero may use the whole height
		var fit: float = minf(box.x / _tex.get_width(), box.y / _tex.get_height())
		var px: Vector2 = _tex.get_size() * fit
		for spot: Vector2 in _spots:
			var at: Vector2 = mid + spot * px - px / 2.0 + Vector2(0, bob)
			draw_texture_rect(_tex, Rect2(at + Vector2(0, 7), px), false, Color(0, 0, 0, 0.35))
			draw_texture_rect(_tex, Rect2(at, px), false)
		if _token != null and size.y > 300.0:
			var token := Rect2(size.x - 122.0, size.y - 128.0, 124.0, 124.0)
			draw_circle(token.get_center() + Vector2(0, 5), 66.0, Color(0, 0, 0, 0.5), true, -1.0, true)
			draw_texture_rect(_token, token, false)
