class_name AbilityFx
extends Node2D
## Makes every signature ability impossible to miss (D-028): a big name callout
## and burst when it fires, a glowing aura and a themed particle stream while it
## is live (Toxic leaks toxic waste, the bull charges in a blaze of horns and
## dust), a loud finisher when it lands, plus its own sound and vibration.
## Presentation only: reads SimBody state and the SimWorld ability signals and
## never changes the simulation (D-004).

## Asks Match for camera shake (0..1) and a zoom punch.
signal punch(trauma: float, zoom: float)

## Per-character look: two colours, a particle preset and a sound.
const STYLES: Dictionary = {
	"rammer": {"a": Color(1.0, 0.3, 0.08), "b": Color(1.0, 0.85, 0.3), "p": "flame", "snd": "ab_charge", "go": "CHARGE!", "sig": "horns"},
	"dash": {"a": Color(0.2, 0.8, 1.0), "b": Color(1.0, 1.0, 1.0), "p": "flame", "snd": "ab_wind", "sig": "jet"},
	"spike": {"a": Color(0.85, 0.85, 0.95), "b": Color(0.6, 0.65, 0.8), "p": "shard", "snd": "ab_shield", "sig": "shield"},
	"volt": {"a": Color(1.0, 0.95, 0.3), "b": Color(0.5, 0.8, 1.0), "p": "spark", "snd": "ab_zap", "sig": "arcs"},
	"blaze": {"a": Color(1.0, 0.4, 0.05), "b": Color(1.0, 0.9, 0.2), "p": "flame", "snd": "ab_fire", "sig": "flames"},
	"frost": {"a": Color(0.6, 0.9, 1.0), "b": Color(1.0, 1.0, 1.0), "p": "ice", "snd": "ab_freeze", "sig": "crystals"},
	"toxic": {"a": Color(0.5, 1.0, 0.05), "b": Color(1.0, 0.85, 0.05), "p": "goo", "snd": "ab_splat", "sig": "drip"},
	"robo": {"a": Color(0.3, 1.0, 0.5), "b": Color(0.8, 1.0, 0.9), "p": "plus", "snd": "ab_heal", "sig": "orbit"},
	"gravity": {"a": Color(0.6, 0.3, 1.0), "b": Color(0.15, 0.0, 0.3), "p": "star", "snd": "ab_magic", "sig": "vortex"},
	"boom": {"a": Color(1.0, 0.5, 0.1), "b": Color(1.0, 0.9, 0.3), "p": "flame", "snd": "ab_boom", "sig": "cracks"},
	"shadow": {"a": Color(0.4, 0.2, 0.6), "b": Color(0.1, 0.05, 0.15), "p": "smoke", "snd": "ab_warp", "sig": "vortex"},
	"magnet": {"a": Color(1.0, 0.25, 0.25), "b": Color(0.3, 0.5, 1.0), "p": "spark", "snd": "ab_zap", "sig": "arcs"},
	"champ": {"a": Color(1.0, 0.8, 0.2), "b": Color(1.0, 1.0, 1.0), "p": "star", "snd": "ab_charge", "go": "BODY SLAM!", "sig": "orbit"},
	"saw": {"a": Color(0.9, 0.9, 1.0), "b": Color(1.0, 0.7, 0.2), "p": "spark", "snd": "ab_buzz", "sig": "arcs"},
	"quake": {"a": Color(0.8, 0.6, 0.35), "b": Color(0.5, 0.35, 0.2), "p": "dust", "snd": "ab_boom", "sig": "cracks"},
	"spore": {"a": Color(0.7, 0.9, 0.4), "b": Color(0.9, 0.6, 0.9), "p": "smoke", "snd": "ab_splat", "sig": "orbit"},
	"tide": {"a": Color(0.2, 0.75, 1.0), "b": Color(0.85, 1.0, 1.0), "p": "bubble", "snd": "ab_wind", "sig": "vortex"},
	"void": {"a": Color(0.7, 0.3, 1.0), "b": Color(0.2, 0.9, 1.0), "p": "star", "snd": "ab_warp", "sig": "vortex"},
	"fang": {"a": Color(0.95, 0.1, 0.15), "b": Color(0.5, 0.0, 0.05), "p": "goo", "snd": "ab_magic", "drops": true, "sig": "drip"},
	"steam": {"a": Color(0.95, 0.95, 0.95), "b": Color(0.7, 0.6, 0.5), "p": "smoke", "snd": "ab_wind", "go": "FULL STEAM!", "sig": "jet"},
	"pharaoh": {"a": Color(0.7, 0.3, 1.0), "b": Color(1.0, 0.8, 0.2), "p": "star", "snd": "ab_magic", "sig": "vortex"},
	"storm": {"a": Color(0.75, 0.95, 1.0), "b": Color(0.4, 0.6, 1.0), "p": "spark", "snd": "ab_wind", "sig": "arcs"},
	"thorn": {"a": Color(0.4, 0.8, 0.2), "b": Color(0.2, 0.45, 0.1), "p": "shard", "snd": "ab_splat", "sig": "cracks"},
	"disco": {"a": Color(1.0, 0.3, 0.8), "b": Color(0.3, 1.0, 1.0), "p": "star", "snd": "ab_magic", "rainbow": true, "sig": "orbit"},
	"draco": {"a": Color(1.0, 0.5, 0.1), "b": Color(1.0, 0.2, 0.1), "p": "flame", "snd": "ab_shield", "sig": "flames"},
	"jester": {"a": Color(0.9, 0.3, 1.0), "b": Color(1.0, 0.85, 0.2), "p": "star", "snd": "ab_warp", "sig": "vortex"},
	"candy": {"a": Color(1.0, 0.5, 0.8), "b": Color(1.0, 0.85, 0.95), "p": "bubble", "snd": "ab_splat", "sig": "orbit"},
	"shogun": {"a": Color(1.0, 0.2, 0.2), "b": Color(1.0, 1.0, 1.0), "p": "shard", "snd": "ab_shield", "go": "IAIDO!", "sig": "flames"},
	"alien": {"a": Color(0.4, 1.0, 0.6), "b": Color(0.8, 1.0, 0.9), "p": "spark", "snd": "ab_zap", "sig": "arcs"},
	"knight": {"a": Color(0.85, 0.9, 1.0), "b": Color(0.6, 0.65, 0.75), "p": "shard", "snd": "ab_shield", "sig": "shield"},
	"hive": {"a": Color(1.0, 0.85, 0.1), "b": Color(0.15, 0.1, 0.05), "p": "spark", "snd": "ab_buzz", "sig": "orbit"},
	"chilli": {"a": Color(1.0, 0.25, 0.05), "b": Color(1.0, 0.75, 0.1), "p": "flame", "snd": "ab_fire", "sig": "flames"},
	"wizard": {"a": Color(0.5, 0.5, 1.0), "b": Color(1.0, 0.9, 0.5), "p": "star", "snd": "ab_warp", "sig": "vortex"},
	"biker": {"a": Color(1.0, 0.6, 0.1), "b": Color(0.3, 0.3, 0.3), "p": "smoke", "snd": "ab_wind", "sig": "jet"},
	"target": {"a": Color(1.0, 0.2, 0.15), "b": Color(1.0, 0.9, 0.3), "p": "spark", "snd": "ab_boom", "sig": "crosshair"},
	"shark": {"a": Color(0.9, 0.1, 0.15), "b": Color(0.3, 0.6, 1.0), "p": "bubble", "snd": "ab_magic", "sig": "flames"},
}

