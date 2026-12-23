class_name ImpactMarks
extends Node2D
## Cracks a big hit leaves in the floor (D-068). They fade within seconds and do
## nothing to anyone.

const LIFE: float = 2.6
const MOST: int = 6

var _marks: Array[Dictionary] = []


func crack(at: Vector2, size: float) -> void:
	var lines: Array[PackedVector2Array] = []
	var arms: int = 7
	var turn: float = randf() * TAU
	for i: int in arms:
		var heading: float = turn + TAU * i / arms + randf_range(-0.25, 0.25)
		var length: float = size * randf_range(0.55, 1.0)
		var line := PackedVector2Array([at + Vector2.from_angle(heading) * size * 0.12])
		for step: int in 3:
			heading += randf_range(-0.45, 0.45)
			line.append(line[-1] + Vector2.from_angle(heading) * length / 3.0)
		lines.append(line)
		if i % 2 == 0:
			var fork: float = heading + (0.8 if randf() < 0.5 else -0.8)
			lines.append(PackedVector2Array([line[2], line[2] + Vector2.from_angle(fork) * length * 0.3]))
	_marks.append({"lines": lines, "t": 0.0})
	if _marks.size() > MOST:
		_marks.remove_at(0)
	queue_redraw()


func _process(delta: float) -> void:
	if _marks.is_empty():
		return
	for m: Dictionary in _marks:
		m["t"] += delta
	_marks = _marks.filter(func(m: Dictionary) -> bool: return m["t"] < LIFE)
	queue_redraw()


func _draw() -> void:
	for m: Dictionary in _marks:
		var fade: float = clampf((LIFE - float(m["t"])) / (LIFE * 0.6), 0.0, 1.0)
		var glow: float = clampf(1.0 - float(m["t"]) / 0.5, 0.0, 1.0)
		for line: PackedVector2Array in m["lines"]:
			if glow > 0.0:
				draw_polyline(line, Color(1.0, 0.7, 0.3, 0.8 * glow), 14.0)
			draw_polyline(line, Color(0.05, 0.03, 0.02, 0.7 * fade), 6.0)
