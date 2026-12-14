extends Node3D
## Third-person camera rig. Yaw is the rig's rotation.y, pitch is the spring arm's rotation.x.

@export var target: Node3D
@export var height_offset: float = 1.5
@export var distance: float = 5.0
@export var mouse_sensitivity: float = 0.003
@export var follow_speed: float = 12.0

var _pitch: float = -0.25
var _arm: SpringArm3D
var _camera: Camera3D


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	_arm.margin = 0.2
	_arm.rotation.x = _pitch
	add_child(_arm)

	_camera = Camera3D.new()
	_arm.add_child(_camera)
	_camera.current = true
	_camera.near = 0.1
	_camera.far = 600.0

	if target != null:
		global_position = target.global_position + Vector3.UP * height_offset
		_exclude_target_from_arm()

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_target(new_target: Node3D, new_distance: float, new_height: float) -> void:
	target = new_target
	distance = new_distance
	height_offset = new_height
	if _arm == null:
		return
	_arm.spring_length = distance
	_exclude_target_from_arm()


func _exclude_target_from_arm() -> void:
	_arm.clear_excluded_objects()
	var body := target as CollisionObject3D
	if body != null:
		_arm.add_excluded_object(body.get_rid())


func _process(delta: float) -> void:
	if target == null:
		return
	var wanted := target.global_position + Vector3.UP * height_offset
	global_position = global_position.lerp(wanted, clampf(follow_speed * delta, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= motion.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - motion.relative.y * mouse_sensitivity, -1.2, 0.5)
		_arm.rotation.x = _pitch
		return
	if event.is_action_pressed("toggle_mouse"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and not GameState.input_locked and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
