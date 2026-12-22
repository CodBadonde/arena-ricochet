class_name SimPaint
extends RefCounted
## Floor paint for the paint and capture modes (D-012). Part of the simulation:
## the floor is a grid of cells, each owned by one body or nobody. A moving
## body paints every floor cell under its paint brush, taking cells from
## whoever owned them. Coverage is the share of all paintable floor a body owns.
## Pure data, no nodes, so it can run on a server with the rest of SimWorld.

const NO_OWNER: int = -1
## Marks cells under walls and obstacles; they can never be painted. Floor under
## a breakable counts as floor, it opens up when that is smashed.
const BLOCKED: int = -2

var cell_size: float
var columns: int
var rows: int
## One entry per cell: owner body id, NO_OWNER or BLOCKED.
var owners: PackedInt32Array = PackedInt32Array()
var paintable_cells: int = 0
## Cells changed since the presentation last read them (indices into owners).
var dirty: PackedInt32Array = PackedInt32Array()

var _counts: Dictionary = {}  # body id -> cells owned


func _init(layout: ArenaLayout, p_cell_size: float) -> void:
	cell_size = maxf(4.0, p_cell_size)
	columns = ceili(layout.size.x / cell_size)
	rows = ceili(layout.size.y / cell_size)
	owners.resize(columns * rows)
	for row: int in rows:
		for col: int in columns:
			var i: int = row * columns + col
			if _is_floor(layout, cell_centre(i)):
				owners[i] = NO_OWNER
				paintable_cells += 1
			else:
				owners[i] = BLOCKED
	_block_enclosed(layout)


func cell_centre(index: int) -> Vector2:
	return Vector2((index % columns) + 0.5, (index / columns) + 0.5) * cell_size


## Paints every floor cell whose centre is within `radius` of `centre`.
func stamp(body_id: int, centre: Vector2, radius: float) -> void:
	var col_min: int = maxi(0, floori((centre.x - radius) / cell_size))
	var col_max: int = mini(columns - 1, floori((centre.x + radius) / cell_size))
	var row_min: int = maxi(0, floori((centre.y - radius) / cell_size))
	var row_max: int = mini(rows - 1, floori((centre.y + radius) / cell_size))
	var r_sq: float = radius * radius
	for row: int in range(row_min, row_max + 1):
		var dy: float = (row + 0.5) * cell_size - centre.y
		for col: int in range(col_min, col_max + 1):
			var dx: float = (col + 0.5) * cell_size - centre.x
			if dx * dx + dy * dy > r_sq:
				continue
			var i: int = row * columns + col
			var old: int = owners[i]
			if old == body_id or old == BLOCKED:
				continue
			if old >= 0:
				_counts[old] = int(_counts.get(old, 0)) - 1
			_counts[body_id] = int(_counts.get(body_id, 0)) + 1
			owners[i] = body_id
			dirty.append(i)


## Sets one cell's owner directly (online phones copy the server's paint, D-037).
func set_owner(index: int, body_id: int) -> void:
	if index < 0 or index >= owners.size():
		return
	var old: int = owners[index]
	if old == body_id or old == BLOCKED or body_id == BLOCKED:
		return
	if old >= 0:
		_counts[old] = int(_counts.get(old, 0)) - 1
	if body_id >= 0:
		_counts[body_id] = int(_counts.get(body_id, 0)) + 1
	owners[index] = body_id
	dirty.append(index)


func cells_owned(body_id: int) -> int:
	return int(_counts.get(body_id, 0))


## Share of the paintable floor this body owns, 0 to 1.
func coverage(body_id: int) -> float:
	if paintable_cells <= 0:
		return 0.0
	return float(cells_owned(body_id)) / float(paintable_cells)


## Returns and clears the list of changed cells (for drawing).
func take_dirty() -> PackedInt32Array:
	var out: PackedInt32Array = dirty
	dirty = PackedInt32Array()
	return out


## Floor sealed inside an obstacle (e.g. a hollow diamond) can never be reached,
## so it is blocked too. Flood-fills from the spawn points.
func _block_enclosed(layout: ArenaLayout) -> void:
	if layout.spawns.is_empty():
		return
	var reached := PackedByteArray()
	reached.resize(owners.size())
	var stack: PackedInt32Array = PackedInt32Array()
	for spawn: Vector2 in layout.spawns:
		var i: int = clampi(int(spawn.y / cell_size), 0, rows - 1) * columns + clampi(int(spawn.x / cell_size), 0, columns - 1)
		if owners[i] != BLOCKED and reached[i] == 0:
			reached[i] = 1
			stack.append(i)
	while not stack.is_empty():
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		var col: int = i % columns
		for n: int in [i - columns, i + columns, i - 1 if col > 0 else -1, i + 1 if col < columns - 1 else -1]:
			if n >= 0 and n < owners.size() and reached[n] == 0 and owners[n] != BLOCKED:
				reached[n] = 1
				stack.append(n)
	for i: int in owners.size():
		if owners[i] == NO_OWNER and reached[i] == 0:
			owners[i] = BLOCKED
			paintable_cells -= 1


static func _is_floor(layout: ArenaLayout, p: Vector2) -> bool:
	if not layout.bounds.has_point(p):
		return false
	for cap: Dictionary in layout.capsules:
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, cap["a"], cap["b"])
		if not cap.has("break") and p.distance_to(c) < float(cap["r"]):
			return false
	for circ: Dictionary in layout.circles:
		if not circ.has("break") and p.distance_to(circ["c"]) < float(circ["r"]):
			return false
	# Cut-off corners (chamfers) are thin capsules; the wedge behind them is not floor.
	for cap: Dictionary in layout.capsules:
		if _behind_corner(layout.bounds, p, cap["a"], cap["b"]):
			return false
	return true


## True when p lies in the corner wedge cut off by a diagonal segment that joins
## two sides of the bounds.
static func _behind_corner(rect: Rect2, p: Vector2, a: Vector2, b: Vector2) -> bool:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for corner: Vector2 in corners:
		if a.distance_to(corner) < 120.0 and b.distance_to(corner) < 120.0 and absf(a.x - b.x) > 1.0 and absf(a.y - b.y) > 1.0:
			var side_p: float = (b - a).cross(p - a)
			var side_c: float = (b - a).cross(corner - a)
			return signf(side_p) == signf(side_c)
	return false
