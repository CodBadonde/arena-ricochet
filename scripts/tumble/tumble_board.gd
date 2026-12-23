class_name TumbleBoard
extends RefCounted
## The rules of TOKEN TUMBLE (D-063), with no nodes, input or clock: a wall of
## tokens grows from the right, shots fly from the left and bounce off the top and
## bottom. Three or more of one fighter touching are smashed, and whatever that
## leaves hanging tumbles. The same seed gives the same wall and the same shots.
##
## Tokens sit in a honeycomb of straight columns. Column 0 touches the right wall;
## every other column is half a token lower.

const ROWS: int = 9
const SIZE: float = 92.0  # across a token
const R: float = SIZE / 2.0
const COLUMN: float = SIZE * 0.8660254
const FIELD := Vector2(1400.0, SIZE * (ROWS + 0.5))
const LAUNCHER := Vector2(128.0, FIELD.y / 2.0)
## A flying token touches others at a little under full size, so it can slip
## through gaps that look wide enough.
const TOUCH: float = SIZE * 0.86
const HERO_TOUCH: float = SIZE * 0.98
## Steepest shot, as an angle from straight ahead.
const MAX_ANGLE: float = 1.36

var kinds: Array[String] = []
var cells: Dictionary = {}  # Vector2i(column, row) -> index in kinds
var parity: int = 0  # which columns are the lower ones; flips when the wall moves
var current: int = 0
var next: int = 0
var misses_left: int = 0
var pushes: int = 0  # times misses moved the wall
var reserve: int = 0  # columns still to come
var shots: int = 0
var score: int = 0
var streak: int = 0
var best_streak: int = 0
var smashed: int = 0
var tumbled: int = 0
var charge: int = 0
var hero_loaded: bool = false
var over: bool = false
var won: bool = false
## What clearing the wall added, for the results.
var clear_points: int = 0

var _order: Array = []  # shuffles the fighters between days with the same pattern
var _pattern: int = 0
var _blobs: Array[Vector3] = []  # x, y, kind: for the patches pattern
var _built: int = 0  # columns made so far
var _wall_rng := RandomNumberGenerator.new()
var _shot_rng := RandomNumberGenerator.new()


static func create(day_seed: int) -> TumbleBoard:
	var b := TumbleBoard.new()
	b.kinds = TumbleCatalog.kinds(day_seed)
	b._wall_rng.seed = day_seed + 1
	b._shot_rng.seed = day_seed + 2
	b._build_wall()
	b.misses_left = b.misses_allowed()
	b.current = b._draw_kind()
	b.next = b._draw_kind()
	return b


func copy() -> TumbleBoard:
	var b := TumbleBoard.new()
	for key: String in ["kinds", "parity", "current", "next", "misses_left", "pushes", "reserve", "_order", "_pattern", "_blobs", "_built", "shots", "score", "streak",
			"best_streak", "smashed", "tumbled", "charge", "hero_loaded", "over", "won", "clear_points"]:
		b.set(key, get(key))
	b.cells = cells.duplicate()
	b._wall_rng.state = _wall_rng.state
	b._shot_rng.state = _shot_rng.state
	return b


# --- The wall -------------------------------------------------------------------

func _build_wall() -> void:
	_order = range(kinds.size())
	for i: int in range(_order.size() - 1, 0, -1):
		var j: int = _wall_rng.randi_range(0, i)
		var held: int = _order[i]
		_order[i] = _order[j]
		_order[j] = held
	_pattern = _wall_rng.randi_range(0, TumbleCatalog.PATTERNS - 1)
	for i: int in 44:
		_blobs.append(Vector3(_wall_rng.randf() * (TumbleCatalog.START_COLUMNS + TumbleCatalog.RESERVE), _wall_rng.randf() * ROWS, i % kinds.size()))
	reserve = TumbleCatalog.RESERVE
	for c: int in range(TumbleCatalog.START_COLUMNS - 1, -1, -1):
		_fill_column(c)


## The next column of the day's pattern.
func _fill_column(c: int) -> void:
	var left: Array[int] = kinds_left()
	for r: int in ROWS:
		var y: float = r + 0.5 * lower(c)
		var k: int = 0
		match _pattern:
			0:  # slanting bands
				k = floori((_built * 0.9 + y) / 1.8)
			1:  # arrowheads
				k = floori((_built + absf(y - 4.25) * 0.9) / 1.6)
			2:  # bricks
				k = (_built / 2) * 2 + floori((y + (_built / 2) * 1.5) / 3.0)
			3:  # rings
				k = floori(Vector2(_built % 9 - 4, y - 4.25).length() / 1.35) + _built / 9
			4:  # waves
				k = floori((y + 1.4 * sin(_built * 1.1)) / 1.7) + 6
			_:  # patches
				var near: float = INF
				for blob: Vector3 in _blobs:
					var d: float = Vector2(blob.x - _built, blob.y - y).length_squared()
					if d < near:
						near = d
						k = int(blob.z)
		k = _order[posmod(k, kinds.size())]
		if _wall_rng.randf() < TumbleCatalog.NOISE:
			k = _wall_rng.randi_range(0, kinds.size() - 1)
		if reserve <= 0 and _built >= TumbleCatalog.START_COLUMNS + TumbleCatalog.RESERVE and not left.has(k):
			k = left[_wall_rng.randi_range(0, left.size() - 1)]  # an extra column never brings a fighter back
		cells[Vector2i(c, r)] = k
	_built += 1


