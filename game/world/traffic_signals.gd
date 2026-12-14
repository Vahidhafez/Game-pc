extends Node3D
## Visual traffic signals at each orthogonal intersection.

signal phase_changed(phase: int)

const POLE_HEIGHT := 4.2
const CORNER_EXTRA := 1.4
const PHASE_TIME: Array[float] = [10.0, 2.0, 1.0, 10.0, 2.0, 1.0]
const GREEN := Color(0.2, 1.0, 0.35)
const YELLOW := Color(1.0, 0.75, 0.1)
const RED := Color(1.0, 0.12, 0.1)

const LAMP_SHADER := """
shader_type spatial;
void fragment() {
	ALBEDO = COLOR.rgb * 0.3;
	EMISSION = COLOR.rgb * 2.5;
}
"""

var _groups: Array[int] = []
var _lamps: MultiMesh
var _phase: int = 0
var _timer: float = 0.0


## intersections: each item has "position" (Vector3, ground level) and "half_width" (float).
func setup(intersections: Array[Dictionary]) -> void:
	var corners: Array[Vector3] = []
	for item in intersections:
		var center: Vector3 = item["position"]
		var offset: float = float(item["half_width"]) + CORNER_EXTRA
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				corners.append(center + Vector3(sx * offset, 0.0, sz * offset))
				_groups.append(0 if sx * sz > 0 else 1)
	if corners.is_empty():
		return
	_build_poles(corners)
	_build_lamps(corners)
	_refresh()


func get_phase() -> int:
	return _phase


## group: 0 = A, 1 = B.
func is_green(group: int) -> bool:
	return _phase == (0 if group == 0 else 3)


func _process(delta: float) -> void:
	if _lamps == null:
		return
	_timer += delta
	if _timer >= PHASE_TIME[_phase]:
		_timer = 0.0
		_phase = (_phase + 1) % PHASE_TIME.size()
		_refresh()
		phase_changed.emit(_phase)


func _group_color(group: int) -> Color:
	var green_phase: int = 0 if group == 0 else 3
	if _phase == green_phase:
		return GREEN
	if _phase == green_phase + 1:
		return YELLOW
	return RED


func _refresh() -> void:
	if _lamps == null:
		return
	for i in range(_groups.size()):
		_lamps.set_instance_color(i, _group_color(_groups[i]))


func _build_poles(corners: Array[Vector3]) -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.09
	pole.height = POLE_HEIGHT
	pole.radial_segments = 6
	pole.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.14, 0.15, 0.17)
	mat.roughness = 0.8
	pole.material = mat

	var head := BoxMesh.new()
	head.size = Vector3(0.35, 0.5, 0.35)
	head.material = mat

	var pole_mm := MultiMesh.new()
	pole_mm.transform_format = MultiMesh.TRANSFORM_3D
	pole_mm.mesh = pole
	pole_mm.instance_count = corners.size()
	var head_mm := MultiMesh.new()
	head_mm.transform_format = MultiMesh.TRANSFORM_3D
	head_mm.mesh = head
	head_mm.instance_count = corners.size()
	for i in range(corners.size()):
		pole_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, corners[i] + Vector3(0.0, POLE_HEIGHT * 0.5, 0.0)))
		head_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, corners[i] + Vector3(0.0, POLE_HEIGHT + 0.1, 0.0)))
	for mm in [pole_mm, head_mm]:
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)


func _build_lamps(corners: Array[Vector3]) -> void:
	var lamp := SphereMesh.new()
	lamp.radius = 0.2
	lamp.height = 0.4
	lamp.radial_segments = 8
	lamp.rings = 4
	var shader := Shader.new()
	shader.code = LAMP_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	lamp.material = mat

	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_colors = true
	_lamps.mesh = lamp
	_lamps.instance_count = corners.size()
	for i in range(corners.size()):
		_lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, corners[i] + Vector3(0.0, POLE_HEIGHT + 0.55, 0.0)))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _lamps
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


## Seconds until the selected signal group becomes green.
func seconds_until_green(group: int) -> float:
	var green_phase: int = 0 if group == 0 else 3
	if _phase == green_phase:
		return 0.0
	var t: float = PHASE_TIME[_phase] - _timer
	var p: int = (_phase + 1) % PHASE_TIME.size()
	while p != green_phase:
		t += PHASE_TIME[p]
		p = (p + 1) % PHASE_TIME.size()
	return t
