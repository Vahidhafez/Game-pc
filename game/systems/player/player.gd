extends CharacterBody3D
## Arman: placeholder capsule body with walk, run and jump. Movement is camera-relative.

@export var walk_speed: float = 3.5
@export var run_speed: float = 7.0
@export var acceleration: float = 25.0
@export var jump_velocity: float = 5.5
@export var turn_speed: float = 10.0

var camera_rig: Node3D
var controls_enabled: bool = true

var _visual: Node3D
var _col: CollisionShape3D
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	_build_body()


func set_active(active: bool) -> void:
	controls_enabled = active
	visible = active
	if _col != null:
		_col.set_deferred("disabled", not active)
	set_physics_process(active)


func teleport(pos: Vector3, yaw: float) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if _visual != null:
		_visual.rotation.y = yaw


func _build_body() -> void:
	_col = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	_col.shape = shape
	_col.position.y = 0.9
	add_child(_col)

	_visual = Node3D.new()
	add_child(_visual)

	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	body.mesh = capsule
	body.position.y = 0.9
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.85, 0.35, 0.2)
	body.material_override = body_mat
	_visual.add_child(body)

	# Small "nose" on the -Z side so facing direction is visible.
	var nose := MeshInstance3D.new()
	var nose_mesh := BoxMesh.new()
	nose_mesh.size = Vector3(0.2, 0.2, 0.3)
	nose.mesh = nose_mesh
	nose.position = Vector3(0.0, 1.4, -0.4)
	_visual.add_child(nose)


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw: float = 0.0
	if camera_rig != null:
		yaw = camera_rig.rotation.y
	var direction := Basis(Vector3.UP, yaw) * Vector3(input_dir.x, 0.0, input_dir.y)

	var speed: float = walk_speed
	if Input.is_action_pressed("sprint"):
		speed = run_speed
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)

	if direction.length() > 0.1:
		var target_angle := atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_angle, turn_speed * delta)

	move_and_slide()
