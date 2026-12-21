class_name AbilityView
extends Node2D
## Draws ability zones on the floor (fire trail, acid pool, spore cloud,
## gravity well, riptide current). Reads SimAbilities.zones; never changes them.

var world: SimWorld
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	for z: Dictionary in world.abilities.zones:
		var pos: Vector2 = z["pos"]
		var r: float = z["radius"]
		var life: float = maxf(0.01, z["life"])
		var left: float = float(z["time"]) / life
		var fade: float = clampf(left * 4.0, 0.0, 1.0) * clampf((1.0 - left) * 12.0, 0.0, 1.0)
		var owner: SimBody = world.get_body(z["owner"])
		var accent: Color = CharacterRoster.accent(owner.character_id) if owner != null else Color.WHITE
		match z["kind"]:
			"fire":
				var flick: float = 0.85 + 0.15 * sin(_time * 18.0 + pos.x * 0.05)
				draw_circle(pos, r * flick, Color(1.0, 0.35, 0.05, 0.35 * fade))
				draw_circle(pos, r * 0.55 * flick, Color(1.0, 0.8, 0.2, 0.45 * fade))
			"acid":
				draw_circle(pos, r, Color(0.45, 1.0, 0.1, 0.28 * fade))
				draw_arc(pos, r, 0.0, TAU, 48, Color(0.6, 1.0, 0.2, 0.8 * fade), 4.0, true)
				for i: int in 5:
					var a: float = _time * 0.7 + i * 1.3
					var b: Vector2 = pos + Vector2(cos(a), sin(a * 1.3)) * r * 0.55
					draw_circle(b, 8.0 + 4.0 * sin(_time * 4.0 + i), Color(0.8, 1.0, 0.4, 0.5 * fade))
			"leak":
				# Toxic waste puddle: wobbly blobs with a bright rim and bubbles
				for i: int in 4:
					var ang: float = i * 1.7 + pos.x * 0.01
					var off := Vector2(cos(ang), sin(ang)) * r * 0.35
					draw_circle(pos + off, r * (0.62 + 0.06 * sin(_time * 3.0 + i)), Color(0.35, 0.85, 0.05, 0.42 * fade))
				draw_circle(pos, r * 0.55, Color(0.6, 1.0, 0.2, 0.5 * fade))
				draw_arc(pos, r * 0.85, 0.0, TAU, 28, Color(0.75, 1.0, 0.3, 0.7 * fade), 3.0, true)
				var bub: float = fmod(_time * 1.5 + pos.y * 0.013, 1.0)
				draw_arc(pos + Vector2(r * 0.25, -r * 0.2), 4.0 + 8.0 * bub, 0.0, TAU, 12, Color(0.9, 1.0, 0.6, (1.0 - bub) * fade), 2.0, true)
			"cloud":
				for i: int in 7:
					var a2: float = i * TAU / 7.0 + _time * 0.3
					draw_circle(pos + Vector2(cos(a2), sin(a2)) * r * 0.45, r * 0.55, Color(0.62, 0.78, 0.45, 0.16 * fade))
				draw_arc(pos, r, 0.0, TAU, 48, Color(0.75, 0.9, 0.5, 0.55 * fade), 3.0, true)
			"well":
				draw_circle(pos, r, Color(0.3, 0.1, 0.6, 0.18 * fade))
				for i: int in 4:
					var k: float = fmod(_time * 0.8 + i * 0.25, 1.0)
					draw_arc(pos, r * (1.0 - k), 0.0, TAU, 56, Color(accent, 0.6 * fade * k), 4.0, true)
				draw_circle(pos, 26.0, Color(0.05, 0.0, 0.1, 0.8 * fade))
			"current":
				var dir: Vector2 = z["dir"]
				draw_circle(pos, r, Color(0.15, 0.75, 0.9, 0.18 * fade))
				var shift: float = fmod(_time * 120.0, 40.0) - 20.0
				var tip: Vector2 = pos + dir * (shift + 14.0)
				var side: Vector2 = dir.orthogonal() * 12.0
				draw_colored_polygon(PackedVector2Array([tip, tip - dir * 18.0 + side, tip - dir * 18.0 - side]),
					Color(0.7, 0.95, 1.0, 0.6 * fade))
			"bramble":
				draw_circle(pos, r, Color(0.2, 0.45, 0.12, 0.35 * fade))
				for i: int in 14:
					var a4: float = TAU * i / 14.0
					var d4 := Vector2.from_angle(a4)
					draw_line(pos + d4 * r * 0.55, pos + d4 * (r + 6.0), Color(0.45, 0.75, 0.25, 0.8 * fade), 4.0, true)
				draw_arc(pos, r, 0.0, TAU, 40, Color(0.35, 0.65, 0.2, 0.9 * fade), 5.0, true)
			"swarm":
				for i: int in 9:
					var a5: float = _time * 7.0 + i * 0.7
					var off := Vector2(cos(a5), sin(a5 * 1.7)) * r * 0.6
					draw_circle(pos + off, 7.0, Color(1.0, 0.85, 0.1, fade))
					draw_circle(pos + off + Vector2(3, 0), 3.0, Color(0.1, 0.1, 0.1, fade))
			"strike":
				var k: float = 1.0 - left
				draw_circle(pos, r, Color(1.0, 0.2, 0.15, 0.12 + 0.2 * k))
				draw_arc(pos, r, 0.0, TAU, 48, Color(1.0, 0.25, 0.2, 0.9), 5.0, true)
				draw_arc(pos, r * (1.0 - k), 0.0, TAU, 48, Color(1.0, 0.9, 0.3, 0.9), 4.0, true)
				draw_line(pos - Vector2(r * 0.4, 0), pos + Vector2(r * 0.4, 0), Color(1, 0.3, 0.2), 4.0)
				draw_line(pos - Vector2(0, r * 0.4), pos + Vector2(0, r * 0.4), Color(1, 0.3, 0.2), 4.0)
