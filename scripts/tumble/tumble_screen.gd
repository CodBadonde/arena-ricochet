class_name TumbleScreen
extends Control
## TOKEN TUMBLE, the daily side game (D-063): the intro, the HUD, touch input,
## the pause and the results around a TumbleField. Everyone gets the same wall on
## the same day. The first finished go of the day pays Coins.

signal exit_requested
signal settings_requested

const NIGHT := Color("0b0c12")
const PANEL_W: float = 250.0
const GAP: float = 24.0
## Pull this far back for a slingshot shot to count, and this far for full stretch.
const PULL_MIN: float = 34.0
const PULL_FULL: float = 170.0

var board: TumbleBoard
var field: TumbleField

var _seed: int
var _light: Color
var _hero: String
var _stage: Control  # everything that belongs to one go
var _score: Label
var _shown: float = 0.0
var _stars: StarBar
var _wall_bar: ProgressBar
var _wall_note: Label
var _streak: Label
var _hero_button: HeroButton
var _moment: ChargeMoment
var _countdown: TumbleCountdown
var _overlay: Control
var _touch: int = -1
var _from := Vector2.ZERO
var _sling: bool = false
var _playing: bool = false
var _wall_total: float = 1.0
var _report: Dictionary = {}
var _covering: bool = false  # holding back the Purse until the stars are in
var _top: Control
var _panel: VBoxContainer


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PlayerProfile.refresh()
	_seed = TumbleCatalog.seed_of(PlayerProfile.today())
	_light = TumbleCatalog.light(_seed)
	_hero = GameSettings.player_character
	_build_backdrop()
	_start()
	_show_intro()


## The field paints the hall; this is the dark around it.
func _build_backdrop() -> void:
	var night := ColorRect.new()
	night.color = NIGHT
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(night)
	add_child(night)


## A fresh go at today's wall.
func _start() -> void:
	if _stage != null:
		_stage.queue_free()
	_touch = -1
	_shown = 0.0
	board = TumbleBoard.create(_seed)
	_wall_total = _wall_left()
	_stage = UiKit.full_rect(Control.new())
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	field = TumbleField.new(board, _light, _hero)
	field.landed.connect(_on_landed)
	field.finished.connect(_on_finished)
	_stage.add_child(field)
	_build_top()
	_build_panel()
	if not resized.is_connected(_place):
		resized.connect(_place)
	_place()
	_update_hud()
	if _overlay != null:
		move_child(_overlay, -1)


func _wall_left() -> float:
	return float(board.cells.size() + board.reserve * TumbleBoard.ROWS)


# --- Layout and HUD -----------------------------------------------------------------

func _place() -> void:
	var view: Vector2 = size
	var width: float = PANEL_W + GAP + TumbleBoard.FIELD.x
	var side: float = maxf(68.0, (view.x - width - 110.0) / 2.0)
	var y: float = 134.0 + (view.y - 1080.0) / 2.0
	field.position = Vector2(side + PANEL_W + GAP, y)
	_top.position = Vector2(side, y - 118.0)
	_top.size = Vector2(width, 84.0)
	_panel.position = Vector2(side, y)
	_panel.size = Vector2(PANEL_W, TumbleBoard.FIELD.y)


