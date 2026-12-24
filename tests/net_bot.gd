extends Node
## Plays an online match by itself, for testing two or more app windows against
## a local server (D-037). Start the app with:
##   godot --path . -- --net-bot [--host] [--addr=127.0.0.1] [--name=ANA] [--shots=DIR] [--quit-after=90]
## With --room=create it opens a private room from the ONLINE screen, writes
## the code to --code-file and starts once someone joins; --room=join reads
## that file and joins. Otherwise it joins quick match, aims at the nearest opponent whenever it can launch,
## With --rewards (and --account-server, --official-server) it plays for an account
## and waits at the end until the server has paid for the match.
## With --report it reports and blocks everyone it met once the match is over.
## saves a screenshot every few seconds to DIR, and quits after the results.

var _addr: String = "127.0.0.1"
var _shots: String = ""
var _quit_after: float = 120.0
var _clock: float = 0.0
var _shot_clock: float = 0.0
var _shot_index: int = 0
var _requested: bool = false
var _results_clock: float = -1.0
var _rng := RandomNumberGenerator.new()
var _room: String = "quick"
var _seats: int = NetProtocol.QUICK_DEFAULT  # --seats=2, 4 or 8
var _code_file: String = "user://net_bot_code.txt"
var _started_room: bool = false
var _asked_screen: bool = false
var _lobby_clock: float = 0.0
var _pick_after: float = 2.0  # --pick-after=SECONDS, to try things during the hero picks


var _rewards: bool = "--rewards" in OS.get_cmdline_user_args()


func _ready() -> void:
	_rng.randomize()
	Online.reconnecting_changed.connect(func(active: bool) -> void:
		print("[net-bot] ", "connection lost, reconnecting" if active else "reconnecting ended"))
	Online.match_lost.connect(func(text: String) -> void: print("[net-bot] match lost: ", text))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--addr="):
			_addr = arg.trim_prefix("--addr=")
		elif arg.begins_with("--name="):
			PlayerProfile.data.player_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--look="):  # avatar,border,title
			var ids: PackedStringArray = arg.trim_prefix("--look=").split(",")
			PlayerProfile.data.owned[ids[0]] = true
			PlayerProfile.data.avatar = ids[0]
			PlayerProfile.data.border = ids[1]
			PlayerProfile.data.title = ids[2]
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg.begins_with("--quit-after="):
			_quit_after = float(arg.trim_prefix("--quit-after="))
		elif arg == "--host":
			Online.host_here()  # server inside this app, like HOST ON THIS PHONE
		elif arg.begins_with("--room="):
			_room = arg.trim_prefix("--room=")
			_requested = _room == "none"  # only play a match we get back into (with --loading)
		elif arg.begins_with("--seats="):
			_seats = int(arg.trim_prefix("--seats="))
		elif arg.begins_with("--pick-after="):
			_pick_after = float(arg.trim_prefix("--pick-after="))
		elif arg.begins_with("--code-file="):
			_code_file = arg.trim_prefix("--code-file=")
		elif arg.begins_with("--fighter="):
			GameSettings.player_character = arg.trim_prefix("--fighter=")


func _process(delta: float) -> void:
	_clock += delta
	if _clock > _quit_after:
		get_tree().quit(2)
		return
	var main: Node = get_parent()
	var screen: Node = main.call("current_screen") if main.has_method("current_screen") else null
	if not _requested and _clock > 1.0 and (not _rewards or Account.is_all_sent()):
		_requested = _request(main)
	if _room == "create" and not _started_room and Online.lobby.get("players", []).size() >= 2:
		_started_room = true
		Online.client.start_room(1)
	if Online.is_picking():
		_pick(delta)
	if screen is Match and (screen as Match).net != null:
		_play(screen as Match)
	_shot_clock += delta
	if _shots != "" and _shot_clock > 3.0:
		_shot_clock = 0.0
		_shot_index += 1
		get_viewport().get_texture().get_image().save_jpg("%s/net_%02d.jpg" % [_shots, _shot_index], 0.85)


