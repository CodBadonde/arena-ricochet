class_name NetProtocol
extends RefCounted
## Messages between phones and the game server (D-037). Pure data, no nodes.
##
## Every packet is `var_to_bytes([type, ...fields])` with no objects allowed.
## Phones only ever send commands (hello, find match, launch, ability); the
## server owns the simulation and sends back snapshots and events.

## Bump when packets change shape. Phones on a different version are refused.
const VERSION: int = 17  # 2: emotes; 3: encryption, rejoin, launch replies, packed zones (D-043); 4: traps; 5: steady power; 6: start zones and power-ups (D-047); 7: Brassworks (D-049), breakables (D-050); 8: balance and 3-player starts (D-059); 9: balance, round two (D-060); 10: arena votes in quick matches (D-061); 11: player looks (D-062); 12: Dash (D-072); 13: 1v1 and 8-player quick matches (D-078); 14: hero picks (D-086); 15: accounts in matches (D-091); 16: player ids and reports (D-094); 17: powers saved for the aimed shot (D-100)
const DEFAULT_PORT: int = 7777
## Address of our public server. Empty until it is open; filling it in (in
## AccountProtocol) also makes Trophies online only (D-078).
const OFFICIAL_SERVER: String = AccountProtocol.SERVER
## Largest packet a phone may send. Anything bigger is dropped.
const MAX_CLIENT_PACKET: int = 512
## Players a server accepts unless started with `--max-players=N` (measured: docs/ONLINE.md).
const MAX_PEERS: int = 100
## Players when a phone is the server (Wi-Fi play).
const PHONE_MAX_PEERS: int = 16
## Phones beyond the limit that may still connect, just to be told "server full".
const FULL_HEADROOM: int = 16
## Seconds a new connection has to say hello before it is dropped.
const HELLO_TIMEOUT: float = 5.0
## Any packets accepted per second per phone; the rest are ignored.
const MAX_PACKETS_PER_SEC: int = 30
## ENet gives up on a silent connection after this long (milliseconds, min and max).
const DROP_MIN_MS: int = 3000
const DROP_MAX_MS: int = 8000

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
## Quick match sizes to choose from. A match starts as soon as that many people
## are queued, or after the wait (seconds), filling empty seats with bots.
const QUICK_SIZES: Array[int] = [2, 4, 8]
const QUICK_DEFAULT: int = 4
const QUICK_WAIT: float = 8.0
## The big battle waits a little longer for people.
const QUICK_WAIT_BIG: float = 12.0
## Seconds to pick a hero once the players are together (D-086), and to look at
## everyone's picks before the match. Locking in early cuts the first one short.
const PICK_TIME: float = 20.0
const READY_TIME: float = 3.5
## The least time between two lobby messages while heroes are picked.
const PICK_SEND_EVERY: float = 0.1
## Seconds between the start message and GO (matches Match.COUNTDOWN_TIME).
const COUNTDOWN: float = 3.2
## Seconds a finished room stays open before it closes.
const ROOM_LINGER: float = 20.0
## A running match with nobody connected closes after this many seconds.
const ABANDONED_AFTER: float = 60.0
## How long a phone keeps trying to get back into its match (seconds).
const REJOIN_WINDOW: float = 45.0
## Launch, ability and emote commands accepted per second per phone.
const MAX_COMMANDS_PER_SEC: int = 12

const CODE_ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 5

# Phone → server
const C_HELLO: int = 1          # [C_HELLO, version, name, character_id, token, look, heroes] (token "" or from an earlier welcome; look: PlayerLook; heroes: HeroDraft.mask)
const C_QUICK: int = 2          # [C_QUICK, mode, arena_id, seats] (a vote: one player's choice is drawn)
const C_CREATE: int = 3         # [C_CREATE, mode, arena_id]
const C_JOIN: int = 4           # [C_JOIN, code]
const C_START: int = 5          # [C_START, bots] (room host only; goes on to the hero picks)
const C_LEAVE: int = 6          # [C_LEAVE]
const C_LAUNCH: int = 7         # [C_LAUNCH, dir: Vector2, power: float, seq: int]
const C_ABILITY: int = 8        # [C_ABILITY, next_shot: bool] (true while aiming: save it for that launch)
const C_CHARACTER: int = 9      # [C_CHARACTER, character_id]
const C_EMOTE: int = 10         # [C_EMOTE, index] (see Emotes)
const C_PROFILE: int = 11       # [C_PROFILE, name, look, heroes] (changed while connected; used from the next room or queue)
const C_PICK: int = 12          # [C_PICK, character_id, lock: bool, skin_id] (while heroes are picked: looking at it, or locking it in)
## [C_ACCOUNT, id, key]: whose rewards these are (D-091). Only ever sent to our own server.
const C_ACCOUNT: int = 13
const C_REPORT: int = 14         # [C_REPORT, player id, reason] (SafetyDesk.REASONS; someone met in a match today)

# Server → phone
const S_WELCOME: int = 101      # [S_WELCOME, peer_id, token, resumed: bool]
const S_ERROR: int = 102        # [S_ERROR, text]
const S_LOBBY: int = 103        # [S_LOBBY, info: Dictionary] (info["phase"]: "queue", "room" waiting for its host, "pick" or "ready" with info["time"] seconds left)
const S_START: int = 104        # [S_START, setup: Dictionary] (setup["resume"] when coming back mid-match; setup["receipt"]: the result is written down under this, see Ledger)
const S_SNAPSHOT: int = 105     # [S_SNAPSHOT, tick, flags (running, finished, then SimTraps.pack_damage), match_time, countdown, bodies: Array[PackedFloat32Array], zones: PackedFloat32Array]
const S_EVENTS: int = 106       # [S_EVENTS, events: Array] each event [tick, kind, ...]
const S_OVER: int = 107         # [S_OVER, tick, winner_id, bodies (full incl. stats)]
const S_REFUSED: int = 108      # [S_REFUSED, seq] that launch was not allowed
const S_REPORTED: int = 110     # [S_REPORTED, player id, taken: bool]
const S_HEROES: int = 109       # [S_HEROES, heroes] what this player may pick, when the server checks that (HeroDraft.mask)