## 1 if this column sits half a token lower.
func lower(column: int) -> int:
	return (column + parity) & 1


## The middle of a cell on the field.
func at(cell: Vector2i) -> Vector2:
	return Vector2(FIELD.x - R - cell.x * COLUMN, R + cell.y * SIZE + R * lower(cell.x))


## The x of the line the wall must not reach.
static func line_x() -> float:
	return FIELD.x - SIZE - (TumbleCatalog.LIMIT - 1) * COLUMN - 14.0


func neighbours(cell: Vector2i) -> Array[Vector2i]:
	var low: int = lower(cell.x)
	var out: Array[Vector2i] = []
	for n: Vector2i in [Vector2i(cell.x, cell.y - 1), Vector2i(cell.x, cell.y + 1),
			Vector2i(cell.x - 1, cell.y - 1 + low), Vector2i(cell.x - 1, cell.y + low),
			Vector2i(cell.x + 1, cell.y - 1 + low), Vector2i(cell.x + 1, cell.y + low)]:
		if n.x >= 0 and n.y >= 0 and n.y < ROWS:
			out.append(n)
	return out


## The furthest column with a token in it, -1 if the wall is gone.
func front_column() -> int:
	var out: int = -1
	for c: Vector2i in cells:
		out = maxi(out, c.x)
	return out


func misses_allowed() -> int:
	return TumbleCatalog.MISSES[mini(pushes, TumbleCatalog.MISSES.size() - 1)]


## Fighters still in the wall.
func kinds_left() -> Array[int]:
	var out: Array[int] = []
	for i: int in kinds.size():
		if cells.values().has(i):
			out.append(i)
	return out


func _draw_kind() -> int:
	var left: Array[int] = kinds_left()
	if left.is_empty():
		return 0
	if _shot_rng.randf() < TumbleCatalog.KIND_DEAL:
		var pairs: Array[int] = _pairs_waiting()
		if not pairs.is_empty():
			left = pairs
	return left[_shot_rng.randi_range(0, left.size() - 1)]


## Fighters with two or more together at the edge of the wall.
func _pairs_waiting() -> Array[int]:
	var out: Array[int] = []
	for c: Vector2i in cells:
		var k: int = cells[c]
		if out.has(k):
			continue
		var around: Array[Vector2i] = neighbours(c)
		if around.any(func(n: Vector2i) -> bool: return not cells.has(n)) and around.any(func(n: Vector2i) -> bool: return cells.get(n, -1) == k):
			out.append(k)
	out.sort()
	return out


## The wall moves one column in.
func _push() -> void:
	var moved: Dictionary = {}
	for c: Vector2i in cells:
		moved[c + Vector2i(1, 0)] = cells[c]
	cells = moved
	parity ^= 1
	_fill_column(0)
	reserve = maxi(0, reserve - 1)


# --- Shots ------------------------------------------------------------------------

## Keeps a direction inside what the launcher can do.
static func clamp_aim(dir: Vector2) -> Vector2:
	return Vector2.from_angle(clampf(dir.angle(), -MAX_ANGLE, MAX_ANGLE))


## The exact flight of a shot: {"points": corners of the path, "cell": where it
## stops, "hits": cells your own fighter goes through, in order}.
func trace(dir: Vector2, hero: bool = hero_loaded) -> Dictionary:
	dir = clamp_aim(dir)
	var pos: Vector2 = LAUNCHER
	var points := PackedVector2Array([pos])
	var hits: Array[Vector2i] = []
	for _bounce: int in 40:
		var way: float = (FIELD.x - R - pos.x) / dir.x
		var done: bool = true
		if absf(dir.y) > 0.0001:
			var side: float = ((FIELD.y - R if dir.y > 0.0 else R) - pos.y) / dir.y
			if side < way:
				way = side
				done = false
		var passed: Array[Vector3] = []  # distance, then the cell
		for c: Vector2i in cells:
			var to: Vector2 = at(c) - pos
			var ahead: float = to.dot(dir)
			var reach: float = HERO_TOUCH if hero else TOUCH
			var off: float = to.length_squared() - ahead * ahead
			if ahead <= 0.0 or off >= reach * reach:
				continue
			var touch: float = maxf(0.0, ahead - sqrt(reach * reach - off))
			if hero:
				if touch <= way and not hits.has(c):
					passed.append(Vector3(touch, c.x, c.y))
			elif touch < way:
				way = touch
				done = true
		passed.sort()
		for p: Vector3 in passed:
			hits.append(Vector2i(int(p.y), int(p.z)))
		pos += dir * way
		points.append(pos)
		if done:
			break
		dir.y = -dir.y
	return {"points": points, "cell": Vector2i(-1, -1) if hero else _cell_near(pos), "hits": hits}


