class_name ResultsRewards
extends PanelContainer
## The rewards box on the results screen (D-087), in three rows: what this match
## EARNED, the PROGRESS it made, and what is READY TO CLAIM, with buttons that
## pay there and then. Everything the match earned is already saved; the counting
## is only for show, and a tap ends it early (`finish`).

## The Coins have been counted: they can fly to the balance now.
signal coins_counted(from: Vector2)
## The counting and any level-up moments are over, or were skipped.
signal finished

const PAD: int = 26

var _report: Dictionary
var _hero: String
var _hero_art: Texture2D
var _moments: Control  # where level-ups are shown
var _screen: Control
var _seq: Tween
var _done: bool = false
var _coins_sent: bool = false
var _coin_icon: Control
var _counts: Array[Dictionary] = []  # {"label", "to"}
var _cells: Dictionary = {}  # id -> {"label", "bar", "up"}
var _ready_box: VBoxContainer
var _refreshing: bool = false


## `moments` is the control that level-up moments cover, `screen` the one that
## popups fill.
func _init(report: Dictionary, hero: String, hero_art: Texture2D, moments: Control, screen: Control) -> void:
	_screen = screen
	_report = report
	_hero = hero
	_hero_art = hero_art
	_moments = moments


func _ready() -> void:
	name = "Rewards"
	var style: StyleBoxFlat = UiKit.panel_box(UiKit.GOOD, 0.92)
	style.content_margin_left = PAD
	style.content_margin_right = PAD
	style.content_margin_top = 8
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	add_child(col)
	_build_earned(col)
	col.add_child(_heading("PROGRESS"))
	_build_progress(col)
	_ready_box = VBoxContainer.new()
	_ready_box.add_theme_constant_override("separation", 3)
	col.add_child(_ready_box)
	_build_ready()
	PlayerProfile.changed.connect(_refresh_soon)


# --- Earned ------------------------------------------------------------------------

func _build_earned(col: VBoxContainer) -> void:
	var events: Array[String] = []
	for key: String in ["rank_rewards", "level_rewards", "challenges", "achievements"]:
		for line: String in _report.get(key, []):
			events.append(line)
	col.add_child(_earned_heading(events))
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 56
	row.add_theme_constant_override("separation", 22)
	col.add_child(row)
	_coin_icon = GameArt.rect(UiKit.coin_texture(), Vector2(50, 50))
	row.add_child(_amount(_coin_icon, int(_report["coins_total"]), "COINS", UiKit.COIN))
	row.add_child(_amount(GameArt.rect(GameArt.ui("star"), Vector2(46, 46)), int(_report["xp"]), "XP", UiKit.ACCENT_2))
	row.add_child(_trophies())
	if events.is_empty():
		return
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var lines: Array = _report["coins"].duplicate()
	for text: String in events:
		lines.append(PlayerProgress.split_line(text))
	var all: Button = UiKit.button("ALL %d  ›" % lines.size(), func() -> void:
		finish(true)
		RewardReveal.open_list(self, lines).closed.connect(func(_action: String) -> void: RewardReveal.open_waiting_soon(self)), 150)
	all.name = "AllRewards"
	all.custom_minimum_size.y = 56
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	all.add_theme_font_size_override("font_size", 24)
	row.add_child(all)


## Next to the heading: the challenge that was finished, or where the Coins came from.
func _earned_heading(events: Array[String]) -> Control:
	var row: HBoxContainer = _heading("EARNED")
	var challenges: Array = _report.get("challenges", [])
	var text: String = ""
	var color: Color = UiKit.TEXT_DIM
	if _report.get("capped", false):
		text = "DAILY MATCH CAP REACHED"
		color = UiKit.ACCENT
	elif not challenges.is_empty():
		text = challenges[0]
		color = UiKit.GOOD
		row.add_child(GameArt.rect(GameArt.icon("check"), Vector2(22, 22)))
	elif not events.is_empty():
		text = events[0]
		color = UiKit.GOOD
	else:
		var parts: Array[String] = []
		for line: Array in _report["coins"]:
			parts.append("%s %d" % [line[0], line[1]])
		text = "  •  ".join(parts)
	var l := UiKit.label(text, 18, color, 3)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(l)
	return row


