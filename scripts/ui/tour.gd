class_name Tour
extends CanvasLayer
## The guided tour of the menus after the first battle (D-082). It dims the
## screen, lights up one thing at a time and lets the robot coach explain it.
## The player really taps the real buttons: only the lit one can be pressed.
## The words and the order are in TourSteps.
##
## The bubble always sits beside the lit thing, never over something to tap.
## Rewards, questions and other popups come first; the tour waits underneath.

const LAYER: int = 12  # over every screen, under RewardReveal (15)
const CARD_W: float = 700.0
const ROBOT: float = 230.0
const EDGE: float = 24.0  # kept free along the sides of the screen
const HOLE_PAD: float = 12.0
## Room for the arrow between the bubble and what it points at.
const ARROW_ROOM: float = 96.0
## Quiet time before a step shows, so entrances and waiting rewards go first.
const SETTLE: float = 0.4
const SETTLE_FIRST: float = 1.4
## A target that hasn't turned up after this long isn't coming: skip the step.
const GIVE_UP: float = 2.0
## Taps right after a bubble appears were meant for something else.
const GUARD: float = 0.25

const DIM_SHADER: String = """
shader_type canvas_item;
uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec4 hole = vec4(0.0);  // centre, half size
uniform float radius = 28.0;
uniform float dark = 0.78;
void fragment() {
	vec2 q = abs(UV * view - hole.xy) - hole.zw + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	float lit = hole.z > 0.5 ? 1.0 - smoothstep(-1.0, 1.5, d) : 0.0;
	float near = hole.z > 0.5 ? exp(-max(d, 0.0) / 90.0) * 0.16 : 0.0;
	COLOR = vec4(vec3(0.02, 0.03, 0.07) + vec3(1.0, 0.72, 0.2) * near * 0.5, (dark - near) * (1.0 - lit));
}
"""

## Off in the automatic screenshot tours, which have their own route.
static var enabled: bool = true
static var _running: Tour

var main: Node  # Main
## Watched again from Settings: nothing is saved.
var replay: bool = false

var _index: int = 0
var _step: Dictionary = {}
var _shown: bool = false
var _quiet: float = 0.0
var _missing: float = 0.0
var _open_for: float = 0.0
var _t: float = 0.0
var _first: bool = true
var _waiting_popup: bool = false  # the POPUP step's button was pressed
var _root: Control
var _blocker: Blocker
var _dim: ColorRect
var _mat: ShaderMaterial
var _marks: Control
var _bubble: Control
var _card: PanelContainer
var _robot: TextureRect
var _chapter: Label
var _title: Label
var _text: Label
var _next: Button
var _skip: Button
var _pips: HBoxContainer
var _target: Control
var _hole := Rect2()
var _side: Vector2 = Vector2.ZERO  # from the bubble towards the target
var _in: float = 0.0


## The player has fought a battle and hasn't finished the tour.
static func due() -> bool:
	return enabled and not PlayerProfile.data.tour_done and int(PlayerProfile.data.counters.get("matches", 0)) > 0


static func is_running() -> bool:
	return is_instance_valid(_running) and not _running.is_queued_for_deletion()


func _init(p_main: Node = null, p_replay: bool = false) -> void:
	main = p_main
	replay = p_replay


func _enter_tree() -> void:
	_running = self


func _exit_tree() -> void:
	if _running == self:
		_running = null


func _ready() -> void:
	layer = LAYER
	_root = UiKit.full_rect(Control.new())
	_root.theme = UiKit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_blocker = Blocker.new()
	UiKit.full_rect(_blocker)
	_root.add_child(_blocker)
	_dim = ColorRect.new()
	UiKit.full_rect(_dim)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = DIM_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_dim.material = _mat
	_root.add_child(_dim)
	_marks = UiKit.full_rect(Control.new())
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	_root.add_child(_marks)
	_build_bubble()
	_hide_step()
	_index = TourSteps.first_of(0 if replay else PlayerProfile.data.tour)
	_load_step()


