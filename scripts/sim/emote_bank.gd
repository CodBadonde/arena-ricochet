class_name EmoteBank
extends RefCounted
## Who may emote when (D-040): keeps each fighter's cooldown and gives bots
## their reactions. Used by the offline match and by the server's rooms; it
## only listens to the SimWorld and never changes it.

signal emoted(body: SimBody, index: int)

## A hit this big (share of the victim's health) can get a reaction.
const BIG_HIT: float = 0.14
## A bot waits this long (seconds, random in range) before reacting.
const REACT_MIN: float = 0.35
const REACT_MAX: float = 1.3
## Bots leave this much between emotes, so they stay fun and not noisy.
const BOT_COOLDOWN: float = 7.0

var world: SimWorld
var _ready_in: Dictionary = {}  # body id -> seconds until it may emote again
var _queue: Array[Dictionary] = []  # {"body": id, "index": int, "wait": float}
var _rng := RandomNumberGenerator.new()


func _init(p_world: SimWorld, rng_seed: int = 0) -> void:
	world = p_world
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	world.impact.connect(_on_impact)
	world.eliminated.connect(_on_eliminated)


## A player asks to emote. False (and nothing happens) if they can't yet.
func request(body: SimBody, index: Variant) -> bool:
	if body == null or not Emotes.is_valid(index) or not can_emote(body):
		return false
	_emit(body, int(index), Emotes.COOLDOWN)
	if not body.is_bot:
		_bots_reply(body, int(index))
	return true


func can_emote(body: SimBody) -> bool:
	return body.alive and not world.finished and float(_ready_in.get(body.id, 0.0)) <= 0.0


func update(dt: float) -> void:
	for id: int in _ready_in:
		_ready_in[id] = maxf(0.0, float(_ready_in[id]) - dt)
	var due: Array[Dictionary] = []
	for item: Dictionary in _queue:
		item["wait"] = float(item["wait"]) - dt
		if float(item["wait"]) <= 0.0:
			due.append(item)
	for item: Dictionary in due:
		_queue.erase(item)
		var body: SimBody = world.get_body(int(item["body"]))
		if body != null and body.is_bot and can_emote(body):
			_emit(body, int(item["index"]), BOT_COOLDOWN)


func _emit(body: SimBody, index: int, cooldown: float) -> void:
	_ready_in[body.id] = cooldown
	emoted.emit(body, index)


# --- Bots ---------------------------------------------------------------------------

func _react(body: SimBody, choices: Array[int], chance: float) -> void:
	if body == null or not body.is_bot or not can_emote(body) or _rng.randf() > chance:
		return
	for item: Dictionary in _queue:
		if int(item["body"]) == body.id:
			return
	_queue.append({"body": body.id, "index": choices[_rng.randi() % choices.size()],
		"wait": _rng.randf_range(REACT_MIN, REACT_MAX)})


## One living bot answers a player's emote, most of the time.
func _bots_reply(player: SimBody, index: int) -> void:
	var bots: Array[SimBody] = []
	for b: SimBody in world.bodies:
		if b != player and b.is_bot and can_emote(b):
			bots.append(b)
	if bots.is_empty():
		return
	var replies: Array[int] = [Emotes.LAUGH, Emotes.THUMBS_UP]
	match index:
		Emotes.LAUGH:
			replies = [Emotes.ANGRY, Emotes.LAUGH, Emotes.CRY]
		Emotes.ANGRY:
			replies = [Emotes.LAUGH, Emotes.SHOCK]
		Emotes.CRY:
			replies = [Emotes.LAUGH, Emotes.THUMBS_UP]
		Emotes.SALUTE:
			replies = [Emotes.SALUTE]
	_react(bots[_rng.randi() % bots.size()], replies, 0.75)


func _on_impact(a: SimBody, b: SimBody, _point: Vector2, _speed: float, dmg_a: float, dmg_b: float) -> void:
	for pair: Array in [[a, b, dmg_a], [b, a, dmg_b]]:
		var victim: SimBody = pair[0]
		if float(pair[2]) < victim.max_health * BIG_HIT:
			continue
		_react(victim, [Emotes.ANGRY, Emotes.CRY, Emotes.SHOCK], 0.3)
		_react(pair[1], [Emotes.LAUGH], 0.15)


func _on_eliminated(_body: SimBody, by: SimBody) -> void:
	if by != null:
		_react(by, [Emotes.LAUGH, Emotes.SALUTE, Emotes.THUMBS_UP], 0.5)
