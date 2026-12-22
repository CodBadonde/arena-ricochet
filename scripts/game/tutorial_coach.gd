class_name TutorialCoach
extends CanvasLayer
## First-launch tutorial overlay (D-038). Shows the current lesson on a card,
## points at what to do (a ghost finger for aiming, rings on the dummy and the
## ability button), listens to the match for the event that finishes each step
## (TutorialSteps) and sets up the next one. Skippable at any time.

const CARD_W: float = 1000.0
const ROBOT: float = 270.0
## Pause between a finished step and the next card, so "NICE!" can land.
const STEP_GAP: float = 1.1

var game: Match

var _steps: TutorialSteps
var _root: Control
var _card: PanelContainer
var _robot: TextureRect
var _cheer: float = 0.0  # 1 -> 0 hop after a finished step
var _count_label: Label
var _title_label: Label
var _text_label: Label
var _pips: HBoxContainer
var _guide: Control
var _skip: Button
var _waiting: float = 0.0
var _time: float = 0.0
var _complete_shown: bool = false
var _card_low: bool = false


func _ready() -> void:
	layer = 6
	_steps = TutorialSteps.new(game.world.tuning.abilities_enabled)
	_root = UiKit.full_rect(Control.new())
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)

	_guide = UiKit.full_rect(Control.new())
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.draw.connect(_draw_guide)
	_root.add_child(_guide)

	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", UiKit.panel_box(UiKit.PANEL, 0.9))
	UiKit.place(_card, Vector2(0.5, 0.0), Vector2(-CARD_W / 2.0 + 100.0, 34), Vector2(CARD_W, 0))
	_root.add_child(_card)
	# Conor's robot coach (D-040) leans over the card's left edge
	_robot = GameArt.rect(GameArt.ui("coach"), Vector2(ROBOT, ROBOT))
	UiKit.place(_robot, Vector2(0.5, 0.0), Vector2(-CARD_W / 2.0 + 100.0 - ROBOT * 1.02, 14), Vector2(ROBOT, ROBOT))
	_root.add_child(_robot)
	UiKit.animate_in(_robot, 0.2, Vector2(-120, 0), 0.5)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	_card.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 18)
	col.add_child(top)
	_count_label = UiKit.label("", 24, UiKit.ACCENT_2, 6)
	top.add_child(_count_label)
	_title_label = UiKit.label("", 44, UiKit.ACCENT, 10)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_label)
	_pips = HBoxContainer.new()
	_pips.alignment = BoxContainer.ALIGNMENT_END
	_pips.add_theme_constant_override("separation", 8)
	top.add_child(_pips)
	_text_label = UiKit.label("", 30, UiKit.TEXT, 6)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size.x = CARD_W - 60.0
	col.add_child(_text_label)

	_skip = UiKit.button("SKIP TUTORIAL", _on_skip, 300)
	_skip.custom_minimum_size.y = 76
	_skip.add_theme_font_size_override("font_size", 26)
	UiKit.place(_skip, Vector2(1.0, 1.0), Vector2(-350, -106), Vector2(300, 76))
	_root.add_child(_skip)

	var world: SimWorld = game.world
	world.launched.connect(_on_launched)
	world.wall_hit.connect(_on_wall_hit)
	world.impact.connect(_on_impact)
	world.ability_used.connect(_on_ability_used)
	world.match_over.connect(_on_match_over)
	_show_step()


func _process(delta: float) -> void:
	_time += delta
	_cheer = maxf(0.0, _cheer - delta * 1.4)
	_robot.pivot_offset = Vector2(ROBOT * 0.5, ROBOT)
	_robot.rotation = sin(_time * 1.7) * 0.025 + sin(_cheer * 18.0) * 0.09 * _cheer
	_robot.scale = Vector2.ONE * (1.0 + 0.012 * sin(_time * 2.4) + 0.10 * _cheer)
	_keep_player_alive()
	_keep_card_off_player()
	if game.player != null and game.player.sweeping and not game.paused:
		_feed("sweep", delta)
	if _waiting > 0.0:
		_waiting -= delta
		if _waiting <= 0.0:
			_start_step()
	_guide.queue_redraw()


# --- Steps ------------------------------------------------------------------------

func _feed(event: String, value: float = 0.0) -> void:
	if _waiting > 0.0 or _steps.done() or not game.world.running:
		return
	if _steps.notify(event, value):
		_step_finished(event == "ability")


