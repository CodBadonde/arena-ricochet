class_name NetRoom
extends RefCounted
## One online match on the server (D-037): who is in it, and, once started, the
## authoritative SimWorld. Pure logic with no nodes or sockets, so it can be
## tested without a network. NetServer moves packets in and out: commands go
## in through the methods below, and messages to send pile up in `outbox`.

enum State { LOBBY, PICK, PLAYING, OVER, CLOSED }

const DEFAULT_TUNING_PATH: String = "res://resources/default_tuning.tres"

var code: String = ""
## Quick match rooms start by themselves and have no host.
var quick: bool = false
var mode: int = NetProtocol.MODE_ELIMINATION
## "random" picks one when the match starts.
var arena_id: String = "random"
## Set by a server that pays rewards (D-091): results are written down under it.
var receipt_id: String = ""
## Results to write down: {"account", "summary", "left", "away"}.
var receipts: Array[Dictionary] = []
var host_peer: int = 0
var state: State = State.LOBBY
## In join order: {"peer": int, "name": String, "character": String, "look": Dictionary, "body": int,
## "away": bool, "heroes": int (HeroDraft.mask), "account": String ("" = none),
## "items": Dictionary (HeroDraft)}. Away members lost their
## connection mid-match: a bot plays for them until they come back (D-043).
var members: Array[Dictionary] = []

## Who takes which hero, from `begin_pick` until the match (D-086).
var draft: HeroDraft
var world: SimWorld
var tick: int = 0
var countdown: float = 0.0
## Messages to send: [peer_ids (empty = everyone in the room), channel, message].
var outbox: Array[Array] = []

var _bots: Dictionary = {}  # body id -> BotBrain
var _emotes: EmoteBank
var _events: Array = []
var _snapshots_sent: int = 0
var _linger: float = 0.0
var _setup: Dictionary = {}  # what S_START said, for phones that come back
var _over_message: Array = []
var _abandoned: float = 0.0
var _rng := RandomNumberGenerator.new()
var _since_sent: float = 0.0


func _init(p_code: String, rng_seed: int = 0) -> void:
	code = p_code
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()


func has_peer(peer: int) -> bool:
	return member_index(peer) >= 0


func member_index(peer: int) -> int:
	for i: int in members.size():
		if int(members[i]["peer"]) == peer:
			return i
	return -1


func is_full() -> bool:
	return members.size() >= NetProtocol.MAX_PLAYERS


func add_member(peer: int, player_name: String, character: String, look: Dictionary = {}, heroes: int = -1, account: String = "", items: Variant = null) -> bool:
	if state != State.LOBBY or is_full() or has_peer(peer):
		return false
	members.append({"peer": peer, "name": player_name, "character": character, "look": look, "body": -1, "away": false, "heroes": heroes, "account": account, "items": items})
	if host_peer == 0 and not quick:
		host_peer = peer
	send_lobby()
	return true


## A phone lost its connection. From the hero picks on its seat is kept, and in
## the match a bot plays for it until `rejoin`. Returns false if there is no match to come back to.
func drop_member(peer: int) -> bool:
	var i: int = member_index(peer)
	if i < 0 or not (state in [State.PICK, State.PLAYING, State.OVER]):
		remove_member(peer)
		return false
	members[i]["away"] = true
	if state == State.PLAYING:
		_hand_to_bot(int(members[i]["body"]))
	return true


## The phone that was `old_peer` is back as `new_peer`: gives it its fighter and
## sends everything it needs to carry on from this moment.
func rejoin(old_peer: int, new_peer: int) -> bool:
	var i: int = member_index(old_peer)
	if i < 0 or not (state in [State.PICK, State.PLAYING, State.OVER]):
		return false
	var m: Dictionary = members[i]
	m["peer"] = new_peer
	m["away"] = false
	_abandoned = 0.0
	if host_peer == old_peer:
		host_peer = new_peer
	if state == State.PICK:
		draft.seat_of(old_peer)["peer"] = new_peer
		send_lobby()
		return true
	var body: SimBody = world.get_body(int(m["body"]))
	_bots.erase(body.id)
	body.is_bot = false
	var mine: Dictionary = _setup.duplicate(true)
	mine["you"] = body.id
	mine["resume"] = {"snapshot": snapshot(true), "paint": _paint_owners()}
	var to := PackedInt32Array([new_peer])
	outbox.append([to, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_START, mine]])
	if state == State.OVER:
		outbox.append([to, NetProtocol.CHANNEL_RELIABLE, _over_message])
	return true


