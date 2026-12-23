class_name Shine
extends Node
## A streak of light that sweeps across a painted button or sign now and then.
## It only lights up what is drawn there, so it never shows a square edge.
## `Shine.put(button)` is all it takes; nothing happens with reduced motion.

const SHADER: String = "
shader_type canvas_item;
uniform float at = -1000000.0;
uniform float width = 60.0;
uniform float slant = 0.45;
uniform float strength = 0.55;
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float d = abs(world.x + world.y * slant - at) / width;
	COLOR.rgb += vec3(1.0, 0.95, 0.8) * smoothstep(1.0, 0.0, d) * strength;
}
"
const SWEEP: float = 0.7

static var _shader: Shader

var _every: float
var _t: float
var _mat: ShaderMaterial


## Sweeps after `first` seconds, then every `every` seconds.
static func put(on: Control, first: float = 1.5, every: float = 4.0) -> void:
	if GameSettings.reduced_motion:
		return
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var shine := Shine.new()
	shine._every = every
	shine._t = -first
	shine._mat = ShaderMaterial.new()
	shine._mat.shader = _shader
	on.material = shine._mat
	on.add_child(shine)


func _process(delta: float) -> void:
	_t += delta
	if _t >= _every:
		_t -= _every
	var k: float = _t / SWEEP
	if k < 0.0 or k > 1.0:
		_mat.set_shader_parameter("at", -1000000.0)
		return
	var r: Rect2 = (get_parent() as Control).get_global_rect()
	var slant: float = 0.45
	var from: float = r.position.x + r.position.y * slant - 80.0
	var to: float = r.end.x + r.end.y * slant + 80.0
	_mat.set_shader_parameter("at", lerpf(from, to, k))
