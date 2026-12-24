extends Node
## Debug-only: plays the heaviest screens and prints what a frame costs (D-095).
## Run (needs a display, e.g. xvfb-run); --fixed-fps makes every run play the same
## number of steps however slow the machine is:
##   godot --path . --resolution 2340x1080 --fixed-fps 60 --disable-vsync -- --perf --only=battle,abilities --level=low
## Processor time is only comparable between runs on the same machine. Draw calls,
## triangles and picture memory are the same on every device.
## --hide=_hud,_trap_view leaves out parts of the match, to see what each one costs.
## --shots=<dir> saves the last frame of each scene.

const FRAMES: int = 360

var _main: Node
var _only: PackedStringArray = []
var _hide: PackedStringArray = []
var _shots: String = ""


func _ready() -> void:
	_main = get_parent()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--hide="):
			_hide = arg.trim_prefix("--hide=").split(",")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg == "--level=low":
			GameSettings.graphics = Graphics.LOW
	if GameSettings.graphics != Graphics.LOW:
		GameSettings.graphics = Graphics.HIGH
	_run.call_deferred()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _wanted(scene: String) -> bool:
	return _only.is_empty() or scene in _only


func _run() -> void:
	seed(7)
	PlayerProfile.data.counters["matches"] = 5
	print("%-12s %8s %8s %8s %8s %9s %8s" % ["scene", "ms", "p95 ms", "draws", "tris", "pic MB", "nodes"])
	if _wanted("menu"):
		_main.show_menu()
		await _measure("menu")
	if _wanted("heroes"):
		_main.show_heroes()
		await _measure("heroes")
	if _wanted("battle"):
		await _battle(GameSettings.PAINT_OFF)
		await _measure("battle")
	if _wanted("abilities"):
		await _battle(GameSettings.PAINT_OFF)
		await _measure("abilities", true)
	if _wanted("capture"):
		await _battle(GameSettings.PAINT_CAPTURE)
		await _measure("capture")
	if _wanted("session"):
		await _session()
	get_tree().quit()


## Picture memory after a long sitting: every hero looked at, then battles
## against all of them, then back to the title screen.
func _session() -> void:
	for path: String in GameArt.preload_paths():
		GameArt.keep(path, load(path))
	_main.show_heroes()
	await _frames(120)
	for id: String in CharacterRoster.ids():
		GameArt.pose(id)
	await _frames(2)
	_memory("heroes seen")
	var ids: Array[String] = CharacterRoster.ids()
	for round: int in 5:
		GameSettings.opponent_count = 7
		GameSettings.arena_id = String(ArenaLayout.ARENAS[round]["id"])
		GameSettings.cast.assign(ids.slice(round * 7, round * 7 + 7))
		_main.start_match()
		await _frames(200)
		for id: String in GameSettings.cast:
			GameArt.emotes(id)
	await _frames(2)
	_memory("in battle")
	_main.show_menu()
	await _frames(200)
	_memory("title screen")


func _memory(moment: String) -> void:
	print("%-12s %9.1f pic MB" % [moment, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])


## Eight fighters who can't be knocked out, so the scene stays as busy as it starts.
func _battle(mode: int) -> void:
	GameSettings.opponent_count = 7
	GameSettings.player_character = "rammer"
	GameSettings.arena_id = "stone_ruins"
	GameSettings.paint_mode = mode
	GameSettings.cast.assign(["volt", "blaze", "toxic", "spike", "frost", "void", "disco"])
	seed(7)
	_main.start_match()
	while not _main.current_screen() is Match or (_main.current_screen() as Match).world == null:
		await _frames(1)
	var game: Match = _main.current_screen()
	for i: int in game.bots.size():  # the same battle every time
		game.bots[i] = BotBrain.new(game.world, game.bots[i].body_id, 100 + i)
	await _frames(300)
	for part: String in _hide:
		var node: Variant = game.get(part)
		if node is Node:
			(node as Node).set_process(false)
			(node as Node).set("visible", false)


func _measure(scene: String, abilities: bool = false) -> void:
	if not (_main.current_screen() is Match):
		await _frames(120)
	var times := PackedFloat32Array()
	var draws: float = 0.0
	var tris: float = 0.0
	var last: int = Time.get_ticks_usec()
	for i: int in FRAMES:
		if _main.current_screen() is Match:
			for b: SimBody in (_main.current_screen() as Match).world.bodies:
				b.health = b.max_health * 0.8
				if abilities:
					b.ability_wait = 0.0
					if i % 90 == b.id * 10:
						(_main.current_screen() as Match).world.use_ability(b.id)
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var sum: float = 0.0
	for t: float in times:
		sum += t
	times.sort()
	print("%-12s %8.2f %8.2f %8d %8d %9.1f %8d" % [scene, sum / times.size(), times[int(times.size() * 0.95)],
		roundi(draws / FRAMES), roundi(tris / FRAMES), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	if "--parts" in OS.get_cmdline_user_args() and _main.current_screen() is Match:
		await _parts(_main.current_screen() as Match)
	if _shots != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, scene])


## Which parts of a frozen moment need how many draw calls.
func _parts(game: Match) -> void:
	get_tree().paused = true
	await _frames(2)
	var parts: Array[Node] = game._content.get_children()
	parts.append_array(game._hud._root.get_children())
	var line: PackedStringArray = []
	for node: Node in parts:
		if not node is CanvasItem or not (node as CanvasItem).visible:
			continue
		var all: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		(node as CanvasItem).visible = false
		await _frames(3)
		var without: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		(node as CanvasItem).visible = true
		await _frames(3)
		if all - without > 0.0:
			var script: Script = node.get_script()
			line.append("%s %d" % [script.get_global_name() if script != null else node.get_class(), roundi(all - without)])
	print("  parts: ", ", ".join(line))
	get_tree().paused = false
