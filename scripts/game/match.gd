class_name Match
extends Node2D
## Runs one local free-for-all match: owns the SimWorld, feeds it player and bot
## launch commands, and turns its signals into visuals. In attract mode (the main
## menu background) only bots play and the match restarts by itself.

signal exit_requested(target: String)  # "menu", "select", "rematch"
signal settings_requested

const COUNTDOWN_TIME: float = 3.2
## Each number shows this long before its whole second, so GO lands on time.
const COUNT_EARLY: float = 0.2
## Speed of the floor for a moment after each knockout.
const KO_SLOW: float = 0.3
## Splinters of each arena's breakables.
const BREAK_COLOURS: Dictionary = {
	"stone_ruins": Color(0.62, 0.44, 0.27), "ice_temple": Color(0.65, 0.88, 1.0), "lava_forge": Color(1.0, 0.45, 0.15),
	"desert_temple": Color(0.8, 0.42, 0.25), "sunken_ruins": Color(0.95, 0.75, 0.3), "twin_shrines": Color(0.8, 0.42, 0.25),
}

var attract: bool = false
## Attract only: which mode (GameSettings.PAINT_*) and arena ("" = random) to show,
## and how many bots. Used by the live mode windows on the mode select screen.
var attract_mode: int = GameSettings.PAINT_OFF
var attract_arena: String = ""
var attract_bots: int = 6
## First-launch tutorial (D-038): fixed arena, one practice dummy and a coach
## overlay that walks the player through the basics.
var tutorial: bool = false
## The battle right after the tutorial (D-069): Easy opponents in the arena the
## tutorial used, whatever the match setup says. Counts and pays like any other.
var first_battle: bool = false
## The weekend event (D-097): a Crown Rush match in this weekend's arena,
## whatever the match setup says. Works in attract mode too.
var event: bool = false
## Bots only think while this is on (the tutorial dummy waits for the last step).
var bots_active: bool = true
## Online match (D-037): the phone's copy of the server's match. When set, the
## world is never stepped here; it follows server snapshots and launches go to
## the server instead.
var net: NetMirror

var layout: ArenaLayout
var world: SimWorld
var player: SimBody
var bots: Array[BotBrain] = []
var views: Dictionary = {}  # body id -> TokenView
var paused: bool = false

var _content: Node2D
var _backdrop: Sprite2D
var _art_rect: Rect2  # what the arena picture and its side strips cover
var _slow_watch := SlowWatch.new()
var _last_frame: int = 0  # Time.get_ticks_usec
var _tokens: Node2D
var _camera: Camera2D
var _fx: FxLayer
var _emotes: EmoteBank  # offline only; online the server decides
var _emote_view: EmoteView
var _paint_view: PaintView
var _trap_view: TrapView
var _crown_view: CrownView  # null outside Crown Rush
var _crown_warned: int = -1  # body id last announced as about to win
var _ability_view: AbilityView
var _ability_fx: AbilityFx
var _aim: AimView
var _joystick: JoystickView
var _joystick_layer: CanvasLayer
var _hud: MatchHud
var _coach: TutorialCoach
var _hitstop: float = 0.0
var _slowmo: float = 0.0
var _trauma: float = 0.0
## Directional camera kick (decays quickly) and zoom punch on big impacts.
var _kick: Vector2 = Vector2.ZERO
var _zoom_punch: float = 0.0
var _flash: ColorRect
var _aim_step: int = 0
var _last_count: int = -1
var _countdown: float = 0.0
var _aim_touch: int = -1
## Finger holding a round button, until it lifts.
var _button_touch: int = -1
var _was_settled: bool = true
var _heart: float = 0.0  # seconds to the next heartbeat
var _last_clock: int = 0
var _idle_warned: float = 0.0
var _beacon: StartBeacon
var _end_timer: float = -1.0  # menu backdrop only; real matches end with the finale
var _finale: Finale
var _marks: ImpactMarks
## Body id -> speed and direction of the last hit it took from another fighter.
var _last_knock: Dictionary = {}
var _last_out: SimBody
var _streak: int = 0  # your knockouts in quick succession
var _streak_at: float = -100.0
var _rng := RandomNumberGenerator.new()
## When the player's ability last fired (Time.get_ticks_msec), to drop duplicate taps.
var _last_ability_ms: int = -100000
var _recorded: bool = false  # this match already counted for rewards or Trophies
var _counted: String = ""  # how far this match got in the play counts


func _ready() -> void:
	_rng.randomize()
	exit_requested.connect(func(_target: String) -> void: _record_leaving())
	_camera = Camera2D.new()
	add_child(_camera)
	_build()


