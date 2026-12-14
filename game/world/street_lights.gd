extends Node3D
## Street lamps: two MultiMeshes (poles + heads) and a small pool of real lights near the actor.

const POOL_MAX := 8
const POOL_SIZE: Array[int] = [0, 4, 8]
const LIGHT_RANGE := 14.0
const POLE_HEIGHT := 5.0
const UPDATE_INTERVAL := 0.25
const MAX_LIGHT_DISTANCE_SQ := 3600.0

var darkness_getter: Callable
var actor_getter: Callable

var _positions: Array[Vector3] = []
var _level: int = 1
var _darkness: float = 0.0
var _timer: float = 0.0
var _head_material: StandardMaterial3D
var _pool: Array[OmniLight3D] = []


func _ready() -> void:
	for _i in range(POOL_MAX):
		var light := OmniLight3D.new()
		light.omni_range = LIGHT_RANGE
		light.light_color = Color(1.0, 0.82, 0.55)
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		_pool.append(light)


## base_positions: ground position of each lamp base.
func setup(base_positions: Array[Vector3]) -> void:
	_positions = base_positions.duplicate()
	if _positions.is_empty():
		return
	_build_poles()
	_build_heads()


## level: 0 = low, 1 = medium, 2 = high.
func set_quality(level: int) -> void:
	_level = clampi(level, 0, 2)
	_update_lights()


func _build_poles() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.11
	mesh.height = POLE_HEIGHT
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.17, 0.19)
	mat.roughness = 0.8
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _positions.size()
	for i in range(_positions.size()):
		var p: Vector3 = _positions[i] + Vector3(0.0, POLE_HEIGHT * 0.5, 0.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _build_heads() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.25
	mesh.height = 0.5
	_head_material = StandardMaterial3D.new()
	_head_material.albedo_color = Color(1.0, 0.9, 0.7)
	_head_material.emission_enabled = true
	_head_material.emission = Color(1.0, 0.82, 0.55)
	_head_material.emission_energy_multiplier = 0.0
	mesh.material = _head_material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _positions.size()
	for i in range(_positions.size()):
		var p: Vector3 = _positions[i] + Vector3(0.0, POLE_HEIGHT + 0.1, 0.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _process(delta: float) -> void:
	if _positions.is_empty():
		return
	if darkness_getter.is_valid():
		_darkness = clampf(float(darkness_getter.call()), 0.0, 1.0)
	if _head_material != null:
		_head_material.emission_energy_multiplier = _darkness * 3.0
	_timer -= delta
	if _timer <= 0.0:
		_timer = UPDATE_INTERVAL
		_update_lights()


func _update_lights() -> void:
	var count: int = POOL_SIZE[_level]
	var active: bool = _darkness > 0.05 and count > 0 and actor_getter.is_valid()
	for i in range(_pool.size()):
		if not active or i >= count:
			_pool[i].visible = false
	if not active:
		return
	var actor: Vector3 = actor_getter.call()
	var used: Dictionary = {}
	for slot in range(count):
		var best: int = -1
		var best_d: float = MAX_LIGHT_DISTANCE_SQ
		for j in range(_positions.size()):
			if used.has(j):
				continue
			var d: float = _positions[j].distance_squared_to(actor)
			if d < best_d:
				best_d = d
				best = j
		var light: OmniLight3D = _pool[slot]
		if best < 0:
			light.visible = false
			continue
		used[best] = true
		light.visible = true
		light.global_position = _positions[best] + Vector3(0.0, POLE_HEIGHT - 0.2, 0.0)
		light.light_energy = 1.8 * _darkness