## The free cell nearest to `pos` that touches the wall or another token.
func _cell_near(pos: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near: float = INF
	var column: int = roundi((FIELD.x - R - pos.x) / COLUMN)
	for c: int in range(maxi(0, column - 2), column + 3):
		for r: int in ROWS:
			var cell := Vector2i(c, r)
			var d: float = at(cell).distance_squared_to(pos)
			if d >= near or cells.has(cell):
				continue
			if c == 0 or neighbours(cell).any(func(n: Vector2i) -> bool: return cells.has(n)):
				near = d
				best = cell
	return best


## Every cell of one fighter connected to `cell`, nearest first, as if it held `kind`.
func group(cell: Vector2i, kind: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = [cell]
	var i: int = 0
	while i < out.size():
		for n: Vector2i in neighbours(out[i]):
			if cells.get(n, -1) == kind and not out.has(n):
				out.append(n)
		i += 1
	return out


## Cells no longer connected to the right wall.
func hanging() -> Array[Vector2i]:
	var held: Dictionary = {}
	var open: Array[Vector2i] = []
	for r: int in ROWS:
		if cells.has(Vector2i(0, r)):
			held[Vector2i(0, r)] = true
			open.append(Vector2i(0, r))
	while not open.is_empty():
		for n: Vector2i in neighbours(open.pop_back()):
			if cells.has(n) and not held.has(n):
				held[n] = true
				open.append(n)
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		if not held.has(c):
			out.append(c)
	return out


func swap() -> bool:
	if over or hero_loaded:
		return false
	var held: int = current
	current = next
	next = held
	return true


func hero_ready() -> bool:
	return charge >= TumbleCatalog.HERO_CHARGE


## Puts your own fighter on the launcher, or takes it off again.
func toggle_hero() -> bool:
	if over or (not hero_loaded and not hero_ready()):
		return false
	hero_loaded = not hero_loaded
	return true


## Fires and works out everything that follows, for the view to play back:
## {"hero", "kind", "points" (path), "cell", "smashed": [[cell, kind]], "tumbled":
## [[cell, kind]], "score", "streak", "moved": columns the wall
## moved, "missed": the wall moved because of misses}. Cells are from before it moved.
func shoot(dir: Vector2) -> Dictionary:
	if over:
		return {}
	var path: Dictionary = trace(dir)
	var out: Dictionary = {"hero": hero_loaded, "kind": current, "points": path["points"], "cell": path["cell"],
		"smashed": [], "tumbled": [], "score": 0, "streak": 0, "moved": 0, "missed": false}
	shots += 1
	var gone: Array[Vector2i] = []
	if hero_loaded:
		gone = path["hits"]
		hero_loaded = false
		charge = 0
	else:
		cells[path["cell"]] = current
		gone = group(path["cell"], current)
		if gone.size() < 3:
			gone = []
		current = -1
	for c: Vector2i in gone:
		out["smashed"].append([c, cells[c]])
		cells.erase(c)
	if not gone.is_empty():
		for c: Vector2i in hanging():
			out["tumbled"].append([c, cells[c]])
			cells.erase(c)
		_add_points(out)
	else:
		streak = 0
		misses_left -= 1
		if misses_left <= 0:
			pushes += 1
			misses_left = misses_allowed()
			_push()
			out["moved"] = 1
			out["missed"] = true
	while reserve > 0 and front_column() < TumbleCatalog.MIN_COLUMNS - 1:
		_push()
		out["moved"] += 1
	_finish_turn()
	return out


func _add_points(out: Dictionary) -> void:
	var n: int = out["smashed"].size()
	var fell: int = out["tumbled"].size()
	streak += 1
	best_streak = maxi(best_streak, streak)
	var times: int = mini(streak, TumbleCatalog.MAX_STREAK)
	var points: int = n * TumbleCatalog.POINTS_HERO if out["hero"] else n * TumbleCatalog.POINTS_SMASH + maxi(0, n - 3) * TumbleCatalog.POINTS_EXTRA
	points = (points + fell * TumbleCatalog.POINTS_TUMBLE) * times
	out["score"] = points
	out["streak"] = streak
	score += points
	smashed += n
	tumbled += fell
	if not out["hero"]:
		charge = mini(charge + n + fell, TumbleCatalog.HERO_CHARGE)


func _finish_turn() -> void:
	if cells.is_empty():
		over = true
		won = true
		clear_points = TumbleCatalog.POINTS_CLEAR + maxi(0, TumbleCatalog.PAR - shots) * TumbleCatalog.POINTS_PER_SPARE
		score += clear_points
		return
	if front_column() >= TumbleCatalog.LIMIT:
		over = true
		return
	if current == -1:
		current = next
		next = _draw_kind()
	# A fighter that has left the wall can't match anything any more
	var left: Array[int] = kinds_left()
	if not left.has(current):
		current = _draw_kind()
	if not left.has(next):
		next = _draw_kind()
