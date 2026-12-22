class_name DropPopup
extends Control
## Opening Ricochet Drops, one at a time, as an event (D-040): the chest thuds
## in, three taps crack it open (each one shakes and glows harder), it bursts,
## and the prize flies out and counts up. The odds are on screen before every
## opening (fairness rule: never sold, odds always visible; docs/ECONOMY.md).
## SKIP goes straight to the prize, OPEN ALL does every Drop at once (D-072), and
## a tap while a prize is still arriving lands it.

signal closed

const TAPS: int = 3
const COMMON_ODDS: int = 15
## Seconds after opening before COLLECT works, so a double tap on SKIP can't
## close the prize unseen.
const GUARD: float = 0.45
const PRIZE_COLORS: Dictionary = {"coins": UiKit.COIN, "gems": Color("ff4fb0"), "xp": UiKit.ACCENT_2, "item": UiKit.GOOD}

var _t: float = 0.0
var _tapped: int = 0
var _opened: bool = false
var _hit: float = 0.0  # 1 -> 0 after each tap
var _flash: float = 0.0
var _opened_at: float = -1.0
var _arriving: Array[Tween] = []  # the prize on its way in
var _glow: Color = Color("b06bff")
var _bits: Array[Dictionary] = []  # flying coins and sparks
var _rng := RandomNumberGenerator.new()

var _backdrop: Control
var _chest: TextureRect
var _front: Control
var _title: Label
var _hint: Label
var _odds: Control
var _prize: Control
var _bottom: HBoxContainer


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	var dim: ColorRect = UiKit.dim_layer(0.93)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_backdrop = _layer(_draw_backdrop)
	_chest = GameArt.rect(null, Vector2(440, 440))
	add_child(_chest)
	_front = _layer(_draw_front)
	_title = UiKit.label("RICOCHET DROP", 78, UiKit.TEXT, 16)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_title, Vector2(0.5, 0.0), Vector2(-700, 50), Vector2(1400, 100))
	add_child(_title)
	_hint = UiKit.label("", 38, UiKit.ACCENT, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_hint, Vector2(0.5, 1.0), Vector2(-500, -250), Vector2(1000, 60))
	add_child(_hint)
	_bottom = HBoxContainer.new()
	_bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_theme_constant_override("separation", 24)
	UiKit.place(_bottom, Vector2(0.5, 1.0), Vector2(-600, -170), Vector2(1200, 116))
	add_child(_bottom)
	_show_closed_drop()


func _enter_tree() -> void:
	add_to_group("popup")
	Purse.cover(1, get_tree())


func _exit_tree() -> void:
	Purse.cover(-1, get_tree())


## Android's back button: LATER before the chest is open, COLLECT after.
func handle_back() -> void:
	_close()


func _layer(painter: Callable) -> Control:
	var c: Control = UiKit.full_rect(Control.new())
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(painter)
	add_child(c)
	return c


func _clear_bottom() -> void:
	for c: Node in _bottom.get_children():
		_bottom.remove_child(c)
		c.queue_free()


func _show_closed_drop() -> void:
	_opened = false
	_tapped = 0
	_bits.clear()
	_clear_bottom()
	if _prize != null:
		_prize.queue_free()
		_prize = null
	var n: int = PlayerProfile.data.drops_pending
	_title.text = "RICOCHET DROP" if n <= 1 else "RICOCHET DROP  •  %d READY" % n
	_hint.text = "TAP THE CHEST TO CRACK IT OPEN"
	_hint.show()
	_glow = Color("b06bff")
	_chest.texture = GameArt.ui("drop_closed")
	_chest.show()
	_odds = _odds_card()
	add_child(_odds)
	UiKit.animate_in(_odds, 0.35, Vector2(120, 0), 0.4)
	_bottom.add_child(UiKit.with_sound(UiKit.button("LATER", _close, 240), "ui_back"))
	var skip: Button = UiKit.button("SKIP", _open.bind(true), 240)
	skip.name = "Skip"
	_bottom.add_child(skip)
	if n > 1:
		_bottom.add_child(_open_all_button(n))
	# The chest falls in and lands with a thud
	_chest.set_meta("drop", 0.0 if GameSettings.reduced_motion else 1.0)
	if GameSettings.reduced_motion:
		return
	var tw: Tween = _chest.create_tween()
	tw.tween_method(func(v: float) -> void: _chest.set_meta("drop", v), 1.0, 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_hit = 0.8
		_burst(18, false)
		Sound.play("hit_heavy", 0.8, 0.7)
		Haptics.pulse(60, 0.8))