## The whole floor as one byte per cell (owner + 2, so -2 and -1 fit).
func _paint_owners() -> PackedByteArray:
	var out := PackedByteArray()
	if world.paint != null:
		out.resize(world.paint.owners.size())
		for i: int in out.size():
			out[i] = world.paint.owners[i] + 2
	return out


func _hand_to_bot(body_id: int) -> void:
	_bots[body_id] = BotBrain.new(world, body_id, _rng.randi())
	world.get_body(body_id).is_bot = true


## A phone left for good. Its seat or fighter is handed to a bot.
func remove_member(peer: int) -> void:
	var i: int = member_index(peer)
	if i < 0:
		return
	var body_id: int = int(members[i]["body"])
	if state == State.PLAYING and countdown <= 0.0:
		_write_receipt(members[i], true)
	members.remove_at(i)
	if state == State.PLAYING and world != null and body_id >= 0:
		_hand_to_bot(body_id)
	elif state == State.PICK:
		draft.give_to_bot(peer)
	if host_peer == peer:
		host_peer = int(members[0]["peer"]) if not members.is_empty() and not quick else 0
	if members.is_empty():
		state = State.CLOSED
	elif state == State.LOBBY:
		send_lobby()


func set_character(peer: int, character: String) -> void:
	var i: int = member_index(peer)
	if i >= 0 and state == State.LOBBY and CharacterRoster.ids().has(character):
		members[i]["character"] = character
		send_lobby()


## A new look for someone waiting in the lobby, such as another skin.
func set_look(peer: int, look: Dictionary, heroes: int = -1, account: String = "", items: Variant = null) -> void:
	var i: int = member_index(peer)
	if i >= 0 and state == State.LOBBY:
		members[i].merge({"heroes": heroes, "account": account, "items": items}, true)
	if i >= 0 and state == State.LOBBY and members[i]["look"] != look:
		members[i]["look"] = look
		send_lobby()


func lobby_info(extra: Dictionary = {}) -> Dictionary:
	var players: Array = []
	if draft != null:
		players = draft.info(host_peer)
	else:
		for m: Dictionary in members:
			players.append({"peer": m["peer"], "name": m["name"], "character": m["character"], "look": m["look"], "host": int(m["peer"]) == host_peer})
	var info: Dictionary = {"code": code, "phase": "room", "quick": quick, "mode": mode, "arena": arena_id,
		"players": players, "max": NetProtocol.MAX_PLAYERS}
	if draft != null:
		info["phase"] = "ready" if draft.ready else "pick"
		info["time"] = maxf(0.0, draft.time_left)
	info.merge(extra, true)
	return info


func send_lobby(extra: Dictionary = {}) -> void:
	for m: Dictionary in members:
		var info: Dictionary = lobby_info(extra)
		info["you_host"] = int(m["peer"]) == host_peer
		outbox.append([PackedInt32Array([int(m["peer"])]), NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_LOBBY, info]])


# --- Starting --------------------------------------------------------------------

## Everyone is here: every member and `bots` computer fighters now pick heroes.
func begin_pick(bots: int) -> bool:
	if state != State.LOBBY or members.is_empty():
		return false
	bots = clampi(bots, 0, NetProtocol.MAX_PLAYERS - members.size())
	if members.size() + bots < NetProtocol.MIN_PLAYERS:
		bots = NetProtocol.MIN_PLAYERS - members.size()
	arena_id = ArenaLayout.by_id(arena_id).id  # "random" is drawn now, so people can pick for it
	draft = HeroDraft.new(_rng)
	for m: Dictionary in members:
		draft.add_player(int(m["peer"]), String(m["name"]), m["look"], String(m["character"]), int(m["heroes"]), m["items"])
	for i: int in bots:
		draft.add_bot()
	state = State.PICK
	_send_picks()
	return true


## A phone looks at a hero or locks it in. The next lobby message tells it
## whether that worked.
func pick(peer: int, hero: Variant, lock: Variant, skin: Variant) -> bool:
	if state != State.PICK or typeof(hero) != TYPE_STRING or typeof(lock) != TYPE_BOOL or typeof(skin) != TYPE_STRING:
		return false
	return draft.pick(peer, hero, lock, skin)


func _step_picks(dt: float) -> void:
	draft.step(dt)
	if draft.is_over():
		_begin_match()
		return
	_since_sent += dt
	if _since_sent >= (NetProtocol.PICK_SEND_EVERY if draft.changed else 1.0):
		_send_picks()


func _send_picks() -> void:
	_since_sent = 0.0
	draft.changed = false
	send_lobby()


## Straight into the match with the heroes everyone came with (tests).
func start(bots: int) -> bool:
	if not begin_pick(bots):
		return false
	draft.lock_everyone()
	_begin_match()
	return true