func _build() -> void:
	var arena: String = GameSettings.arena_id
	if attract:
		arena = attract_arena if attract_arena != "" else "random"
	elif tutorial or first_battle:
		arena = TutorialSteps.ARENA
	if event:
		arena = EventCatalog.arena(PlayerProfile.data.week)
	if net != null:
		layout = net.layout
		world = net.world
	else:
		layout = ArenaLayout.by_id(arena)
		if (GameSettings.traps_on or first_battle or event) and not tutorial:
			layout.enable_traps()
		world = SimWorld.new(layout, _beginner_tuning() if tutorial or first_battle else GameSettings.tuning)
	_camera.position = Vector2(layout.size.x / 2.0, layout.bounds.get_center().y)
	_camera.make_current()

	_content = Node2D.new()
	add_child(_content)
	# Wide phones (20:9 and up) see a little past the arena art on the left and
	# right. Mirrored copies of the art's outer edge continue it seamlessly there
	# (no seam, no darker duplicate), with a far backdrop behind for tablets.
	var tex: Texture2D = load(layout.background_path)
	var art_scale: Vector2 = layout.size / tex.get_size()
	var backdrop := Sprite2D.new()
	_backdrop = backdrop
	backdrop.texture = tex
	backdrop.position = layout.size / 2.0
	backdrop.scale = art_scale * 1.6
	backdrop.modulate = Color(0.35, 0.35, 0.4)
	_content.add_child(backdrop)
	var strip_w: float = tex.get_width() * 0.3
	for side: int in [-1, 1]:
		var wing := Sprite2D.new()
		wing.texture = tex
		wing.centered = false
		wing.region_enabled = true
		wing.flip_h = true
		var src_x: float = 0.0 if side < 0 else tex.get_width() - strip_w
		wing.region_rect = Rect2(src_x, 0, strip_w, tex.get_height())
		wing.scale = art_scale
		wing.position = Vector2(-strip_w * art_scale.x if side < 0 else layout.size.x, 0)
		_content.add_child(wing)
	_art_rect = Rect2(Vector2.ZERO, layout.size).grow_individual(strip_w * art_scale.x, 0, strip_w * art_scale.x, 0)
	var bg := Sprite2D.new()
	bg.texture = tex
	bg.centered = false
	bg.scale = art_scale
	_content.add_child(bg)

	_paint_view = PaintView.new()
	_content.add_child(_paint_view)
	_trap_view = TrapView.new()
	_trap_view.world = world
	_content.add_child(_trap_view)
	_ability_view = AbilityView.new()
	_ability_view.world = world
	_content.add_child(_ability_view)
	_ability_fx = AbilityFx.new()
	_ability_fx.world = world
	_ability_fx.feedback = not attract
	_ability_fx.punch.connect(_on_ability_punch)
	_content.add_child(_ability_fx)
	_marks = ImpactMarks.new()
	_content.add_child(_marks)
	if event:
		_crown_view = CrownView.new()  # goes in once there is a crown
	_tokens = Node2D.new()
	_content.add_child(_tokens)
	_aim = AimView.new()
	_aim.world = world
	_content.add_child(_aim)
	_fx = FxLayer.new()
	_content.add_child(_fx)
	_ability_fx.fx = _fx
	_emote_view = EmoteView.new()
	_emote_view.layout = layout
	_emote_view.views = views
	_content.add_child(_emote_view)

	if net != null:
		_setup_online_bodies()
	else:
		_setup_local_bodies()
	if not attract:
		var faces: Array[String] = []
		for b: SimBody in world.bodies:
			faces.append("res://assets/emotes/%s.webp" % b.character_id)
		GameArt.warm(faces)

	if _crown_view != null:
		_crown_view.world = world
		_crown_view.views = views
		_content.add_child(_crown_view)
		_content.move_child(_crown_view, _tokens.get_index())
		world.crown.taken.connect(_on_crown_taken)
		world.crown.dropped.connect(func(point: Vector2) -> void: _fx.ring(point, UiKit.ACCENT, 20.0, 150.0, 0.4, 10.0))
	_ability_fx.player = player
	_emote_view.player = player
	var worn: Dictionary = looks()
	for b: SimBody in world.bodies:
		var v := TokenView.new()
		_tokens.add_child(v)
		v.setup(b, b == player, PlayerLook.skin_for(worn.get(b.id, {}), b.character_id))
		v.show_ready = not attract
		views[b.id] = v
		if not b.alive:  # already out when we came back to a running online match
			v.on_eliminated()
	if player != null:
		var mark := OwnMark.new()
		mark.view = views[player.id]
		_content.add_child(mark)
		_content.move_child(mark, _tokens.get_index())

	world.launched.connect(_on_launched)
	world.impact.connect(_on_impact)
	world.wall_hit.connect(_on_wall_hit)
	world.eliminated.connect(_on_eliminated)
	world.match_over.connect(_on_match_over)
	world.ability_used.connect(_on_ability_used)
	world.ability_effect.connect(_on_ability_effect)
	world.trap_used.connect(_on_trap_used)
	_emotes = null
	if net != null:
		net.emoted.connect(_on_emoted)
	elif not attract and not tutorial:
		_emotes = EmoteBank.new(world)
		_emotes.emoted.connect(_on_emoted)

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
		_countdown = COUNTDOWN_TIME if net == null else (0.0 if world.running else net.countdown)
		if _countdown > 1.0 + COUNT_EARLY:
			_beacon = StartBeacon.new()
			_beacon.body = player
			_beacon.accent = _aim.accent
			_beacon.area = layout.size
			_content.add_child(_beacon)
			_beacon.z_index = 6  # over the other fighters' name tags
		_hud = MatchHud.new()
		_hud.game = self
		add_child(_hud)
		_flash = ColorRect.new()
		_flash.color = Color(1, 1, 1, 0)
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.full_rect(_flash)
		_hud.add_child(_flash)
		if tutorial:
			bots_active = false
			_coach = TutorialCoach.new()
			_coach.game = self
			add_child(_coach)
	if _counted == "":
		if net != null and world.running:
			_counted = "start"  # back in a battle that was counted before
		else:
			_count_battle("start")


## The tutorial and first battle play on a copy of the player's tuning with Easy
## bots and abilities on, so the lessons work whatever the settings say.
func _beginner_tuning() -> SimTuning:
	var t: SimTuning = GameSettings.tuning.duplicate(true) as SimTuning
	t.bot_difficulty = 0
	t.abilities_enabled = true
	if tutorial:
		t.idle_limit = 0.0  # reading the lessons is not hiding
	return t


## Online: the server already made the bodies; paint the floor in their colours.
func _setup_online_bodies() -> void:
	player = net.player()
	if world.paint != null:
		var paint_colors: Dictionary = {}
		for b: SimBody in world.bodies:
			paint_colors[b.id] = CharacterRoster.accent(b.character_id)
		_paint_view.setup(world.paint, paint_colors)


## Body id -> avatar, border and title of the people playing (PlayerLook).
func looks() -> Dictionary:
	if net != null:
		return net.looks
	return {player.id: PlayerLook.of(PlayerProfile.data, player.character_id)} if player != null else {}


func _setup_local_bodies() -> void:
	# Spawn order is shuffled so positions vary between matches
	var opponents: int = attract_bots if attract else clampi(GameSettings.opponent_count, 1, 7)
	if first_battle:
		opponents = TutorialSteps.first_opponents(GameSettings.player_character).size()
	elif event:
		opponents = EventCatalog.SEATS - (0 if attract else 1)
	if not tutorial:
		layout.use_starts(opponents if attract else opponents + 1)
	var spawn_order: Array = range(layout.spawns.size())
	spawn_order.shuffle()
	if tutorial:
		spawn_order = [TutorialSteps.PLAYER_SPAWN, TutorialSteps.DUMMY_SPAWN]
	var pool: Array[String] = CharacterRoster.ids()
	pool.shuffle()
	var next_spawn: int = 0
	if not attract:
		pool.erase(GameSettings.player_character)
		player = world.add_body(GameSettings.player_character, false, "YOU", spawn_order[next_spawn])
		next_spawn += 1
	if tutorial:
		opponents = 1
		pool = [TutorialSteps.dummy_for(GameSettings.player_character)]
	if first_battle:
		pool = TutorialSteps.first_opponents(GameSettings.player_character)
	elif not attract and not GameSettings.cast.is_empty():
		pool = GameSettings.cast.duplicate()
	for i: int in opponents:
		var cid: String = pool[i % pool.size()]
		var shown: String = TutorialSteps.DUMMY_NAME if tutorial else CharacterRoster.display_name(cid)
		var b: SimBody = world.add_body(cid, true, shown, spawn_order[next_spawn])
		if first_battle:
			b.max_health *= TutorialSteps.FIRST_BATTLE_HEALTH
			b.health = b.max_health
		next_spawn += 1
		bots.append(BotBrain.new(world, b.id, _rng.randi()))

	if event:
		world.start_crown()
		return
	var mode: int = attract_mode if attract else GameSettings.paint_mode
	if tutorial or first_battle:
		mode = GameSettings.PAINT_OFF
	if mode != GameSettings.PAINT_OFF:
		if mode == GameSettings.PAINT_CAPTURE:
			world.start_capture()
		else:
			world.enable_paint()
		var paint_colors: Dictionary = {}
		for b: SimBody in world.bodies:
			paint_colors[b.id] = CharacterRoster.accent(b.character_id)
		_paint_view.setup(world.paint, paint_colors)


