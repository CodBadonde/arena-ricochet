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
## Multiplies floor friction and drag. Below 1 = slippery (ice).
var floor_grip: float = 1.0

## "short" is the label on the arena picker buttons.
const ARENAS: Array[Dictionary] = [
	{"id": "stone_ruins", "name": "STONE RUINS", "short": "RUINS"},
	{"id": "ice_temple", "name": "ICE TEMPLE", "short": "ICE"},
]


## Returns the arena with this id; "random" (or an unknown id) picks one at random.
static func by_id(arena_id: String) -> ArenaLayout:
	match arena_id:
		"stone_ruins":
			return arena_02()
		"ice_temple":
			return arena_03()
	return arena_02() if randi() % 2 == 0 else arena_03()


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
	for p: Vector2 in [
		Vector2(800, 150), Vector2(800, 750), Vector2(180, 450), Vector2(1420, 450),
		Vector2(230, 200), Vector2(1370, 700), Vector2(1370, 200), Vector2(230, 700),
	]:
		layout.spawns.append(p * ART_SCALE)
	return layout
