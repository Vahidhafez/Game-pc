extends Node3D
## Street trees: trunks and crowns as two MultiMeshes. Crowns sway in the wind (shader).

const TRUNK_HEIGHT := 2.4
const QUALITY_FRACTION: Array[float] = [0.4, 0.8, 1.0]

const CROWN_SHADER := """
shader_type spatial;
uniform float sway = 0.1;
uniform float wind = 1.0;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y * 0.5 + 0.5, 0.0, 1.0);
	float s = sin(TIME * 1.6 * wind + wp.x * 0.5 + wp.z * 0.4) * sway * wind * h;
	VERTEX.x += s;
	VERTEX.z += s * 0.6;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""

var _crown_material: ShaderMaterial
var _crown_mm: MultiMesh
var _trunk_mm: MultiMesh
var _count: int = 0
var _level: int = 1
var _wind: float = 1.0


## base_positions: ground position of each tree base.
func setup(base_positions: Array[Vector3]) -> void:
	_count = base_positions.size()
	if _count == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	_build_trunks(base_positions, rng)
	_build_crowns(base_positions, rng)
	set_quality(_level)


## level: 0 = low, 1 = medium, 2 = high.
func set_quality(level: int) -> void:
	_level = clampi(level, 0, 2)
	var visible_count: int = int(float(_count) * QUALITY_FRACTION[_level])
	if _trunk_mm != null:
		_trunk_mm.visible_instance_count = visible_count
	if _crown_mm != null:
		_crown_mm.visible_instance_count = visible_count


## gloom: 0 = clear sky, 1 = storm. Stronger wind in bad weather.
func set_weather(gloom: float) -> void:
	var w: float = 1.0 + clampf(gloom, 0.0, 1.0) * 3.0
	if absf(w - _wind) < 0.02:
		return
	_wind = w
	if _crown_material != null:
		_crown_material.set_shader_parameter("wind", _wind)


func _build_trunks(positions: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = 0.18
	mesh.height = TRUNK_HEIGHT
	mesh.radial_segments = 6
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.2, 0.14)
	mat.roughness = 0.95
	mesh.material = mat
	_trunk_mm = MultiMesh.new()
	_trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	_trunk_mm.mesh = mesh
	_trunk_mm.instance_count = _count
	for i in range(_count):
		var yaw: float = rng.randf() * TAU
		var basis := Basis(Vector3.UP, yaw)
		var p: Vector3 = positions[i] + Vector3(0.0, TRUNK_HEIGHT * 0.5, 0.0)
		_trunk_mm.set_instance_transform(i, Transform3D(basis, p))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _trunk_mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _build_crowns(positions: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var shader := Shader.new()
	shader.code = CROWN_SHADER
	_crown_material = ShaderMaterial.new()
	_crown_material.shader = shader
	_crown_material.set_shader_parameter("wind", _wind)
	mesh.material = _crown_material
	_crown_mm = MultiMesh.new()
	_crown_mm.transform_format = MultiMesh.TRANSFORM_3D
	_crown_mm.use_colors = true
	_crown_mm.mesh = mesh
	_crown_mm.instance_count = _count
	for i in range(_count):
		var s: float = rng.randf_range(0.8, 1.3)
		var yaw: float = rng.randf() * TAU
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(1.5 * s, 1.3 * s, 1.5 * s))
		var p: Vector3 = positions[i] + Vector3(0.0, TRUNK_HEIGHT + 1.1 * s, 0.0)
		_crown_mm.set_instance_transform(i, Transform3D(basis, p))
		var green := Color(
			rng.randf_range(0.10, 0.2),
			rng.randf_range(0.32, 0.46),
			rng.randf_range(0.10, 0.18)
		)
		_crown_mm.set_instance_color(i, green)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _crown_mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
