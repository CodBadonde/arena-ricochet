class_name Match
extends Node2D
## Runs one local free-for-all match: owns the SimWorld, feeds it player and bot
## launch commands, and turns its signals into visuals. In attract mode (the main
## menu background) only bots play and the match restarts by itself.

signal exit_requested(target: String)  # "menu", "select", "rematch"
signal settings_requested

const COUNTDOWN_TIME: float = 3.2

var attract: bool = false

var layout: ArenaLayout
var world: SimWorld
var player: SimBody
var bots: Array[BotBrain] = []
var views: Dictionary = {}  # body id -> TokenView
var paused: bool = false

var _content: Node2D
var _tokens: Node2D
var _camera: Camera2D
var _fx: FxLayer
var _paint_view: PaintView
var _aim: AimView
var _joystick: JoystickView
var _joystick_layer: CanvasLayer
var _hud: MatchHud
var _hitstop: float = 0.0
var _slowmo: float = 0.0
var _trauma: float = 0.0
var _countdown: float = 0.0
var _aim_touch: int = -1
var _end_timer: float = -1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_camera = Camera2D.new()
	add_child(_camera)
	_build()


func _build() -> void:
	layout = ArenaLayout.by_id("random" if attract else GameSettings.arena_id)
	world = SimWorld.new(layout, GameSettings.tuning)
	_camera.position = layout.size / 2.0
	_camera.make_current()

	_content = Node2D.new()
	add_child(_content)
	var bg := Sprite2D.new()
	bg.texture = load(layout.background_path)
	bg.centered = false
	bg.scale = layout.size / bg.texture.get_size()
	_content.add_child(bg)

	_paint_view = PaintView.new()
	_content.add_child(_paint_view)
	_tokens = Node2D.new()
	_content.add_child(_tokens)
	_aim = AimView.new()
	_aim.world = world
	_content.add_child(_aim)
	_fx = FxLayer.new()
	_content.add_child(_fx)

	# Spawn order is shuffled so positions vary between matches
	var spawn_order: Array = range(layout.spawns.size())
	spawn_order.shuffle()
	var pool: Array[String] = CharacterRoster.ids()
	pool.shuffle()
	var next_spawn: int = 0
	if not attract:
		pool.erase(GameSettings.player_character)
		player = world.add_body(GameSettings.player_character, false, "YOU", spawn_order[next_spawn])
		next_spawn += 1
	var opponents: int = 6 if attract else clampi(GameSettings.opponent_count, 1, 7)
	for i: int in opponents:
		var cid: String = pool[i % pool.size()]
		var b: SimBody = world.add_body(cid, true, CharacterRoster.display_name(cid), spawn_order[next_spawn])
		next_spawn += 1
		bots.append(BotBrain.new(world, b.id, _rng.randi()))

	if not attract and GameSettings.paint_mode != GameSettings.PAINT_OFF:
		world.enable_paint()
		if GameSettings.paint_mode == GameSettings.PAINT_CAPTURE:
			world.time_limit = GameSettings.tuning.capture_time
		var paint_colors: Dictionary = {}
		for b: SimBody in world.bodies:
			paint_colors[b.id] = CharacterRoster.accent(b.character_id)
		_paint_view.setup(world.paint, paint_colors)

	for b: SimBody in world.bodies:
		var v := TokenView.new()
		_tokens.add_child(v)
		v.setup(b, b == player)
		v.show_ready = not attract
		views[b.id] = v

	world.launched.connect(_on_launched)
	world.impact.connect(_on_impact)
	world.wall_hit.connect(_on_wall_hit)
	world.eliminated.connect(_on_eliminated)
	world.match_over.connect(_on_match_over)

	if attract:
		world.running = true
	else:
		_aim.body = player
		_aim.accent = CharacterRoster.accent(player.character_id)
		_joystick_layer = CanvasLayer.new()
		_joystick_layer.layer = 4
		add_child(_joystick_layer)
		_joystick = JoystickView.new()
		_joystick.accent = _aim.accent
		_joystick_layer.add_child(_joystick)
		_countdown = COUNTDOWN_TIME
		_hud = MatchHud.new()
		_hud.game = self
		add_child(_hud)


func _teardown() -> void:
	for child: Node in [_content, _hud, _joystick_layer]:
		if child != null:
			child.queue_free()
	_hud = null
	_joystick_layer = null
	_joystick = null
	views.clear()
	bots.clear()
	player = null
	_end_timer = -1.0
	_hitstop = 0.0
	_slowmo = 0.0
	paused = false
	_aim_touch = -1


func restart() -> void:
	_teardown()
	_build()


# --- Loop -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if paused or world == null:
		return
	for v: TokenView in views.values():
		v.prev_position = v.body.position
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	var dt: float = delta
	if _slowmo > 0.0:
		_slowmo -= delta
		dt *= 0.3
	if _countdown > 0.0:
		_countdown -= delta
		if _countdown <= 0.0:
			world.running = true
			if _hud:
				_hud.flash_message("GO!", UiKit.ACCENT)
		elif _hud:
			_hud.set_countdown(ceili(_countdown - 0.2))
	for bot: BotBrain in bots:
		bot.update(dt)
	world.step(dt)
	if _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			if attract:
				restart()
			elif _hud:
				_hud.show_results()


func _process(delta: float) -> void:
	_fit_camera()
	_trauma = maxf(0.0, _trauma - delta * 1.8)
	var shake: float = _trauma * _trauma * 30.0 * GameSettings.tuning.screen_shake
	_camera.offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * shake


