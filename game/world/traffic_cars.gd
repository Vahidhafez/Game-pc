extends Node3D
## AI traffic: straight-lane cars obey signals and follow the vehicle ahead.

const MAX_CARS := 20
const COUNT_BY_QUALITY: Array[int] = [6, 12, 20]
const CAR_LENGTH := 4.2
const CRUISE_MIN := 8.0
const CRUISE_MAX := 13.0
const ACCEL := 3.0
const DECEL := 5.5
const STOP_MARGIN := 0.5
const HIDDEN := Vector3(0.0, -100.0, 0.0)
const LAMP_COUNT := 4
const CAR_COLORS: Array[Color] = [
	Color(0.75, 0.1, 0.1), Color(0.1, 0.25, 0.65), Color(0.85, 0.85, 0.87),
	Color(0.12, 0.12, 0.14), Color(0.7, 0.55, 0.1), Color(0.15, 0.45, 0.25),
	Color(0.5, 0.5, 0.55),
]
const LAMP_OFFSETS: Array[Vector3] = [
	Vector3(-0.65, 0.62, -2.1), Vector3(0.65, 0.62, -2.1),
	Vector3(-0.65, 0.68, 2.1), Vector3(0.65, 0.68, 2.1),
]
const LAMP_SHADER := """
shader_type spatial;
uniform float night = 0.0;
void fragment() {
	ALBEDO = COLOR.rgb * 0.5;
	EMISSION = COLOR.rgb * (0.4 + night * 3.0);
}
"""
class Car extends RefCounted:
	var lane: int = -1
	var s: float = 0.0
	var speed: float = 0.0
	var cruise: float = 10.0
	var active: bool = false

var darkness_getter: Callable
## Returns the actor's world position (Vector3): on foot or in a vehicle.
var actor_getter: Callable

signal actor_struck(speed: float)

var _bodies: Array[AnimatableBody3D] = []
var _hit_cooldown: float = 0.0
var _lanes: Array[Dictionary] = []
var _signals: Node
var _cars: Array[Car] = []
var _count: int = 12
var _rng := RandomNumberGenerator.new()
var _body_mm: MultiMesh
var _cabin_mm: MultiMesh
var _lamp_mm: MultiMesh
var _lamp_material: ShaderMaterial
var _night_timer: float = 0.0

func setup(lanes: Array[Dictionary], signals: Node) -> void:
	_signals = signals
	_rng.seed = 4242
	for lane in lanes:
		var a: Vector3 = lane["start"]
		var b: Vector3 = lane["end"]
		var delta: Vector3 = b - a
		var length: float = delta.length()
		if length < 10.0:
			continue
		var dir: Vector3 = delta / length
		var stops: Array = (lane.get("stops", []) as Array).duplicate()
		stops.sort_custom(func(x, y): return float(x["distance"]) < float(y["distance"]))
		_lanes.append({"start": a, "dir": dir, "length": length, "yaw": atan2(-dir.x, -dir.z), "stops": stops})
	if _lanes.is_empty():
		return
	for _i in range(MAX_CARS):
		_cars.append(Car.new())
	_build_meshes()
	_build_bodies()
	set_quality(1)

func set_quality(level: int) -> void:
	_count = COUNT_BY_QUALITY[clampi(level, 0, 2)]
	for i in range(_cars.size()):
		if i >= _count:
			_cars[i].active = false
			_write_hidden(i)
	if _body_mm != null:
		_body_mm.visible_instance_count = _count
		_cabin_mm.visible_instance_count = _count
		_lamp_mm.visible_instance_count = _count * LAMP_COUNT

func _process(delta: float) -> void:
	if _lanes.is_empty():
		return
	var dt: float = minf(delta, 0.05)
	_hit_cooldown = maxf(_hit_cooldown - dt, 0.0)
	_night_timer -= dt
	if _night_timer <= 0.0:
		_night_timer = 0.5
		if darkness_getter.is_valid() and _lamp_material != null:
			_lamp_material.set_shader_parameter("night", clampf(float(darkness_getter.call()), 0.0, 1.0))
	for i in range(_count):
		var car: Car = _cars[i]
		if not car.active:
			_try_spawn(car)
			if not car.active:
				_write_hidden(i)
				continue
		_update_car(car, dt)
		if car.active:
			_write_transform(i, car)
		else:
			_write_hidden(i)

func _try_spawn(car: Car) -> void:
	var lane_index: int = _rng.randi_range(0, _lanes.size() - 1)
	for other in _cars:
		if other.active and other.lane == lane_index and other.s < CAR_LENGTH + 10.0:
			return
	car.lane = lane_index
	car.s = CAR_LENGTH
	car.cruise = _rng.randf_range(CRUISE_MIN, CRUISE_MAX)
	car.speed = car.cruise * 0.5
	car.active = true

