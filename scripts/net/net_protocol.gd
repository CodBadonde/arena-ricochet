class_name NetProtocol
extends RefCounted
## Messages between phones and the game server (D-037). Pure data, no nodes.
##
## Every packet is `var_to_bytes([type, ...fields])` with no objects allowed.
## Phones only ever send commands (hello, find match, launch, ability); the
## server owns the simulation and sends back snapshots and events.

## Bump when packets change shape. Phones on a different version are refused.
const VERSION: int = 3  # 2: emotes, 3: traps
const DEFAULT_PORT: int = 7777
## Largest packet a phone may send. Anything bigger is dropped.
const MAX_CLIENT_PACKET: int = 512
const MAX_PEERS: int = 64

## ENet channels: reliable lobby/events, and unreliable snapshots.
const CHANNEL_RELIABLE: int = 0
const CHANNEL_SNAPSHOT: int = 1
const CHANNEL_COUNT: int = 2

## Simulation steps per second on the server, and a snapshot every N steps.
const TICK_RATE: int = 60
const SNAPSHOT_EVERY: int = 3
## Body stats (damage dealt, KOs...) ride on every Nth snapshot.
const STATS_EVERY: int = 10

const MAX_PLAYERS: int = 8
const MIN_PLAYERS: int = 2
## Quick match: start as soon as this many people are queued...
const QUICK_FULL: int = 4
## ...or after this many seconds, filling empty seats with bots.
const QUICK_WAIT: float = 8.0
## Seats a quick match fills up to with bots.
const QUICK_SEATS: int = 4
## Seconds between the start message and GO (matches Match.COUNTDOWN_TIME).
const COUNTDOWN: float = 3.2
## Seconds a finished room stays open before it closes.
const ROOM_LINGER: float = 20.0
## Launch and ability commands accepted per second per phone.
const MAX_COMMANDS_PER_SEC: int = 12

const CODE_ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 5

# Phone → server
const C_HELLO: int = 1          # [C_HELLO, version, name, character_id]
const C_QUICK: int = 2          # [C_QUICK, mode]
const C_CREATE: int = 3         # [C_CREATE, mode, arena_id]
const C_JOIN: int = 4           # [C_JOIN, code]
const C_START: int = 5          # [C_START, bots] (room host only)
const C_LEAVE: int = 6          # [C_LEAVE]
const C_LAUNCH: int = 7         # [C_LAUNCH, dir: Vector2, power: float]
const C_ABILITY: int = 8        # [C_ABILITY]
const C_CHARACTER: int = 9      # [C_CHARACTER, character_id]
const C_EMOTE: int = 10         # [C_EMOTE, index] (see Emotes)

# Server → phone
const S_WELCOME: int = 101      # [S_WELCOME, peer_id]
const S_ERROR: int = 102        # [S_ERROR, text]
const S_LOBBY: int = 103        # [S_LOBBY, info: Dictionary] (room or queue state)
const S_START: int = 104        # [S_START, setup: Dictionary]
const S_SNAPSHOT: int = 105     # [S_SNAPSHOT, tick, flags, match_time, bodies: Array[PackedFloat32Array], zones]
const S_EVENTS: int = 106       # [S_EVENTS, events: Array] each event [tick, kind, ...]
const S_OVER: int = 107         # [S_OVER, tick, winner_id, bodies (full incl. stats)]

const MODE_ELIMINATION: int = 0
const MODE_CAPTURE: int = 2

## Body fields sent in every snapshot, in this order (floats; bools as 0/1).
const STATE_FIELDS: Array[String] = [
	"position", "velocity", "radius", "mass", "health", "max_health", "alive", "at_rest",
	"armed", "flight_effect", "ability_wait", "ability_cooldown",
	"shell_time", "buzz_time", "vanish_time", "repair_left", "stun_time", "freeze_time",
	"burn_time", "slam_time", "attract_time", "curse_time", "glide_time", "groove_time",
	"scales_time", "gum_time", "bulwark_time", "leak_time", "hot_time", "frenzy_time",
	"placement",
]
## Match statistics, sent every STATS_EVERY snapshots and with the result.
const STAT_FIELDS: Array[String] = [
	"damage_dealt", "damage_taken", "hits_landed", "eliminations", "biggest_hit", "launches",
	"eliminated_at", "bank_hits", "bank_kos", "best_flight_kos", "abilities_used",
]