## Full screen: zoom so the arena covers the whole screen on any aspect ratio.
## On phones wider than 16:9 a thin strip of the top and bottom wall art is cut off.
func _fit_camera() -> void:
	var visible: Vector2 = get_viewport_rect().size
	var z: float = maxf(visible.x / layout.size.x, visible.y / layout.size.y) * 1.02
	_camera.zoom = Vector2(z, z)


func handle_back() -> void:
	if _hud:
		_hud.handle_back()


func countdown_active() -> bool:
	return _countdown > 0.0


# --- Player input -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if attract or paused or player == null or not player.alive or world.finished:
		return
	# Touch anywhere: a joystick appears under the finger. Pull back from its
	# centre to aim (launch goes the opposite way) and set power; release to fire.
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _aim_touch == -1:
			_aim_touch = touch.index
			_aim.active = true
			_joystick.show_at(touch.position)
			_update_aim()
		elif not touch.pressed and touch.index == _aim_touch:
			_joystick.move_to(touch.position)
			_update_aim()
			_release_aim()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _aim_touch:
			_joystick.move_to(drag.position)
			_update_aim()
			get_viewport().set_input_as_handled()


func _update_aim() -> void:
	var t: SimTuning = world.tuning
	var pull: Vector2 = _joystick.centre - _joystick.finger
	var length: float = pull.length()
	_aim.cancelled = length < t.drag_dead_zone
	_aim.power = clampf((length - t.drag_dead_zone) / maxf(1.0, t.max_drag_distance - t.drag_dead_zone), 0.0, 1.0)
	_aim.dir = pull.normalized() if length > 0.001 else Vector2.ZERO
	_aim.can_fire = world.can_launch(player)
	_joystick.radius = t.max_drag_distance
	_joystick.dead_zone = t.drag_dead_zone
	_joystick.power = _aim.power
	_joystick.cancelled = _aim.cancelled
	_joystick.can_fire = _aim.can_fire
	var v: TokenView = views[player.id]
	v.set_aim(_aim.dir, _aim.power if (_aim.can_fire and not _aim.cancelled) else 0.0)


func _release_aim() -> void:
	if not _aim.cancelled and _aim.can_fire:
		world.launch(player.id, _aim.dir, _aim.power)
	_cancel_aim()


func _cancel_aim() -> void:
	_aim_touch = -1
	_aim.active = false
	if _joystick != null:
		_joystick.hide_stick()
	if player != null and views.has(player.id):
		(views[player.id] as TokenView).set_aim(Vector2.ZERO, 0.0)


func set_paused(value: bool) -> void:
	paused = value
	if paused:
		_cancel_aim()


# --- Simulation events → presentation --------------------------------------------

func _on_launched(body: SimBody) -> void:
	(views[body.id] as TokenView).on_launched()
	if body == player:
		_trauma = maxf(_trauma, 0.15)
		if _hud:
			_hud.on_player_launched()


func _on_impact(a: SimBody, b: SimBody, point: Vector2, speed: float, dmg_a: float, dmg_b: float) -> void:
	var t: SimTuning = world.tuning
	var strength: float = speed / maxf(1.0, t.max_launch_speed)
	var n: Vector2 = (b.position - a.position).normalized()
	(views[a.id] as TokenView).on_impact(-n, strength, dmg_a > 0.5)
	(views[b.id] as TokenView).on_impact(n, strength, dmg_b > 0.5)
	if speed > 150.0:
		_fx.sparks(point, CharacterRoster.accent(a.character_id), CharacterRoster.accent(b.character_id), strength)
	_damage_popup(a, dmg_a)
	_damage_popup(b, dmg_b)
	var total: float = dmg_a + dmg_b
	if total > 0.5:
		_hitstop = maxf(_hitstop, minf(t.hit_stop * total / 10.0, 0.14))
		var involves_player: bool = a == player or b == player
		_trauma = minf(1.0, _trauma + strength * (0.7 if involves_player else 0.35))


func _damage_popup(body: SimBody, amount: float) -> void:
	if amount < 0.5:
		return
	var col: Color = UiKit.DANGER if body == player else Color(1, 1, 1)
	_fx.damage_number(body.position + Vector2(0, -body.radius - 40.0), amount, col)


func _on_wall_hit(body: SimBody, point: Vector2, _normal: Vector2, speed: float, bumper: bool) -> void:
	var strength: float = speed / maxf(1.0, world.tuning.max_launch_speed)
	_fx.dust(point, strength)
	if bumper and speed > 200.0:
		for hub: Dictionary in layout.circles:
			if hub["bumper"] and point.distance_to(hub["c"]) < float(hub["r"]) + 20.0:
				_fx.ring(hub["c"], UiKit.ACCENT_2, float(hub["r"]), float(hub["r"]) + 60.0, 0.35, 10.0)
		_trauma = minf(1.0, _trauma + 0.1)
	(views[body.id] as TokenView).on_impact(_normal, strength * 0.6, false)


func _on_eliminated(body: SimBody, by: SimBody) -> void:
	(views[body.id] as TokenView).on_eliminated()
	_fx.elimination(body.position, CharacterRoster.accent(body.character_id))
	_slowmo = 0.45
	_trauma = minf(1.0, _trauma + 0.6)
	if _hud:
		_hud.on_eliminated(body, by)
	if body == player:
		_cancel_aim()


func _on_match_over(_winner: SimBody) -> void:
	if _hud and world.time_limit > 0.0 and world.time_left() <= 0.0:
		_hud.flash_message("TIME!", UiKit.ACCENT, 0.8)
	_end_timer = 1.6 if not attract else 3.0
