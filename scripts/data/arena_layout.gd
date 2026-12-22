class_name ArenaLayout
extends RefCounted
## Collision geometry for an arena, in world units (the arena is 1920 x 1080).
## Walls and obstacles are capsules (a segment with a radius) and circles,
## which keeps the simulation simple, robust and easy to run on a server later.

var size: Vector2 = Vector2(1920, 1080)
## Inner playable rectangle (the boundary walls).
var bounds: Rect2 = Rect2()
## Each capsule: {"a": Vector2, "b": Vector2, "r": float}
var capsules: Array[Dictionary] = []
## Each circle: {"c": Vector2, "r": float, "bumper": bool}
var circles: Array[Dictionary] = []
var spawns: Array[Vector2] = []
## Power-ups and breakables (D-044, D-050), empty until enable_traps(). Each: {"kind": String,
## "c": Vector2, "art": prop name}, plus "r" for pads tokens roll over and "pair" (index of the
## other end) for a vortex, or "hits" (solid hits it takes) for a breakable. Solid
## traps are also in capsules / circles; a breakable's have "break": its index here.
var traps: Array[Dictionary] = []
var background_path: String = ""
var id: String = ""
var display_name: String = ""
## Multiplies floor friction and drag. Below 1 = slippery (ice), above 1 = grippy (sand).
var floor_grip: float = 1.0
## Multiplies how bouncy walls and solid obstacles are (not bumpers). Kept so the
## result stays below 1, so a wall never adds speed.
var wall_bounce_scale: float = 1.0
## The middle is open floor instead of one big block (for the picker card).
var open_middle: bool = false

## Trap kinds and places per arena, in the art's 1600 x 900 space. One kind per
## arena, one each side, mirrored (D-047), clear of every start spot.
const TRAPS: Dictionary = {
	"stone_ruins": {"kind": "vine", "art": "vine_pad", "name": "Healing springs", "at": [Vector2(400, 450), Vector2(1200, 450)]},
	"ice_temple": {"kind": "crystal", "art": "ice_crystal", "name": "Bouncy crystals", "at": [Vector2(400, 450), Vector2(1200, 450)]},
	"lava_forge": {"kind": "gear", "art": "gear_pad", "name": "Speed gears", "at": [Vector2(400, 450), Vector2(1200, 450)]},
	"desert_temple": {"kind": "tablet", "art": "desert_tablet", "name": "Power blocks", "at": [Vector2(400, 450), Vector2(1200, 450)]},
	"sunken_ruins": {"kind": "vortex", "art": "vortex_pad", "name": "Linked vortexes", "at": [Vector2(390, 450), Vector2(1210, 450)]},
	"twin_shrines": {"kind": "gear", "art": "gear_pad", "name": "Speed gears", "at": [Vector2(640, 450), Vector2(960, 450)]},
	# In the hubs of the two big painted gears, which are only floor
	"brassworks": {"kind": "vortex", "art": "vortex_pad", "name": "Linked vortexes", "at": [Vector2(410, 450), Vector2(1190, 450)]},
}
## Things to smash: two per arena on opposite sides, the same turned upside down,
## so every start spot has a matching one (D-050). Same art space as TRAPS.
const BREAKABLES: Dictionary = {
	"stone_ruins": {"kind": "crate", "art": "stone_crate", "name": "crates", "at": [Vector2(490, 280), Vector2(1110, 620)]},
	"ice_temple": {"kind": "crate", "art": "ice_crate", "name": "frozen crates", "at": [Vector2(490, 280), Vector2(1110, 620)]},
	"lava_forge": {"kind": "ember", "art": "lava_crate", "name": "ember crates", "at": [Vector2(490, 280), Vector2(1110, 620)]},
	"desert_temple": {"kind": "urn", "art": "desert_urn", "name": "urns", "at": [Vector2(485, 280), Vector2(1115, 620)]},
	"sunken_ruins": {"kind": "chest", "art": "sunken_crate", "name": "chests", "at": [Vector2(490, 280), Vector2(1110, 620)]},
	"twin_shrines": {"kind": "urn", "art": "desert_urn", "name": "urns", "at": [Vector2(800, 300), Vector2(800, 600)]},
}
## Solid hits each kind takes before it breaks.
const BREAK_HITS: Dictionary = {"crate": 2, "ember": 2, "chest": 2, "urn": 1}
## Half the solid width and height of the square ones, and the round urn's radius.
const CRATE_HALF := Vector2(58, 58)
const CHEST_HALF := Vector2(58, 49)
const URN_RADIUS: float = 56.0
## How close a token's centre must come to a pad's centre to set it off.
const PAD_RADIUS: Dictionary = {"vine": 78.0, "gear": 60.0, "vortex": 50.0}
const CRYSTAL_RADIUS: float = 52.0
## Scarab tablet: half its solid width, and how rounded its corners are.
const TABLET_HALF: float = 58.0
const TABLET_CORNER: float = 10.0