func _build_top() -> void:
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_top)
	var pause := Button.new()
	pause.name = "Pause"
	pause.focus_mode = Control.FOCUS_NONE
	LobbyBox.panel().dress(pause)
	pause.pressed.connect(_pause)
	pause.position = Vector2(0, -2)
	pause.size = Vector2(96, 88)
	pause.draw.connect(func() -> void:
		for x: float in [32.0, 52.0]:
			pause.draw_rect(Rect2(x, 26, 12, 36), UiKit.TEXT))
	_top.add_child(pause)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -4)
	name_box.position = Vector2(118, 6)
	name_box.add_child(UiKit.label(TumbleCatalog.NAME, 34, UiKit.ACCENT, 10))
	name_box.add_child(UiKit.label("TODAY'S WALL", 22, _light.lightened(0.3), 6))
	_top.add_child(name_box)
	_stars = StarBar.new()
	UiKit.place(_stars, Vector2(0.5, 0.0), Vector2(-330, 54), Vector2(660, 34))
	_top.add_child(_stars)
	_score = UiKit.label("0", 58, UiKit.TEXT, 16)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(_score, Vector2(0.5, 0.0), Vector2(-330, -16), Vector2(660, 70))
	_top.add_child(_score)
	var prize := PanelContainer.new()
	prize.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(20, 6)))
	UiKit.place(prize, Vector2(1.0, 0.0), Vector2(-330, 2), Vector2(330, 76))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	prize.add_child(row)
	if PlayerProfile.data.tumble_paid:
		row.add_child(UiKit.label("BEST TODAY", 22, UiKit.TEXT_DIM))
		row.add_child(UiKit.label(UiKit.thousands(PlayerProfile.data.tumble_today), 32, UiKit.ACCENT, 6))
	else:
		row.add_child(UiKit.label("PAYS UP TO", 22, UiKit.TEXT_DIM))
		row.add_child(UiKit.currency(TumbleCatalog.max_coins(), false, 32, UiKit.COIN))
	_top.add_child(prize)


func _build_panel() -> void:
	_panel = VBoxContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_constant_override("separation", 18)
	_stage.add_child(_panel)
	var wall: VBoxContainer = _panel_card("WALL LEFT")
	_wall_bar = UiKit.progress_bar(1.0, _light, 20) as ProgressBar
	wall.add_child(_wall_bar)
	_wall_note = _centered("", 20, UiKit.TEXT_DIM)
	wall.add_child(_wall_note)
	var streak: VBoxContainer = _panel_card("NEXT SMASH")
	_streak = _centered("x1", 66, UiKit.TEXT)
	streak.add_child(_streak)
	streak.add_child(_centered("points", 20, UiKit.TEXT_DIM))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(gap)
	_hero_button = HeroButton.new(_hero)
	_hero_button.name = "Hero"
	_hero_button.pressed.connect(func() -> void:
		if _playing and field.can_fire() and board.toggle_hero():
			field.hero_changed()
			_update_hud())
	_panel.add_child(_hero_button)


func _panel_card(heading: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(18, 14)))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_centered(heading, 26, UiKit.TEXT))
	_panel.add_child(card)
	return box


