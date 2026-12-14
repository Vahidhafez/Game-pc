extends CharacterBody3D
## Arcade car: simple, tunable and data-driven (see data/vehicles.json). Forward is -Z.

var vehicle_id: String = "vehicle"
var display_name: String = "Vehicle"
var speed: float = 0.0
var has_driver: bool = false

var max_speed: float = 30.0
var reverse_speed: float = 8.0
var acceleration: float = 9.0
var brake_force: float = 18.0
var coast_decel: float = 4.0
var steer_rate: float = 1.8
var body_color: Color = Color(0.5, 0.5, 0.5)

var _front_pivots: Array[Node3D] = []
var _wheel_spinners: Array[Node3D] = []
var _headlights: Array[SpotLight3D] = []
var _steer_visual: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func setup(def: Dictionary) -> void:
	vehicle_id = str(def.get("id", vehicle_id))
	display_name = str(def.get("name", display_name))
	max_speed = float(def.get("max_speed", max_speed))
	reverse_speed = float(def.get("reverse_speed", reverse_speed))
	acceleration = float(def.get("acceleration", acceleration))
	brake_force = float(def.get("brake_force", brake_force))
	coast_decel = float(def.get("coast_decel", coast_decel))
	steer_rate = float(def.get("steer_rate", steer_rate))
	var c: Variant = def.get("color", null)
	if typeof(c) == TYPE_ARRAY and (c as Array).size() >= 3:
		var arr: Array = c
		body_color = Color(float(arr[0]), float(arr[1]), float(arr[2]))


func _ready() -> void:
	add_to_group("vehicles")
	_build_body()


func set_driver(on: bool) -> void:
	has_driver = on
	for light in _headlights:
		light.visible = on


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.0, 4.2)
	col.shape = shape
	col.position.y = 0.65
	add_child(col)

	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.6
	paint.roughness = 0.3

	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.08, 0.12)
	glass.metallic = 0.3
	glass.roughness = 0.1

	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(1.8, 0.6, 4.2)
	hull.mesh = hull_mesh
	hull.material_override = paint
	hull.position.y = 0.6
	add_child(hull)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.6, 0.55, 2.2)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0.0, 1.15, 0.2)
	add_child(cabin)

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.95, 0.8)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.9, 0.7)
	lamp_mat.emission_energy_multiplier = 2.0

	for side in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.35, 0.18, 0.06)
		lamp.mesh = lamp_mesh
		lamp.material_override = lamp_mat
		lamp.position = Vector3(side * 0.6, 0.7, -2.12)
		add_child(lamp)

		var light := SpotLight3D.new()
		light.position = Vector3(side * 0.6, 0.75, -2.1)
		light.rotation_degrees.x = -4.0
		light.spot_range = 35.0
		light.spot_angle = 30.0
		light.light_energy = 4.0
		light.visible = false
		add_child(light)
		_headlights.append(light)

		_add_wheel(Vector3(side * 0.95, 0.35, -1.35), true)
		_add_wheel(Vector3(side * 0.95, 0.35, 1.35), false)


func _add_wheel(pos: Vector3, is_front: bool) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)

	var tire := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.35
	cyl.height = 0.26
	tire.mesh = cyl
	tire.rotation_degrees.z = 90.0
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.05, 0.05, 0.05)
	tire_mat.roughness = 0.9
	tire.material_override = tire_mat
	spinner.add_child(tire)

	# Small marker so wheel rotation is visible.
	var mark := MeshInstance3D.new()
	var mark_mesh := BoxMesh.new()
	mark_mesh.size = Vector3(0.28, 0.12, 0.12)
	mark.mesh = mark_mesh
	var mark_mat := StandardMaterial3D.new()
	mark_mat.albedo_color = Color(0.6, 0.6, 0.6)
	mark.material_override = mark_mat
	mark.position = Vector3(0.0, 0.25, 0.0)
	spinner.add_child(mark)

	_wheel_spinners.append(spinner)
	if is_front:
		_front_pivots.append(pivot)


func _physics_process(delta: float) -> void:
	var throttle: float = 0.0
	var steer: float = 0.0
	var handbrake: bool = true
	if has_driver:
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_left", "move_right")
		handbrake = Input.is_action_pressed("jump")

	_update_speed(throttle, handbrake, delta)

	var speed_factor: float = clampf(speed / 6.0, -1.0, 1.0)
	var grip: float = lerpf(1.0, 0.45, clampf(absf(speed) / max_speed, 0.0, 1.0))
	rotate_y(-steer * steer_rate * grip * speed_factor * delta)

	var forward: Vector3 = -global_transform.basis.z
	var vy: float = velocity.y
	if is_on_floor():
		vy = 0.0
	else:
		vy -= _gravity * delta
	velocity = forward * speed
	velocity.y = vy
	move_and_slide()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	speed = horizontal.dot(forward)
	_animate_wheels(steer, delta)


func _update_speed(throttle: float, handbrake: bool, delta: float) -> void:
	var ratio: float = clampf(absf(speed) / max_speed, 0.0, 1.0)
	var accel_now: float = acceleration * (1.0 - 0.7 * ratio)
	if handbrake:
		speed = move_toward(speed, 0.0, brake_force * 1.5 * delta)
	elif throttle > 0.05:
		if speed < 0.0:
			speed = move_toward(speed, 0.0, brake_force * delta)
		else:
			speed = move_toward(speed, max_speed, accel_now * delta)
	elif throttle < -0.05:
		if speed > 0.0:
			speed = move_toward(speed, 0.0, brake_force * delta)
		else:
			speed = move_toward(speed, -reverse_speed, acceleration * 0.6 * delta)
	else:
		speed = move_toward(speed, 0.0, coast_decel * delta)


func _animate_wheels(steer: float, delta: float) -> void:
	_steer_visual = move_toward(_steer_visual, steer, 6.0 * delta)
	for pivot in _front_pivots:
		pivot.rotation.y = -_steer_visual * 0.45
	for spinner in _wheel_spinners:
		spinner.rotation.x -= speed / 0.35 * delta