static func encode(message: Array) -> PackedByteArray:
	return var_to_bytes(message)


## Decodes a packet. Returns [] for anything malformed (never objects).
static func decode(bytes: PackedByteArray) -> Array:
	if bytes.size() < 8:
		return []
	var value: Variant = bytes_to_var(bytes)
	if typeof(value) != TYPE_ARRAY:
		return []
	var arr: Array = value
	if arr.is_empty() or typeof(arr[0]) != TYPE_INT:
		return []
	return arr


## Packs a body's live state (and optionally its stats) into floats.
static func pack_body(body: SimBody, with_stats: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for field: String in STATE_FIELDS:
		_push(out, body.get(field))
	if with_stats:
		for field: String in STAT_FIELDS:
			_push(out, body.get(field))
	return out


static func _push(out: PackedFloat32Array, value: Variant) -> void:
	match typeof(value):
		TYPE_VECTOR2:
			out.append((value as Vector2).x)
			out.append((value as Vector2).y)
		TYPE_BOOL:
			out.append(1.0 if value else 0.0)
		_:
			out.append(float(value))


## Writes packed values back onto a body. Positions/velocities are returned
## separately by `read_vector` for interpolation, but are written here too.
static func unpack_body(body: SimBody, data: PackedFloat32Array) -> void:
	var i: int = 0
	var fields: Array[String] = STATE_FIELDS.duplicate()
	if data.size() > state_size():
		fields.append_array(STAT_FIELDS)
	for field: String in fields:
		var current: Variant = body.get(field)
		match typeof(current):
			TYPE_VECTOR2:
				if i + 1 >= data.size():
					return
				body.set(field, Vector2(data[i], data[i + 1]))
				i += 2
			TYPE_BOOL:
				if i >= data.size():
					return
				body.set(field, data[i] > 0.5)
				i += 1
			TYPE_INT:
				if i >= data.size():
					return
				body.set(field, roundi(data[i]))
				i += 1
			_:
				if i >= data.size():
					return
				body.set(field, data[i])
				i += 1


## Number of floats in a state-only body record (position and velocity take 2).
static func state_size() -> int:
	return STATE_FIELDS.size() + 2


static func read_position(data: PackedFloat32Array) -> Vector2:
	return Vector2(data[0], data[1]) if data.size() >= 2 else Vector2.ZERO


static func read_velocity(data: PackedFloat32Array) -> Vector2:
	return Vector2(data[2], data[3]) if data.size() >= 4 else Vector2.ZERO


## A fresh join code like "K7QXM" (no 0/O or 1/I to mix up).
static func make_code(rng: RandomNumberGenerator) -> String:
	var code: String = ""
	for _i: int in CODE_LENGTH:
		code += CODE_ALPHABET[rng.randi_range(0, CODE_ALPHABET.length() - 1)]
	return code


## Tidies a typed code: upper case, only characters codes can contain.
static func clean_code(text: String) -> String:
	var out: String = ""
	for ch: String in text.strip_edges().to_upper():
		if CODE_ALPHABET.contains(ch):
			out += ch
	return out.substr(0, CODE_LENGTH)


## Mode from a phone, limited to the modes online play supports.
static func valid_mode(value: Variant) -> int:
	if typeof(value) == TYPE_INT and int(value) == MODE_CAPTURE:
		return MODE_CAPTURE
	return MODE_ELIMINATION


## Player names: printable, short, never empty.
static func clean_name(value: Variant) -> String:
	var text: String = str(value) if typeof(value) == TYPE_STRING else ""
	var out: String = ""
	for ch: String in text.strip_edges():
		if ch.unicode_at(0) >= 32 and out.length() < 14:
			out += ch
	return out if out != "" else "PLAYER"