func _teardown() -> void:
	for child: Node in [_content, _hud, _joystick_layer, _coach]:
		if child != null:
			child.queue_free()
	_hud = null
	_coach = null
	bots_active = true
	_flash = null
	_joystick_layer = null
	_joystick = null
	views.clear()
	bots.clear()
	player = null
	_recorded = false
	_end_timer = -1.0
	_finale = null  # freed with _content
	_crown_view = null
	_crown_warned = -1
	_last_knock.clear()
	_last_out = null
	_streak = 0
	_streak_at = -100.0
	_hitstop = 0.0
	_slowmo = 0.0
	_kick = Vector2.ZERO
	_zoom_punch = 0.0
	_last_count = -1
	paused = false
	_aim_touch = -1
	_beacon = null  # freed with _content
	_was_settled = true
	_idle_warned = 0.0


## Back in the match after a lost connection: rebuilt from the server's state.
func resume_online(mirror: NetMirror) -> void:
	net = mirror
	restart()


func restart() -> void:
	if net == null:  # online it is the same match, after a lost connection
		_counted = ""
	_teardown()
	_build()


# --- Loop -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if net != null:
		_online_physics(delta)
		return
	if paused or world == null:
		return
	for v: TokenView in views.values():
		v.prev_position = v.body.position
	if _finale != null:
		_finale_physics(delta)
		return
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	var dt: float = delta * _floor_speed()
	if _slowmo > 0.0:
		_slowmo -= delta
	if _countdown > 0.0:
		_countdown -= delta
		if _countdown <= 0.0:
			world.running = true
			if _hud:
				_hud.flash_message("GO!", UiKit.ACCENT)
				Sound.play("go")
				Haptics.pulse(40, 0.7)
		elif _hud:
			var count: int = maxi(ceili(_countdown - COUNT_EARLY), 1)
			if count != _last_count:
				_last_count = count
				Sound.play("count", 0.9, 1.0 + (3 - count) * 0.06)
			_hud.set_countdown(count)
	if bots_active:
		for bot: BotBrain in bots:
			bot.update(dt)
	if _emotes != null and _countdown <= 0.0:
		_emotes.update(dt)
	world.step(dt)
	if _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			restart()


## Everything on the floor slows down together after a knockout.
func _floor_speed() -> float:
	if _finale != null:
		return _finale.speed()
	return KO_SLOW if _slowmo > 0.0 else 1.0


## The match is decided and nothing here can change that: the winner rolls out in
## slow motion, on this phone only.
func _finale_physics(delta: float) -> void:
	_finale.advance(delta)
	var dt: float = delta * _finale.speed()
	if dt > 0.0 and (net == null or world.time_limit <= 0.0):
		world.step(dt)
	if _finale.is_done():
		_end_finale()


func _end_finale() -> void:
	if _finale.ended:
		return
	_finale.ended = true
	_hud.end_finale()
	if _coach != null:
		_coach.visible = true
		_coach.show_complete()
	elif _hud:
		_hud.show_results()


## Skips to the results if the winner is already on screen.
func skip_finale() -> void:
	if _finale != null and _finale.can_skip():
		_end_finale()


## The light on your own token fades steadily until the count shows 1.
func _update_beacon() -> void:
	if _beacon == null:
		return
	var clear_at: float = 1.0 + COUNT_EARLY
	_beacon.strength = clampf((_countdown - clear_at) / (COUNTDOWN_TIME - clear_at), 0.0, 1.0)
	if _beacon.strength <= 0.0:
		_beacon = null  # it frees itself


## The "settled" cue and the warning for sitting still (D-046).
func _update_stance_cues(delta: float) -> void:
	if attract or player == null or not player.alive or not world.running or world.finished:
		return
	var settled: bool = player.steady >= 1.0
	if settled and not _was_settled and player.at_rest and world.tuning.steady_power:
		(views[player.id] as TokenView).on_settled()
		Sound.play("settled", 0.8)
		Haptics.tick()
	_was_settled = settled
	# Online the mirror's idle clock runs on the server and arrives with the state
	var limit: float = world.tuning.idle_limit
	if limit > 0.0 and world.can_launch(player) and player.idle_time > limit - world.tuning.idle_warning:
		_idle_warned -= delta
		if _idle_warned <= 0.0 and _hud:
			_idle_warned = 1.4
			var draining: bool = world.is_idling(player)
			_hud.flash_message("LAUNCH!  LOSING HEALTH" if draining else "LAUNCH SOON OR LOSE HEALTH", UiKit.DANGER if draining else UiKit.ACCENT, 0.7, 0.42)
			Haptics.pulse(30, 0.5)
	else:
		_idle_warned = 0.0


func _process(delta: float) -> void:
	_fit_camera()
	_update_beacon()
	if not paused:
		_update_stance_cues(delta)
	_update_soundscape(delta)
	# A shot lined up while rolling turns ready by itself, without moving the finger
	if _aim_touch != -1 and _aim.active and player != null and player.alive:
		_update_aim()
	_trauma = maxf(0.0, _trauma - delta * 1.8)
	var feel: float = 0.0 if GameSettings.reduced_motion else GameSettings.tuning.screen_shake
	var shake: float = _trauma * _trauma * 30.0 * feel
	_kick = _kick.lerp(Vector2.ZERO, minf(1.0, delta * 14.0))
	_zoom_punch = lerpf(_zoom_punch, 0.0, minf(1.0, delta * 9.0))
	_camera.offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * shake + _kick * feel
	_camera.zoom *= 1.0 + _zoom_punch * feel
	if _finale != null:
		_follow_finale()
	if not paused:
		_slow_views()
	_hide_backdrop()
	_watch_speed()
	if _flash != null and _flash.color.a > 0.0:
		_flash.color.a = maxf(0.0, _flash.color.a - delta * 2.5)


## The far backdrop fills the whole screen, so it only costs time while the arena
## art covers it.
func _hide_backdrop() -> void:
	var half: Vector2 = get_viewport_rect().size / _camera.zoom / 2.0
	var seen := Rect2(_camera.position + _camera.offset - half, half * 2.0)
	_backdrop.visible = not _art_rect.encloses(seen)


## Graphics on AUTO drop to LOW if real battles run slowly on this phone (D-095).
func _watch_speed() -> void:
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _last_frame) / 1000000.0
	_last_frame = now
	if attract or paused or not world.running or GameSettings.graphics != Graphics.AUTO or Graphics.is_low():
		return
	if _slow_watch.frame(took):
		GameSettings.graphics_slow = true
		GameSettings.save_settings()
		Graphics.apply()