## Particle presets for the live stream.
const PRESETS: Dictionary = {
	"flame": {"amount": 56, "life": 0.55, "v": Vector2(60, 180), "s": Vector2(1.4, 3.0), "tex": "dot", "damp": 120.0},
	"goo": {"amount": 30, "life": 1.8, "v": Vector2(10, 60), "s": Vector2(1.4, 2.6), "tex": "blob", "damp": 90.0},
	"spark": {"amount": 60, "life": 0.32, "v": Vector2(180, 480), "s": Vector2(0.5, 1.2), "tex": "dot", "damp": 500.0},
	"ice": {"amount": 34, "life": 0.9, "v": Vector2(30, 130), "s": Vector2(0.8, 1.6), "tex": "shard", "spin": true},
	"smoke": {"amount": 30, "life": 1.1, "v": Vector2(20, 80), "s": Vector2(2.6, 4.6), "tex": "dot", "damp": 30.0},
	"dust": {"amount": 50, "life": 0.6, "v": Vector2(60, 220), "s": Vector2(1.5, 3.0), "tex": "dot", "damp": 300.0},
	"bubble": {"amount": 22, "life": 1.0, "v": Vector2(30, 100), "s": Vector2(0.6, 1.4), "tex": "ring"},
	"shard": {"amount": 30, "life": 0.6, "v": Vector2(80, 240), "s": Vector2(0.8, 1.4), "tex": "shard", "spin": true},
	"star": {"amount": 30, "life": 0.8, "v": Vector2(40, 150), "s": Vector2(0.6, 1.3), "tex": "star", "spin": true},
	"plus": {"amount": 16, "life": 0.9, "v": Vector2(30, 90), "s": Vector2(0.7, 1.2), "tex": "plus"},
}