func _build_bubble() -> void:
	_bubble = Control.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bubble)
	_card = PanelContainer.new()
	var skin: LobbyBox = LobbyBox.make(Color("34436af8"), Color("141b2ef8"), UiKit.ACCENT, Vector2(24, 24), Vector2(34, 22))
	skin.glow = Color(UiKit.ACCENT, 0.3)
	skin.glow_size = 18.0
	_card.add_theme_stylebox_override("panel", skin)
	_bubble.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	col.add_child(top)
	_chapter = UiKit.label("", 24, UiKit.ACCENT_2, 6)
	_chapter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_chapter)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 6)
	top.add_child(_pips)
	_title = UiKit.label("", 46, UiKit.ACCENT, 10)
	col.add_child(_title)
	_text = UiKit.label("", 30, UiKit.TEXT, 6)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = CARD_W - 68.0
	col.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	_skip = Button.new()
	_skip.name = "SkipTour"
	_skip.text = "SKIP TOUR"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.custom_minimum_size = Vector2(190, 72)
	_skip.size_flags_vertical = Control.SIZE_SHRINK_END
	_skip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_skip.add_theme_font_size_override("font_size", 24)
	_skip.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	for key: String in ["normal", "hover", "pressed", "hover_pressed"]:
		_skip.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	_skip.pressed.connect(func() -> void:
		if _open_for >= GUARD:
			finish())
	row.add_child(_skip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	_next = UiKit.primary_button("NEXT", _on_next, 280, UiKit.GOOD)
	_next.name = "TourNext"
	_next.custom_minimum_size.y = 88
	_next.add_theme_font_size_override("font_size", 36)
	row.add_child(_next)
	# Conor's robot coach leans over the bubble's left edge
	_robot = GameArt.rect(GameArt.ui("coach"), Vector2(ROBOT, ROBOT))
	_robot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_robot.size = Vector2(ROBOT, ROBOT)
	_bubble.add_child(_robot)


# --- Steps ------------------------------------------------------------------------

func _load_step() -> void:
	if _index >= TourSteps.STEPS.size():
		finish()
		return
	_step = TourSteps.STEPS[_index]
	_missing = 0.0
	_quiet = 0.0
	_waiting_popup = false
	_target = null


## On to the next step. Entering a new chapter saves the one just finished.
func _advance() -> void:
	_hide_step()
	var was: int = _step["chapter"]
	_index += 1
	_first = false
	if not replay and _index < TourSteps.STEPS.size() and int(TourSteps.STEPS[_index]["chapter"]) != was:
		PlayerProfile.save_tour(int(TourSteps.STEPS[_index]["chapter"]))
	_load_step()


## Seen or skipped: it won't come back by itself.
func finish() -> void:
	if is_queued_for_deletion():
		return
	if not replay:
		PlayerProfile.save_tour(TourSteps.CHAPTERS.size())
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	var screen: Node = main.current_screen()
	if screen is Match or screen is OnlineScreen or screen is LoadingScreen:
		queue_free()  # a battle has started; the tour carries on afterwards
		return
	var popup: bool = _popup_open()
	_blocker.visible = not popup
	if popup or main.is_busy():
		_quiet = 0.0
		_hide_step()
		return
	if _waiting_popup:
		_quiet += delta
		if _quiet > SETTLE:
			_advance()
		return
	if _shown:
		_open_for += delta
		if not _target_ok() and _step["target"] != "":
			_hide_step()  # rebuilt or gone: look for it again
			return
		_place(delta)
		return
	_quiet += delta
	if _quiet < (SETTLE_FIRST if _first else SETTLE):
		return
	if not _condition_met():
		_advance()
		return
	if not _on_right_screen(screen):
		_go_to(_step["screen"])
		return
	if _step["do"] == TourSteps.Do.PAGE:
		_open_page()
		return
	if _step["target"] != "":
		_target = _find(screen, _step["target"])
		if _target == null:
			_missing += delta
			if _step["screen"] == "" and not screen is MainMenu:
				_go_to("home")  # this screen has no tab bar
			elif _missing > GIVE_UP:
				_advance()
			return
	_show_step()


func _popup_open() -> bool:
	return main.settings_open() or get_tree().get_nodes_in_group("popup").any(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _condition_met() -> bool:
	match _step.get("if", ""):
		"drop":
			return PlayerProfile.data.drops_pending > 0
		"ask":
			return not replay and Reminders.should_ask()
	return true


func _on_right_screen(screen: Node) -> bool:
	return _step["screen"] == "" or main.screen_id() == _step["screen"]


## Only when the player isn't where the step plays (carrying on after a restart).
func _go_to(id: String) -> void:
	_quiet = 0.0
	match id:
		"gifts":
			main.show_gifts()
		"season":
			main.show_season()
		_:
			main.go_tab(id)


func _open_page() -> void:
	_quiet = 0.0
	var page: Control = ReminderAsk.new() if _step["page"] == "ask" else UnlockGuide.new()
	page.connect("closed", _advance)
	add_child(page)


func _find(screen: Node, target: String) -> Control:
	for n: Node in screen.find_children(target, "Control", true, false):
		if not n.is_queued_for_deletion() and (n as Control).is_visible_in_tree():
			return n as Control
	return null


func _target_ok() -> bool:
	return is_instance_valid(_target) and not _target.is_queued_for_deletion() and _target.is_inside_tree() and _target.is_visible_in_tree()


func _show_step() -> void:
	_shown = true
	_open_for = 0.0
	_in = 0.0
	_side = Vector2.INF
	var chapter: int = _step["chapter"]
	_chapter.text = TourSteps.CHAPTERS[chapter]
	_title.text = _step["title"]
	_title.add_theme_font_size_override("font_size", UiKit.fit_size(_step["title"], 46, CARD_W - 68.0))
	_text.text = _step["text"]
	_next.visible = TourSteps.has_button(_step)
	_next.text = _step.get("next", "NEXT")
	for c: Node in _pips.get_children():
		c.queue_free()
	for i: int in TourSteps.CHAPTERS.size():
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(24, 9)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = UiKit.GOOD if i < chapter else (UiKit.ACCENT if i == chapter else Color(1, 1, 1, 0.18))
		_pips.add_child(pip)
	for c: CanvasItem in [_dim, _marks, _bubble]:
		c.show()
	_blocker.tap_through = TourSteps.taps_target(_step)
	if _step["do"] == TourSteps.Do.CLAIM:
		var gifts: Node = main.current_screen()
		if not gifts.is_connected("claimed", _on_claimed):
			gifts.connect("claimed", _on_claimed, CONNECT_ONE_SHOT)
	elif _blocker.tap_through and _target is BaseButton:
		(_target as BaseButton).pressed.connect(_on_target_pressed.bind(_index), CONNECT_ONE_SHOT)
	Sound.play("ui_select", 0.6)
	_place(0.0)


func _hide_step() -> void:
	_shown = false
	_blocker.hole = Rect2()
	_blocker.tap_through = false
	for c: CanvasItem in [_dim, _marks, _bubble]:
		c.hide()


func _on_next() -> void:
	if _shown and _open_for >= GUARD:
		_advance()


func _on_target_pressed(index: int) -> void:
	if index != _index or not _shown:
		return
	if _step["do"] == TourSteps.Do.POPUP:
		_hide_step()
		_quiet = -2.5  # the chest wobbles before it opens
		_waiting_popup = true
	else:
		_advance()


## The gift screen has handed the gift over and its reward page is closed.
func _on_claimed() -> void:
	if _step.get("do", -1) == TourSteps.Do.CLAIM:
		_advance()


# --- Placing ----------------------------------------------------------------------

## Follows the target every frame: screens slide in and lists can move.
func _place(delta: float) -> void:
	var view: Vector2 = _root.size
	_in = move_toward(_in, 1.0, delta * 4.0)
	_hole = Rect2()
	if _step["target"] != "":
		_hole = _target.get_global_rect().grow(HOLE_PAD).intersection(Rect2(Vector2.ZERO, view).grow(-6.0))
	_blocker.hole = _hole
	_mat.set_shader_parameter("view", view)
	_mat.set_shader_parameter("dark", 0.78 * _in)
	_mat.set_shader_parameter("hole", Vector4(_hole.get_center().x, _hole.get_center().y, _hole.size.x / 2.0, _hole.size.y / 2.0))
	_mat.set_shader_parameter("radius", minf(28.0, minf(_hole.size.x, _hole.size.y) / 2.0))

	_card.position = Vector2(ROBOT * 0.8, 0)
	_card.size = Vector2(CARD_W, 0)
	var whole := Vector2(ROBOT * 0.8 + CARD_W, maxf(_card.size.y, ROBOT))
	_bubble.size = whole
	_robot.position = Vector2(0, whole.y - ROBOT + 6.0)
	var spot: Array = spot_for(_hole, whole, view, not TourSteps.taps_target(_step))
	_side = spot[1]
	var pop: float = 1.0 if GameSettings.reduced_motion else ease_out_back(_in)
	_bubble.pivot_offset = whole / 2.0 + _side * whole / 2.0
	_bubble.scale = Vector2.ONE * lerpf(0.86, 1.0, pop)
	_bubble.modulate.a = minf(1.0, _in * 2.0)
	_bubble.position = spot[0]
	if not GameSettings.reduced_motion:
		_robot.pivot_offset = Vector2(ROBOT * 0.5, ROBOT)
		_robot.rotation = sin(_t * 1.7) * 0.03
		_robot.scale = Vector2.ONE * (1.0 + 0.014 * sin(_t * 2.4))
	_marks.queue_redraw()


static func ease_out_back(x: float) -> float:
	return 1.0 + 2.2 * pow(x - 1.0, 3.0) + 1.2 * pow(x - 1.0, 2.0)


## Where a bubble of `whole` goes for a lit `hole`: [top left corner, direction
## to the target]. Beside it wherever there is room; only something that is just
## being shown (`may_cover`) can end up partly under the bubble.
static func spot_for(hole: Rect2, whole: Vector2, view: Vector2, may_cover: bool) -> Array:
	var most: Vector2 = view - whole - Vector2(EDGE, EDGE)
	if hole.size == Vector2.ZERO:
		return [(view - whole) / 2.0, Vector2.ZERO]
	var c: Vector2 = hole.get_center()
	# Room left above, below, left and right once the bubble and arrow are there
	var spare: Dictionary = {
		Vector2.DOWN: hole.position.y - whole.y - ARROW_ROOM - EDGE,
		Vector2.UP: view.y - hole.end.y - whole.y - ARROW_ROOM - EDGE,
		Vector2.RIGHT: hole.position.x - whole.x - ARROW_ROOM - EDGE,
		Vector2.LEFT: view.x - hole.end.x - whole.x - ARROW_ROOM - EDGE,
	}
	var best: Vector2 = Vector2.ZERO
	for dir: Vector2 in spare:
		if spare[dir] >= 0.0 and (best == Vector2.ZERO or spare[dir] > spare[best]):
			best = dir
	var at: Vector2 = c - whole / 2.0
	match best:
		Vector2.DOWN:
			at.y = hole.position.y - ARROW_ROOM - whole.y
		Vector2.UP:
			at.y = hole.end.y + ARROW_ROOM
		Vector2.RIGHT:
			at.x = hole.position.x - ARROW_ROOM - whole.x
		Vector2.LEFT:
			at.x = hole.end.x + ARROW_ROOM
		_:
			# Too big to sit beside: the corner that hides least of it
			var least: float = INF
			for corner: Vector2 in [Vector2(EDGE, most.y), Vector2(most.x, most.y), Vector2(EDGE, EDGE), Vector2(most.x, EDGE)]:
				var over: Vector2 = Rect2(corner, whole).intersection(hole).size
				if over.x * over.y < least - 1.0:
					least = over.x * over.y
					at = corner
			if not may_cover and least > 0.0:
				push_warning("The tour's bubble covers something to tap")
	return [at.clamp(Vector2(EDGE, EDGE), most), best]


func _draw_marks() -> void:
	if not _shown or _hole.size == Vector2.ZERO:
		return
	var pulse: float = 0.5 if GameSettings.reduced_motion else 0.5 + 0.5 * sin(_t * 5.0)
	var taps: bool = TourSteps.taps_target(_step)
	var rim: StyleBoxFlat = UiKit.box(Color.TRANSPARENT, 28, Color(UiKit.ACCENT, _in), 5)
	rim.draw_center = false
	rim.shadow_color = Color(UiKit.ACCENT, (0.12 + 0.3 * pulse) * _in * (1.0 if taps else 0.5))
	rim.shadow_size = int(10 + 12 * pulse)
	_marks.draw_style_box(rim, _hole.grow(3.0 + (5.0 * pulse if taps else 0.0)))
	if _side == Vector2.ZERO:
		return
	# A gold arrow in the gap, bouncing at the target
	var bubble := Rect2(_bubble.position, _bubble.size)
	var tip: Vector2 = _hole.get_center() - _side * _hole.size / 2.0
	var across := Vector2(absf(_side.y), absf(_side.x))
	var middle: Vector2 = _hole.get_center().clamp(bubble.position + Vector2(60, 60), bubble.end - Vector2(60, 60))
	middle = middle.clamp(_hole.position, _hole.end)
	tip = tip * (Vector2.ONE - across) + middle * across - _side * (16.0 + 12.0 * pulse)
	var s: Vector2 = _side.orthogonal()
	var shape := PackedVector2Array([tip, tip - _side * 36.0 + s * 36.0, tip - _side * 36.0 + s * 15.0,
		tip - _side * 64.0 + s * 15.0, tip - _side * 64.0 - s * 15.0, tip - _side * 36.0 - s * 15.0, tip - _side * 36.0 - s * 36.0])
	var edge: PackedVector2Array = shape.duplicate()
	edge.append(shape[0])
	_marks.draw_polyline(edge, Color("2a1300", _in), 14.0, true)
	_marks.draw_colored_polygon(shape, Color(UiKit.ACCENT.lightened(0.2 * pulse), _in))


## Takes every touch except on the lit thing.
class Blocker extends Control:
	var hole := Rect2()
	var tap_through: bool = false

	func _has_point(point: Vector2) -> bool:
		return not (tap_through and hole.has_point(point))