func _flash_screen(color: Color) -> void:
	if _flash != null and not GameSettings.reduced_motion:
		_flash.color = color


## Tokens and effects keep the same time as the floor.
func _slow_views() -> void:
	var speed: float = _floor_speed()
	for v: TokenView in views.values():
		v.speed_scale = speed
	_fx.speed = speed
	_ability_fx.speed = speed
	if _crown_view != null:
		_crown_view.speed = speed


## Moves in on the knockout and then the winner, never past the edge of the
## normal view, where the painted arena ends.
func _follow_finale() -> void:
	if GameSettings.reduced_motion:
		return
	var z: float = _finale.zoom()
	var half: Vector2 = get_viewport_rect().size / _fit_zoom() / 2.0
	var room: Vector2 = half * (1.0 - 1.0 / z)
	room.y += half.y * 2.0 * FinaleBanner.BAR / z  # what the film bars hide anyway
	_camera.zoom *= z
	_camera.offset += (_finale.focus() - _camera.position).clamp(-room, room)


## Online: the match runs on the server. Pausing never stops it; hit-stop and
## slow motion only hold back the drawing clock, which then catches up.
func _online_physics(delta: float) -> void:
	for v: TokenView in views.values():
		v.prev_position = v.body.position
	if _finale != null:
		_finale_physics(delta)
		return
	var dt: float = delta
	if _hitstop > 0.0:
		_hitstop -= delta
		dt = 0.0
	dt *= _floor_speed()
	if _slowmo > 0.0:
		_slowmo -= delta
	net.update(dt)
	var before: float = _countdown
	_countdown = net.countdown if not world.running else 0.0
	if _hud and before > 0.0:
		if _countdown <= 0.0 and world.running:
			_hud.flash_message("GO!", UiKit.ACCENT)
			Sound.play("go")
			Haptics.pulse(40, 0.7)
		elif _countdown > 0.0:
			var count: int = maxi(ceili(_countdown - COUNT_EARLY), 1)
			if count != _last_count:
				_last_count = count
				Sound.play("count", 0.9, 1.0 + (3 - count) * 0.06)
			_hud.set_countdown(count)


## Where the playable floor is on screen, ignoring shake (the HUD keeps off it).
func floor_screen_rect() -> Rect2:
	var vp: Vector2 = get_viewport_rect().size
	var z: float = _fit_zoom()
	return Rect2(vp / 2.0 + (layout.bounds.position - _camera.position) * z, layout.bounds.size * z)


## Fit (D-029, refines D-014): zoom in as far as "cover", but never so far that
## the playable floor plus `camera_edge_margin` of wall is cut off at the top or
## bottom. On very wide phones that leaves thin side strips, filled by mirrored
## copies of the art's edges (D-036).
func _fit_camera() -> void:
	_camera.zoom = Vector2.ONE * _fit_zoom()


func _fit_zoom() -> float:
	var visible: Vector2 = get_viewport_rect().size
	var cover: float = maxf(visible.x / layout.size.x, visible.y / layout.size.y)
	var contain: float = minf(visible.x / layout.size.x, visible.y / layout.size.y)
	var needed: float = layout.bounds.size.y + 2.0 * GameSettings.tuning.camera_edge_margin
	return clampf(visible.y / needed, contain, cover)


func handle_back() -> void:
	if _coach != null and _coach._complete_shown:
		_coach.go_on()
	elif _hud:
		_hud.handle_back()


func countdown_active() -> bool:
	return _countdown > 0.0


# --- Player input -----------------------------------------------------------------

## Buttons are checked before anything else so a second finger can press them
## while the first holds the aim joystick.
func _input(event: InputEvent) -> void:
	# Android reports a finger held still for half a second as pressed again,
	# without lifting. On a button that is still the same press.
	var held := event as InputEventScreenTouch
	if held != null and held.index == _button_touch:
		if held.pressed:
			get_viewport().set_input_as_handled()
			return
		_button_touch = -1
	if _finale != null and not _finale.ended and event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		skip_finale()
		return
	if attract or (paused and net == null) or player == null or not player.alive or world.finished or _hud == null:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var touch := event as InputEventScreenTouch
		if touch.index != _aim_touch:
			var picked: Dictionary = _hud.emote_touch(touch.position)
			if int(picked["emote"]) >= 0:
				send_emote(int(picked["emote"]))
			if picked["used"]:
				_button_touch = touch.index
				get_viewport().set_input_as_handled()
				return
		if touch.index != _aim_touch and _hud.ability_hit(touch.position):
			_button_touch = touch.index
			use_player_ability()
			get_viewport().set_input_as_handled()


func send_emote(index: int) -> void:
	if net != null:
		Online.send_emote(index)
	elif _emotes != null:
		_emotes.request(player, index)


func _on_emoted(body: SimBody, index: int) -> void:
	if body != player and (not GameSettings.show_emotes or Online.is_blocked(looks().get(body.id, {}))):
		return
	_emote_view.show_emote(body, index)
	if body.is_hidden() and body != player:
		return
	Sound.play_varied("ui_select", 0.7 if body == player else 0.4, 0.85 + 0.09 * index)
	if body == player:
		Haptics.tick()


func use_player_ability() -> void:
	# Some phones deliver one tap as two touch events. A second press right after
	# a successful one is the same tap: ignore it, or its "CHARGING" message
	# would replace the ability's name on screen.
	var now: int = Time.get_ticks_msec()
	if now - _last_ability_ms < 500:
		return
	_hud.ability_pressed()
	# Pressed while lining up a shot: it belongs to that shot, even if the token is
	# still rolling from the last one (D-100)
	var next_shot: bool = _aim.active and not _aim.cancelled
	if net != null and world.can_use_ability(player):
		# The server decides; its "ability" event brings the banner and effects
		Online.send_ability(next_shot)
		_last_ability_ms = now
		return
	if net == null and world.use_ability(player.id, next_shot):
		_last_ability_ms = now
		return
	# Say why nothing happened, so a press never feels ignored
	Sound.play("ui_denied", 0.8)
	Haptics.pulse(25, 0.4)
	var why: String = "ALREADY ARMED"
	if not world.running:
		why = "WAIT FOR GO"
	elif not player.ability_ready():
		why = "%s CHARGING  %ds" % [CharacterRoster.display_name(player.character_id), ceili(player.ability_wait)]
	elif not world.tuning.abilities_enabled:
		why = "ABILITIES OFF"
	_hud.flash_message(why, UiKit.TEXT_DIM, 0.35, 0.45)