## An icon, a number that counts up from zero, and what it is.
func _amount(icon: Control, amount: int, unit: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var number := UiKit.label("+" + UiKit.thousands(amount), 40, color, 8)
	number.name = "Earned" + unit.get_slice("\n", 0).capitalize()
	# Room for the full number from the start, so nothing shifts while it counts
	number.custom_minimum_size.x = ceilf(UiKit.font().get_string_size(number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x)
	number.text = "+0"
	row.add_child(number)
	row.add_child(_small(unit))
	_counts.append({"label": number, "to": amount})
	return row


func _trophies() -> Control:
	var change: int = int(_report.get("trophies", 0))
	if not bool(_report.get("ranked", true)):
		return _small("TROPHIES COME FROM\nONLINE QUICK MATCHES")
	if change == 0 and not bool(_report.get("took_part", true)):
		var hint: Label = _small("DEAL DAMAGE TO\nEARN TROPHIES")
		hint.add_theme_color_override("font_color", UiKit.ACCENT)
		return hint
	return _amount(GameArt.rect(GameArt.ui("trophy"), Vector2(46, 46)), change,
		"TROPHIES\nBOTS COUNT LESS" if float(_report.get("counted", 1.0)) < 1.0 else "TROPHIES", UiKit.GOOD)


# --- Progress ----------------------------------------------------------------------

func _build_progress(col: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 50
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	var trophies: int = PlayerProfile.data.trophies
	row.add_child(_cell("level", GameArt.rect(GameArt.ui("star"), Vector2(44, 44)), UiKit.ACCENT_2))
	row.add_child(_cell("mastery", GameArt.rect(_hero_art, Vector2(48, 48)), CharacterRoster.accent(_hero).lightened(0.2)))
	row.add_child(_cell("rank", RankBadge.new(trophies, 48.0), UiKit.readable(SeasonCatalog.rank_color(trophies))))
	row.add_child(_cell("season", GameArt.rect(GameArt.icon("flag"), Vector2(42, 42)), UiKit.ACCENT))
	_show_progress(0.0)


func _cell(id: String, icon: Control, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.name = "Progress_" + id
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	var l := UiKit.label("", 21, UiKit.TEXT, 4)
	l.clip_text = true
	box.add_child(l)
	var bar: ProgressBar = UiKit.progress_bar(0.0, color, 13) as ProgressBar
	bar.step = 0.001
	box.add_child(bar)
	_cells[id] = {"label": l, "bar": bar, "icon": icon, "up": false}
	return row


## Before and after this match, each as one number (ResultsData).
func _span(id: String) -> Array[float]:
	var p: PlayerProgress = PlayerProfile.data
	match id:
		"level":
			return [ResultsData.level_at(int(_report["level_before"]), int(_report["xp_before"])), ResultsData.level_at(p.level, p.xp)]
		"mastery":
			return [ResultsData.mastery_at(int(_report.get("mastery_points_before", 0))), ResultsData.mastery_at(p.mastery_points(_hero))]
		"season":
			return [ResultsData.tier_at(int(_report.get("pass_xp_before", p.pass_xp))), ResultsData.tier_at(p.pass_xp)]
	return [float(_report.get("trophies_before", p.trophies)), float(p.trophies)]


## Every bar and its label, `k` of the way from before to after.
func _show_progress(k: float) -> void:
	for id: String in _cells:
		var span: Array[float] = _span(id)
		var at: float = lerpf(span[0], span[1], k) if k < 1.0 else span[1]
		var text: String
		var fill: float
		var up: bool
		if id == "rank":
			text = SeasonCatalog.rank_name(roundi(at))
			fill = ResultsData.rank_fill(roundi(at))
			up = text != SeasonCatalog.rank_name(roundi(span[0]))
		else:
			var last: int = {"level": EconomyCatalog.MAX_LEVEL, "mastery": EconomyCatalog.MASTERY_LEVELS.size(), "season": SeasonCatalog.PASS_TIERS}[id]
			text = "%s %d" % [{"level": "LEVEL", "mastery": "MASTERY", "season": "TIER"}[id], floori(at)]
			fill = ResultsData.fill(at, last)
			up = floori(at) > floori(span[0])
		var cell: Dictionary = _cells[id]
		var l: Label = cell["label"]
		if l.text != text:
			l.text = text
			l.add_theme_font_size_override("font_size", UiKit.fit_size(text, 21, 122.0))
		(cell["bar"] as ProgressBar).value = fill
		if up != cell["up"]:
			cell["up"] = up
			l.add_theme_color_override("font_color", UiKit.ACCENT if up else UiKit.TEXT)
			if up and k < 1.0:
				_pop(cell["icon"])


static func _pop(c: Control) -> void:
	if GameSettings.reduced_motion:
		return
	c.pivot_offset = c.size / 2.0
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.35, 1.35), 0.1)
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Ready to claim ----------------------------------------------------------------

func _build_ready() -> void:
	for c: Node in _ready_box.get_children():
		_ready_box.remove_child(c)
		c.queue_free()
	var p: PlayerProgress = PlayerProfile.data
	var tiers: int = p.unclaimed_tiers().size()
	var goals: int = p.claimable_tiers()
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 78
	row.add_theme_constant_override("separation", 14)
	if p.drops_pending > 0:
		row.add_child(_ready_button("OpenDrop", GameArt.ui("drop_closed"), "FREE DROP", "OPEN" if p.drops_pending == 1 else "OPEN  (%d)" % p.drops_pending, _open_drop, 3.0))
	if tiers > 0:
		row.add_child(_ready_button("ClaimSeason", GameArt.icon("flag"), "SEASON", "CLAIM" if tiers == 1 else "CLAIM  %d" % tiers, _claim_season, 3.4))
	var event_steps: int = p.event_rewards_ready().size()
	if event_steps > 0 and row.get_child_count() < 3:
		row.add_child(_ready_button("ClaimEvent", GameArt.ui("crown"), EventCatalog.TITLE, "CLAIM" if event_steps == 1 else "CLAIM  %d" % event_steps, _claim_event, 3.2))
	if goals > 0 and row.get_child_count() < 3:
		row.add_child(_ready_button("ClaimAchievements", GameArt.achievement_badge(_waiting_goals()[0]), "ACHIEVEMENTS", "CLAIM" if goals == 1 else "CLAIM  %d" % goals, _claim_achievements, 3.8))
	var buttons: int = row.get_child_count()
	_ready_box.add_child(_heading("READY TO CLAIM" if buttons > 0 else "NEXT UP"))
	if buttons == 3:
		for b: Button in row.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif _report.get("event", false) and p.event_next_step() >= 0:
		row.add_child(_next_event_step(p.event_next_step(), buttons))
	else:
		var near: String = p.nearest_achievement({}) if String(_report.get("nearest", "")) == "" else String(_report["nearest"])
		# It may have been finished by a claim since
		if near != "" and p.tiers_reached(EconomyCatalog.achievement(near)) >= (EconomyCatalog.achievement(near)["tiers"] as Array).size():
			near = p.nearest_achievement({})
		if near != "":
			row.add_child(_next_goal(near, buttons))
	_ready_box.add_child(row)


## Achievements with a tier waiting, the ones this match reached first.
func _waiting_goals() -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in _report.get("tiers", []):
		if PlayerProfile.data.claimable_tiers(t["id"]) > 0 and not t["id"] in out:
			out.append(t["id"])
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		if PlayerProfile.data.claimable_tiers(a["id"]) > 0 and not a["id"] in out:
			out.append(a["id"])
	return out


## A green button with what it is over what it does.
func _ready_button(id: String, art: Texture2D, what: String, action: String, on_press: Callable, first_shine: float) -> Button:
	var b: Button = UiKit.primary_button("", on_press, 0, UiKit.GOOD)
	b.name = id
	b.custom_minimum_size = Vector2(258, 78)
	var pad := MarginContainer.new()
	UiKit.full_rect(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_bottom", 10)
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	pad.add_child(row)
	var icon: TextureRect = GameArt.rect(art, Vector2(54, 54))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -6)
	row.add_child(text)
	var ink := Color("0d2a00")
	text.add_child(UiKit.label(what, 16, ink))
	text.add_child(UiKit.label(action, 30, ink))
	Shine.put(b, first_shine, 4.5)
	RedDot.put(b, Callable(), Vector2(14, 10))
	return b


## The achievement closest to its next tier, and how far along it is.
func _next_goal(id: String, buttons: int) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var a: Dictionary = EconomyCatalog.achievement(id)
	var t: int = p.tiers_reached(a)
	var target: int = int(a["tiers"][t])
	var value: int = p.stat_value(a["stat"])
	return _goal_row(GameArt.achievement_badge(id), EconomyCatalog.tier_goal(a, t), value, target, EconomyCatalog.TIER_COLORS[t], buttons)


## After a Crown Rush match: how far to the weekend's next reward.
func _next_event_step(step: int, buttons: int) -> Control:
	var target: int = EventCatalog.STEPS[step]["seconds"]
	return _goal_row(GameArt.ui("crown"), "Seconds with the crown this weekend", PlayerProfile.data.crown_seconds, target, UiKit.ACCENT, buttons)


func _goal_row(art: Texture2D, words: String, value: int, target: int, color: Color, buttons: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "NextGoal"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	var badge: TextureRect = GameArt.rect(art, Vector2(56, 56))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", 3)
	row.add_child(box)
	var goal := UiKit.label(words, 22, UiKit.ACCENT_2, 4)
	if buttons == 2:
		goal.add_theme_font_size_override("font_size", UiKit.fit_size(goal.text, 22, 180.0, 15))
	goal.clip_text = true
	goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(goal)
	box.add_child(UiKit.progress_bar(float(value) / float(target), color, 13))
	box.add_child(UiKit.label("%s / %s" % [UiKit.thousands(value), UiKit.thousands(target)], 18, UiKit.TEXT, 3))
	return row


func _open_drop() -> void:
	finish(true)
	var popup := DropPopup.new()
	popup.closed.connect(func() -> void: RewardReveal.open_waiting_soon(self))
	_add_popup(popup)


func _claim_season() -> void:
	finish(true)
	_show_claimed(RewardClaims.season(PlayerProfile.data.unclaimed_tiers(), get_tree(), get_global_mouse_position()))


func _claim_event() -> void:
	finish(true)
	_show_claimed(RewardClaims.event(PlayerProfile.data.event_rewards_ready(), get_tree(), get_global_mouse_position()))


func _claim_achievements() -> void:
	finish(true)
	_show_claimed(RewardClaims.achievements(_waiting_goals(), true, get_tree(), get_global_mouse_position()))


func _show_claimed(got: Array[Dictionary]) -> void:
	if got.is_empty():
		return
	RewardClaims.show(self, got, func(action: String) -> void:
		if action == "open_drop":
			_open_drop()
		elif action == "pick":
			_open_picker()
		else:
			RewardReveal.open_waiting_soon(self))


func _open_picker() -> void:
	var popup := FighterPickPopup.new()
	popup.closed.connect(func(picked: String) -> void:
		if picked == "":
			RewardReveal.open_waiting_soon(self)
			return
		RewardReveal.open(self, [{"kind": "fighter", "id": picked}] as Array[Dictionary]).closed.connect(
			func(_action: String) -> void: RewardReveal.open_waiting_soon(self)))
	_add_popup(popup)


## Popups fill the results screen, not this box.
func _add_popup(popup: Control) -> void:
	_screen.add_child(popup)


## Something was claimed or opened: once the tapped button is done, show what is left.
func _refresh_soon() -> void:
	if not _refreshing:
		_refreshing = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refreshing = false
	_build_ready()
	if _done:
		_show_progress(1.0)


# --- The show ----------------------------------------------------------------------

## Counts everything up after `delay`, then shows any level and mastery gained.
func play(delay: float) -> void:
	_seq = create_tween()
	_seq.tween_interval(delay)
	for i: int in _counts.size():
		var c: Dictionary = _counts[i]
		if i == 2:
			_seq.tween_callback(func() -> void:
				if int(c["to"]) > 0:
					Sound.play("trophies", 0.8))
		_seq.tween_method(_count.bind(i), 0.0, 1.0, 0.6 if i == 0 else 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if i == 0:
			_seq.tween_callback(_send_coins)
	_seq.tween_method(_show_progress, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _report.get("challenges", []).is_empty():
		_seq.tween_callback(Sound.play.bind("challenge_done", 0.7))
	var p: PlayerProgress = PlayerProfile.data
	if p.level > int(_report["level_before"]):
		_moment(["LEVEL UP!", int(_report["level_before"]), p.level, ResultsData.paid_for(_report["level_rewards"], "LEVEL")])
	if int(_report["mastery_after"]) > int(_report["mastery_before"]):
		var title: String = "%s MASTERY" % CharacterRoster.display_name(_hero)
		_moment([title, int(_report["mastery_before"]), int(_report["mastery_after"]),
			ResultsData.paid_for(_report["achievements"], title), CharacterRoster.accent(_hero), _hero_art])
	_seq.tween_callback(_end)


func _moment(args: Array) -> void:
	_seq.tween_callback(func() -> void: _moments.add_child(ProgressMoment.new.callv(args)))
	_seq.tween_interval(ProgressMoment.TIME + 0.1)


func _count(k: float, i: int) -> void:
	var c: Dictionary = _counts[i]
	var before: String = (c["label"] as Label).text
	(c["label"] as Label).text = "+" + UiKit.thousands(roundi(int(c["to"]) * k))
	if i < 2 and before != (c["label"] as Label).text and k < 0.98:
		Sound.play("aim_tick", 0.5, 1.0 + 0.6 * k)


func _send_coins() -> void:
	if _coins_sent:
		return
	_coins_sent = true
	_pop(_coin_icon)
	coins_counted.emit(_coin_icon.get_global_rect().get_center())


## Straight to the end: every number at its final value, no more moments.
## `quiet`: a popup is about to open, so don't announce it; whoever opens the
## popup shows the waiting rewards afterwards.
func finish(quiet: bool = false) -> void:
	if _done:
		return
	if _seq != null:
		_seq.kill()
	for m: Node in _moments.find_children("ProgressMoment*", "", false, false):
		m.queue_free()
	for i: int in _counts.size():
		_count(1.0, i)
	_show_progress(1.0)
	_done = true
	_send_coins()
	if not quiet:
		finished.emit()


func _end() -> void:
	_done = true
	finished.emit()


# --- Bits --------------------------------------------------------------------------

func _heading(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UiKit.label(text, 18, UiKit.ACCENT_2, 3)
	row.add_child(l)
	return row


static func _small(text: String) -> Label:
	var l := UiKit.label(text, 17, UiKit.TEXT_DIM, 3)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_constant_override("line_spacing", -2)
	return l