const MODE_ELIMINATION: int = 0
const MODE_CAPTURE: int = 2

## Body fields sent in every snapshot, in this order (floats; bools as 0/1).
const STATE_FIELDS: Array[String] = [
	"position", "velocity", "radius", "mass", "health", "max_health", "alive", "at_rest",
	"armed", "flight_effect", "ability_wait", "ability_cooldown",
	"shell_time", "buzz_time", "vanish_time", "repair_left", "stun_time", "freeze_time",
	"burn_time", "slam_time", "attract_time", "curse_time", "glide_time", "groove_time",
	"scales_time", "gum_time", "bulwark_time", "leak_time", "hot_time", "frenzy_time",
	"steady", "flight_power", "knocked", "idle_time",
	"placement",
]
## Match statistics, sent every STATS_EVERY snapshots and with the result.
const STAT_FIELDS: Array[String] = [
	"damage_dealt", "damage_taken", "hits_landed", "eliminations", "biggest_hit", "launches",
	"eliminated_at", "bank_hits", "bank_kos", "best_flight_kos", "abilities_used",
]

## SimAbilities zone kinds; the index goes over the network, so only append.
const ZONE_KINDS: Array[String] = ["fire", "acid", "leak", "cloud", "well", "current", "bramble", "swarm", "strike"]
const ZONE_FLOATS: int = 10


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


## Ability zones as plain floats: ten per zone instead of a large dictionary each.
static func pack_zones(zones: Array[Dictionary]) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for z: Dictionary in zones:
		var pos: Vector2 = z["pos"]
		var dir: Vector2 = z["dir"]
		out.append_array(PackedFloat32Array([ZONE_KINDS.find(String(z["kind"])), pos.x, pos.y, z["radius"], z["time"],
			z["life"], z["owner"], dir.x, dir.y, z["target"]]))
	return out


static func unpack_zones(data: PackedFloat32Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(0, data.size() - ZONE_FLOATS + 1, ZONE_FLOATS):
		var kind: int = int(data[i])
		if kind < 0 or kind >= ZONE_KINDS.size():
			continue
		out.append({"kind": ZONE_KINDS[kind], "pos": Vector2(data[i + 1], data[i + 2]), "radius": data[i + 3],
			"time": data[i + 4], "life": data[i + 5], "owner": int(data[i + 6]),
			"dir": Vector2(data[i + 7], data[i + 8]), "target": int(data[i + 9])})
	return out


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


## Quick match size from a phone, limited to the sizes there are.
static func valid_seats(value: Variant) -> int:
	return int(value) if typeof(value) == TYPE_INT and int(value) in QUICK_SIZES else QUICK_DEFAULT


static func quick_wait(seats: int) -> float:
	return QUICK_WAIT if seats <= QUICK_DEFAULT else QUICK_WAIT_BIG


static func size_name(seats: int) -> String:
	return "1V1" if seats == 2 else "%d PLAYERS" % seats


## Share of your rivals who are people, from a match's setup["bodies"] (you are one of the people).
static func real_share(bodies: Array) -> float:
	if bodies.size() < 2:
		return 0.0
	var people: int = 0
	for entry: Dictionary in bodies:
		people += int(not bool(entry.get("bot", false)))
	return clampf(float(people - 1) / float(bodies.size() - 1), 0.0, 1.0)


## Characters nobody can see, or that spill over or turn round the text next to
## them, as [first, last]. Names can't have them.
const UNSEEN: Array[Array] = [[0, 31], [127, 159], [0xAD, 0xAD], [0x300, 0x36F], [0x61C, 0x61C], [0x115F, 0x1160], [0x180B, 0x180F],
	[0x200B, 0x200F], [0x2028, 0x202E], [0x2060, 0x206F], [0x20D0, 0x20FF], [0x2800, 0x2800], [0x3164, 0x3164], [0xD800, 0xF8FF],
	[0xFDFD, 0xFDFD], [0xFE00, 0xFE2F], [0xFEFF, 0xFEFF], [0xFFA0, 0xFFA0], [0xFFF0, 0xFFFF], [0x12000, 0x1254F], [0xE0000, 0x10FFFF]]
const NAME_LENGTH: int = 14


## Player names: printable, short, never empty. Whether others may see it is up to NameFilter.
static func clean_name(value: Variant) -> String:
	var text: String = str(value) if typeof(value) == TYPE_STRING else ""
	var out: String = ""
	for ch: String in text.left(200):
		var c: int = ch.unicode_at(0)
		if c in [0xA0, 0x202F, 0x205F, 0x3000] or (c >= 0x2000 and c <= 0x200A):
			ch = " "
		elif UNSEEN.any(func(r: Array) -> bool: return c >= r[0] and c <= r[1]):
			continue
		if ch != " " or not (out == "" or out.ends_with(" ")):
			out += ch
	out = out.left(NAME_LENGTH).strip_edges()
	return out if out != "" else "PLAYER"
