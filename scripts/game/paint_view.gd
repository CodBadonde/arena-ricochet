class_name PaintView
extends Sprite2D
## Draws the floor paint grid (SimPaint) as one small texture stretched over the
## arena. Reads simulation state only; only changed cells are redrawn each frame.
## A shader turns the coarse cells into smooth, crisp-edged paint (D-040).

const PAINT_ALPHA: float = 0.55

## Each pixel looks at the 3x3 cells around it with smooth (quadratic B-spline)
## weights; the colour with the most weight wins, so edges are clean curves
## instead of blurry steps. A thin bright rim marks where two areas meet.
const SHADER: String = """
shader_type canvas_item;
uniform sampler2D cells : filter_nearest, repeat_disable;

void fragment() {
	vec2 res = vec2(textureSize(cells, 0));
	vec2 p = UV * res;
	vec2 base = floor(p);
	vec2 f = p - base - 0.5;
	vec3 wx = vec3(0.5 * (0.5 - f.x) * (0.5 - f.x), 0.75 - f.x * f.x, 0.5 * (0.5 + f.x) * (0.5 + f.x));
	vec3 wy = vec3(0.5 * (0.5 - f.y) * (0.5 - f.y), 0.75 - f.y * f.y, 0.5 * (0.5 + f.y) * (0.5 + f.y));
	vec4 c[9];
	float w[9];
	for (int y = 0; y < 3; y++) {
		for (int x = 0; x < 3; x++) {
			int i = y * 3 + x;
			c[i] = texelFetch(cells, ivec2(clamp(base + vec2(float(x - 1), float(y - 1)), vec2(0.0), res - 1.0)), 0);
			w[i] = wx[x] * wy[y];
		}
	}
	vec4 best = c[4];
	vec4 second = c[4];
	float best_w = -1.0;
	float second_w = 0.0;
	for (int i = 0; i < 9; i++) {
		float sum = 0.0;
		for (int j = 0; j < 9; j++) {
			vec4 d = abs(c[i] - c[j]);
			if (d.r + d.g + d.b + d.a < 0.02) {
				sum += w[j];
			}
		}
		vec4 e = abs(c[i] - best);
		bool same = best_w >= 0.0 && e.r + e.g + e.b + e.a < 0.02;
		if (same) {
			continue;
		}
		if (sum > best_w) {
			second = best;
			second_w = max(best_w, 0.0);
			best = c[i];
			best_w = sum;
		} else if (sum > second_w) {
			second = c[i];
			second_w = sum;
		}
	}
	float gap = best_w - second_w;
	float aa = clamp(fwidth(p.x) * 1.2, 0.02, 0.5);
	vec4 col = best;
	if (second_w > 0.0) {
		vec4 mid = vec4(mix(best.rgb, second.rgb, step(best.a, 0.01)), mix(best.a, second.a, 0.5));
		col = mix(mid, best, smoothstep(0.0, aa, gap));
		float rim = 1.0 - smoothstep(0.18, 0.18 + aa, gap);
		col.rgb = mix(col.rgb, vec3(1.0), 0.35 * rim * step(0.01, best.a));
		col.a = mix(col.a, min(1.0, col.a + 0.3), rim * step(0.01, best.a));
	}
	COLOR = col;
}
"""

var paint: SimPaint
var colors: Dictionary = {}  # body id -> Color

var _image: Image
var _tex: ImageTexture


func setup(p_paint: SimPaint, body_colors: Dictionary) -> void:
	paint = p_paint
	for id: int in body_colors:
		colors[id] = Color(body_colors[id], PAINT_ALPHA)
	centered = false
	_image = Image.create_empty(paint.columns, paint.rows, false, Image.FORMAT_RGBA8)
	_image.fill(Color(0, 0, 0, 0))
	_tex = ImageTexture.create_from_image(_image)
	texture = _tex
	scale = Vector2.ONE * paint.cell_size
	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("cells", _tex)
	material = mat
	_flush()


func _process(_delta: float) -> void:
	_flush()


func _flush() -> void:
	if paint == null or paint.dirty.is_empty():
		return
	var clear := Color(0, 0, 0, 0)
	for i: int in paint.take_dirty():
		var owner_id: int = paint.owners[i]
		_image.set_pixel(i % paint.columns, i / paint.columns, colors.get(owner_id, clear))
	_tex.update(_image)