func _unhandled_input(event: InputEvent) -> void:
	if attract or (paused and net == null) or player == null or not player.alive or world.finished:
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
		elif touch.canceled and touch.index == _aim_touch:
			_cancel_aim()  # the phone took the touch away (a system swipe): don't launch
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
	_aim.blind = world.abilities.in_enemy_zone(player, "cloud")
	_joystick.radius = t.max_drag_distance
	_joystick.dead_zone = t.drag_dead_zone
	_joystick.power = _aim.power
	_joystick.cancelled = _aim.cancelled
	_joystick.can_fire = _aim.can_fire
	var v: TokenView = views[player.id]
	v.set_aim(_aim.dir, _aim.power if (_aim.can_fire and not _aim.cancelled) else 0.0)
	# Rising tick (and a light buzz) each time power crosses a quarter
	var step: int = 0 if (_aim.cancelled or not _aim.can_fire) else floori(_aim.power * 4.0 + 0.001)
	if step > _aim_step:
		Sound.play("aim_tick", 0.6, 0.84 + 0.12 * step)
		Haptics.tick()
	_aim_step = step


func _release_aim() -> void:
	if not _aim.cancelled and _aim.can_fire:
		if net != null:
			Online.send_launch(_aim.dir, _aim.power)
		else:
			world.launch(player.id, _aim.dir, _aim.power)
	_cancel_aim()


func _cancel_aim() -> void:
	_aim_touch = -1
	_aim_step = 0
	_aim.active = false
	if _joystick != null:
		_joystick.hide_stick()
	if player != null and views.has(player.id):
		(views[player.id] as TokenView).set_aim(Vector2.ZERO, 0.0)


func set_paused(value: bool) -> void:
	paused = value
	Sound.duck(paused)
	if paused:
		_cancel_aim()


func is_online() -> bool:
	return net != null


## Player-facing effects (sound, vibration) only for real matches, not the menu backdrop.
func _feedback_on() -> bool:
	return not attract


# --- Simulation events → presentation --------------------------------------------

func _on_launched(body: SimBody) -> void:
	(views[body.id] as TokenView).on_launched()
	_ability_fx.on_launched(body)
	var power: float = body.speed() / maxf(1.0, world.tuning.max_launch_speed)
	_fx.launch_puff(body.position, body.velocity.normalized(), power, CharacterRoster.accent(body.character_id))
	if not _feedback_on():
		return
	if body == player:
		_trauma = maxf(_trauma, 0.15)
		_kick -= body.velocity.normalized() * 14.0 * power
		Sound.play("launch", 0.6 + 0.5 * power, 0.85 + 0.35 * power)
		Haptics.launch(power)
		if _hud:
			_hud.on_player_launched()
	else:
		Sound.play_varied("launch", 0.25 + 0.25 * power, 0.95 + 0.2 * power)


func _on_impact(a: SimBody, b: SimBody, point: Vector2, speed: float, dmg_a: float, dmg_b: float) -> void:
	var t: SimTuning = world.tuning
	var strength: float = speed / maxf(1.0, t.max_launch_speed)
	var n: Vector2 = (b.position - a.position).normalized()
	_last_knock[a.id] = -n * speed
	_last_knock[b.id] = n * speed
	(views[a.id] as TokenView).on_impact(-n, strength, dmg_a > 0.5)
	(views[b.id] as TokenView).on_impact(n, strength, dmg_b > 0.5)
	(views[a.id] as TokenView).on_hit(dmg_b, dmg_a)
	(views[b.id] as TokenView).on_hit(dmg_a, dmg_b)
	var col_a: Color = CharacterRoster.accent(a.character_id)
	var col_b: Color = CharacterRoster.accent(b.character_id)
	if speed > 150.0:
		_fx.sparks(point, col_a, col_b, strength)
	_damage_popup(a, dmg_a)
	_damage_popup(b, dmg_b)
	var total: float = dmg_a + dmg_b
	var involves_player: bool = a == player or b == player
	var size: BattleFeel.Hit = BattleFeel.hit_size(t, maxf(dmg_a, dmg_b))
	var crushing: bool = size == BattleFeel.Hit.CRUSH
	if total > 0.5:
		_hitstop = maxf(_hitstop, BattleFeel.freeze(t, total, size, involves_player))
		_trauma = minf(1.0, _trauma + strength * (0.7 if involves_player else 0.35))
		if involves_player:
			var away: Vector2 = -n if a == player else n
			_kick += away * 26.0 * strength
			_zoom_punch = maxf(_zoom_punch, 0.04 * clampf(strength * 1.5, 0.0, 1.0))
	if size != BattleFeel.Hit.NORMAL:
		_fx.smash(point, n, col_a, col_b, crushing)
		_marks.crack(point, 150.0 if crushing else 105.0)
		if involves_player:
			_trauma = maxf(_trauma, 0.9 if crushing else 0.7)
			_zoom_punch = maxf(_zoom_punch, 0.1 if crushing else 0.07)
			var you_won: bool = (dmg_b if a == player else dmg_a) > (dmg_a if a == player else dmg_b)
			if you_won and _feedback_on():
				_ability_fx.callout(point, "CRUSHED!" if crushing else "SMASH!", UiKit.ACCENT, crushing)
	if not _feedback_on() or speed < 60.0:
		return
	var vol: float = clampf(0.25 + strength * 0.9, 0.2, 1.0) * (1.0 if involves_player else 0.7)
	if size != BattleFeel.Hit.NORMAL:
		Sound.play_varied("smash", 1.0 if involves_player else 0.45, 0.88 if crushing else 1.0, 0.04)
	if strength > 0.45 or total > 18.0:
		Sound.play_varied("hit_heavy", vol, 1.0 - strength * 0.1, 0.06)
	else:
		Sound.play_varied("hit_light", vol, 1.05, 0.1)
	if involves_player:
		if size != BattleFeel.Hit.NORMAL:
			Haptics.smash(crushing)
		else:
			Haptics.hit(strength)


func _on_ability_used(body: SimBody) -> void:
	# Player feedback first, so it shows even if an effect below goes wrong
	if body == player and _feedback_on():
		# Your own ability: a beat of freeze-frame and a flash of its colour
		_hitstop = maxf(_hitstop, 0.07)
		var col: Color = AbilityFx.style(body.character_id)["a"]
		_flash_screen(Color(col, 0.32))
		# Big centre-screen banner so it can't be missed under a thumb
		if _hud:
			var ability_name: String = CharacterAbility.display_name(body.character_id)
			_hud.flash_message(ability_name + (" READY" if body.armed else "!"), col.lightened(0.3), 0.45, 0.6)
	(views[body.id] as TokenView).on_ability()
	_ability_fx.on_used(body)


func _on_ability_punch(trauma: float, zoom: float) -> void:
	_trauma = minf(1.0, _trauma + trauma)
	_zoom_punch = maxf(_zoom_punch, zoom)