func _update_car(car: Car, dt: float) -> void:
	var lane: Dictionary = _lanes[car.lane]
	var v_des: float = car.cruise
	if _signals != null:
		for stop in lane["stops"]:
			var gap: float = float(stop["distance"]) - car.s
			if gap < -0.3 or _signals.is_green(int(stop["group"])):
				continue
			var braking: float = car.speed * car.speed / (2.0 * DECEL)
			if braking <= gap + 1.0:
				v_des = minf(v_des, sqrt(2.0 * DECEL * maxf(gap - STOP_MARGIN, 0.0)))
	var lead_gap: float = 1000.0
	for other in _cars:
		if other == car or not other.active or other.lane != car.lane:
			continue
		if other.s > car.s:
			lead_gap = minf(lead_gap, other.s - CAR_LENGTH - car.s)
	if lead_gap < 40.0:
		v_des = minf(v_des, sqrt(2.0 * DECEL * maxf(lead_gap - 2.0, 0.0)))
	# The actor (player on foot or driving) near this lane.
	if actor_getter.is_valid():
		var actor: Vector3 = actor_getter.call()
		var lane_dir: Vector3 = lane["dir"]
		var lane_start: Vector3 = lane["start"]
		var rel: Vector3 = actor - (lane_start + lane_dir * car.s)
		var along: float = rel.dot(lane_dir)
		var lateral: float = absf(rel.cross(lane_dir).y)
		if absf(rel.y) < 2.5 and lateral < 1.7:
			if along > 0.0 and along < 40.0:
				v_des = minf(v_des, sqrt(2.0 * DECEL * maxf(along - 2.5, 0.0)))
			elif along <= 0.0 and along > -CAR_LENGTH and car.speed > 3.0 and _hit_cooldown <= 0.0:
				_hit_cooldown = 2.0
				actor_struck.emit(car.speed)

	var rate: float = ACCEL if v_des > car.speed else DECEL * 1.5
	car.speed = move_toward(car.speed, v_des, rate * dt)
	car.s += car.speed * dt
	if car.s - CAR_LENGTH > float(lane["length"]):
		car.active = false

func _write_transform(i: int, car: Car) -> void:
	var lane: Dictionary = _lanes[car.lane]
	var dir: Vector3 = lane["dir"]
	var basis := Basis(Vector3.UP, float(lane["yaw"]))
	var center: Vector3 = lane["start"] + dir * (car.s - CAR_LENGTH * 0.5)
	_body_mm.set_instance_transform(i, Transform3D(basis, center + Vector3(0.0, 0.55, 0.0)))
	_cabin_mm.set_instance_transform(i, Transform3D(basis, center + basis * Vector3(0.0, 1.1, 0.25)))
	if i < _bodies.size():
		_bodies[i].global_transform = Transform3D(basis, center + Vector3(0.0, 0.85, 0.0))
	for k in range(LAMP_COUNT):
		_lamp_mm.set_instance_transform(i * LAMP_COUNT + k, Transform3D(basis, center + basis * LAMP_OFFSETS[k]))

func _write_hidden(i: int) -> void:
	if _body_mm == null:
		return
	_body_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, HIDDEN))
	_cabin_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, HIDDEN))
	for k in range(LAMP_COUNT):
		_lamp_mm.set_instance_transform(i * LAMP_COUNT + k, Transform3D(Basis.IDENTITY, HIDDEN))
	if i < _bodies.size():
		_bodies[i].global_transform = Transform3D(Basis.IDENTITY, HIDDEN)

func _build_meshes() -> void:
	var body := BoxMesh.new()
	body.size = Vector3(1.8, 0.7, CAR_LENGTH)
	var body_mat := StandardMaterial3D.new()
	body_mat.vertex_color_use_as_albedo = true
	body_mat.roughness = 0.35
	body_mat.metallic = 0.3
	body.material = body_mat
	_body_mm = _make_mm(body, MAX_CARS, true)
	for i in range(MAX_CARS):
		_body_mm.set_instance_color(i, CAR_COLORS[_rng.randi_range(0, CAR_COLORS.size() - 1)])
	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.6, 0.5, 2.2)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08, 0.1, 0.13)
	glass.roughness = 0.1
	cabin.material = glass
	_cabin_mm = _make_mm(cabin, MAX_CARS, false)
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.35, 0.15, 0.08)
	var shader := Shader.new()
	shader.code = LAMP_SHADER
	_lamp_material = ShaderMaterial.new()
	_lamp_material.shader = shader
	lamp.material = _lamp_material
	_lamp_mm = _make_mm(lamp, MAX_CARS * LAMP_COUNT, true)
	for i in range(MAX_CARS):
		_lamp_mm.set_instance_color(i * LAMP_COUNT, Color(1.0, 0.95, 0.8))
		_lamp_mm.set_instance_color(i * LAMP_COUNT + 1, Color(1.0, 0.95, 0.8))
		_lamp_mm.set_instance_color(i * LAMP_COUNT + 2, Color(1.0, 0.1, 0.1))
		_lamp_mm.set_instance_color(i * LAMP_COUNT + 3, Color(1.0, 0.1, 0.1))
	for i in range(MAX_CARS):
		_write_hidden(i)

func _build_bodies() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.3, CAR_LENGTH)
	for _i in range(MAX_CARS):
		var body := AnimatableBody3D.new()
		body.sync_to_physics = true
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
		body.global_transform = Transform3D(Basis.IDENTITY, HIDDEN)
		_bodies.append(body)


func _make_mm(mesh: Mesh, instances: int, use_colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.mesh = mesh
	mm.instance_count = instances
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mm