## "short" is the label on the arena picker buttons.
const ARENAS: Array[Dictionary] = [
	{"id": "stone_ruins", "name": "STONE RUINS", "short": "RUINS"},
	{"id": "ice_temple", "name": "ICE TEMPLE", "short": "ICE"},
	{"id": "lava_forge", "name": "LAVA FORGE", "short": "LAVA"},
	{"id": "desert_temple", "name": "DESERT TEMPLE", "short": "DESERT"},
	{"id": "sunken_ruins", "name": "SUNKEN RUINS", "short": "OCEAN"},
	{"id": "twin_shrines", "name": "TWIN SHRINES", "short": "TWINS"},
	{"id": "brassworks", "name": "BRASSWORKS", "short": "BRASS"},
]


## How far down the two southern starts of a 3-player match sit, in art space (D-059).
## At the bottom they see each other round the middle before the north one, which
## then wins about half; higher up all three are found equally soon.
const THREE_SOUTH_Y: Dictionary = {
	"ice_temple": 600.0, "desert_temple": 580.0, "sunken_ruins": 600.0, "twin_shrines": 578.0,
}


## Start spots for `count` fighters (D-047), mirrored and evenly parted on a ring
## round the arena. 2: west and east. 4: north and south as
## well. 8: one between each of those. Odd numbers have one at the north.
## Brassworks has blocks standing at north and south, so it has its own spots.
static func start_spots(count: int, arena_id: String = "") -> Array[Vector2]:
	if arena_id == "brassworks":
		return _brassworks_spots(count)
	const N := Vector2(800, 150)
	const S := Vector2(800, 750)
	const W := Vector2(180, 450)
	const E := Vector2(1420, 450)
	var spots: Array[Vector2] = []
	match clampi(count, 2, 8):
		2:
			spots = [W, E]
		3:
			var south: float = THREE_SOUTH_Y.get(arena_id, S.y)
			spots = [N, Vector2(1420, south), Vector2(180, south)]
		4:
			spots = [N, S, W, E]
		5:
			spots = [N, Vector2(1420, 210), Vector2(1112, 750), Vector2(488, 750), Vector2(180, 210)]
		6:
			spots = [W, E, Vector2(558, 150), Vector2(1042, 150), Vector2(1042, 750), Vector2(558, 750)]
		7:
			spots = [N, Vector2(1243, 150), Vector2(1420, 556), Vector2(1021, 750), Vector2(579, 750), Vector2(180, 556), Vector2(357, 150)]
		_:
			spots = [N, S, W, E, Vector2(417, 150), Vector2(1183, 750), Vector2(1183, 150), Vector2(417, 750)]
	for i: int in spots.size():
		spots[i] *= 1.2  # art space to world
	return spots