## `quiet`: no "NICE!" banner (the ability's own name banner is showing).
func _step_finished(quiet: bool = false) -> void:
	if _steps.done():
		return  # the win: the match's own ending takes over
	Sound.play("ui_confirm")
	Haptics.pulse(30, 0.5)
	_cheer = 1.0
	if game._hud and not quiet:
		game._hud.flash_message("NICE!", UiKit.GOOD, 0.35, 0.7)
	var tw: Tween = _card.create_tween()
	tw.tween_property(_card, "modulate:a", 0.0, 0.25)
	_waiting = STEP_GAP * (1.6 if quiet else 1.0)


## Applies what the new step needs to the scenario, then shows its card.
func _start_step() -> void:
	var player: SimBody = game.player
	var dummy: SimBody = _dummy()
	match _steps.current_id():
		"ability":
			player.ability_wait = 0.0
		"win":
			if dummy != null:
				dummy.health = minf(dummy.health, dummy.max_health * TutorialSteps.DUMMY_FINAL_HEALTH)
			game.bots_active = true
	_show_step()


func _show_step() -> void:
	var step: Dictionary = _steps.current()
	if step.is_empty():
		return
	_count_label.text = "TUTORIAL %d/%d" % [_steps.number(), _steps.total()]
	_title_label.text = step["title"]
	_text_label.text = step["text"]
	for c: Node in _pips.get_children():
		c.queue_free()
	for i: int in _steps.total():
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(26, 10)
		pip.color = UiKit.GOOD if i < _steps.number() - 1 else (UiKit.ACCENT if i == _steps.number() - 1 else UiKit.PANEL_LIGHT)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pips.add_child(pip)
	_card.modulate.a = 1.0
	UiKit.animate_in(_card, 0.0, Vector2(0, -40), 0.35)


## The card sits at the top, and moves to the bottom while the player is resting under it.
func _keep_card_off_player() -> void:
	if game.player == null or not game.player.at_rest or _waiting > 0.0:
		return
	var at: Vector2 = _to_screen(game.player.position)
	var top_area := Rect2(_robot.position.x, 0.0, ROBOT + CARD_W + 60.0, ROBOT + 40.0)
	var low: bool = top_area.has_point(at)
	if low == _card_low:
		return
	_card_low = low
	var y: float = _root.size.y - ROBOT - 10.0 if low else 34.0
	_card.position.y = y
	_robot.position.y = y - 20.0


## The tutorial can't be lost: the player is topped up if the dummy gets the upper hand.
func _keep_player_alive() -> void:
	var p: SimBody = game.player
	if p == null or not p.alive or game.world.finished:
		return
	if p.health < p.max_health * TutorialSteps.PLAYER_FLOOR:
		p.health = p.max_health * TutorialSteps.PLAYER_REFILL
		if game._hud:
			game._hud.flash_message("HEALTH TOP-UP", UiKit.GOOD, 0.3, 0.45)


func _dummy() -> SimBody:
	for b: SimBody in game.world.bodies:
		if b != game.player:
			return b
	return null


# --- Match events -----------------------------------------------------------------

func _on_launched(body: SimBody) -> void:
	if body == game.player:
		_feed("launch")


func _on_wall_hit(body: SimBody, _point: Vector2, _normal: Vector2, speed: float, _bumper: bool) -> void:
	if body == game.player:
		_feed("wall", speed)


func _on_impact(a: SimBody, b: SimBody, _point: Vector2, _speed: float, dmg_a: float, dmg_b: float) -> void:
	if a == game.player:
		_feed("damage", dmg_b)
	elif b == game.player:
		_feed("damage", dmg_a)


func _on_ability_used(body: SimBody) -> void:
	if body == game.player:
		_feed("ability")


func _on_match_over(winner: SimBody) -> void:
	_waiting = 0.0
	if winner == game.player:
		_steps.notify("won")
	_card.hide()
	_robot.hide()
	_skip.hide()


# --- Pointers ---------------------------------------------------------------------

func _to_screen(world_pos: Vector2) -> Vector2:
	return game.get_viewport().get_canvas_transform() * world_pos


func _draw_guide() -> void:
	if _waiting > 0.0 or _complete_shown or game.world.finished or game.countdown_active():
		return
	var player: SimBody = game.player
	var dummy: SimBody = _dummy()
	if player == null or not player.alive:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
	match _steps.current_id():
		"aim", "bounce":
			if player.at_rest and not game._aim.active:
				var target: Vector2 = _bounce_target(player)
				if _steps.current_id() == "aim" and dummy != null:
					target = dummy.position
				_draw_finger(player, target)
		"hit", "win":
			if dummy != null and dummy.alive:
				var at: Vector2 = _to_screen(dummy.position)
				var r: float = dummy.radius * game.get_viewport().get_canvas_transform().get_scale().x
				_guide.draw_arc(at, r + 18.0 + 10.0 * pulse, 0.0, TAU, 48, Color(UiKit.DANGER, 0.9), 6.0, true)
				_draw_label(at + Vector2(0, -r - 70.0), "TARGET", UiKit.DANGER)
		"sweep":
			_draw_button_hint(game._hud.sweep_button_rect(), "HOLD!", pulse)
			if player.at_rest and not game._aim.active:
				_draw_finger(player, Vector2(game.layout.bounds.end.x, player.position.y))
		"ability":
			_draw_button_hint(game._hud.ability_button_rect(), "TAP!", pulse)