## What can be inside and how likely, always shown before opening.
func _odds_card() -> Control:
	var card: PanelContainer = UiKit.framed_card(UiKit.ACCENT_2)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(card, Vector2(1.0, 0.5), Vector2(-UiKit.SAFE_X - 440, -200), Vector2(440, 400))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UiKit.label("WHAT'S INSIDE", 28, UiKit.ACCENT_2, 6))
	for entry: Dictionary in EconomyCatalog.DROP_TABLE:
		var row := HBoxContainer.new()
		var l := UiKit.label(String(entry["label"]).to_upper(), 21, UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		row.add_child(UiKit.label("%d%%" % entry["w"], 24, UiKit.ACCENT))
		box.add_child(row)
	box.add_child(UiKit.label("Free for wins 1, 3 and 6 each day. Never sold.", 17, UiKit.TEXT_DIM))
	return card


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		accept_event()
		if _opened:
			_finish_arriving()
		elif _chest_rect().grow(90.0).has_point((event as InputEventMouseButton).position):
			_tap()


func _tap() -> void:
	if float(_chest.get_meta("drop", 0.0)) > 0.0:
		return
	_tapped += 1
	_hit = 1.0
	if _tapped >= TAPS:
		_open()
		return
	_hint.text = "AGAIN!" if _tapped == 1 else "ONE MORE!"
	_glow = [Color("b06bff"), Color("3fd0ff"), Color("ffc23d")][_tapped]
	_burst(16 + 14 * _tapped, false)
	Sound.play("hit_light" if _tapped == 1 else "hit_heavy", 0.9, 0.9 + 0.25 * _tapped)
	Haptics.pulse(30 + 25 * _tapped, 0.5 + 0.2 * _tapped)


func _open_all_button(n: int) -> Button:
	var b: Button = UiKit.primary_button("OPEN ALL (%d)" % n, _open.bind(true, true), 440, UiKit.GOOD)
	b.name = "OpenAll"
	return b


## `quick` leaves out the prize's flight, `all` opens every Drop there is.
func _open(quick: bool = false, all: bool = false) -> void:
	if _just_opened() or (_opened and not all):
		return
	var rewards: Array[Dictionary] = []
	while rewards.is_empty() or all:
		var one: Dictionary = PlayerProfile.open_drop()
		if one.is_empty():
			break
		rewards.append(one)
	if rewards.is_empty():
		_close()
		return
	rewards = PlayerProgress.merge_drops(rewards)
	var best: Dictionary = rewards[-1]
	_opened = true
	_opened_at = Time.get_ticks_msec() / 1000.0
	_arriving.clear()
	if _prize != null:
		_prize.queue_free()
		_prize = null
	_clear_bottom()
	_hint.hide()
	if _odds != null:
		_odds.queue_free()
		_odds = null
	_glow = PRIZE_COLORS.get(best.get("kind", "coins"), UiKit.COIN)
	_flash = 0.0 if GameSettings.reduced_motion else 1.0
	_hit = 1.0
	_chest.texture = GameArt.ui("drop_open")
	_title.text = "YOU GOT"
	_burst(90, best.get("kind", "") == "coins")
	Sound.play("ab_boom", 0.7, 1.3)
	# The show follows the odds that were on screen: a common prize stays modest
	Sound.play("reward" if int(best["odds"]) >= COMMON_ODDS else "reward_big", 0.9)
	Haptics.pulse(140, 1.0)
	if rewards.size() == 1:
		_show_prize(best)
	else:
		_show_prizes(rewards)
	_show_extras(rewards)
	var left: int = PlayerProfile.data.drops_pending
	if left > 0:
		_bottom.add_child(UiKit.primary_button("NEXT DROP (%d)" % left, _next_drop, 440, UiKit.GOOD))
		if left > 1:
			_bottom.add_child(_open_all_button(left))
		_bottom.add_child(UiKit.button("DONE", _close, 260))
	else:
		_bottom.add_child(UiKit.primary_button("COLLECT", _close, 420, UiKit.GOOD))
	_arriving.append(UiKit.animate_in(_bottom, 0.9, Vector2(0, 60), 0.4))
	if quick:
		_finish_arriving()


func _just_opened() -> bool:
	return _opened and Time.get_ticks_msec() / 1000.0 - _opened_at < GUARD


func _next_drop() -> void:
	if not _just_opened():
		_show_closed_drop()


## Lands whatever is still flying in or counting up.
func _finish_arriving() -> void:
	for tw: Tween in _arriving:
		if tw.is_valid():
			tw.custom_step(5.0)
	_arriving.clear()


func _new_prize() -> void:
	_prize = UiKit.full_rect(Control.new())
	_prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prize)
	move_child(_prize, _bottom.get_index())