func _begin_match() -> void:
	var tuning: SimTuning = _server_tuning()
	var layout: ArenaLayout = ArenaLayout.by_id(arena_id)
	layout.enable_traps()
	layout.use_starts(draft.seats.size())
	world = SimWorld.new(layout, tuning)
	world.rng.seed = _rng.randi()
	var spawn_order: Array = range(layout.spawns.size())
	_shuffle(spawn_order)
	var setup_bodies: Array = []
	for i: int in draft.seats.size():
		var seat: Dictionary = draft.seats[i]
		var cid: String = seat["hero"]
		var bot: bool = seat["bot"]
		var spawn: int = spawn_order[i % spawn_order.size()]
		var body: SimBody = world.add_body(cid, bot, CharacterRoster.display_name(cid) if bot else String(seat["name"]), spawn)
		var entry: Dictionary = {"id": body.id, "character": cid, "name": body.display_name, "bot": bot, "spawn": spawn}
		if bot:
			_bots[body.id] = BotBrain.new(world, body.id, _rng.randi())
		else:
			entry["look"] = seat["look"]
			var m: Dictionary = members[member_index(int(seat["peer"]))]
			m["body"] = body.id
			if m["away"]:
				_hand_to_bot(body.id)
		setup_bodies.append(entry)
	draft = null
	if mode == NetProtocol.MODE_CAPTURE:
		world.start_capture()
	_connect_world()
	_emotes = EmoteBank.new(world, _rng.randi())
	_emotes.emoted.connect(func(b: SimBody, index: int) -> void: _event(["emote", b.id, index]))
	countdown = NetProtocol.COUNTDOWN
	state = State.PLAYING
	tick = 0
	var setup: Dictionary = {"arena": layout.id, "mode": mode, "bodies": setup_bodies, "code": code, "quick": quick,
		"tick_rate": NetProtocol.TICK_RATE, "countdown": countdown, "traps": true}
	if receipt_id != "":
		setup["receipt"] = receipt_id
	_setup = setup
	for m: Dictionary in members:
		var mine: Dictionary = setup.duplicate(true)
		mine["you"] = int(m["body"])
		outbox.append([PackedInt32Array([int(m["peer"])]), NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_START, mine]])


func _server_tuning() -> SimTuning:
	var base: SimTuning = load(DEFAULT_TUNING_PATH) as SimTuning
	return base.duplicate() as SimTuning if base != null else SimTuning.new()


func _shuffle(arr: Array) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _connect_world() -> void:
	world.launched.connect(func(b: SimBody) -> void: _event(["launched", b.id, b.velocity]))
	world.impact.connect(func(a: SimBody, b: SimBody, p: Vector2, s: float, da: float, db: float) -> void:
		_event(["impact", a.id, b.id, p, s, da, db]))
	world.wall_hit.connect(func(b: SimBody, p: Vector2, n: Vector2, s: float, bumper: bool) -> void:
		_event(["wall", b.id, p, n, s, bumper]))
	world.stopped.connect(func(b: SimBody) -> void: _event(["stopped", b.id]))
	world.eliminated.connect(func(b: SimBody, by: SimBody) -> void:
		_event(["out", b.id, by.id if by != null else -1, b.placement]))
	world.ability_used.connect(func(b: SimBody) -> void: _event(["ability", b.id, b.armed]))
	world.ability_effect.connect(func(kind: String, s: SimBody, t: SimBody, p: Vector2) -> void:
		_event(["effect", kind, s.id, t.id if t != null else -1, p]))
	world.trap_used.connect(func(kind: String, index: int, b: SimBody, p: Vector2) -> void:
		_event(["trap", kind, index, b.id, p]))


func _event(parts: Array) -> void:
	var e: Array = [tick]
	e.append_array(parts)
	_events.append(e)


# --- Commands from phones ------------------------------------------------------------

func launch(peer: int, dir: Variant, power: Variant) -> bool:
	var body: SimBody = _body_of(peer)
	if body == null or typeof(dir) != TYPE_VECTOR2 or not (typeof(power) in [TYPE_FLOAT, TYPE_INT]):
		return false
	var d: Vector2 = dir
	if not d.is_finite() or d.length_squared() < 0.0001:
		return false
	var p: float = float(power)
	if is_nan(p):
		return false
	return world.launch(body.id, d.normalized(), clampf(p, 0.0, 1.0))


func use_ability(peer: int, next_shot: Variant = false) -> bool:
	var body: SimBody = _body_of(peer)
	return body != null and world.use_ability(body.id, typeof(next_shot) == TYPE_BOOL and next_shot)