## Brassworks (D-049), in world units. 2: west and east. 4: one in each quarter.
## 8: two rows of four, with the blocks between the middle ones. 6: west, east
## and two in each row. Odd numbers have one below the top block.
static func _brassworks_spots(count: int) -> Array[Vector2]:
	const W := Vector2(240, 540)
	const E := Vector2(1680, 540)
	const N := Vector2(960, 350)
	match clampi(count, 2, 8):
		2:
			return [W, E]
		3:
			return [N, Vector2(1640, 720), Vector2(280, 720)]
		4:
			return [Vector2(430, 270), Vector2(1490, 810), Vector2(1490, 270), Vector2(430, 810)]
		5:
			return [N, Vector2(1640, 250), Vector2(1334, 850), Vector2(586, 850), Vector2(280, 250)]
		6:
			return [W, E, Vector2(670, 210), Vector2(1250, 210), Vector2(1250, 870), Vector2(670, 870)]
		7:
			return [N, Vector2(1500, 230), Vector2(1680, 690), Vector2(1225, 870), Vector2(695, 870), Vector2(240, 690), Vector2(420, 230)]
	return [Vector2(270, 250), Vector2(1650, 830), Vector2(730, 250), Vector2(1190, 830),
		Vector2(1190, 250), Vector2(730, 830), Vector2(1650, 250), Vector2(270, 830)]


## Call before adding bodies; spawn indexes then run from 0 to count - 1.
func use_starts(count: int) -> void:
	spawns = start_spots(count, id)


## Adds this arena's traps. Call before giving the layout to a SimWorld.
func enable_traps() -> void:
	if not traps.is_empty() or not TRAPS.has(id):
		return
	const ART_SCALE: float = 1.2
	var kind: String = TRAPS[id]["kind"]
	for p: Vector2 in TRAPS[id]["at"]:
		var c: Vector2 = p * ART_SCALE
		var trap: Dictionary = {"kind": kind, "c": c, "art": TRAPS[id]["art"]}
		if PAD_RADIUS.has(kind):
			trap["r"] = PAD_RADIUS[kind]
		if kind == "vortex":
			trap["pair"] = 1 - traps.size()
		elif kind == "crystal":
			circles.append({"c": c, "r": CRYSTAL_RADIUS, "bumper": true, "trap": kind})
		elif kind == "tablet":
			_add_block(c, Vector2(TABLET_HALF, TABLET_HALF), {"trap": kind, "index": traps.size()})
		traps.append(trap)
	if not BREAKABLES.has(id):
		return
	kind = BREAKABLES[id]["kind"]
	for p: Vector2 in BREAKABLES[id]["at"]:
		var c: Vector2 = p * ART_SCALE
		var tags: Dictionary = {"trap": kind, "break": traps.size()}
		if kind == "urn":
			circles.append({"c": c, "r": URN_RADIUS, "bumper": false}.merged(tags))
		else:
			_add_block(c, CHEST_HALF if kind == "chest" else CRATE_HALF, tags)
		traps.append({"kind": kind, "c": c, "art": BREAKABLES[id]["art"], "hits": BREAK_HITS[kind]})


## A solid rounded box made of four capsules, each carrying `tags`.
func _add_block(c: Vector2, half: Vector2, tags: Dictionary) -> void:
	var h: Vector2 = half - Vector2(TABLET_CORNER, TABLET_CORNER)
	var corners: Array[Vector2] = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]
	for i: int in 4:
		capsules.append({"a": c + corners[i], "b": c + corners[(i + 1) % 4], "r": TABLET_CORNER}.merged(tags))


## Name of this arena's power-ups and breakables for the arena picker cards.
func trap_text() -> String:
	if not TRAPS.has(id):
		return ""
	return String(TRAPS[id]["name"]) + (" + " + String(BREAKABLES[id]["name"]) if BREAKABLES.has(id) else "")


## What makes this arena play differently, for the arena picker cards.
func trait_text() -> String:
	var parts: Array[String] = []
	if floor_grip < 0.95:
		parts.append("Slippery floor")
	elif floor_grip > 1.05:
		parts.append("Grippy floor")
	if wall_bounce_scale > 1.05:
		parts.append("Extra bouncy walls")
	if open_middle:
		parts.append("Open middle, two blocks")
	if parts.is_empty():
		parts.append("Classic bounce")
	return "  •  ".join(parts)