static func _centered(text: String, size_px: int, color: Color) -> Label:
	var l: Label = UiKit.label(text, size_px, color, 8 if size_px > 24 else 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _update_hud() -> void:
	var left: float = _wall_left()
	var tw: Tween = _wall_bar.create_tween()
	tw.tween_property(_wall_bar, "value", clampf(left / _wall_total, 0.0, 1.0), 0.4)
	_wall_note.text = "%d more column%s" % [board.reserve, "" if board.reserve == 1 else "s"] if board.reserve > 0 else ("Clear it!" if left > 0.0 else "Gone!")
	var times: int = clampi(board.streak + (0 if board.streak >= TumbleCatalog.MAX_STREAK else 1), 1, TumbleCatalog.MAX_STREAK)
	var before: String = _streak.text
	_streak.text = "x%d" % times  # what the next smash is worth
	_streak.add_theme_color_override("font_color", [UiKit.TEXT, UiKit.ACCENT_2, UiKit.GOOD, UiKit.ACCENT, UiKit.DANGER.lightened(0.15)][times - 1])
	if before != _streak.text and times > 1:
		_streak.pivot_offset = _streak.size / 2.0
		_streak.scale = Vector2(1.5, 1.5)
		_streak.create_tween().tween_property(_streak, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hero_button.show_charge(board.charge, board.hero_loaded)


func _process(delta: float) -> void:
	var goal: float = board.score - board.clear_points  # the clear bonus is for the results
	if _shown < goal and field._flight.is_empty():
		_shown = minf(goal, _shown + maxf(60.0, (goal - _shown) * 6.0) * delta)
		_score.text = UiKit.thousands(roundi(_shown))
		var had: int = _stars.stars
		_stars.show_score(_shown, board.won)
		if _stars.stars > had:
			Sound.play("challenge_done", 0.9, 1.0 + 0.12 * _stars.stars)


func _on_landed(result: Dictionary) -> void:
	var was_ready: bool = _hero_button.ready_now
	_update_hud()
	if _hero_button.ready_now and not board.over:
		if was_ready:
			_hero_button.nudge()  # still waiting to be used
		else:
			_show_charged()
	if result["missed"] and not board.over:
		_touch = -1
		field.stop_aim()


func _show_charged() -> void:
	_moment = ChargeMoment.new(_hero, PlayerProfile.skin_of(_hero))
	_moment.band_y = field.position.y + TumbleBoard.FIELD.y * 0.68
	_moment.button_at = _panel.position + _hero_button.position + HeroButton.MIDDLE
	_moment.arrived.connect(_hero_button.nudge)
	_stage.add_child(_moment)


# --- Touch --------------------------------------------------------------------------

## Two ways to aim, told apart by where the finger lands: on the wall's side of the
## launcher the shot goes where you point; on the launcher or behind it you pull
## back, as in battle. Letting go fires; going back to the start calls it off.
func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _overlay != null:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch == -1:
			var at: Vector2 = field.to_local(touch.position)
			if at.distance_to(TumbleField.NEXT) < 92.0:
				field.swap()
				return
			_touch = touch.index
			if is_instance_valid(_moment):
				_moment.cut_short()
			_from = at
			_sling = at.x < TumbleBoard.LAUNCHER.x + 110.0
			_aim(at)
		elif not touch.pressed and touch.index == _touch:
			var at: Vector2 = field.to_local(touch.position)
			_touch = -1
			_aim(at)
			if field.aiming:
				if field.can_fire():
					field.fire()
					_hero_button.loaded = false
				else:
					field.stop_aim()
			elif _sling and at.distance_to(_from) < 16.0 and at.distance_to(TumbleBoard.LAUNCHER) < 110.0:
				field.swap()  # a tap on the launcher
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _touch:
		_aim(field.to_local((event as InputEventScreenDrag).position))


func _aim(at: Vector2) -> void:
	if _sling:
		var back: Vector2 = _from - at
		if back.length() < PULL_MIN or back.x <= 0.0:
			field.stop_aim()
		else:
			field.set_aim(back, clampf(back.length() / PULL_FULL, 0.25, 1.0))
	elif at.x < TumbleBoard.LAUNCHER.x + 40.0:
		field.stop_aim()
	else:
		field.set_aim(at - TumbleBoard.LAUNCHER)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and field != null:  # a call or the task switcher
		_touch = -1
		field.stop_aim()


# --- Overlays -----------------------------------------------------------------------------

func handle_back() -> void:
	if not _playing:  # the intro or the results
		exit_requested.emit()
	elif _overlay != null:
		_close_overlay()
	else:
		_pause()


## Dims the field and puts `box` in the middle.
func _open_overlay(alpha: float) -> VBoxContainer:
	_close_overlay()
	_touch = -1
	field.stop_aim()
	_hold_countdown(true)
	_overlay = UiKit.full_rect(Control.new())
	_overlay.add_child(UiKit.dim_layer(alpha))
	add_child(_overlay)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	UiKit.full_rect(box)
	_overlay.add_child(box)
	return box


## The count waits while the game is paused.
func _hold_countdown(on: bool) -> void:
	if is_instance_valid(_countdown):
		_countdown.set_process(not on)


func _close_overlay() -> void:
	if _overlay != null:
		_hold_countdown(false)
		_overlay.queue_free()
		_overlay = null


func _show_intro() -> void:
	var box: VBoxContainer = _open_overlay(0.72)
	box.add_child(_centered("A NEW WALL EVERY DAY", 30, _light.lightened(0.3)))
	var title: Label = _centered(TumbleCatalog.NAME, 124, UiKit.ACCENT)
	title.add_theme_constant_override("outline_size", 30)
	title.add_theme_color_override("font_outline_color", Color("3a1700"))
	box.add_child(title)
	var steps := HBoxContainer.new()
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override("separation", 22)
	box.add_child(steps)
	for i: int in 3:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(22, 18)))
		card.custom_minimum_size = Vector2(430, 0)
		var inside := VBoxContainer.new()
		inside.add_theme_constant_override("separation", 6)
		card.add_child(inside)
		inside.add_child(HowTo.new(i, board.kinds, _hero))
		inside.add_child(_centered(["AIM", "SMASH", "UNLEASH"][i], 34, UiKit.ACCENT))
		var l: Label = _centered(["Point at the wall, or pull back like in battle. Let go to fire. Bounce it off the sides.",
			"Three of the same hero smash. Anything left hanging tumbles for double points.",
			"Every smash charges your own hero. Send them straight through the wall."][i], 24, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 386
		inside.add_child(l)
		steps.add_child(card)
		UiKit.animate_in(card, 0.25 + 0.12 * i, Vector2(0, 60))
	var pays := HBoxContainer.new()
	pays.alignment = BoxContainer.ALIGNMENT_CENTER
	if PlayerProfile.data.tumble_paid:
		pays.add_child(UiKit.label("Today's Coins are yours. Beat your best today: %s" % UiKit.thousands(PlayerProfile.data.tumble_today), 30, UiKit.TEXT, 6))
	else:
		pays.add_child(UiKit.label("Your first go today pays", 30, UiKit.TEXT, 6))
		pays.add_child(UiKit.currency(TumbleCatalog.COINS_PLAY, false, 34, UiKit.COIN))
		pays.add_child(UiKit.label("and", 30, UiKit.TEXT, 6))
		pays.add_child(UiKit.currency(TumbleCatalog.COINS_PER_STAR, false, 34, UiKit.COIN))
		pays.add_child(UiKit.label("for each star. Clear the wall for all three!", 30, UiKit.TEXT, 6))
	box.add_child(pays)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	var back: Button = UiKit.with_sound(UiKit.button("BACK", func() -> void: exit_requested.emit(), 220), "ui_back")
	back.custom_minimum_size.y = 112
	row.add_child(back)
	var play: Button = UiKit.primary_button("PLAY", _play, 420, UiKit.GOOD)
	play.name = "Play"
	row.add_child(play)
	box.add_child(row)


func _play() -> void:
	_close_overlay()
	_playing = true
	field.draw_back()
	Sound.music("", 0.3)  # quiet until GO!
	_countdown = TumbleCountdown.new()
	_countdown.middle = field.position + TumbleBoard.FIELD * Vector2(0.46, 0.5)
	_countdown.beat.connect(_on_count)
	_countdown.go.connect(_on_go)
	_stage.add_child(_countdown)


func _on_count(number: int) -> void:
	field.slam_in(number)
	Sound.play("count", 1.0, 1.0 + (3 - number) * 0.12)
	Sound.play("tt_push", 0.8, 0.9 + (3 - number) * 0.08)
	Haptics.pulse(80, 0.8)


func _on_go() -> void:
	field.open()
	Sound.play("go")
	Sound.play("smash", 0.7)
	Sound.music("tumble", 0.05)
	Haptics.launch(1.0)


func _pause() -> void:
	if not _playing or board.over or _overlay != null:
		return
	var box: VBoxContainer = _open_overlay(0.8)
	box.add_child(_centered("PAUSED", 84, UiKit.ACCENT))
	for entry: Array in [["KEEP PLAYING", _close_overlay, true], ["SETTINGS", func() -> void: settings_requested.emit(), false], ["FINISH NOW", _finish_early, false]]:
		var b: Button = UiKit.primary_button(entry[0], entry[1], 520, UiKit.GOOD) if entry[2] else UiKit.button(entry[0], entry[1], 520)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.name = String(entry[0]).to_pascal_case()
		box.add_child(b)
	box.add_child(_centered("Finishing now ends this go with the points you have." if board.shots > 0 else "You haven't fired yet, so leaving doesn't use up today's go.", 24, UiKit.TEXT_DIM))


func _finish_early() -> void:
	if board.shots == 0:
		exit_requested.emit()
		return
	board.over = true
	_close_overlay()
	_on_finished()


# --- Results ----------------------------------------------------------------------------------

func _on_finished() -> void:
	if not _report.is_empty() or not _playing:
		return
	_playing = false
	Purse.cover(1, get_tree())  # the Coins fly once the stars are in
	_report = PlayerProfile.record_tumble(board.score, board.won)
	Sound.play("victory" if board.won else "defeat", 0.9)
	Haptics.knockout()
	var box: VBoxContainer = _open_overlay(0.84)
	box.offset_left = size.x * 0.36
	box.offset_right = -LobbyTabs.SIDE_MIN
	var stage := HeroStage.new()
	stage.anchor_right = 0.4
	stage.anchor_bottom = 1.0
	stage.offset_left = 40
	stage.offset_top = 40
	stage.offset_bottom = -30
	_overlay.add_child(stage)
	stage.set_character(_hero, true, PlayerProfile.skin_of(_hero))
	var purse := PanelContainer.new()
	purse.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(20, 6)))
	purse.add_child(Purse.new(32, false))
	UiKit.place(purse, Vector2(1, 0), Vector2(-300, 34), Vector2(220, 72))
	_overlay.add_child(purse)

	box.add_theme_constant_override("separation", 14)
	box.add_child(_centered("WALL SMASHED!" if board.won else ("GO FINISHED" if board.front_column() < TumbleCatalog.LIMIT else "THE WALL GOT THROUGH"), 76, UiKit.ACCENT if board.won else UiKit.TEXT))
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 26)
	box.add_child(stars)
	for i: int in TumbleCatalog.STARS.size():
		_add_star(stars, i, i < int(_report["stars"]))
	var total: Label = _centered("0", 96, UiKit.TEXT)
	box.add_child(total)
	var count: Tween = total.create_tween()
	count.tween_interval(0.3)
	count.tween_method(func(v: float) -> void: total.text = UiKit.thousands(roundi(v)), 0.0, float(board.score), 0.9)
	var best: String = "NEW BEST!" if _report["new_best"] else "Best ever %s" % UiKit.thousands(PlayerProfile.data.tumble_best)
	box.add_child(_centered(best, 30, UiKit.GOOD if _report["new_best"] else UiKit.TEXT_DIM))
	var facts := PanelContainer.new()
	facts.add_theme_stylebox_override("panel", LobbyBox.panel(Vector2(30, 14)))
	facts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 44)
	facts.add_child(row)
	var numbers: Array = [["SMASHED", board.smashed], ["TUMBLED", board.tumbled], ["BEST STREAK", board.best_streak], ["SHOTS", board.shots]]
	if board.won:
		numbers.append(["CLEAR BONUS", board.clear_points])
	for entry: Array in numbers:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		cell.add_child(_centered(UiKit.thousands(entry[1]), 40, UiKit.TEXT))
		cell.add_child(_centered(entry[0], 20, UiKit.TEXT_DIM))
		row.add_child(cell)
	box.add_child(facts)
	var paid := HBoxContainer.new()
	paid.alignment = BoxContainer.ALIGNMENT_CENTER
	if int(_report["coins"]) > 0:
		paid.add_child(UiKit.label("TODAY'S COINS", 34, UiKit.TEXT, 8))
		paid.add_child(UiKit.currency(int(_report["coins"]), false, 48, UiKit.COIN))
	else:
		paid.add_child(UiKit.label("Coins come from your first go each day. New wall tomorrow!", 26, UiKit.TEXT))
	box.add_child(paid)
	UiKit.animate_in(paid, 1.3)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	var again: Button = UiKit.button("PLAY AGAIN", _again, 340)
	again.name = "Again"
	again.custom_minimum_size.y = 112
	buttons.add_child(again)
	var done: Button = UiKit.primary_button("DONE", func() -> void: exit_requested.emit(), 340, UiKit.GOOD)
	done.name = "Done"
	buttons.add_child(done)
	box.add_child(buttons)
	UiKit.animate_in(buttons, 0.9)
	var pay: Tween = _overlay.create_tween()
	pay.tween_interval(1.9)
	pay.tween_callback(func() -> void:
		Purse.from = paid.get_global_rect().get_center()
		_uncover())
	_covering = true