## Sends the first command. Rooms go through the ONLINE screen so it shows in shots.
func _request(main: Node) -> bool:
	GameSettings.server_address = _addr
	if _room == "quick":
		print("[net-bot] quick match on ", _addr)
		Online.request(_addr, [NetProtocol.C_QUICK, NetProtocol.MODE_ELIMINATION, "random", _seats])
		return true
	var current: Node = main.call("current_screen")
	if current is OnlineFighterScreen and _clock > 4.0:
		(current as OnlineFighterScreen).fighter.start_requested.emit()  # CONFIRM
		return false
	if not current is OnlineScreen:
		if not _asked_screen:
			_asked_screen = true
			main.call("show_online_fighter", true)  # like the menu's ONLINE button
		return false
	if _room == "create":
		print("[net-bot] creating a room on ", _addr)
		Online.lobby_changed.connect(func(info: Dictionary) -> void:
			var f := FileAccess.open(_code_file, FileAccess.WRITE)
			f.store_string(str(info.get("code", ""))), CONNECT_ONE_SHOT)
		Online.request(_addr, [NetProtocol.C_CREATE, NetProtocol.MODE_ELIMINATION, "random"])
		return true
	var code: String = FileAccess.get_file_as_string(_code_file).strip_edges()
	if code == "":
		return false
	print("[net-bot] joining room ", code)
	Online.request(_addr, [NetProtocol.C_JOIN, code])
	return true


## Locks in the hero it came with after a moment, or a free one if someone was faster.
func _pick(delta: float) -> void:
	var before: float = _lobby_clock
	_lobby_clock += delta
	if int(_lobby_clock) == int(before) or _lobby_clock < _pick_after:
		return
	var taken: Array[String] = []
	for p: Dictionary in Online.lobby["players"]:
		if p["locked"]:
			taken.append(p["character"])
	var free: Array[String] = HeroDraft.choices(Online.my_heroes(), taken)
	var hero: String = GameSettings.player_character
	Online.client.send_pick(hero if free.has(hero) else free[0], true, "")


func _play(game: Match) -> void:
	var world: SimWorld = game.world
	if world.finished:
		if _results_clock < 0.0:
			_results_clock = _clock
			var me: SimBody = game.player
			print("[net-bot] match over: winner=%s me=%s place=%d" % [
				world.winner.display_name if world.winner != null else "none", me.display_name, me.placement])
			print("[net-bot] heroes ", " ".join(world.bodies.map(func(b: SimBody) -> String: return b.character_id)))
			for id: int in game.looks():
				var look: Dictionary = game.looks()[id]
				print("[net-bot] look %s=%s,%s,%s" % [world.get_body(id).display_name, look["avatar"], look["border"], look["title"]])
			if "--report" in OS.get_cmdline_user_args():
				_report(game)
			if _rewards:
				_say_progress("phone")
		elif _rewards and not (Account.is_all_sent() and _clock - _results_clock > 1.0):
			return
		elif _rewards or _clock - _results_clock > 6.0:
			if _rewards:
				_say_progress("server")
			get_tree().quit(0)
		return
	var me: SimBody = game.player
	if me == null or not world.can_launch(me):
		return
	var best: SimBody = null
	for b: SimBody in world.bodies:
		if b != me and b.alive and (best == null or me.position.distance_to(b.position) < me.position.distance_to(best.position)):
			best = b
	if best != null and _rng.randf() < 0.05:
		Online.send_launch((best.position - me.position).normalized(), _rng.randf_range(0.7, 1.0))


func _report(game: Match) -> void:
	Online.client.reported.connect(func(_tag: String, taken: bool) -> void: print("[net-bot] report %s" % ("taken" if taken else "refused")))
	Online.client.send_report("AAAAAAAAAA", "cheat")  # nobody we met
	await get_tree().create_timer(0.6).timeout
	for r: Dictionary in Online.recent:
		Online.client.send_report(r["tag"], "cheat")
		PlayerProfile.block(r["tag"], r["name"])
		print("[net-bot] met %s, blocked %d" % [r["name"], PlayerProfile.data.blocked.size()])


func _say_progress(who: String) -> void:
	var p: PlayerProgress = PlayerProfile.data
	print("[net-bot] %s says matches=%d kos=%d damage=%d coins=%d trophies=%d record=%s receipt=%s" % [who, p.counters.get("matches", 0),
		p.counters.get("kos", 0), p.counters.get("damage", 0), p.coins, p.trophies, SaveData.digest(PlayerStats.all()).left(8), Online.mirror.setup.has("receipt")])