## Returns the arena with this id; "random" (or an unknown id) picks one at random.
static func by_id(arena_id: String) -> ArenaLayout:
	match arena_id:
		"stone_ruins":
			return arena_02()
		"ice_temple":
			return arena_03()
		"lava_forge":
			return arena_04()
		"desert_temple":
			return arena_05()
		"sunken_ruins":
			return arena_06()
		"twin_shrines":
			return arena_07()
		"brassworks":
			return arena_08()
	return by_id(String(ARENAS[randi() % ARENAS.size()]["id"]))


## Every arena, in picker order (for tests and the balance sim).
static func all() -> Array[ArenaLayout]:
	var out: Array[ArenaLayout] = []
	for a: Dictionary in ARENAS:
		out.append(by_id(String(a["id"])))
	return out


## Arena 02 ("Stone Ruins"), traced from assets/arenas/arena_02.jpg.
## Open floor with chamfered corners and one large raised stone ring in the middle.
static func arena_02() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "stone_ruins"
	layout.display_name = "STONE RUINS"
	layout.background_path = "res://assets/arenas/arena_02.jpg"
	layout.bounds = Rect2(Vector2(60, 82) * ART_SCALE, Vector2(1480, 746) * ART_SCALE)
	var segs: Array = [
		# Chamfered corners
		[Vector2(60, 140), Vector2(118, 82), 8.0],
		[Vector2(1482, 82), Vector2(1540, 140), 8.0],
		[Vector2(60, 770), Vector2(118, 828), 8.0],
		[Vector2(1482, 828), Vector2(1540, 770), 8.0],
	]
	for s: Array in segs:
		layout.capsules.append({"a": s[0] * ART_SCALE, "b": s[1] * ART_SCALE, "r": s[2] * ART_SCALE})
	# Raised stone ring (solid, not a bumper)
	layout.circles.append({"c": Vector2(800, 450) * ART_SCALE, "r": 178.0 * ART_SCALE, "bumper": false})
	layout.use_starts(8)
	return layout


## Arena 03 ("Ice Temple"), traced from assets/arenas/arena_03.jpg.
## Frozen floor (slippery) with chamfered corners and a solid diamond of ice
## blocks in the middle, which sends shots off at 45 degrees.
static func arena_03() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "ice_temple"
	layout.display_name = "ICE TEMPLE"
	layout.background_path = "res://assets/arenas/arena_03.jpg"
	layout.floor_grip = 0.7
	layout.bounds = Rect2(Vector2(74, 84) * ART_SCALE, Vector2(1452, 734) * ART_SCALE)
	var segs: Array = [
		# Chamfered corners
		[Vector2(74, 150), Vector2(140, 84), 8.0],
		[Vector2(1460, 84), Vector2(1526, 150), 8.0],
		[Vector2(74, 752), Vector2(140, 818), 8.0],
		[Vector2(1460, 818), Vector2(1526, 752), 8.0],
		# Ice-block diamond (hollow in the art, but closed so it acts as one solid block)
		[Vector2(612, 442), Vector2(800, 262), 24.0],
		[Vector2(800, 262), Vector2(984, 446), 24.0],
		[Vector2(984, 446), Vector2(800, 628), 24.0],
		[Vector2(800, 628), Vector2(612, 442), 24.0],
	]
	for s: Array in segs:
		layout.capsules.append({"a": s[0] * ART_SCALE, "b": s[1] * ART_SCALE, "r": s[2] * ART_SCALE})
	layout.use_starts(8)
	return layout


