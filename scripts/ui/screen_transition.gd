class_name ScreenTransition
extends CanvasLayer
## Diamond-wipe transition between screens: diamonds grow across the screen
## from left to right, the screen swaps underneath, then they shrink away.
## With reduced motion it is a plain fade.

const COVER_TIME: float = 0.3
const REVEAL_TIME: float = 0.38

const SHADER: String = """
shader_type canvas_item;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float reveal = 0.0;
uniform float fade = 0.0;
uniform float aspect = 1.78;
uniform float cells = 9.0;
uniform vec4 fill_color : source_color = vec4(0.07, 0.09, 0.13, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.76, 0.24, 1.0);

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y) * cells;
	vec2 cell = fract(p) - 0.5;
	float d = abs(cell.x) + abs(cell.y);
	// Sweep: left to right when covering, continues off to the right when revealing
	float sweep = UV.x * 0.75 + UV.y * 0.25;
	float t = progress * 1.8 - sweep * 0.8;
	if (reveal > 0.5) {
		t = (1.0 - progress) * 1.8 - (1.0 - sweep) * 0.8;
	}
	float r = clamp(t, 0.0, 1.0) * 1.05;
	float aa = 0.04;
	float inside = 1.0 - smoothstep(r - aa, r, d);
	float edge = smoothstep(r - 0.12, r - 0.06, d) * inside * step(r, 1.0);
	COLOR = vec4(mix(fill_color.rgb, edge_color.rgb, edge), inside);
	if (fade > 0.5) {
		COLOR = vec4(fill_color.rgb, reveal > 0.5 ? 1.0 - progress : progress);
	}
}
"""

var busy: bool = false
## The swap to run when the screen is covered. A newer request made while
## covering replaces it, so an older screen can never land on top of a newer
## one (an online match can start in the middle of a transition).
var _pending: Callable
var _covered: bool = false
var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	UiKit.full_rect(_rect)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


## Covers the screen, calls `swap` while covered, then reveals the new screen.
func run(swap: Callable) -> void:
	if busy:
		if _covered:
			swap.call()
		else:
			_pending = swap
		return
	busy = true
	_covered = false
	_pending = swap
	var vp: Vector2 = _rect.get_viewport_rect().size
	_mat.set_shader_parameter("aspect", vp.x / maxf(vp.y, 1.0))
	_mat.set_shader_parameter("fade", 1.0 if GameSettings.reduced_motion else 0.0)
	_mat.set_shader_parameter("reveal", 0.0)
	_mat.set_shader_parameter("progress", 0.0)
	_rect.visible = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw: Tween = create_tween()
	tw.tween_method(_set_progress, 0.0, 1.0, COVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_covered = true
		_pending.call()
		_mat.set_shader_parameter("reveal", 1.0)
		_mat.set_shader_parameter("progress", 0.0))
	tw.tween_interval(0.05)
	tw.tween_method(_set_progress, 0.0, 1.0, REVEAL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_rect.visible = false
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		busy = false)


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter("progress", v)