## Big moments when an ability lands: callout text, sound, shake.
const FINISHERS: Dictionary = {
	"stampede": {"text": "TRAMPLED!", "snd": "ab_boom", "shake": 0.7},
	"chain": {"text": "ZAPPED!", "snd": "ab_zap", "shake": 0.35},
	"freeze": {"text": "FROZEN!", "snd": "ab_freeze", "shake": 0.3},
	"slam": {"text": "SLAM!", "snd": "ab_boom", "shake": 0.45},
	"slam_wall": {"text": "WALL SLAM!", "snd": "ab_boom", "shake": 0.6},
	"curse": {"text": "CURSED!", "snd": "ab_magic", "shake": 0.2},
	"bloodbite": {"text": "LIFESTEAL!", "snd": "ab_heal", "shake": 0.2},
	"refuel": {"text": "REFUELLED!", "snd": "ab_heal", "shake": 0.2},
	"spikes": {"text": "SPIKED!", "snd": "ab_shield", "shake": 0.25},
	"well": {"text": "SINGULARITY!", "snd": "ab_magic", "shake": 0.35},
	"strike": {"text": "KABOOM!", "snd": "ab_boom", "shake": 0.5},
	"iaido": {"text": "CRITICAL!", "snd": "ab_shield", "shake": 0.45},
	"ambush": {"text": "AMBUSH!", "snd": "ab_warp", "shake": 0.35},
	"overpressure": {"text": "", "snd": "ab_wind", "shake": 0.3},
}

## Seconds a one-shot ability keeps its aura and stream going after it fires.
const AFTERGLOW: float = 1.5

var world: SimWorld
var fx: FxLayer
var player: SimBody
## Sound and vibration on (off for the main-menu backdrop).
var feedback: bool = true
## Below 1 in slow motion (set by Match).
var speed: float = 1.0

var _time: float = 0.0
var _top: Node2D
var _font: Font
var _tex: Dictionary = {}
var _state: Dictionary = {}  # body id -> {"emit": CPUParticles2D, "recent": float, "live": bool, "drop": float}
var _splats: Array[Dictionary] = []


func _ready() -> void:
	_font = UiKit.font()
	_tex["dot"] = _dot_texture(32, 1.0)
	_tex["blob"] = _dot_texture(32, 3.0)
	_tex["glow"] = _dot_texture(96, 1.6)
	_tex["ring"] = _ring_texture(32)
	_tex["shard"] = _shard_texture()
	_tex["star"] = _star_texture(32)
	_tex["plus"] = _plus_texture(32)
	_top = Node2D.new()
	_top.z_index = 30
	add_child(_top)


static func style(id: String) -> Dictionary:
	return STYLES.get(id, STYLES["robo"])


# --- Events from Match -------------------------------------------------------------

## The body's ability button was used (armed abilities: armed; the rest: fired).
func on_used(body: SimBody) -> void:
	var st: Dictionary = style(body.character_id)
	var mine: bool = body == player
	var armed: bool = body.armed
	_get_state(body)["recent"] = 0.0 if armed else AFTERGLOW
	_burst(body.position, body.radius, st, 1.0 if not armed else 0.6)
	var name_text: String = CharacterAbility.display_name(body.character_id) + ("" if armed else "!")
	if mine:
		# Your own: the centre-screen banner names it, and it pops above you too
		callout(body.position, "LAUNCH TO USE" if armed else name_text, st["a"], false)
	else:
		callout(body.position, name_text, st["a"], false)
	if body.character_id == "toxic":
		_goo_splash(body.position, st)
	if feedback:
		Sound.play("ab_power", 0.9 if mine else 0.35, 1.0 if not armed else 0.85)
		Sound.play_varied(st["snd"], 1.0 if mine else 0.45, 1.0, 0.05)
		if mine:
			Haptics.ability()
	punch.emit(0.3 if mine else 0.1, 0.05 if mine else 0.0)


## An armed body just launched with its ability: the big "go" moment.
func on_launched(body: SimBody) -> void:
	if not body.flight_effect:
		return
	var st: Dictionary = style(body.character_id)
	var mine: bool = body == player
	_burst(body.position, body.radius, st, 1.0)
	if fx != null:
		fx.ring(body.position, st["a"], body.radius, body.radius + 160.0, 0.45, 14.0)
	if body.character_id == "shadow" and not mine:
		return  # Vanish must stay hidden from everyone else
	var go: String = st.get("go", CharacterAbility.display_name(body.character_id) + "!")
	callout(body.position, go, st["a"], mine)
	if feedback:
		Sound.play_varied(st["snd"], 1.0 if mine else 0.5, 1.0, 0.04)
		if mine:
			Haptics.ability()
	punch.emit(0.45 if mine else 0.15, 0.06 if mine else 0.0)