func _on_ability_effect(kind: String, source: SimBody, target: SimBody, point: Vector2) -> void:
	var t: AbilityTuning = world.tuning.abilities
	_ability_fx.on_effect(kind, source, target, point)
	var accent: Color = CharacterRoster.accent(source.character_id)
	match kind:
		"boom":
			_fx.flash(point, t.boom_radius, Color(1.0, 0.55, 0.2), 0.35)
			_fx.ring(point, Color(1.0, 0.4, 0.2), 30.0, t.boom_radius + 40.0, 0.4, 16.0)
			_fx.shards(point, Color(1.0, 0.4, 0.2), Color(1.0, 0.9, 0.3), 1.0)
			_trauma = minf(1.0, _trauma + 0.5)
			if _feedback_on():
				Sound.play_varied("hit_heavy", 1.0, 0.6, 0.05)
		"quake", "repel":
			var radius: float = t.quake_radius if kind == "quake" else t.repel_radius
			_fx.ring(point, accent, 40.0, radius + 40.0, 0.45, 14.0)
			_fx.dust(point, 1.0)
			_trauma = minf(1.0, _trauma + (0.35 if kind == "quake" else 0.15))
			if _feedback_on():
				Sound.play_varied(_wall_sound(), 0.8, 0.6, 0.05)
		"chain":
			if target != null:
				_fx.sparks(target.position, Color(1.0, 0.95, 0.4), Color(0.6, 0.8, 1.0), 0.8)
				_fx.flash(target.position, 70.0, Color(1.0, 0.95, 0.5), 0.25)
				_damage_popup(target, t.chain_damage)
				_fx.lightning(point, target.position)
		"freeze":
			if target != null:
				_fx.ring(target.position, Color(0.7, 0.95, 1.0), target.radius, target.radius + 50.0, 0.4, 8.0)
		"slam":
			if target != null:
				_fx.flash(point, 60.0, accent, 0.2)
		"slam_wall":
			if target != null:
				_fx.flash(point, 90.0, accent, 0.3)
				_damage_popup(target, t.slam_wall_damage)
				_trauma = minf(1.0, _trauma + 0.3)
		"spikes":
			if target != null:
				_fx.sparks(point, accent, Color.WHITE, 0.6)
		"stampede":
			_fx.dust(point, 0.8)
		"blink":
			_fx.ring(point, accent, source.radius, 10.0, 0.3, 6.0)
			_fx.ring(source.position, accent, 10.0, source.radius + 40.0, 0.3, 6.0)
		"nitro":
			_fx.launch_puff(source.position, source.velocity.normalized(), 1.0, accent)
		"well":
			_fx.ring(point, accent, t.well_radius, 20.0, 0.5, 8.0)
		"attract":
			if target != null:
				_fx.lightning(source.position, target.position, accent)
		"swap":
			if target != null:
				_fx.ring(point, accent, 10.0, 80.0, 0.35, 8.0)
				_fx.ring(source.position, accent, 10.0, 80.0, 0.35, 8.0)
				_fx.lightning(source.position, target.position, accent)
		"beam":
			if target != null:
				_fx.lightning(source.position, target.position, Color(0.4, 1.0, 0.6))
				_fx.ring(target.position, Color(0.4, 1.0, 0.6), target.radius + 40.0, target.radius, 0.5, 8.0)
		"rewind":
			_fx.ring(point, accent, source.radius + 30.0, 10.0, 0.4, 6.0)
			_fx.ring(source.position, accent, 10.0, source.radius + 50.0, 0.4, 8.0)
		"swerve":
			_fx.launch_puff(source.position, source.velocity.normalized(), 0.8, accent)
		"strike":
			_fx.flash(point, t.strike_radius, Color(1.0, 0.5, 0.2), 0.35)
			_fx.ring(point, Color(1.0, 0.4, 0.2), 20.0, t.strike_radius + 40.0, 0.4, 14.0)
			_trauma = minf(1.0, _trauma + 0.35)
			if _feedback_on():
				Sound.play_varied("hit_heavy", 0.9, 0.7, 0.05)
		"curse":
			if target != null:
				_fx.ring(target.position, Color(0.6, 0.25, 0.9), target.radius, target.radius + 50.0, 0.4, 8.0)
		"bloodbite":
			_fx.ring(source.position, Color(0.9, 0.1, 0.15), source.radius, source.radius + 40.0, 0.3, 6.0)


func _damage_popup(body: SimBody, amount: float) -> void:
	if amount < 0.5:
		return
	var col: Color = UiKit.DANGER if body == player else Color(1, 1, 1)
	var big: bool = BattleFeel.hit_size(world.tuning, amount) != BattleFeel.Hit.NORMAL
	if big and body != player:
		col = UiKit.ACCENT
	_fx.damage_number(body.position + Vector2(0, -body.radius - 40.0), amount, col, big)


func _on_wall_hit(body: SimBody, point: Vector2, _normal: Vector2, speed: float, bumper: bool) -> void:
	var strength: float = speed / maxf(1.0, world.tuning.max_launch_speed)
	_fx.dust(point, strength, _normal)
	if bumper and speed > 200.0:
		for hub: Dictionary in layout.circles:
			if hub["bumper"] and point.distance_to(hub["c"]) < float(hub["r"]) + 20.0:
				_fx.ring(hub["c"], UiKit.ACCENT_2, float(hub["r"]), float(hub["r"]) + 60.0, 0.35, 10.0)
		_trauma = minf(1.0, _trauma + 0.1)
	var solid: int = _trap_view.solid_at(point)
	if solid >= 0:
		_trap_view.pulse(solid, clampf(strength * 1.6, 0.0, 1.0))
		if strength > 0.12:
			_fx.sparks(point, Color(0.6, 0.9, 1.0) if bumper else Color(1.0, 0.85, 0.4), Color.WHITE, strength * 0.7)
	(views[body.id] as TokenView).on_impact(_normal, strength * 0.6, false)
	if not _feedback_on() or speed < 120.0:
		return
	var mine: bool = body == player
	var vol: float = clampf(0.15 + strength * 0.7, 0.1, 0.8) * (1.0 if mine else 0.55)
	Sound.play_varied("bumper" if bumper else _wall_sound(), vol, 1.0 + (0.0 if bumper else 0.2 - strength * 0.3))
	if mine and strength > 0.25:
		Haptics.pulse(int(10 + 25 * strength), 0.3 + 0.4 * strength)


