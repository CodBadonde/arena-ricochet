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
var background_path: String = ""
var id: String = ""
var display_name: String = ""

const ARENAS: Array[Dictionary] = [
	{"id": "neon_foundry", "name": "NEON FOUNDRY"},
	{"id": "stone_ruins", "name": "STONE RUINS"},
]


## Returns the arena with this id; "random" (or an unknown id) picks one at random.
static func by_id(arena_id: String) -> ArenaLayout:
	match arena_id:
		"neon_foundry":
			return arena_01()
		"stone_ruins":
			return arena_02()
	return arena_01() if randi() % 2 == 0 else arena_02()


## Arena 01 ("Neon Foundry"), traced from assets/arenas/arena_01.jpg.
## Coordinates were measured on a 1600 x 900 copy of the art and are scaled by ART_SCALE.
static func arena_01() -> ArenaLayout:
	const ART_SCALE: float = 1.2
	var layout := ArenaLayout.new()
	layout.id = "neon_foundry"
	layout.display_name = "NEON FOUNDRY"
	layout.background_path = "res://assets/arenas/arena_01.jpg"
	layout.bounds = Rect2(Vector2(80, 80) * ART_SCALE, Vector2(1440, 740) * ART_SCALE)

	var segs: Array = [
		# Corner braces
		[Vector2(80, 140), Vector2(140, 80), 6.0],
		[Vector2(1460, 80), Vector2(1520, 140), 6.0],
		[Vector2(80, 760), Vector2(140, 820), 6.0],
		[Vector2(1460, 820), Vector2(1520, 760), 6.0],
		# Horizontal bars either side of the hub
		[Vector2(238, 450), Vector2(568, 450), 14.0],
		[Vector2(1032, 450), Vector2(1362, 450), 14.0],
		# Angled brackets around the hub
		[Vector2(556, 326), Vector2(636, 232), 12.0],
		[Vector2(636, 232), Vector2(695, 232), 12.0],
		[Vector2(1044, 326), Vector2(964, 232), 12.0],
		[Vector2(964, 232), Vector2(905, 232), 12.0],
		[Vector2(556, 574), Vector2(636, 668), 12.0],
		[Vector2(636, 668), Vector2(695, 668), 12.0],
		[Vector2(1044, 574), Vector2(964, 668), 12.0],
		[Vector2(964, 668), Vector2(905, 668), 12.0],
	]
	# Four hollow diamonds
	for centre: Vector2 in [Vector2(340, 255), Vector2(1260, 255), Vector2(340, 645), Vector2(1260, 645)]:
		var pts: Array[Vector2] = [
			centre + Vector2(-85, 0), centre + Vector2(0, -85),
			centre + Vector2(85, 0), centre + Vector2(0, 85),
		]
		for i: int in 4:
			segs.append([pts[i], pts[(i + 1) % 4], 12.0])

	for s: Array in segs:
		layout.capsules.append({"a": s[0] * ART_SCALE, "b": s[1] * ART_SCALE, "r": s[2] * ART_SCALE})

	# Central hub acts as a bumper
	layout.circles.append({"c": Vector2(800, 450) * ART_SCALE, "r": 98.0 * ART_SCALE, "bumper": true})

	for p: Vector2 in [
		Vector2(800, 140), Vector2(800, 760), Vector2(150, 450), Vector2(1450, 450),
		Vector2(480, 140), Vector2(1120, 760), Vector2(1120, 140), Vector2(480, 760),
	]:
		layout.spawns.append(p * ART_SCALE)
	return layout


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
	for p: Vector2 in [
		Vector2(800, 150), Vector2(800, 750), Vector2(170, 450), Vector2(1430, 450),
		Vector2(220, 190), Vector2(1380, 710), Vector2(1380, 190), Vector2(220, 710),
	]:
		layout.spawns.append(p * ART_SCALE)
	return layout