## Arena 04 ("Lava Forge"), traced from assets/arenas/arena_04.jpg.
## Basalt floor with chamfered corners and a forge diamond in the middle (the
## lava pit inside is closed off, so it acts as one solid block). The hot
## walls kick back a little harder than stone.
static func arena_04() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "lava_forge"
	layout.display_name = "LAVA FORGE"
	layout.background_path = "res://assets/arenas/arena_04.jpg"
	layout.wall_bounce_scale = 1.12
	layout.bounds = Rect2(Vector2(80, 80) * ART_SCALE, Vector2(1440, 740) * ART_SCALE)
	var segs: Array = [
		# Chamfered corners
		[Vector2(80, 160), Vector2(160, 80), 8.0],
		[Vector2(1440, 80), Vector2(1520, 160), 8.0],
		[Vector2(80, 740), Vector2(160, 820), 8.0],
		[Vector2(1440, 820), Vector2(1520, 740), 8.0],
		# Forge diamond
		[Vector2(628, 440), Vector2(800, 284), 24.0],
		[Vector2(800, 284), Vector2(972, 440), 24.0],
		[Vector2(972, 440), Vector2(800, 596), 24.0],
		[Vector2(800, 596), Vector2(628, 440), 24.0],
	]
	_add_capsules(layout, segs, ART_SCALE)
	layout.use_starts(8)
	return layout


## Arena 05 ("Desert Temple"), traced from assets/arenas/arena_05.jpg.
## Sandstone floor with chamfered corners and a square shrine in the middle,
## whose flat sides give straight-back and square bank shots. Drifting sand
## gives a little more grip, so slides are a bit shorter.
static func arena_05() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "desert_temple"
	layout.display_name = "DESERT TEMPLE"
	layout.background_path = "res://assets/arenas/arena_05.jpg"
	layout.floor_grip = 1.15
	layout.bounds = Rect2(Vector2(80, 80) * ART_SCALE, Vector2(1440, 740) * ART_SCALE)
	var segs: Array = [
		# Chamfered corners
		[Vector2(80, 160), Vector2(160, 80), 8.0],
		[Vector2(1440, 80), Vector2(1520, 160), 8.0],
		[Vector2(80, 740), Vector2(160, 820), 8.0],
		[Vector2(1440, 820), Vector2(1520, 740), 8.0],
		# Square shrine (hollow in the art, closed here so it is one solid block)
		[Vector2(634, 286), Vector2(966, 286), 22.0],
		[Vector2(966, 286), Vector2(966, 610), 22.0],
		[Vector2(966, 610), Vector2(634, 610), 22.0],
		[Vector2(634, 610), Vector2(634, 286), 22.0],
	]
	_add_capsules(layout, segs, ART_SCALE)
	layout.use_starts(8)
	return layout


## Arena 06 ("Sunken Ruins"), traced from assets/arenas/arena_06.jpg.
## Flooded stone floor with wide chamfered corners and an octagonal coral well
## in the middle. The water lets tokens glide a little further.
static func arena_06() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "sunken_ruins"
	layout.display_name = "SUNKEN RUINS"
	layout.background_path = "res://assets/arenas/arena_06.jpg"
	layout.floor_grip = 0.88
	layout.bounds = Rect2(Vector2(80, 80) * ART_SCALE, Vector2(1440, 740) * ART_SCALE)
	var segs: Array = [
		# Chamfered corners (wider than the other arenas)
		[Vector2(80, 170), Vector2(170, 80), 8.0],
		[Vector2(1430, 80), Vector2(1520, 170), 8.0],
		[Vector2(80, 730), Vector2(170, 820), 8.0],
		[Vector2(1430, 820), Vector2(1520, 730), 8.0],
	]
	# Octagonal coral well: flat sides facing the walls, corners on the diagonals
	const CENTER: Vector2 = Vector2(800, 452)
	const CORNER_RADIUS: float = 188.0
	for i: int in 8:
		var a: Vector2 = CENTER + Vector2.from_angle(deg_to_rad(22.5 + 45.0 * i)) * CORNER_RADIUS
		var b: Vector2 = CENTER + Vector2.from_angle(deg_to_rad(22.5 + 45.0 * (i + 1))) * CORNER_RADIUS
		segs.append([a, b, 22.0])
	_add_capsules(layout, segs, ART_SCALE)
	layout.use_starts(8)
	return layout