func _on_trap_used(kind: String, index: int, body: SimBody, point: Vector2) -> void:
	_trap_view.pulse(index)
	var mine: bool = body == player
	var sfx: String = "trap_heal"
	var volume: float = 0.9 if mine else 0.45
	match kind:
		SimTraps.VINE:
			_fx.ring(layout.traps[index]["c"], Color(0.45, 1.0, 0.45), 40.0, 130.0, 0.4, 10.0)
			_fx.sparks(point, Color(0.45, 1.0, 0.45), Color(0.8, 1.0, 0.6), 0.6)
			sfx = "trap_heal"
		SimTraps.TABLET:
			_fx.ring(point, Color(1.0, 0.7, 0.2), 20.0, 110.0, 0.35, 10.0)
			sfx = "trap_power"
		SimTraps.GEAR:
			_fx.launch_puff(point, body.velocity.normalized(), 1.0, Color(1.0, 0.75, 0.3))
			_fx.ring(layout.traps[index]["c"], Color(1.0, 0.75, 0.3), 40.0, 120.0, 0.35, 10.0)
			sfx = "trap_launch"
		SimTraps.VORTEX:
			var pair: int = int(layout.traps[index]["pair"])
			_trap_view.pulse(pair)
			_fx.ring(layout.traps[index]["c"], Color(0.7, 0.45, 1.0), 110.0, 20.0, 0.35, 10.0)
			_fx.ring(layout.traps[pair]["c"], Color(0.7, 0.45, 1.0), 20.0, 130.0, 0.4, 10.0)
			sfx = "trap_warp"
		SimTraps.CRACK:
			_fx.sparks(point, BREAK_COLOURS.get(layout.id, Color(0.75, 0.55, 0.35)), Color.WHITE, 0.6)
			sfx = "crate_crack"
		SimTraps.SMASH:
			_on_smashed(layout.traps[index], body, point)
			sfx = "fin_boom" if layout.traps[index]["kind"] == SimTraps.EMBER else "crate_smash"
	if not _feedback_on():
		return
	Sound.play_varied(sfx, volume, 1.0, 0.05)
	if mine:
		Haptics.pulse(30, 0.5)


## A crate, chest or urn broke: pieces fly, and you see what you got for it.
func _on_smashed(prop: Dictionary, body: SimBody, point: Vector2) -> void:
	var col: Color = BREAK_COLOURS.get(layout.id, Color(0.75, 0.55, 0.35))
	_fx.shards(point, col, col.darkened(0.35), 0.8)
	if prop["kind"] == SimTraps.EMBER:
		_fx.flash(point, 150.0, Color(1.0, 0.7, 0.3), 0.25)
		_fx.ring(point, Color(1.0, 0.45, 0.15), 40.0, world.tuning.ember_radius + 46.0, 0.4, 14.0)
	else:
		_fx.ring(point, col, 30.0, 130.0, 0.35, 10.0)
	_trauma = minf(1.0, _trauma + 0.15)
	if body == player and not attract:
		_ability_fx.callout(point, "+%d%% ABILITY" % roundi(world.tuning.smash_charge * 100.0), UiKit.ACCENT, false)


func _on_eliminated(body: SimBody, by: SimBody) -> void:
	_last_out = body
	(views[body.id] as TokenView).on_eliminated(_fling(body, false))
	# The last knockout gets the finale instead: the burst comes when the token is gone
	var last: bool = not attract and world.alive_bodies().size() <= 1
	if not last:
		_fx.elimination(body.position, CharacterRoster.accent(body.character_id))
	_slowmo = 0.45
	_trauma = minf(1.0, _trauma + 0.6)
	if _hud:
		_hud.on_eliminated(body, by)
	if body == player:
		_cancel_aim()
	if not _feedback_on():
		return
	if last:
		return
	Sound.play("ko", 1.0 if (body == player or by == player) else 0.75)
	_zoom_punch = maxf(_zoom_punch, 0.06)
	if by == player and body != player:
		_streak = _streak + 1 if world.match_time - _streak_at < BattleFeel.STREAK_GAP else 1
		_streak_at = world.match_time
		_ability_fx.callout(body.position + Vector2(0, -85.0), BattleFeel.streak_text(_streak), UiKit.ACCENT, _streak > 1)
	_flash_screen(Color(CharacterRoster.accent(body.character_id).lightened(0.3), 0.28 if by == player or body == player else 0.14))
	if body == player or by == player:
		Haptics.knockout()


## The crown changed hands: everyone sees where it went, and hears more about it
## when it was yours or is now.
func _on_crown_taken(body: SimBody, from: SimBody) -> void:
	var at: Vector2 = body.position
	_fx.ring(at, UiKit.ACCENT, 40.0, 190.0, 0.4, 12.0)
	_fx.sparks(at, UiKit.ACCENT, Color.WHITE, 0.7)
	if not _feedback_on():
		return
	if body == player:
		_ability_fx.callout(at, "CROWN STOLEN!" if from != null else "GOT THE CROWN!", UiKit.ACCENT, true)
		Sound.play("trophies", 0.9)
		Haptics.pulse(60, 0.7)
	elif from == player:
		_ability_fx.callout(from.position, "CROWN LOST!", UiKit.DANGER, false)
		Sound.play("ui_denied", 0.9)
		Haptics.pulse(40, 0.6)
	else:
		Sound.play("trophies", 0.35, 0.85)


## The holder is about to win: said once each time the crown brings someone this close.
func _warn_crown() -> void:
	var holder: SimBody = world.crown.holder_body()
	if holder == null or world.crown.time_to_goal(holder) > world.tuning.crown_warning:
		_crown_warned = -1
		return
	if _crown_warned == holder.id or _hud == null:
		return
	_crown_warned = holder.id
	var secs: int = ceili(world.crown.time_to_goal(holder))
	_hud.flash_message("HOLD ON!  %d SECONDS" % secs if holder == player else "%s WINS IN %d!" % [holder.display_name, secs],
		UiKit.ACCENT if holder == player else UiKit.DANGER, 0.8, 0.45)
	Sound.play("clock_tick", 0.9, 1.26)


## What the outer walls and blocks of this arena sound like.
func _wall_sound() -> String:
	match layout.id:
		"ice_temple":
			return "wall_ice"
		"brassworks":
			return "wall_brass"
	return "wall_stone"


## Sounds that follow the match rather than one event: your stone sliding, your
## heart when you are nearly out, the last seconds, and the music getting hotter.
func _update_soundscape(delta: float) -> void:
	if attract or world == null:
		return
	var playing: bool = world.running and not world.finished and not paused
	var clock: float = world.time_left() if world.time_limit > 0.0 else INF
	if playing and _hitstop <= 0.0 and player != null and player.alive and not player.at_rest:
		Sound.slide(player.speed() / maxf(1.0, world.tuning.max_launch_speed))
	var weakest: float = 1.0
	var alive: Array[SimBody] = world.alive_bodies()
	for b: SimBody in alive:
		weakest = minf(weakest, b.health / maxf(1.0, b.max_health))
	if world.running and not tutorial:
		var ends_in: float = clock
		if world.crown != null and world.crown.holder_body() != null:
			ends_in = minf(clock, world.crown.time_to_goal(world.crown.holder_body()) + world.tuning.crown_warning)
		Sound.heat(not world.finished and BattleFeel.is_close(world.tuning, alive.size(), world.bodies.size(), weakest, ends_in))
	if not playing:
		return
	if world.crown != null:
		_warn_crown()
	if clock <= 10.0 and ceili(clock) != _last_clock and clock > 0.0:
		_last_clock = ceili(clock)
		Sound.play("clock_tick", 0.8, 1.0 if _last_clock > 3 else 1.26)
	_heart -= delta
	if _heart <= 0.0 and player != null and player.alive and player.health <= player.max_health * world.tuning.heartbeat_health:
		_heart = 1.0
		Sound.play("heartbeat", 0.8)


