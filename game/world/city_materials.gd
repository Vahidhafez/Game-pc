extends RefCounted
## Procedural materials for the city (no texture files needed).

const FACADE_SHADER := """
shader_type spatial;
uniform vec3 window_color : source_color = vec3(0.05, 0.08, 0.12);
uniform vec3 light_color : source_color = vec3(1.0, 0.78, 0.45);
uniform vec2 cell_size = vec2(3.0, 3.2);
uniform float night = 0.0;
instance uniform vec3 wall_color : source_color = vec3(0.4, 0.4, 0.42);
instance uniform float seed = 0.0;
varying vec3 world_pos;
varying vec3 world_normal;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float use_z = step(0.5, abs(world_normal.x));
	float u = mix(world_pos.x, world_pos.z, use_z);
	vec2 p = vec2(u, world_pos.y) / cell_size;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float is_wall = 1.0 - step(0.5, abs(world_normal.y));
	float win = step(0.18, f.x) * (1.0 - step(0.82, f.x)) * step(0.22, f.y) * (1.0 - step(0.8, f.y));
	win *= is_wall * step(3.0, world_pos.y);
	float r = hash21(cell + vec2(seed, seed * 1.7));
	float lit = step(0.6, r) * night;
	ALBEDO = mix(wall_color, window_color, win);
	ROUGHNESS = mix(0.85, 0.12, win);
	METALLIC = win * 0.4;
	EMISSION = win * lit * light_color * 2.0;
}
"""
const ROAD_SHADER := """
shader_type spatial;
uniform float road_length = 40.0;
uniform float road_width = 12.0;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
void fragment() {
	float along = UV.y * road_length;
	float across = (UV.x - 0.5) * road_width;
	float grain = hash21(floor(vec2(along, across) * 6.0));
	vec3 col = vec3(0.06) + vec3(grain * 0.035);
	float dash = step(0.5, fract(along / 8.0));
	float center = (1.0 - step(0.12, abs(across))) * dash;
	float edge = step(road_width * 0.5 - 0.5, abs(across)) * (1.0 - step(road_width * 0.5 - 0.35, abs(across)));
	col = mix(col, vec3(0.8, 0.7, 0.3), center);
	col = mix(col, vec3(0.75), edge);
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
"""
static func make_facade_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = FACADE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
static func make_road_material(road_length: float, road_width: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = ROAD_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("road_length", road_length)
	mat.set_shader_parameter("road_width", road_width)
	return mat
static func make_flat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat
static func make_lamp_head() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.7)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.5)
	mat.emission_energy_multiplier = 3.0
	return mat
