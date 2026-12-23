class_name Finale
extends Node2D
## The end of a match (D-068): slow motion on the last knockout, then the camera
## turns to the winner in a spotlight. It starts once the match is decided, so it
## can't affect anyone, online or not. This node keeps the clock, says where the
## camera looks, and draws the spotlight under the tokens; Match does the rest.

## A knocked out token's exit runs this much faster in the slow motion.
const EXIT_RATE: float = 2.4

## The camera has turned to the winner.
signal winner_shown

var tuning: SimTuning
var by_ko: bool = true
var winner: TokenView  # null on a draw
var yours: bool = false
## Middle of the last knockout.
var spot: Vector2 = Vector2.ZERO
var accent: Color = Color.WHITE

var time: float = 0.0
## The results are up; the winner stays lit behind them.
var ended: bool = false
var _shown: bool = false
var _glow: Texture2D


func _ready() -> void:
	_glow = GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.85))
	g.set_color(1, Color(1, 1, 1, 0.0))
	(_glow as GradientTexture2D).gradient = g
	(_glow as GradientTexture2D).fill = GradientTexture2D.FILL_RADIAL
	(_glow as GradientTexture2D).fill_from = Vector2(0.5, 0.5)
	(_glow as GradientTexture2D).fill_to = Vector2(1.0, 0.5)


func advance(delta: float) -> void:
	time += delta
	if not _shown and winner != null and time >= BattleFeel.winner_at(tuning, by_ko):
		_shown = true
		winner_shown.emit()


func speed() -> float:
	return BattleFeel.finale_speed(tuning, time, by_ko)


func is_done() -> bool:
	return time >= BattleFeel.finale_length(tuning, by_ko, winner != null, yours)


## A tap may skip the rest once the slow motion is over, so a finger still
## busy aiming can't throw it away.
func can_skip() -> bool:
	return time >= BattleFeel.winner_at(tuning, by_ko) + 0.3


## 0..1: how far the picture has turned from the knockout to the winner.
func turn() -> float:
	if winner == null:
		return 0.0
	return smoothstep(0.0, 0.5, time - BattleFeel.winner_at(tuning, by_ko))


## How far the camera has moved in, 1 = the normal view.
func zoom() -> float:
	var onto_ko: float = tuning.finale_zoom if by_ko else 1.0
	return lerpf(lerpf(1.0, onto_ko, ease(clampf(time / 0.3, 0.0, 1.0), 0.4)), tuning.winner_zoom, turn())


func focus() -> Vector2:
	return spot.lerp(winner.position, turn()) if winner != null else spot


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var k: float = turn()
	if k <= 0.02:  # the rays need some length to be drawn
		return
	# Everything but the winner goes dark
	draw_rect(Rect2(-3000, -3000, 9000, 8000), Color(0.02, 0.02, 0.06, 0.62 * k))
	var c: Vector2 = winner.position
	var r: float = 360.0
	draw_texture_rect(_glow, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(accent.lightened(0.25), 0.8 * k))
	var rays: int = 14
	for i: int in rays:
		var a: float = time * 0.35 + TAU * i / rays
		var wide: float = TAU / rays * 0.42
		var far: float = 620.0 * k
		draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * far, c + Vector2.from_angle(a + wide) * far]),
			PackedColorArray([Color(1.0, 0.95, 0.75, 0.5 * k), Color(accent, 0.0), Color(accent, 0.0)]))
