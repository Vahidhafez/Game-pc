extends Node3D
## Stylized pedestrians walking along sidewalk paths.
## Three MultiMeshes render torsos, heads and animated limbs.

const MAX_WALKERS := 40
const COUNT_BY_QUALITY: Array[int] = [10, 24, 40]
const LIMBS := 4
const WALK_MIN := 1.2
const WALK_MAX := 1.6
const STRIDE := 4.5
const SHIRTS: Array[Color] = [
	Color(0.7, 0.15, 0.15), Color(0.15, 0.3, 0.6), Color(0.85, 0.8, 0.7),
	Color(0.2, 0.45, 0.3), Color(0.8, 0.55, 0.15), Color(0.35, 0.2, 0.45), Color(0.25, 0.25, 0.28),
]
const PANTS: Array[Color] = [
	Color(0.12, 0.14, 0.2), Color(0.1, 0.1, 0.12), Color(0.45, 0.38, 0.28), Color(0.2, 0.25, 0.35),
]
const SKINS: Array[Color] = [
	Color(0.93, 0.76, 0.62), Color(0.8, 0.6, 0.45), Color(0.6, 0.42, 0.3), Color(0.42, 0.28, 0.2),
]

class Walker extends RefCounted:
	var path: int = 0
	var p: float = 0.0
	var dir: int = 1
	var speed: float = 1.4
	var phase: float = 0.0
	var waiting: bool = false

var darkness_getter: Callable
var _paths: Array[Dictionary] = []
var _signals: Node
var _walkers: Array[Walker] = []
var _rng := RandomNumberGenerator.new()
var _count: int = 24
var _active: int = 24
var _darkness: float = 0.0
var _gloom: float = 0.0
var _poll_timer: float = 0.0
var _torso_mm: MultiMesh
var _head_mm: MultiMesh
var _limb_mm: MultiMesh

func setup(paths: Array[Dictionary], signals: Node) -> void:
	_signals = signals
	_rng.seed = 9001
	for path in paths:
		var a: Vector3 = path["start"]
		var b: Vector3 = path["end"]
		var delta: Vector3 = b - a
		var length: float = delta.length()
		if length < 8.0:
			continue
		var stops: Array = (path.get("stops", []) as Array).duplicate()
		_paths.append({"start": a, "dir": delta / length, "length": length, "stops": stops})
	if _paths.is_empty():
		return
	for _i in range(MAX_WALKERS):
		var w := Walker.new()
		w.path = _rng.randi_range(0, _paths.size() - 1)
		w.dir = 1 if _rng.randf() < 0.5 else -1
		if not (_paths[w.path]["stops"] as Array).is_empty():
			w.p = 0.0 if w.dir > 0 else float(_paths[w.path]["length"])
		else:
			w.p = _rng.randf() * float(_paths[w.path]["length"])
		w.speed = _rng.randf_range(WALK_MIN, WALK_MAX)
		w.phase = _rng.randf() * TAU
		_walkers.append(w)
	_build_meshes()
	set_quality(1)

func set_quality(level: int) -> void:
	_count = COUNT_BY_QUALITY[clampi(level, 0, 2)]
	_refresh_active()

func set_weather(gloom: float) -> void:
	_gloom = clampf(gloom, 0.0, 1.0)
	_refresh_active()

func _process(delta: float) -> void:
	if _paths.is_empty():
		return
	var dt: float = minf(delta, 0.05)
	_poll_timer -= dt
	if _poll_timer <= 0.0:
		_poll_timer = 0.5
		if darkness_getter.is_valid():
			_darkness = clampf(float(darkness_getter.call()), 0.0, 1.0)
		_refresh_active()
	for i in range(_active):
		_update_walker(i, dt)

func _refresh_active() -> void:
	if _torso_mm == null:
		return
	var factor: float = lerpf(1.0, 0.3, _darkness) * lerpf(1.0, 0.45, _gloom)
	_active = clampi(int(round(float(_count) * factor)), 0, _count)
	_torso_mm.visible_instance_count = _active
	_head_mm.visible_instance_count = _active
	_limb_mm.visible_instance_count = _active * LIMBS

func _may_cross(group: int, crossing_length: float, speed: float) -> bool:
	if _signals == null:
		return true
	var green_phase: int = 0 if group == 0 else 3
	var phase: int = _signals.get_phase()
	if phase == green_phase or phase == green_phase + 1:
		return false
	return _signals.seconds_until_green(group) > crossing_length / speed + 1.5