## Something an ability did (SimWorld.ability_effect).
func on_effect(kind: String, source: SimBody, target: SimBody, point: Vector2) -> void:
	var st: Dictionary = style(source.character_id)
	if not FINISHERS.has(kind):
		return
	var f: Dictionary = FINISHERS[kind]
	var where: Vector2 = target.position if target != null else point
	var involves_player: bool = source == player or target == player
	_burst(where, 60.0, st, 1.3)
	if fx != null:
		fx.flash(where, 140.0, st["a"].lightened(0.3), 0.3)
		fx.ring(where, st["a"], 30.0, 260.0, 0.5, 18.0)
		fx.ring(where, Color.WHITE, 20.0, 170.0, 0.35, 10.0)
	if kind == "stampede":
		_stampede_hit(source, point, st)
	if f["text"] != "":
		callout(where + Vector2(0, -40), f["text"], st["b"] if kind == "stampede" else st["a"], involves_player)
	if feedback:
		Sound.play_varied(f["snd"], 1.0 if involves_player else 0.55, 1.0, 0.05)
		if involves_player:
			Haptics.pulse(int(80 + 160 * float(f["shake"])), 1.0)
	punch.emit(float(f["shake"]) * (1.0 if involves_player else 0.5), 0.05 if involves_player else 0.02)


