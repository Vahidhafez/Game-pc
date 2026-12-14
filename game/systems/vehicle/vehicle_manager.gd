extends Node
## Spawns vehicles from data and handles entering / exiting them.

const VehicleScript := preload("res://systems/vehicle/vehicle.gd")
const PlayerScript := preload("res://systems/player/player.gd")
const CameraRigScript := preload("res://systems/camera/third_person_camera.gd")

const VEHICLES_PATH := "res://data/vehicles.json"
const ENTER_DISTANCE := 4.0

var player: PlayerScript
var camera_rig: CameraRigScript
var current_vehicle: VehicleScript = null

var _vehicles: Array = []


func load_definitions() -> Array:
	var file := FileAccess.open(VEHICLES_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot open vehicle data: %s" % VEHICLES_PATH)
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Vehicle data is not a JSON array.")
		return []
	var result: Array = parsed
	return result


func spawn_vehicle(def: Dictionary, pos: Vector3, yaw_deg: float = 0.0) -> VehicleScript:
	var v := VehicleScript.new()
	v.setup(def)
	v.position = pos
	v.rotation_degrees.y = yaw_deg
	add_child(v)
	_vehicles.append(v)
	return v


func get_speed_kmh() -> float:
	if current_vehicle == null:
		return 0.0
	return absf(current_vehicle.speed) * 3.6


func get_hint() -> String:
	if player == null:
		return ""
	if current_vehicle != null:
		return "F: Exit  |  Space: handbrake"
	var near := _nearest_vehicle()
	if near != null:
		return "F: Enter %s" % near.display_name
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if current_vehicle == null:
		var near := _nearest_vehicle()
		if near != null:
			_enter(near)
	else:
		_exit()


func _nearest_vehicle() -> VehicleScript:
	if player == null:
		return null
	var best: VehicleScript = null
	var best_dist: float = ENTER_DISTANCE
	for item in _vehicles:
		var v := item as VehicleScript
		var d: float = player.global_position.distance_to(v.global_position)
		if d < best_dist:
			best = v
			best_dist = d
	return best


func _enter(v: VehicleScript) -> void:
	current_vehicle = v
	player.set_active(false)
	v.set_driver(true)
	camera_rig.set_target(v, 8.0, 1.8)
	camera_rig.rotation.y = v.rotation.y
	EventBus.vehicle_entered.emit(v.vehicle_id)


func _exit() -> void:
	var v := current_vehicle
	v.set_driver(false)
	var side: Vector3 = v.global_transform.basis.x
	var exit_pos: Vector3 = v.global_position + side * 2.6 + Vector3.UP * 0.2
	player.teleport(exit_pos, v.rotation.y)
	player.set_active(true)
	camera_rig.set_target(player, 5.0, 1.5)
	current_vehicle = null
	EventBus.vehicle_exited.emit(v.vehicle_id)