## Shown to everyone in the room. Refused while on cooldown or knocked out.
func emote(peer: int, index: Variant) -> bool:
	return _emotes != null and _emotes.request(_body_of(peer), index)


func _body_of(peer: int) -> SimBody:
	if state != State.PLAYING or world == null:
		return null
	var i: int = member_index(peer)
	if i < 0:
		return null
	return world.get_body(int(members[i]["body"]))


# --- Running ---------------------------------------------------------------------------

## One server step (1 / TICK_RATE seconds).
func step(dt: float) -> void:
	if state == State.OVER:
		_linger -= dt
		if _linger <= 0.0:
			state = State.CLOSED
		return
	if state == State.PICK:
		_step_picks(dt)
	if state != State.PLAYING:
		return
	_abandoned = _abandoned + dt if peers().is_empty() else 0.0
	if _abandoned > NetProtocol.ABANDONED_AFTER:
		state = State.CLOSED
		return
	if countdown > 0.0:
		countdown -= dt
		if countdown <= 0.0:
			world.running = true
	for brain: BotBrain in _bots.values():
		brain.update(dt)
	_emotes.update(dt)
	var was_finished: bool = world.finished
	world.step(dt)
	tick += 1
	if world.finished and not was_finished:
		_finish()
	elif tick % NetProtocol.SNAPSHOT_EVERY == 0:
		_flush()


func _flush() -> void:
	if world.paint != null:
		var changed: PackedInt32Array = world.paint.take_dirty()
		if not changed.is_empty():
			var cells := PackedInt32Array()
			var seen: Dictionary = {}
			for i: int in changed:
				if seen.has(i):
					continue
				seen[i] = true
				cells.append(i)
				cells.append(world.paint.owners[i])
			_event(["paint", cells])
	if not _events.is_empty():
		outbox.append([PackedInt32Array(), NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_EVENTS, _events]])
		_events = []
	_snapshots_sent += 1
	outbox.append([PackedInt32Array(), NetProtocol.CHANNEL_SNAPSHOT, snapshot(_snapshots_sent % NetProtocol.STATS_EVERY == 0)])


func snapshot(with_stats: bool) -> Array:
	var flags: int = (1 if world.running else 0) | (2 if world.finished else 0) | world.traps.pack_damage() << 2
	var bodies: Array = []
	for b: SimBody in world.bodies:
		bodies.append(NetProtocol.pack_body(b, with_stats))
	return [NetProtocol.S_SNAPSHOT, tick, flags, world.match_time, maxf(0.0, countdown), bodies, NetProtocol.pack_zones(world.abilities.zones)]


func _finish() -> void:
	_flush()
	var bodies: Array = []
	for b: SimBody in world.bodies:
		bodies.append(NetProtocol.pack_body(b, true))
	var winner_id: int = world.winner.id if world.winner != null else -1
	_over_message = [NetProtocol.S_OVER, tick, winner_id, bodies]
	outbox.append([PackedInt32Array(), NetProtocol.CHANNEL_RELIABLE, _over_message])
	for m: Dictionary in members:
		_write_receipt(m, false)
	state = State.OVER
	_linger = NetProtocol.ROOM_LINGER


## How the match went for one player, for their account. The same numbers the
## phone gets (Match), but nobody can change these.
func _write_receipt(m: Dictionary, left: bool) -> void:
	if receipt_id == "" or m["account"] == "" or (left and not quick):
		return
	var body: SimBody = world.get_body(int(m["body"]))
	var s: Dictionary = PlayerProgress.summary_from_match(world, body, mode == NetProtocol.MODE_CAPTURE)
	s["ranked"] = quick
	s["private"] = not quick
	s["real_share"] = NetProtocol.real_share(_setup["bodies"])
	if left and body.placement <= 0:  # gave up while still in it
		s["placement"] = world.bodies.size()
		s["took_part"] = false
	receipts.append({"account": m["account"], "summary": s, "left": left, "away": bool(m["away"])})


func take_receipts() -> Array[Dictionary]:
	var out: Array[Dictionary] = receipts
	receipts = []
	return out


## Peers that messages with an empty peer list go to.
func peers() -> PackedInt32Array:
	var out := PackedInt32Array()
	for m: Dictionary in members:
		if not m["away"]:
			out.append(int(m["peer"]))
	return out


## Turns waiting messages into bytes (done on the room's own thread).
func encode_outbox() -> void:
	for item: Array in outbox:
		if item[2] is Array:
			item[2] = NetProtocol.encode(item[2])


func take_outbox() -> Array[Array]:
	var out: Array[Array] = outbox
	outbox = []
	return out