## The path a knocked out token flies along: away from the hit that did it, up to
## the first wall. Nowhere if nobody hit it (poison, idling).
func _fling(body: SimBody, last: bool) -> Vector2:
	var knock: Vector2 = _last_knock.get(body.id, Vector2.ZERO)
	if knock.length() < 100.0:
		return Vector2.ZERO
	var dir: Vector2 = knock.normalized()
	var hit: Dictionary = world.cast_circle(body.position, dir, BattleFeel.fling(world.tuning, knock.length(), last), body.radius, body, false, false)
	return dir * float(hit["distance"])


func _on_match_over(winner: SimBody) -> void:
	var champion: TokenView = views.get(winner.id) if winner != null else null
	if champion != null:
		champion.on_won()
	if attract:
		_end_timer = 3.0
		return
	_cancel_aim()
	paused = false  # online the pause menu may still be open
	_start_finale(champion)
	if not tutorial and player != null:
		_recorded = true
		var summary: Dictionary = _match_summary()
		PlayerStats.record_match(summary)
		PlayerProfile.record_match(summary, _receipt())
		_count_battle("end")


func player_won() -> bool:
	return world != null and player != null and world.finished and world.winner == player


func _start_finale(champion: TokenView) -> void:
	var on_time: bool = world.time_limit > 0.0 and world.time_left() <= 0.0
	var crowned: bool = world.crown != null and not on_time and world.alive_bodies().size() > 1
	if _crown_view != null:
		_crown_view.champion = champion
	_finale = Finale.new()
	_finale.tuning = world.tuning
	_finale.by_ko = not on_time and not crowned and _last_out != null
	_finale.winner = champion
	_finale.yours = champion != null and champion.body == player
	_finale.spot = _camera.position
	_finale.winner_shown.connect(_on_winner_shown)
	if champion != null:
		_finale.accent = champion.accent
	_content.add_child(_finale)
	_content.move_child(_finale, _tokens.get_index())
	for v: TokenView in views.values():
		v.show_tag = false
	if _coach != null:
		_coach.visible = false  # its card would cover the knockout
	_hitstop = 0.0
	_slowmo = 0.0
	Sound.duck(true, -14.0)
	if not _finale.by_ko:
		_hud.start_finale("CROWNED!" if crowned else "TIME!", UiKit.ACCENT, 0.5)
		return
	var fling: Vector2 = _fling(_last_out, true)
	var loser: TokenView = views[_last_out.id]
	loser.on_eliminated(fling, Finale.EXIT_RATE)
	_ability_fx.clear_callouts()
	loser.vanished.connect(func(at: Vector2) -> void: _fx.elimination(at, loser.accent), CONNECT_ONE_SHOT)
	_finale.spot = _last_out.position + fling * 0.5
	_trauma = 1.0
	_fx.clear_rings()
	_fx.smash(_last_out.position, fling.normalized(), loser.accent, Color.WHITE, true)
	_marks.crack(_last_out.position, 190.0)
	Sound.play("ko_final")
	Haptics.knockout()
	_hud.start_finale("K.O.!", UiKit.DANGER if _last_out == player else UiKit.ACCENT, 0.75)


## The slow motion is over: light, confetti and fanfare for the last one standing.
func _on_winner_shown() -> void:
	var champion: TokenView = _finale.winner
	champion.celebrate()
	if not GameSettings.reduced_motion:
		_fx.confetti(champion.position, champion.accent)
	_fx.ring(champion.position, champion.accent.lightened(0.3), 60.0, 420.0, 0.6, 18.0)
	var text: String = "%s WINS" % champion.body.display_name
	if _finale.yours:
		text = "LAST ONE STANDING!"
		if not _finale.by_ko:
			text = "THE CROWN IS YOURS!" if world.crown != null else "MOST FLOOR!"
	_hud.show_finale_winner(text, UiKit.ACCENT if _finale.yours else champion.accent.lightened(0.35),
		champion.position.y > _camera.position.y + 60.0)
	if _finale.yours:
		_zoom_punch = 0.05
		Haptics.triumph()
		if not tutorial:  # the coach has its own fanfare right after
			Sound.play("triumph")


func _match_summary() -> Dictionary:
	var s: Dictionary = PlayerProgress.summary_from_match(world, player, world.is_capture())
	s["ranked"] = is_ranked()
	s["private"] = is_private()
	s["real_share"] = real_share()
	return s


## For the play counts (Insights): how this battle is played, "" if it isn't one.
func battle_kind() -> String:
	if attract or tutorial or player == null:
		return ""
	return "solo" if net == null else ("private" if is_private() else "online")


## For the play counts: a tutorial step, the first time through only.
func note_step(key: String) -> void:
	if not GameSettings.tutorial_done:
		Insights.count_once(key)


func is_private() -> bool:
	return net != null and not bool(net.setup.get("quick", true))


## Matches that move Trophies (D-078): quick matches on our own server. Until
## that server is open, solo and quick matches on the phone count instead.
func is_ranked() -> bool:
	if is_private():
		return false
	return not Online.servers_open() or (net != null and Online.on_official_server())


## How many of your rivals were people when the battle began, 0 to 1. Bots count
## as people until the servers are open: there is nobody else to play.
func real_share() -> float:
	if net == null or not Online.servers_open():
		return 1.0
	return NetProtocol.real_share(net.setup.get("bodies", []))


## True if leaving right now gives up this battle's Trophies: you are still in it.
func leaving_forfeits() -> bool:
	return not (attract or tutorial or player == null or _recorded or not is_ranked() or countdown_active()) and player.placement <= 0


## Leaving counts as last place without Trophies while you are still in; once you
## are out, your place pays as usual.
func _record_leaving() -> void:
	if _counted == "start" and not world.finished:
		_count_battle("left" if player.placement <= 0 else "end")  # knocked out already: that was the battle
	if attract or tutorial or player == null or _recorded or is_private() or countdown_active():
		return
	_recorded = true
	var s: Dictionary = _match_summary()
	if player.placement <= 0:
		s["placement"] = world.bodies.size()
		s["took_part"] = false
	PlayerProfile.record_leave(s, _receipt())


func _count_battle(step: String) -> void:
	if battle_kind() != "":
		_counted = step
		Insights.battle(battle_kind(), step)


## The number under which our server wrote down this battle's result, "" if it
## didn't: the server then pays from that and not from what the phone says (D-091).
func _receipt() -> String:
	return str(net.setup.get("receipt", "")) if net != null and Online.on_official_server() else ""