static func _prize_art(kind: String) -> Texture2D:
	return GameArt.ui({"coins": "coin", "gems": "gem", "xp": "star"}.get(kind, "trophy"))


## Several Drops at once: one tile for each kind of prize, over the open chest.
func _show_prizes(rewards: Array[Dictionary]) -> void:
	_new_prize()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 24)
	UiKit.place(row, Vector2(0.5, 0.5), Vector2(-900, -190), Vector2(1800, 330))
	_prize.add_child(row)
	for i: int in rewards.size():
		var r: Dictionary = rewards[i]
		var card: PanelContainer = UiKit.framed_card(PRIZE_COLORS.get(r["kind"], UiKit.COIN))
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.custom_minimum_size = Vector2(380, 330)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 14)
		card.add_child(box)
		var art: TextureRect = GameArt.rect(_prize_art(r["kind"]), Vector2(170, 170))
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(art)
		var text: String = r["label"] if int(r["amount"]) == 0 else "+" + String(r["label"])
		var l := UiKit.label(text, UiKit.fit_size(text, 46, 320.0), Color(PRIZE_COLORS.get(r["kind"], UiKit.COIN)).lightened(0.35), 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		row.add_child(card)


## The prize rises out of the chest: big art, then the amount counting up.
func _show_prize(reward: Dictionary) -> void:
	_new_prize()
	var kind: String = reward.get("kind", "coins")
	var art: TextureRect = GameArt.rect(_prize_art(kind), Vector2(270, 270))
	UiKit.place(art, Vector2(0.5, 0.5), Vector2(-135, -390), Vector2(270, 270))
	_prize.add_child(art)
	art.pivot_offset = Vector2(135, 135)
	art.scale = Vector2(0.1, 0.1)
	var rise: Tween = art.create_tween()
	_arriving.append(rise)
	art.position.y += 260.0
	rise.tween_property(art, "position:y", -260.0, 0.55).as_relative().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.parallel().tween_property(art, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var label := UiKit.label(String(reward["label"]), 104, _glow.lightened(0.35), 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(label, Vector2(0.5, 1.0), Vector2(-900, -338), Vector2(1800, 130))
	_prize.add_child(label)
	_arriving.append(UiKit.animate_in(label, 0.35, Vector2(0, 50), 0.4))
	var amount: int = int(reward.get("amount", 0))
	if amount > 0:
		var unit: String = String(reward["label"]).get_slice(" ", 1)
		label.text = "+0 %s" % unit
		var count: Tween = label.create_tween()
		_arriving.append(count)
		count.tween_interval(0.45)
		count.tween_method(func(v: float) -> void: label.text = "+%d %s" % [roundi(v), unit], 0.0, float(amount), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Levels and achievements that came with the prizes.
func _show_extras(rewards: Array[Dictionary]) -> void:
	var extra: Array[String] = []
	for reward: Dictionary in rewards:
		for key: String in ["levels", "achievements"]:
			for line: String in reward.get(key, []):
				extra.append(line)
	if not extra.is_empty():
		var more := UiKit.label("  •  ".join(extra), 28, UiKit.GOOD, 8)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiKit.place(more, Vector2(0.5, 1.0), Vector2(-900, -218), Vector2(1800, 40))
		_prize.add_child(more)
		_arriving.append(UiKit.animate_in(more, 1.0))


func _close() -> void:
	if is_queued_for_deletion() or _just_opened():
		return
	Purse.from = _chest_rect().get_center() if _opened else Vector2.INF
	queue_free()
	closed.emit()


# --- Drawing ------------------------------------------------------------------------

func _chest_rect() -> Rect2:
	var s := Vector2(440, 440) if not _opened else Vector2(380, 380)
	var c: Vector2 = size / 2.0 + (Vector2(0, -10) if not _opened else Vector2(0, 10))
	return Rect2(c - s / 2.0, s)


func _process(delta: float) -> void:
	_t += delta
	_hit = maxf(0.0, _hit - delta * 2.6)
	_flash = maxf(0.0, _flash - delta * 2.2)
	var r: Rect2 = _chest_rect()
	var charge: float = float(_tapped) / TAPS
	var still: bool = GameSettings.reduced_motion
	if still:
		_hit = 0.0
	var rattle: float = 0.0 if still else maxf(0.0, sin(_t * 2.2)) ** 6 * 0.5 + charge * 0.7 if not _opened else 0.0
	_chest.size = r.size
	_chest.pivot_offset = r.size * Vector2(0.5, 0.9)
	_chest.position = r.position + Vector2(0, -float(_chest.get_meta("drop", 0.0)) * size.y * 0.8)
	_chest.position += Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 16.0 * _hit
	_chest.rotation = sin(_t * 40.0) * 0.045 * rattle + sin(_t * 60.0) * 0.08 * _hit
	_chest.scale = Vector2(1.0 + 0.16 * _hit, 1.0 - 0.13 * _hit)
	for i: int in range(_bits.size() - 1, -1, -1):
		var b: Dictionary = _bits[i]
		b["v"] = (b["v"] as Vector2) + Vector2(0, 1500.0 * delta)
		b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * delta
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) <= 0.0:
			_bits.remove_at(i)
	_backdrop.queue_redraw()
	_front.queue_redraw()


func _burst(count: int, coins: bool) -> void:
	if GameSettings.reduced_motion:
		return
	var c: Vector2 = _chest_rect().get_center()
	for i: int in count:
		var dir := Vector2.from_angle(_rng.randf_range(-PI * 0.95, -PI * 0.05))
		_bits.append({"p": c + dir * 60.0, "v": dir * _rng.randf_range(400.0, 1300.0), "life": _rng.randf_range(0.7, 1.7),
			"size": _rng.randf_range(5.0, 13.0), "coin": coins and i % 2 == 0, "phase": _rng.randf() * TAU})


func _draw_backdrop() -> void:
	var c: Vector2 = _chest_rect().get_center()
	var power: float = 1.0 if _opened else 0.25 + 0.25 * _tapped
	var reach: float = size.length() * (0.6 if _opened else 0.28 + 0.07 * _tapped)
	for i: int in 18:
		var a: float = (0.0 if GameSettings.reduced_motion else _t * (0.35 if _opened else 0.15)) + TAU * i / 18.0
		_backdrop.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * reach, c + Vector2.from_angle(a + 0.17) * reach]),
			PackedColorArray([Color(_glow.lightened(0.3), 0.42 * power), Color(_glow, 0.0), Color(_glow, 0.0)]))
	for i: int in 6:
		_backdrop.draw_circle(c, 330.0 - i * 45.0 + 40.0 * _hit, Color(_glow, 0.055 * (0.6 + power)))
	_backdrop.draw_set_transform(Vector2(c.x, _chest_rect().end.y - 26.0), 0.0, Vector2(1.0, 0.2))
	_backdrop.draw_circle(Vector2.ZERO, 230.0, Color(0, 0, 0, 0.5))
	_backdrop.draw_set_transform(Vector2.ZERO)


func _draw_front() -> void:
	var coin: Texture2D = UiKit.coin_texture()
	for b: Dictionary in _bits:
		var a: float = clampf(float(b["life"]) * 2.5, 0.0, 1.0)
		var p: Vector2 = b["p"]
		var s: float = b["size"]
		if b["coin"]:
			var w: float = maxf(0.2, absf(cos(_t * 9.0 + float(b["phase"])))) * s * 5.0
			_front.draw_texture_rect(coin, Rect2(p - Vector2(w, s * 5.0) / 2.0, Vector2(w, s * 5.0)), false, Color(1, 1, 1, a))
		else:
			_front.draw_circle(p, s, Color(_glow.lightened(0.45), a))
	if _flash > 0.0:
		_front.draw_rect(Rect2(Vector2.ZERO, size), Color(_glow.lightened(0.5), _flash * 0.4))