func _draw_button_hint(rect: Rect2, text: String, pulse: float) -> void:
	var c: Vector2 = rect.get_center()
	var rr: float = maxf(rect.size.x, rect.size.y) * 0.5
	_guide.draw_arc(c, rr + 10.0 + 14.0 * pulse, 0.0, TAU, 48, Color(UiKit.ACCENT, 0.95), 8.0, true)
	_draw_label(c + Vector2(rr + 40.0, -rr * 0.2), text, UiKit.ACCENT, false)


## The nearer side wall, straight across from the player (a long, easy-to-see bounce).
func _bounce_target(player: SimBody) -> Vector2:
	var r: Rect2 = game.layout.bounds
	var p: Vector2 = player.position
	return Vector2(r.position.x if p.x - r.position.x < r.end.x - p.x else r.end.x, p.y)


## A ghost finger that touches beside the player and pulls back, away from
## `target`, on a loop; a dashed arrow shows where that launch would go.
func _draw_finger(player: SimBody, target: Vector2) -> void:
	var at: Vector2 = _to_screen(player.position)
	var dir: Vector2 = (_to_screen(target) - at).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var cycle: float = fmod(_time, 1.8) / 1.8
	var pull: float = clampf(cycle / 0.7, 0.0, 1.0)
	pull = 1.0 - pow(1.0 - pull, 2.0)
	# Touch point: off toward the middle of the screen, clear of the corner buttons
	var start: Vector2 = at + (_guide.size / 2.0 - at).normalized() * 230.0
	var finger: Vector2 = start - dir * 190.0 * pull
	var alpha: float = 1.0 if cycle < 0.8 else 1.0 - (cycle - 0.8) / 0.2
	_guide.draw_line(start, finger, Color(1, 1, 1, 0.5 * alpha), 6.0, true)
	_guide.draw_circle(start, 16.0, Color(1, 1, 1, 0.35 * alpha))
	_guide.draw_circle(finger, 34.0, Color(1, 1, 1, 0.75 * alpha))
	_guide.draw_arc(finger, 34.0, 0.0, TAU, 32, Color(UiKit.ACCENT, alpha), 4.0, true)
	# Launch direction: dashes from the player toward the target
	var length: float = 140.0 + 160.0 * pull
	var col := Color(UiKit.ACCENT, 0.85 * alpha)
	var d: float = player.radius * 1.4
	while d < length:
		_guide.draw_line(at + dir * d, at + dir * minf(d + 22.0, length), col, 7.0, true)
		d += 38.0
	var tip: Vector2 = at + dir * (length + 22.0)
	var side: Vector2 = dir.orthogonal() * 18.0
	_guide.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 30.0 + side, tip - dir * 30.0 - side]), col)
	_draw_label(finger + Vector2(0, 70.0), "PULL BACK", Color(1, 1, 1, alpha))


func _draw_label(pos: Vector2, text: String, color: Color, centred: bool = true) -> void:
	var font: Font = UiKit.font()
	var size: int = 32
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p: Vector2 = pos - Vector2(w / 2.0 if centred else 0.0, 0)
	_guide.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(0, 0, 0, color.a * 0.8))
	_guide.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# --- Ending -----------------------------------------------------------------------

func _on_skip() -> void:
	game.exit_requested.emit("menu")


## Called by the match once the win has played out (instead of the results screen).
func show_complete() -> void:
	if _complete_shown:
		return
	_complete_shown = true
	Sound.play("victory")
	_root.add_child(UiKit.dim_layer(0.6))
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	_root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title := UiKit.label("TUTORIAL COMPLETE!", 66, UiKit.ACCENT, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := UiKit.label("Real matches have up to 8 fighters, two modes and 36 characters to unlock.\nYou can replay this tutorial any time from Settings.", 30, UiKit.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	row.add_child(UiKit.button("MAIN MENU", func() -> void: game.exit_requested.emit("menu"), 380))
	row.add_child(UiKit.primary_button("PLAY A MATCH", func() -> void: game.exit_requested.emit("setup"), 460))
	UiKit.animate_in(panel, 0.0, Vector2(0, 60), 0.4)
