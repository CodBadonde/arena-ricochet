class_name SettingsScreen
extends Control
## Player settings, plus (developer tools only) physics tuning. Every tuning slider edits GameSettings.tuning live, so
## changes made from the pause menu apply to the match in progress.

signal closed
## "PLAY TUTORIAL" pressed: main.gd closes this and starts the tutorial (D-038).
signal tutorial_requested
## Watch the guided tour of the menus again.
signal tour_requested

## Tuning rows every player sees; the rest need developer tools.
const PLAYER_ROWS: Array[String] = ["max_drag_distance", "screen_shake"]

var _account_note: Label
var _reminder_note: Label
var _reminder_button: Button
var _version: Label
var _version_taps: int = 0
var _version_tap_ms: int = 0
var _rows: Dictionary = {}  # key -> {"slider": HSlider, "value": Label} or {"check": CheckButton}


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	add_child(UiKit.dim_layer(0.85))

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 140)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GameArt.panel_box())
	margin.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)

	var title := UiKit.label("SETTINGS", 54, UiKit.ACCENT, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := UiKit.label("Changes apply straight away and are saved on this phone.", 24, UiKit.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	list.add_child(_section("ACCOUNT"))
	var account := HBoxContainer.new()
	account.add_theme_constant_override("separation", 24)
	var open_account: Button = UiKit.button("ACCOUNT", func() -> void: add_child(AccountPopup.new()), 400)
	open_account.name = "Account"
	RedDot.put(open_account, Account.needs_attention)
	account.add_child(open_account)
	_account_note = UiKit.label(AccountPopup.status_line(), 26, UiKit.TEXT_DIM)
	_account_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	account.add_child(_account_note)
	if not Account.changed.is_connected(_on_account_changed):  # _ready runs again when developer tools are switched
		Account.changed.connect(_on_account_changed)
	list.add_child(account)
	list.add_child(_section("HOW TO PLAY"))
	var learn := HBoxContainer.new()
	learn.add_theme_constant_override("separation", 24)
	learn.add_child(UiKit.button("PLAY TUTORIAL", func() -> void: tutorial_requested.emit(), 400))
	var learn_note := UiKit.label("A short guided match: aiming, bounces, hits, abilities and winning.", 26, UiKit.TEXT_DIM)
	learn_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	learn.add_child(learn_note)
	list.add_child(learn)
	var look := HBoxContainer.new()
	look.add_theme_constant_override("separation", 24)
	var tour: Button = UiKit.button("MENU TOUR", func() -> void: tour_requested.emit(), 400)
	tour.name = "MenuTour"
	look.add_child(tour)
	var look_note := UiKit.label("Your coach shows you around again: gifts, heroes, shop, season and missions.", 26, UiKit.TEXT_DIM)
	look_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	look.add_child(look_note)
	list.add_child(look)
	list.add_child(_section("SOUND & VIBRATION"))
	list.add_child(_pref_slider("Music volume", "music_volume", 0.0, 1.0))
	list.add_child(_pref_slider("Sound effects volume", "sfx_volume", 0.0, 1.0))
	list.add_child(_make_check("vibration", "Vibration", func() -> bool: return GameSettings.vibration,
		func(v: bool) -> void:
			GameSettings.vibration = v
			if v:
				Haptics.pulse(40, 0.8)))
	list.add_child(_pref_slider("Vibration strength", "vibration_strength", 0.1, 1.0))

	list.add_child(_section("CONTROLS & MATCH"))
	for row: Dictionary in GameSettings.TUNING_UI:
		if row.get("key", "") in PLAYER_ROWS:
			list.add_child(_make_slider(row))
	list.add_child(_make_graphics())
	list.add_child(_make_check("reduced_motion", "Reduce motion and flashes", func() -> bool: return GameSettings.reduced_motion,
		func(v: bool) -> void: GameSettings.reduced_motion = v))
	list.add_child(_make_check("show_emotes", "Show other players' emotes", func() -> bool: return GameSettings.show_emotes,
		func(v: bool) -> void: GameSettings.show_emotes = v))

	list.add_child(_section("PLAYERS"))
	var players := HBoxContainer.new()
	players.add_theme_constant_override("separation", 24)
	players.add_child(SafetyPopup.named("Players", UiKit.button("REPORT & BLOCK", func() -> void: add_child(PlayersPopup.new()), 400)))
	if Account.is_admin():
		players.add_child(SafetyPopup.named("Admin", UiKit.primary_button("REPORTS", func() -> void: add_child(AdminPopup.new()), 300)))
	var players_note := UiKit.label("People you met online, and who you've blocked.", 26, UiKit.TEXT_DIM)
	players_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	players.add_child(players_note)
	list.add_child(players)

	if Reminders.available():
		_build_reminder_rows(list)

	if BuildInfo.PRIVACY_URL != "" or Insights.available():
		list.add_child(_section("PRIVACY"))
	if Insights.available():
		list.add_child(_make_check("insights", "Send crash reports and play counts (never your name or account)", Insights.is_on,
			func(v: bool) -> void: Insights.set_answer(v)))
	if BuildInfo.PRIVACY_URL != "":
		var privacy: Button = UiKit.button("PRIVACY POLICY", func() -> void: OS.shell_open(BuildInfo.PRIVACY_URL), 400)
		privacy.name = "Privacy"
		privacy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		list.add_child(privacy)

	if GameSettings.dev_tools:
		_build_dev_rows(list)

	_version = UiKit.label("Version %s%s" % [ProjectSettings.get_setting("application/config/version", "0.1"),
		"  •  developer tools on" if GameSettings.dev_tools else ""], 24, UiKit.TEXT_DIM)
	_version.custom_minimum_size.y = 90
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_version.mouse_filter = Control.MOUSE_FILTER_PASS
	_version.gui_input.connect(_on_version_input)
	list.add_child(_version)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	if GameSettings.dev_tools:
		footer.add_child(UiKit.button("RESET PHYSICS", _reset, 460))
	footer.add_child(UiKit.with_sound(UiKit.primary_button("DONE", func() -> void: closed.emit(), 300), ""))
	col.add_child(footer)
	_refresh_all()


func _build_reminder_rows(list: VBoxContainer) -> void:
	list.add_child(_section("NOTIFICATIONS"))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 24)
	_reminder_button = UiKit.primary_button("TURN ON", Reminders.ask_permission.bind(true), 400, UiKit.GOOD)
	line.add_child(_reminder_button)
	_reminder_note = UiKit.label("", 26, UiKit.TEXT_DIM)
	_reminder_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(_reminder_note)
	list.add_child(line)
	list.add_child(_make_check("remind_daily", "Daily challenges have reset", func() -> bool: return GameSettings.remind_daily,
		func(v: bool) -> void:
			GameSettings.remind_daily = v
			Reminders.refresh()))
	list.add_child(_make_check("remind_events", "Free heroes and seasons", func() -> bool: return GameSettings.remind_events,
		func(v: bool) -> void:
			GameSettings.remind_events = v
			Reminders.refresh()))
	if not Reminders.changed.is_connected(_on_reminders_changed):
		Reminders.changed.connect(_on_reminders_changed)
	_on_reminders_changed()


func _on_reminders_changed() -> void:
	var on: bool = Reminders.allowed()
	_reminder_button.visible = not on
	_reminder_note.text = "One a day at most, and only on days you haven't played." if on \
		else "Your phone isn't showing notifications from this game."


func _on_account_changed() -> void:
	_account_note.text = AccountPopup.status_line()


## Seven quick taps on the version number switch developer tools on or off,
## like Android's own hidden developer menu. Not in the store build (D-090).
func _on_version_input(event: InputEvent) -> void:
	if BuildInfo.is_store() or not (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		return
	var now: int = Time.get_ticks_msec()
	_version_taps = _version_taps + 1 if now - _version_tap_ms < 900 else 1
	_version_tap_ms = now
	if _version_taps < 7:
		return
	GameSettings.dev_tools = not GameSettings.dev_tools
	if not GameSettings.dev_tools:
		GameSettings.show_debug = false
	GameSettings.save_settings()
	Sound.play("ui_confirm")
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_rows.clear()
	_version_taps = 0
	_ready()


## Physics sliders and test tools: developers only (D-040).
func _build_dev_rows(list: VBoxContainer) -> void:
	for row: Dictionary in GameSettings.TUNING_UI:
		if row.get("key", "") in PLAYER_ROWS:
			continue
		if row.has("section"):
			var h := UiKit.label(String(row["section"]).to_upper(), 30, UiKit.ACCENT_2)
			h.custom_minimum_size.y = 64
			h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			list.add_child(h)
		elif row.get("bool", false):
			list.add_child(_make_check(row["key"], row["label"], func() -> bool: return GameSettings.tuning.get(row["key"]),
				func(v: bool) -> void: GameSettings.set_tuning(row["key"], v)))
		else:
			list.add_child(_make_slider(row))

	var dbg := UiKit.label("DEBUG", 30, UiKit.ACCENT_2)
	dbg.custom_minimum_size.y = 64
	dbg.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	list.add_child(dbg)
	list.add_child(_make_check("show_debug", "Show debug info in matches", func() -> bool: return GameSettings.show_debug,
		func(v: bool) -> void: GameSettings.show_debug = v))

	# Test builds only: lets Conor try unlocks without weeks of play (Phase A economy).
	list.add_child(_section("TEST TOOLS (TEST BUILDS ONLY)"))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 16)
	var status := UiKit.label("", 24, UiKit.TEXT_DIM)
	tools.add_child(UiKit.button("+5,000 COINS", func() -> void:
		PlayerProfile.debug_add_coins(5000)
		status.text = "Coins: %s" % UiKit.thousands(PlayerProfile.data.coins), 340))
	tools.add_child(UiKit.button("+1 DROP", func() -> void:
		PlayerProfile.debug_add_drop()
		status.text = "Drops ready: %d" % PlayerProfile.data.drops_pending, 240))
	var reset_progress: Button = UiKit.button("RESET PROGRESS", func() -> void: pass, 400)
	reset_progress.pressed.connect(func() -> void:
		if reset_progress.text != "TAP AGAIN TO RESET":
			reset_progress.text = "TAP AGAIN TO RESET"
			return
		PlayerProfile.debug_reset()
		reset_progress.text = "RESET PROGRESS"
		status.text = "Progress reset to a new player")
	tools.add_child(reset_progress)
	tools.add_child(status)
	list.add_child(tools)
	var season_tools := HBoxContainer.new()
	season_tools.add_theme_constant_override("separation", 16)
	season_tools.add_child(UiKit.button("+100 TROPHIES", func() -> void:
		PlayerProfile.debug_add_trophies(100)
		status.text = "Rank: %s" % SeasonCatalog.rank_name(PlayerProfile.data.trophies), 340))
	season_tools.add_child(UiKit.button("+5 PASS TIERS", func() -> void:
		var p: PlayerProgress = PlayerProfile.data
		PlayerProfile.debug_add_xp(SeasonCatalog.total_xp(mini(p.pass_tier() + 5, SeasonCatalog.PASS_TIERS)) - p.pass_xp)
		status.text = "Season tier: %d" % p.pass_tier(), 340))
	season_tools.add_child(UiKit.button("NEXT LOGIN GIFT", func() -> void:
		PlayerProfile.debug_next_gift()
		status.text = "Login gift %d is ready" % (PlayerProfile.data.gifts_claimed + 1), 380))
	list.add_child(season_tools)
	var event_tools := HBoxContainer.new()
	event_tools.add_theme_constant_override("separation", 20)
	event_tools.add_child(UiKit.button("WEEKEND EVENT ANY DAY", func() -> void:
		PlayerProfile.debug_toggle_event()
		status.text = "Crown Rush: %s" % ("open every day" if PlayerProfile.data.event_test else "Friday to Sunday"), 560))
	event_tools.add_child(UiKit.button("+60 s WITH THE CROWN", func() -> void:
		PlayerProfile.debug_add_crown_time(60)
		status.text = "Seconds with the crown: %d" % PlayerProfile.data.crown_seconds, 520))
	list.add_child(event_tools)
	if Reminders.available():
		list.add_child(UiKit.button("TEST NOTIFICATION", func() -> void:
			Reminders.send_test()
			status.text = "Leave the game now: it comes in about %d seconds" % Reminders.TEST_DELAY_S, 460))



func _section(text: String) -> Label:
	var h := UiKit.label(text, 30, UiKit.ACCENT_2)
	h.custom_minimum_size.y = 64
	h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return h


## Slider for a sound/vibration preference (a GameSettings property, 0..1 shown as %).
func _pref_slider(text: String, prop: String, lo: float, hi: float) -> Control:
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 74
	var caption := UiKit.label(text, 30)
	caption.custom_minimum_size.x = 470
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(caption)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.custom_minimum_size.y = 64
	slider.value = float(GameSettings.get(prop))
	line.add_child(slider)
	var value := UiKit.label("%d%%" % roundi(slider.value * 100.0), 30)
	value.custom_minimum_size.x = 150
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(value)
	slider.value_changed.connect(func(v: float) -> void:
		GameSettings.set(prop, v)
		value.text = "%d%%" % roundi(v * 100.0)
		Sound.apply_volumes()
		if prop == "sfx_volume":
			Sound.play("ui_click")
		elif prop == "vibration_strength":
			Haptics.pulse(30, 0.7))
	return line


func _make_slider(row: Dictionary) -> Control:
	var key: String = row["key"]
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 74
	var caption := UiKit.label(row["label"], 30)
	caption.custom_minimum_size.x = 470
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(caption)
	var slider := HSlider.new()
	slider.min_value = row["min"]
	slider.max_value = row["max"]
	slider.step = row["step"]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.custom_minimum_size.y = 64
	slider.value = float(GameSettings.tuning.get(key))
	line.add_child(slider)
	var value := UiKit.label("", 30)
	value.custom_minimum_size.x = 150
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(value)
	slider.value_changed.connect(func(v: float) -> void:
		GameSettings.set_tuning(key, v)
		_refresh(key))
	_rows[key] = {"slider": slider, "value": value, "step": row["step"]}
	return line


func _make_check(key: String, text: String, getter: Callable, setter: Callable) -> Control:
	var check := CheckButton.new()
	check.text = text
	check.custom_minimum_size.y = 74
	check.button_pressed = getter.call()
	check.toggled.connect(setter)
	_rows[key] = {"check": check, "getter": getter}
	return check


## AUTO, HIGH or LOW (D-095). Picking AUTO again gives the phone a fresh chance.
func _make_graphics() -> Control:
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 74
	line.add_theme_constant_override("separation", 14)
	var caption := UiKit.label("Graphics", 30)
	caption.custom_minimum_size.x = 456
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(caption)
	var note := UiKit.label("", 24, UiKit.TEXT_DIM)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	var tell: Callable = func() -> void:
		note.text = "Fewer sparks, smoother on slower phones" if Graphics.is_low() else "Everything on"
		if GameSettings.graphics == Graphics.AUTO:
			note.text = "Picked for this phone: %s" % Graphics.NAMES[Graphics.level()]
	for i: int in Graphics.NAMES.size():
		var b: Button = UiKit.button(Graphics.NAMES[i], func() -> void:
			GameSettings.graphics = i
			GameSettings.graphics_slow = false
			GameSettings.save_settings()
			Graphics.apply()
			tell.call(), 190)
		b.name = "Graphics" + Graphics.NAMES[i]
		b.toggle_mode = true
		b.button_group = group
		b.set_pressed_no_signal(GameSettings.graphics == i)
		line.add_child(b)
	line.add_child(note)
	tell.call()
	return line


func _refresh(key: String) -> void:
	var row: Dictionary = _rows[key]
	if row.has("check"):
		(row["check"] as CheckButton).set_pressed_no_signal(row["getter"].call())
		return
	var v: float = float(GameSettings.tuning.get(key))
	(row["slider"] as HSlider).set_value_no_signal(v)
	var step: float = row["step"]
	var text: String = str(roundi(v)) if step >= 1.0 else ("%.3f" % v if step < 0.01 else "%.2f" % v)
	var label: Label = row["value"]
	label.text = text
	var is_default: bool = is_equal_approx(v, float(GameSettings.default_value(key)))
	label.add_theme_color_override("font_color", UiKit.TEXT if is_default else UiKit.ACCENT)


func _refresh_all() -> void:
	for key: String in _rows.keys():
		_refresh(key)


func _reset() -> void:
	GameSettings.reset_tuning()
	_refresh_all()