## Arena 07 ("Twin Shrines"), traced from assets/arenas/arena_07.jpg. Two shrines stand at the sides and the middle
## is open, so the centre is a crossroads instead of cover (D-046).
static func arena_07() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "twin_shrines"
	layout.display_name = "TWIN SHRINES"
	layout.background_path = "res://assets/arenas/arena_07.jpg"
	layout.open_middle = true
	layout.bounds = Rect2(Vector2(80, 80) * ART_SCALE, Vector2(1440, 740) * ART_SCALE)
	var segs: Array = [
		# Chamfered corners
		[Vector2(80, 160), Vector2(160, 80), 8.0],
		[Vector2(1440, 80), Vector2(1520, 160), 8.0],
		[Vector2(80, 740), Vector2(160, 820), 8.0],
		[Vector2(1440, 820), Vector2(1520, 740), 8.0],
	]
	const HALF: float = 107.0
	for x: float in [400.0, 1200.0]:
		var c := Vector2(x, 450)
		var corners: Array[Vector2] = [c + Vector2(-HALF, -HALF), c + Vector2(HALF, -HALF), c + Vector2(HALF, HALF), c + Vector2(-HALF, HALF)]
		for i: int in 4:
			segs.append([corners[i], corners[(i + 1) % 4], 15.0])
	_add_capsules(layout, segs, ART_SCALE)
	layout.use_starts(8)
	return layout


## Arena 08 ("Brassworks"), traced from assets/arenas/arena_08.jpg in world units.
## Rounded corners, and one block pushing in from the top wall and one from the
## bottom, so the floor is two halls joined by a wide gap. The big gears are
## painted on the floor and do nothing (D-049).
static func arena_08() -> ArenaLayout:
	var layout := ArenaLayout.new()
	layout.id = "brassworks"
	layout.display_name = "BRASSWORKS"
	layout.background_path = "res://assets/arenas/arena_08.jpg"
	layout.open_middle = true
	layout.bounds = Rect2(Vector2(130, 118), Vector2(1660, 847))
	const BLOCK_R: float = 22.0
	const CORNER_R: float = 86.0
	var b: Rect2 = layout.bounds
	var segs: Array = []
	# Rounded corners, three straight pieces each
	for corner: Array in [[b.position, 180.0], [Vector2(b.end.x, b.position.y), 270.0], [b.end, 0.0], [Vector2(b.position.x, b.end.y), 90.0]]:
		var p: Vector2 = corner[0]
		var c: Vector2 = p + (b.get_center() - p).sign() * CORNER_R
		for i: int in 3:
			var from: Vector2 = c + Vector2.from_angle(deg_to_rad(float(corner[1]) + 30.0 * i)) * (CORNER_R + 8.0)
			var to: Vector2 = c + Vector2.from_angle(deg_to_rad(float(corner[1]) + 30.0 * (i + 1))) * (CORNER_R + 8.0)
			segs.append([from, to, 8.0])
	# The two blocks: [wall side, inner side]
	for ys: Array in [[b.position.y, 249.0 - BLOCK_R], [b.end.y, 831.0 + BLOCK_R]]:
		var left: float = 844.0 + BLOCK_R
		var right: float = 1076.0 - BLOCK_R
		segs.append([Vector2(left, ys[0]), Vector2(left, ys[1]), BLOCK_R])
		segs.append([Vector2(left, ys[1]), Vector2(right, ys[1]), BLOCK_R])
		segs.append([Vector2(right, ys[1]), Vector2(right, ys[0]), BLOCK_R])
	_add_capsules(layout, segs, 1.0)
	layout.use_starts(8)
	return layout


static func _add_capsules(layout: ArenaLayout, segs: Array, art_scale: float) -> void:
	for s: Array in segs:
		layout.capsules.append({"a": s[0] * art_scale, "b": s[1] * art_scale, "r": s[2] * art_scale})