func _uncover() -> void:
	if _covering:
		_covering = false
		Purse.cover(-1, get_tree())


func _exit_tree() -> void:
	_uncover()


## A star that slams in, or an empty one.
func _add_star(row: Container, index: int, earned: bool) -> void:
	var px: float = 170.0 if index == 1 else 140.0
	var slot: TextureRect = GameArt.rect(GameArt.ui("star"), Vector2(px, px))
	slot.size_flags_vertical = Control.SIZE_SHRINK_END
	slot.self_modulate = Color(0.12, 0.13, 0.2, 0.85)
	row.add_child(slot)
	if not earned:
		return
	var star: TextureRect = GameArt.rect(GameArt.ui("star"))
	UiKit.full_rect(star)
	star.pivot_offset = Vector2(px, px) / 2.0
	star.scale = Vector2.ZERO
	slot.add_child(star)
	var tw: Tween = star.create_tween()
	tw.tween_interval(0.45 + 0.35 * index)
	tw.tween_callback(func() -> void:
		star.scale = Vector2(2.6, 2.6)
		Sound.play("reward", 0.8, 1.0 + 0.14 * index)
		Haptics.pulse(60, 0.8))
	tw.tween_property(star, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _again() -> void:
	_uncover()
	_close_overlay()
	_report = {}
	_start()
	_play()


# --- Small pieces ------------------------------------------------------------------------------

## The score bar with its three stars.
class StarBar extends Control:
	var stars: int = 0
	var _score: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func show_score(score: float, won: bool = false) -> void:
		_score = maxf(score, TumbleCatalog.STARS[-1]) if won else score
		stars = TumbleCatalog.stars(roundi(score), won)
		queue_redraw()

	## Stars are evenly spaced, whatever they need.
	func _ratio() -> float:
		var before: float = 0.0
		for i: int in TumbleCatalog.STARS.size():
			var need: float = TumbleCatalog.STARS[i]
			if _score < need:
				return (i + (_score - before) / (need - before)) / TumbleCatalog.STARS.size()
			before = need
		return 1.0

	func _draw() -> void:
		var bar := Rect2(0, size.y / 2.0 - 10.0, size.x, 20)
		draw_style_box(UiKit.box(Color(0, 0, 0, 0.7), 10, Color("6b7a9e"), 2), bar)
		if _ratio() > 0.01:
			draw_style_box(UiKit.box(UiKit.ACCENT, 7, Color(1, 1, 1, 0.4), 1), Rect2(bar.position + Vector2(3, 3), Vector2(maxf(14.0, (bar.size.x - 6.0) * _ratio()), 14)))
		var tex: Texture2D = GameArt.ui("star")
		for i: int in TumbleCatalog.STARS.size():
			var px: float = 54.0 if i < stars else 44.0
			var at := Vector2(size.x * (i + 1) / TumbleCatalog.STARS.size() - (14.0 if i == 2 else 0.0), size.y / 2.0)
			draw_texture_rect(tex, Rect2(at - Vector2(px, px) / 2.0, Vector2(px, px)), false, Color.WHITE if i < stars else Color(0.3, 0.32, 0.42))


## Your own fighter in a ring that fills up; tap it when it is full.
class HeroButton extends Button:
	const MIDDLE := Vector2(125.0, 126.0)
	const RAYS: int = 12

	var ready_now: bool = false
	var loaded: bool = false
	var _id: String
	var _ratio: float = 0.0
	var _shown: float = 0.0
	var _t: float = 0.0
	var _nudge: float = 0.0  # 1 to 0 after each nudge

	func _init(id: String) -> void:
		_id = id
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(250, 310)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for key: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(key, StyleBoxEmpty.new())
		set_meta("sfx", "")

	func show_charge(charge: int, on: bool) -> void:
		_ratio = float(charge) / TumbleCatalog.HERO_CHARGE
		loaded = on
		ready_now = charge >= TumbleCatalog.HERO_CHARGE

	## A jump and a shockwave, so a charged fighter isn't forgotten.
	func nudge() -> void:
		if ready_now and not loaded:
			_nudge = 1.0

	func _process(delta: float) -> void:
		_t += delta
		_nudge = move_toward(_nudge, 0.0, delta * 1.6)
		_shown = move_toward(_shown, _ratio, delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		var still: bool = GameSettings.reduced_motion
		var waiting: bool = ready_now and not loaded
		var at: Vector2 = MIDDLE
		var col: Color = UiKit.readable(CharacterRoster.accent(_id))
		var beat: float = 0.5 if still else 0.5 + 0.5 * sin(_t * 6.0)
		if waiting:
			_draw_call(at, col, still)
		var grow: float = 1.0
		if waiting and not still:
			grow += 0.04 * beat + 0.16 * sin(_nudge * PI)
		draw_set_transform(at, 0.0, Vector2(grow, grow))
		if ready_now:
			for i: int in 4:
				draw_circle(Vector2.ZERO, 116.0 + i * 7.0 + 5.0 * beat, Color(col, 0.18))
		draw_circle(Vector2.ZERO, 114.0, Color(0.03, 0.04, 0.08, 0.92))
		draw_arc(Vector2.ZERO, 104.0, 0.0, TAU, 64, Color(1, 1, 1, 0.13), 15.0, true)
		if _shown > 0.0:
			draw_arc(Vector2.ZERO, 104.0, -PI / 2.0, -PI / 2.0 + TAU * _shown, 64, col, 15.0, true)
		var strip: Texture2D = GameArt.token_faces(_id, PlayerProfile.skin_of(_id))
		var px: float = 176.0 / TokenFace.BODY_FILL
		draw_texture_rect_region(strip, Rect2(-Vector2(px, px) / 2.0, Vector2(px, px)),
			TokenFace.region(strip.get_size(), TokenFace.LAUNCH if ready_now else TokenFace.NORMAL), Color.WHITE if ready_now else Color(0.5, 0.52, 0.62))
		draw_set_transform(Vector2.ZERO)
		var font: Font = UiKit.font()
		if waiting:
			draw_style_box(UiKit.box(UiKit.ACCENT, 20, Color.WHITE, 4), Rect2(-12, 240, size.x + 24, 54))
			draw_string(font, Vector2(-12, 277), "TAP TO UNLEASH!", HORIZONTAL_ALIGNMENT_CENTER, size.x + 24, 27, Color("1a1206"))
			return
		var text: String = "TAP TO PUT BACK" if loaded else CharacterRoster.display_name(_id)
		draw_string_outline(font, Vector2(-20, 276), text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 40, 27, 9, Color.BLACK)
		draw_string(font, Vector2(-20, 276), text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 40, 27, col if loaded else UiKit.TEXT)
		if not ready_now:
			draw_string_outline(font, Vector2(-20, 304), "%d%% charged" % roundi(_shown * 100.0), HORIZONTAL_ALIGNMENT_CENTER, size.x + 40, 21, 7, Color.BLACK)
			draw_string(font, Vector2(-20, 304), "%d%% charged" % roundi(_shown * 100.0), HORIZONTAL_ALIGNMENT_CENTER, size.x + 40, 21, UiKit.TEXT_DIM)

	## Rays, shockwaves and an arrow that keep calling until it is tapped.
	func _draw_call(at: Vector2, col: Color, still: bool) -> void:
		for i: int in RAYS:
			var a: float = TAU * i / RAYS + (0.0 if still else _t * 0.5)
			var far: float = 178.0 if i % 2 == 0 else 158.0
			draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.12) * far, at + Vector2.from_angle(a + 0.12) * far]),
				PackedColorArray([Color(col, 0.75), Color(col, 0.0), Color(col, 0.0)]))
		if not still:
			var wave: float = fmod(_t * 0.8, 1.0)
			draw_arc(at, 116.0 + 60.0 * wave, 0.0, TAU, 64, Color(col, 0.7 * (1.0 - wave)), 7.0, true)
			if _nudge > 0.0:
				draw_arc(at, 116.0 + 260.0 * (1.0 - _nudge), 0.0, TAU, 72, Color(col.lightened(0.4), _nudge), 16.0 * _nudge + 1.0, true)
		var tip: Vector2 = at - Vector2(0, 134.0 + (6.0 if still else 16.0 * absf(sin(_t * 4.5))))
		for edge: Array in [[7.0, Color.BLACK], [0.0, UiKit.ACCENT]]:
			var o: float = edge[0]
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, o * 1.4), tip + Vector2(-34 - o * 1.6, -36 - o * 0.7), tip + Vector2(34 + o * 1.6, -36 - o * 0.7)]), edge[1])