## Big pop-up words at a world position.
func callout(pos: Vector2, text: String, color: Color, big: bool, sub: String = "") -> void:
	var box := Node2D.new()
	box.position = pos + Vector2(0, -150.0)
	box.scale = Vector2(0.2, 0.2)
	_top.add_child(box)
	var size: int = 76 if big else 50
	var label := _label(text, size, color.lightened(0.25), 14)
	box.add_child(label)
	if sub != "":
		var small := _label(sub, 30, Color.WHITE, 8)
		small.position.y += size * 0.85
		box.add_child(small)
	# Keep the whole text on screen, even at the top of its pop
	var half: float = label.get_minimum_size().x * 0.625 + 12.0
	var seen: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	if seen.size.x > half * 2.0:
		box.position.x = clampf(box.position.x, seen.position.x + half, seen.end.x - half)
	box.position.y = maxf(box.position.y, seen.position.y + 130.0)
	var tw: Tween = box.create_tween()
	tw.tween_property(box, "scale", Vector2(1.25, 1.25), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(0.75 if big else 0.5)
	tw.set_parallel(true)
	tw.tween_property(box, "position:y", box.position.y - 90.0, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(box, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(box.queue_free)


## Takes down the pop-up words (the last knockout has its own lettering).
func clear_callouts() -> void:
	for box: Node in _top.get_children():
		box.queue_free()


# --- Per frame ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if world == null:
		return
	delta *= speed
	_time += delta
	for body: SimBody in world.bodies:
		var s: Dictionary = _get_state(body)
		s["recent"] = maxf(0.0, float(s["recent"]) - delta)
		var live: float = live_level(body) if body.alive else 0.0
		var em: CPUParticles2D = s["emit"]
		em.position = body.position
		em.emitting = live > 0.0
		var st: Dictionary = style(body.character_id)
		# Toxic leaks puddles of toxic waste while its pool is alive
		if live > 0.0 and st.get("drops", false):
			s["drop"] = float(s["drop"]) - delta
			if float(s["drop"]) <= 0.0:
				s["drop"] = 0.09 if not body.at_rest else 0.35
				var off := Vector2.from_angle(randf() * TAU) * randf() * body.radius * 0.7
				_splats.append({"pos": body.position + off, "r": randf_range(14.0, 30.0) * (1.4 if not body.at_rest else 1.0),
					"t": 0.0, "life": 2.6, "color": st["a"] if randf() < 0.6 else st["b"]})
		# The bull's charge rumbles the phone the whole way
		if body == player and feedback and body.flight_effect and not body.at_rest \
				and (body.character_id == "rammer" or body.character_id == "champ" or body.character_id == "steam"):
			Haptics.rumble(0.55 if body.character_id == "rammer" else 0.4)
			punch.emit(0.04, 0.0)
		elif body == player and feedback and live > 0.0 and body.character_id == "dash" and not body.at_rest:
			Haptics.rumble(0.35)
	for sp: Dictionary in _splats:
		sp["t"] = float(sp["t"]) + delta
	_splats = _splats.filter(func(sp: Dictionary) -> bool: return sp["t"] < sp["life"])
	queue_redraw()


## How strongly a body's ability is showing right now (0 = not at all).
func live_level(body: SimBody) -> float:
	if not world.tuning.abilities_enabled:
		return 0.0
	if body.is_hidden() and body != player:
		return 0.0  # never give away Vanish
	if body.armed:
		return 0.5
	if body.flight_effect and not body.at_rest:
		return 1.0
	var timer: float = maxf(maxf(maxf(body.shell_time, body.buzz_time), maxf(body.glide_time, body.groove_time)),
		maxf(maxf(body.scales_time, body.gum_time), maxf(body.bulwark_time, maxf(body.hot_time, body.frenzy_time))))
	if timer > 0.0 or body.repair_left > 0.0 or body.leak_time > 0.0:
		return 1.0
	if _get_state(body)["recent"] > 0.0:
		return 1.0
	for z: Dictionary in world.abilities.zones:
		if z["owner"] == body.id and (z["kind"] == "acid" or z["kind"] == "cloud" or z["kind"] == "bramble" or z["kind"] == "swarm"):
			return 0.8
	return 0.0


func _draw() -> void:
	if world == null:
		return
	# Toxic waste puddles under everything
	for sp: Dictionary in _splats:
		var k: float = float(sp["t"]) / float(sp["life"])
		var a: float = (1.0 - k) * minf(1.0, float(sp["t"]) * 10.0)
		var c: Color = sp["color"]
		var r: float = float(sp["r"]) * (0.6 + 0.4 * minf(1.0, float(sp["t"]) * 6.0))
		draw_circle(sp["pos"], r, Color(c, 0.55 * a))
		draw_circle(sp["pos"] + Vector2(r * 0.25, -r * 0.25), r * 0.35, Color(c.lightened(0.5), 0.5 * a))
	var glow: Texture2D = _tex["glow"]
	for body: SimBody in world.bodies:
		if not body.alive:
			continue
		var live: float = live_level(body)
		if live <= 0.0:
			continue
		var st: Dictionary = style(body.character_id)
		var ca: Color = st["a"]
		var cb: Color = st["b"]
		if st.get("rainbow", false):
			ca = Color.from_hsv(fmod(_time * 0.6, 1.0), 0.8, 1.0)
			cb = Color.from_hsv(fmod(_time * 0.6 + 0.5, 1.0), 0.8, 1.0)
		var pos: Vector2 = body.position
		var r: float = body.radius
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0 + body.id)
		var size: float = r * 2.0 * (2.3 + 0.35 * pulse) * (0.75 + 0.25 * live)
		draw_texture_rect(glow, Rect2(pos - Vector2(size, size) / 2.0, Vector2(size, size)), false, Color(ca, 0.55 + 0.25 * pulse))
		# Spinning dashed ring: "this ability is on"
		var ring_r: float = r + 26.0 + 6.0 * pulse
		for i: int in 8:
			var a0: float = _time * 3.0 + TAU * i / 8.0
			draw_arc(pos, ring_r, a0, a0 + TAU / 16.0, 8, Color(0, 0, 0, 0.6), 12.0, true)
			draw_arc(pos, ring_r, a0, a0 + TAU / 16.0, 8, Color(cb.lightened(0.3), 0.95), 7.0, true)
		var moving: bool = not body.at_rest and body.velocity.length() > 60.0
		if moving and body.flight_effect:
			_draw_speed_lines(body, ca, cb)
		_draw_signature(body, String(st.get("sig", "")), ca, cb, live, moving)


## Streaks behind a body that is flying with its ability.
func _draw_speed_lines(body: SimBody, ca: Color, cb: Color) -> void:
	var dir: Vector2 = body.velocity.normalized()
	var side: Vector2 = dir.orthogonal()
	var speed_k: float = clampf(body.velocity.length() / maxf(1.0, world.tuning.max_launch_speed), 0.2, 1.0)
	for i: int in 9:
		var k: float = fmod(_time * 7.0 + i * 0.37, 1.0)
		var off: float = (float(i) / 8.0 - 0.5) * body.radius * 2.2
		var start: Vector2 = body.position - dir * (body.radius + 10.0 + k * 40.0) + side * off
		var length: float = (90.0 + 160.0 * speed_k) * (1.0 - absf(float(i) / 8.0 - 0.5))
		var col: Color = ca if i % 2 == 0 else cb
		draw_line(start, start - dir * length, Color(col, 0.75 * (1.0 - k * 0.6)), 6.0 - 3.0 * k, true)


## Stampede: blazing horns and a bow wave in front of the charging bull.
func _draw_charge(body: SimBody, ca: Color, cb: Color) -> void:
	var dir: Vector2 = body.velocity.normalized()
	var side: Vector2 = dir.orthogonal()
	var p: Vector2 = body.position
	var r: float = body.radius
	var flick: float = 0.85 + 0.15 * sin(_time * 40.0)
	# Hot wedge of air in front
	var tip: Vector2 = p + dir * r * 2.6 * flick
	draw_colored_polygon(PackedVector2Array([tip, p + side * r * 1.5, p - side * r * 1.5]), Color(ca, 0.45))
	draw_colored_polygon(PackedVector2Array([p + dir * r * 2.0 * flick, p + side * r * 0.9, p - side * r * 0.9]), Color(cb, 0.55))
	# Two horns
	for sgn: float in [-1.0, 1.0]:
		var base: Vector2 = p + side * sgn * r * 0.75 + dir * r * 0.3
		var mid: Vector2 = base + dir * r * 0.9 + side * sgn * r * 0.55
		var horn_tip: Vector2 = mid + dir * r * 0.9 - side * sgn * r * 0.2
		var w: Vector2 = dir * 12.0
		draw_colored_polygon(PackedVector2Array([base - w, mid + side * sgn * 10.0, horn_tip, mid - side * sgn * 10.0, base + w]), Color(1.0, 0.95, 0.85))
		draw_polyline(PackedVector2Array([base, mid, horn_tip]), Color(ca, 0.9), 5.0, true)
	# Bow-wave arcs
	for i: int in 3:
		var k: float = fmod(_time * 4.0 + i / 3.0, 1.0)
		var rr: float = r * (1.3 + k * 1.4)
		var ang: float = dir.angle()
		draw_arc(p, rr, ang - 0.9, ang + 0.9, 18, Color(cb, 0.8 * (1.0 - k)), 8.0 * (1.0 - k) + 2.0, true)


# --- Signature looks: one bold shape per character, drawn while live -------------

func _draw_signature(body: SimBody, sig: String, ca: Color, cb: Color, live: float, moving: bool) -> void:
	var p: Vector2 = body.position
	var r: float = body.radius
	var dir: Vector2 = body.velocity.normalized() if moving else Vector2.from_angle(_time * 1.5)
	var side: Vector2 = dir.orthogonal()
	var t: float = _time + body.id * 0.37
	match sig:
		"horns":
			if moving and body.flight_effect:
				_draw_charge(body, ca, cb)
			else:
				# Pawing the ground: a hot ring and two glowing horns pointing at the aim
				for sgn: float in [-1.0, 1.0]:
					var base: Vector2 = p + Vector2(sgn * r * 0.7, -r * 0.6)
					var tip: Vector2 = base + Vector2(sgn * r * 0.7, -r * 0.9)
					draw_line(base, tip, Color(1.0, 0.95, 0.85), 12.0, true)
					draw_line(base, tip, Color(ca, 0.9), 5.0, true)
		"jet":
			# Twin exhaust flames behind (or spinning when stopped)
			for i: int in 3:
				var flick: float = 0.7 + 0.3 * sin(t * 37.0 + i * 2.1)
				var off: Vector2 = side * (float(i) - 1.0) * r * 0.55
				var base: Vector2 = p - dir * r * 0.8 + off
				var tip: Vector2 = base - dir * r * (1.6 + 0.8 * flick) * (1.3 if i == 1 else 1.0)
				draw_colored_polygon(PackedVector2Array([base + side * 14.0, tip, base - side * 14.0]), Color(ca, 0.85))
				draw_colored_polygon(PackedVector2Array([base + side * 7.0, base.lerp(tip, 0.6), base - side * 7.0]), Color(1.0, 1.0, 0.9, 0.9))
		"shield":
			# Rotating armour plates
			for i: int in 6:
				var a: float = t * 1.2 + TAU * i / 6.0
				var c: Vector2 = p + Vector2.from_angle(a) * (r + 22.0)
				var pts := PackedVector2Array()
				for k: int in 6:
					pts.append(c + Vector2.from_angle(a + TAU * k / 6.0) * 16.0)
				draw_colored_polygon(pts, Color(cb, 0.85))
				pts.append(pts[0])
				draw_polyline(pts, Color(ca.lightened(0.4), 1.0), 3.0, true)
		"arcs":
			# Crackling arcs jumping around the token
			var seed_i: int = int(t * 18.0)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_i * 7919 + body.id
			for i: int in 4:
				var a0: float = rng.randf() * TAU
				var pts := PackedVector2Array()
				for k: int in 6:
					var rr: float = r + 8.0 + rng.randf() * 46.0
					pts.append(p + Vector2.from_angle(a0 + k * 0.28) * rr)
				draw_polyline(pts, Color(ca, 0.95), 6.0, true)
				draw_polyline(pts, Color(1, 1, 1, 0.95), 2.0, true)
		"flames":
			# Ring of tall flickering flame tongues
			for i: int in 14:
				var a: float = TAU * i / 14.0 + t * 0.8
				var d := Vector2.from_angle(a)
				var h: float = r * (0.7 + 0.5 * (0.5 + 0.5 * sin(t * 23.0 + i * 1.9)))
				var base: Vector2 = p + d * (r + 2.0)
				draw_colored_polygon(PackedVector2Array([base + d.orthogonal() * 12.0, base + d * h - dir * 10.0, base - d.orthogonal() * 12.0]), Color(ca, 0.85))
				draw_colored_polygon(PackedVector2Array([base + d.orthogonal() * 6.0, base + d * h * 0.55, base - d.orthogonal() * 6.0]), Color(cb.lightened(0.4), 0.95))
		"crystals":
			# Ice spikes growing out of the token
			for i: int in 9:
				var a: float = TAU * i / 9.0 + 0.2
				var d := Vector2.from_angle(a)
				var h: float = r * (0.8 + 0.3 * float(i % 3))
				var base: Vector2 = p + d * r
				draw_colored_polygon(PackedVector2Array([base + d.orthogonal() * 10.0, base + d * h, base - d.orthogonal() * 10.0]), Color(ca, 0.9))
				draw_line(base, base + d * h, Color(1, 1, 1, 0.9), 2.0, true)
		"drip":
			# Waste oozing out of the token in heavy drips
			for i: int in 7:
				var a: float = TAU * i / 7.0 + 0.4
				var d := Vector2.from_angle(a)
				var k: float = fmod(t * 1.3 + i * 0.29, 1.0)
				var c: Vector2 = p + d * (r * 0.9 + k * 46.0)
				var dr: float = 15.0 * (1.0 - k * 0.5)
				draw_circle(c, dr + 4.0, Color(0.05, 0.1, 0.0, 0.9 * (1.0 - k * 0.6)))
				draw_circle(c, dr, Color(ca, 1.0 - k * 0.6))
				draw_circle(c + Vector2(-4, -4), 4.5, Color(1, 1, 1, 0.7 * (1.0 - k)))
			if body.character_id == "toxic":
				# Hazard warning ring around Toxic while it leaks
				draw_arc(p, r + 14.0, 0.0, TAU, 56, Color(0.05, 0.05, 0.0, 0.95), 18.0, true)
				for i: int in 16:
					if i % 2 == 0:
						var a0: float = -t * 2.0 + TAU * i / 16.0
						draw_arc(p, r + 14.0, a0, a0 + TAU / 16.0, 6, Color(1.0, 0.85, 0.05), 14.0, true)
			else:
				draw_arc(p, r + 6.0, 0.0, TAU, 40, Color(cb, 0.95), 9.0, true)
		"vortex":
			# Spiral arms swirling around the token
			for arm: int in 4:
				var pts := PackedVector2Array()
				for k: int in 14:
					var f: float = float(k) / 13.0
					pts.append(p + Vector2.from_angle(t * 4.0 + arm * TAU / 4.0 + f * 2.6) * (r * 0.9 + f * r * 1.3))
				draw_polyline(pts, Color(ca if arm % 2 == 0 else cb, 0.85), 7.0, true)
		"orbit":
			# Icons circling the token
			var tex: Texture2D = _tex["star"]
			if body.character_id == "robo":
				tex = _tex["plus"]
			elif body.character_id == "spore" or body.character_id == "candy":
				tex = _tex["ring"]
			elif body.character_id == "hive":
				tex = _tex["blob"]
			for i: int in 6:
				var a: float = t * 3.0 + TAU * i / 6.0
				var c: Vector2 = p + Vector2(cos(a), sin(a) * 0.85) * (r + 34.0)
				var sz: float = 30.0 + 6.0 * sin(t * 6.0 + i)
				var col: Color = ca if i % 2 == 0 else cb
				if body.character_id == "disco":
					col = Color.from_hsv(fmod(t * 0.7 + i / 6.0, 1.0), 0.8, 1.0)
				draw_texture_rect(tex, Rect2(c - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), false, col)
		"cracks":
			# Jagged cracks in the floor around it
			var rng2 := RandomNumberGenerator.new()
			rng2.seed = body.id * 31 + 5
			for i: int in 8:
				var a: float = TAU * i / 8.0 + rng2.randf() * 0.4
				var pts := PackedVector2Array([p + Vector2.from_angle(a) * r])
				var cur: Vector2 = pts[0]
				var grow: float = 0.6 + 0.4 * sin(t * 5.0 + i)
				for k: int in 4:
					cur += Vector2.from_angle(a + rng2.randf_range(-0.5, 0.5)) * 22.0 * grow
					pts.append(cur)
				draw_polyline(pts, Color(0.1, 0.05, 0.0, 0.8), 8.0, true)
				draw_polyline(pts, Color(ca, 0.95), 3.5, true)
		"crosshair":
			# Big targeting reticle on the marked spot (or around itself)
			var aim: Vector2 = p
			for z: Dictionary in world.abilities.zones:
				if z["kind"] == "strike" and z["owner"] == body.id:
					aim = z["pos"]
			var rr: float = 70.0 + 10.0 * sin(t * 10.0)
			draw_arc(aim, rr, 0.0, TAU, 40, Color(ca, 0.95), 6.0, true)
			for i: int in 4:
				var d := Vector2.from_angle(TAU * i / 4.0 + t)
				draw_line(aim + d * (rr - 24.0), aim + d * (rr + 24.0), Color(ca, 0.95), 6.0, true)
			if aim != p:
				draw_dashes(p, aim, ca)


func draw_dashes(from: Vector2, to: Vector2, col: Color) -> void:
	var length: float = from.distance_to(to)
	var d: Vector2 = (to - from) / maxf(1.0, length)
	var k: float = fmod(_time * 120.0, 40.0)
	while k < length:
		draw_line(from + d * k, from + d * minf(k + 20.0, length), Color(col, 0.7), 4.0, true)
		k += 40.0


# --- Bursts ------------------------------------------------------------------------

func _burst(pos: Vector2, radius: float, st: Dictionary, strength: float) -> void:
	var preset: Dictionary = PRESETS[st["p"]]
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _tex[preset["tex"]]
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = int(32 * strength)
	p.lifetime = 0.6
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.6
	p.initial_velocity_min = 450.0 * strength
	p.initial_velocity_max = 1100.0 * strength
	p.damping_min = 700.0
	p.damping_max = 1100.0
	p.scale_amount_min = float(preset["s"].x) * 0.7
	p.scale_amount_max = float(preset["s"].y) * 0.9
	if preset.get("spin", false):
		p.angular_velocity_min = -540.0
		p.angular_velocity_max = 540.0
		p.angle_max = 360.0
	p.color_ramp = _ramp(st, 0.4)
	_top.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	if fx != null:
		fx.flash(pos, radius * 1.6 * strength, Color(st["a"]).lightened(0.4), 0.25)
		fx.ring(pos, st["a"], radius, radius + 220.0 * strength, 0.5, 16.0)
		fx.ring(pos, st["b"], radius, radius + 120.0 * strength, 0.35, 8.0)


## Toxic's pool goes down with a big splash of waste flung outwards.
func _goo_splash(pos: Vector2, st: Dictionary) -> void:
	for i: int in 14:
		var d := Vector2.from_angle(TAU * i / 14.0 + randf() * 0.3)
		_splats.append({"pos": pos + d * randf_range(60.0, 170.0), "r": randf_range(18.0, 36.0), "t": 0.0,
			"life": 3.0, "color": st["a"] if i % 2 == 0 else st["b"]})


## The bull ploughs through: debris, flame and a huge shock ring.
func _stampede_hit(bull: SimBody, point: Vector2, st: Dictionary) -> void:
	if fx == null:
		return
	fx.sparks(point, st["a"], st["b"], 1.0)
	fx.dust(point, 1.0)
	fx.ring(point, st["a"], 40.0, 420.0, 0.6, 24.0)
	var dir: Vector2 = bull.velocity.normalized()
	fx.launch_puff(point, -dir, 1.0, st["b"])


# --- Emitters ----------------------------------------------------------------------

func _get_state(body: SimBody) -> Dictionary:
	if not _state.has(body.id):
		_state[body.id] = {"emit": _make_emitter(body), "recent": 0.0, "drop": 0.0}
	return _state[body.id]


func _make_emitter(body: SimBody) -> CPUParticles2D:
	var st: Dictionary = style(body.character_id)
	var preset: Dictionary = PRESETS[st["p"]]
	var p := CPUParticles2D.new()
	p.texture = _tex[preset["tex"]]
	p.amount = int(preset["amount"])
	p.lifetime = float(preset["life"])
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = body.radius * 0.85
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = float(preset["v"].x)
	p.initial_velocity_max = float(preset["v"].y)
	p.damping_min = float(preset.get("damp", 60.0))
	p.damping_max = float(preset.get("damp", 60.0)) * 1.5
	p.scale_amount_min = float(preset["s"].x)
	p.scale_amount_max = float(preset["s"].y)
	if preset.get("spin", false):
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		p.angle_max = 360.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	p.color_ramp = _ramp(st, 0.3)
	if st.get("rainbow", false):
		p.hue_variation_min = -1.0
		p.hue_variation_max = 1.0
	add_child(p)
	return p


# --- Textures ----------------------------------------------------------------------

## Particle colour over life: hot light start, ability colour, fade out.
func _ramp(st: Dictionary, light: float) -> Gradient:
	var a: Color = st["a"]
	var b: Color = st["b"]
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	grad.colors = PackedColorArray([b.lightened(light), a, Color(a, 0.0)])
	return grad


func _label(text: String, size: int, color: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", outline)
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	l.position = Vector2(-w / 2.0 - outline / 2.0, -size / 2.0)
	return l


## Soft round dot; `hard` > 1 gives a firmer edge (goo blobs).
func _dot_texture(size: int, hard: float) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x - c, y - c).length() / c
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * hard, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _ring_texture(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x - c, y - c).length() / c
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - absf(d - 0.8) * 6.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _shard_texture() -> Texture2D:
	var w: int = 24
	var h: int = 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			var half: float = (1.0 - float(x) / w) * h / 2.0
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if absf(y - (h - 1) / 2.0) <= half else 0.0))
	return ImageTexture.create_from_image(img)


func _star_texture(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var v := Vector2(x - c, y - c)
			var ang: float = v.angle()
			var edge: float = c * (0.45 + 0.55 * pow(absf(cos(ang * 2.5)), 3.0))
			img.set_pixel(x, y, Color(1, 1, 1, clampf((edge - v.length()) / 2.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _plus_texture(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var on: bool = (absf(x - c) < size * 0.14 and absf(y - c) < size * 0.42) \
				or (absf(y - c) < size * 0.14 and absf(x - c) < size * 0.42)
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if on else 0.0))
	return ImageTexture.create_from_image(img)