func _update_walker(i: int, dt: float) -> void:
	var w: Walker = _walkers[i]
	var path: Dictionary = _paths[w.path]
	var length: float = path["length"]
	var step: float = w.speed * dt
	var old_p: float = w.p
	var new_p: float = w.p + float(w.dir) * step
	w.waiting = false
	for stop in path["stops"]:
		var d: float = float(stop["distance"])
		var crossing_length: float = float(stop["length"])
		var entry: float = d if w.dir > 0 else d + crossing_length
		var gap: float = (entry - w.p) * float(w.dir)
		if gap < -0.001 or gap > step + 0.001:
			continue
		if not _may_cross(int(stop["group"]), crossing_length, w.speed):
			new_p = entry
			w.waiting = true
			break
	w.p = new_p
	if w.p >= length:
		w.p = length
		w.dir = -1
	elif w.p <= 0.0:
		w.p = 0.0
		w.dir = 1
	if not w.waiting:
		w.phase += absf(new_p - old_p) * STRIDE
	_write_walker(i, w, path)

func _write_walker(i: int, w: Walker, path: Dictionary) -> void:
	var path_dir: Vector3 = path["dir"]
	var face: Vector3 = path_dir * float(w.dir)
	var facing := Basis(Vector3.UP, atan2(-face.x, -face.z))
	var pos: Vector3 = path["start"] + path_dir * w.p
	var swing: float = 0.0
	if not w.waiting:
		swing = sin(w.phase) * 0.55
		pos.y += absf(sin(w.phase)) * 0.03
	_torso_mm.set_instance_transform(i, Transform3D(facing, pos + Vector3(0.0, 1.15, 0.0)))
	_head_mm.set_instance_transform(i, Transform3D(facing, pos + Vector3(0.0, 1.64, 0.0)))
	var base: int = i * LIMBS
	_set_limb(base, facing, pos, Vector3(-0.11, 0.8, 0.0), swing, Vector3(0.17, 0.8, 0.19), 0.4)
	_set_limb(base + 1, facing, pos, Vector3(0.11, 0.8, 0.0), -swing, Vector3(0.17, 0.8, 0.19), 0.4)
	_set_limb(base + 2, facing, pos, Vector3(-0.27, 1.45, 0.0), -swing, Vector3(0.1, 0.65, 0.1), 0.325)
	_set_limb(base + 3, facing, pos, Vector3(0.27, 1.45, 0.0), swing, Vector3(0.1, 0.65, 0.1), 0.325)

func _set_limb(index: int, facing: Basis, pos: Vector3, pivot: Vector3, angle: float, limb_scale: Vector3, half: float) -> void:
	var rot: Basis = facing * Basis(Vector3.RIGHT, angle)
	var origin: Vector3 = pos + facing * pivot + rot * Vector3(0.0, -half, 0.0)
	_limb_mm.set_instance_transform(index, Transform3D(rot * Basis.from_scale(limb_scale), origin))

func _build_meshes() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	var torso := CapsuleMesh.new()
	torso.radius = 0.2
	torso.height = 0.75
	torso.radial_segments = 8
	torso.rings = 2
	torso.material = mat
	_torso_mm = _make_mm(torso, MAX_WALKERS)
	var head := SphereMesh.new()
	head.radius = 0.13
	head.height = 0.26
	head.radial_segments = 8
	head.rings = 4
	head.material = mat
	_head_mm = _make_mm(head, MAX_WALKERS)
	var limb := BoxMesh.new()
	limb.size = Vector3.ONE
	limb.material = mat
	_limb_mm = _make_mm(limb, MAX_WALKERS * LIMBS)
	for i in range(MAX_WALKERS):
		var shirt: Color = SHIRTS[_rng.randi_range(0, SHIRTS.size() - 1)]
		var pants: Color = PANTS[_rng.randi_range(0, PANTS.size() - 1)]
		var skin: Color = SKINS[_rng.randi_range(0, SKINS.size() - 1)]
		_torso_mm.set_instance_color(i, shirt)
		_head_mm.set_instance_color(i, skin)
		_limb_mm.set_instance_color(i * LIMBS, pants)
		_limb_mm.set_instance_color(i * LIMBS + 1, pants)
		_limb_mm.set_instance_color(i * LIMBS + 2, shirt)
		_limb_mm.set_instance_color(i * LIMBS + 3, shirt)

func _make_mm(mesh: Mesh, instances: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = instances
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mm