## The little pictures on the intro's three cards.
class HowTo extends Control:
	var _step: int
	var _ids: Array[String]
	var _hero: String
	var _t: float = 0.0

	func _init(step: int, ids: Array[String], hero: String) -> void:
		_step = step
		_ids = ids
		_hero = hero
		custom_minimum_size = Vector2(386, 190)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(delta: float) -> void:
		_t = fmod(_t + delta, 2.4)
		queue_redraw()

	func _token(id: String, at: Vector2, face: int, across: float = 72.0, alpha: float = 1.0, turn: float = 0.0) -> void:
		var strip: Texture2D = GameArt.token_faces(id, PlayerProfile.skin_of(id) if id == _hero else "")
		var cell := Vector2(across, across) / TokenFace.BODY_FILL
		draw_set_transform(at, turn)
		draw_texture_rect_region(strip, Rect2(-cell / 2.0, cell), TokenFace.region(strip.get_size(), face), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var k: float = clampf((_t - 0.4) / 0.9, 0.0, 1.0)
		match _step:
			0:  # a shot off the side
				var path: Array[Vector2] = [Vector2(40, 140), Vector2(190, 22), Vector2(330, 132)]
				draw_line(Vector2(60, 6), Vector2(340, 6), Color(UiKit.ACCENT_2, 0.8), 6.0)
				for i: int in 15:
					var j: float = i / 14.0
					draw_circle(path[0].lerp(path[1], j * 2.0) if j < 0.5 else path[1].lerp(path[2], j * 2.0 - 1.0), 5.0, Color(1, 1, 1, 0.75))
				var at: Vector2 = path[0].lerp(path[1], k * 2.0) if k < 0.5 else path[1].lerp(path[2], k * 2.0 - 1.0)
				_token(_ids[0], at, TokenFace.LAUNCH, 76.0, 1.0, k * 6.0)
			1:  # two in the wall, a third arrives, and one tumbles
				var hit: bool = _t > 1.2
				var gone: float = clampf((_t - 1.2) / 0.35, 0.0, 1.0)
				for at: Vector2 in [Vector2(250, 58), Vector2(250, 132)]:
					_token(_ids[3], at, TokenFace.KO if hit else TokenFace.NORMAL, 74.0 * (1.0 + 0.35 * gone), 1.0 - gone)
				if not hit:
					_token(_ids[3], Vector2(60, 95).lerp(Vector2(186, 95), clampf(_t / 1.2, 0.0, 1.0)), TokenFace.LAUNCH, 74.0)
				else:
					draw_arc(Vector2(230, 95), 30.0 + 90.0 * gone, 0.0, TAU, 40, Color(TumbleCatalog.GLOW[3], 1.0 - gone), 9.0, true)
				_token(_ids[1], Vector2(314, 95), TokenFace.HURT if hit else TokenFace.HIT, 74.0)
			2:  # your fighter goes straight through
				var x: float = lerpf(20.0, 400.0, k)
				for i: int in 3:
					var at := Vector2(170.0 + i * 78.0, 95.0)
					if x < at.x - 40.0:
						_token(_ids[[2, 4, 1][i]], at, TokenFace.LOW, 74.0)
					elif x < at.x + 90.0:
						draw_arc(at, 30.0 + (x - at.x + 40.0) * 0.5, 0.0, TAU, 40, Color(1, 0.9, 0.6, 1.0 - (x - at.x + 40.0) / 130.0), 8.0, true)
				draw_line(Vector2(0, 95), Vector2(x, 95), Color(CharacterRoster.accent(_hero), 0.4), 50.0)
				if k < 1.0:
					_token(_hero, Vector2(x, 95), TokenFace.LAUNCH, 104.0, 1.0, k * 9.0)
