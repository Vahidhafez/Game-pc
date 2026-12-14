extends Node
## Central handler for the interact key (F): NPCs, pickups and vehicles.
const PlayerScript := preload("res://systems/player/player.gd")
const VehicleManagerScript := preload("res://systems/vehicle/vehicle_manager.gd")
const INTERACT_DISTANCE := 3.0
const VEHICLE_DISTANCE := 4.0
var player: PlayerScript
var vehicle_manager: VehicleManagerScript

func get_hint() -> String:
	if GameState.input_locked:
		return ""
	var target := _find_target()
	return str(target.get("prompt", ""))

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or GameState.input_locked:
		return
	var target := _find_target()
	if target.is_empty():
		return
	match str(target["kind"]):
		"exit":
			vehicle_manager.exit_vehicle()
		"vehicle":
			vehicle_manager.enter_vehicle(target["vehicle"])
		"interactable":
			var node: Node3D = target["node"]
			if node.has_method("face_towards"):
				node.call("face_towards", player.global_position)
			node.call("interact")

func _find_target() -> Dictionary:
	if player == null or vehicle_manager == null:
		return {}
	if vehicle_manager.is_driving():
		return {"kind": "exit", "prompt": "F: Exit  |  Space: handbrake"}
	var best: Dictionary = {}
	var best_dist: float = INF
	for n in get_tree().get_nodes_in_group("interactables"):
		var node := n as Node3D
		if node == null or not node.is_inside_tree() or not node.has_method("get_prompt"):
			continue
		var d: float = player.global_position.distance_to(node.global_position)
		if d < INTERACT_DISTANCE and d < best_dist:
			best_dist = d
			best = {"kind": "interactable", "node": node, "prompt": str(node.call("get_prompt"))}
	var v := vehicle_manager.nearest_vehicle(VEHICLE_DISTANCE)
	if v != null:
		var dv: float = player.global_position.distance_to(v.global_position)
		if dv < best_dist:
			best = {"kind": "vehicle", "vehicle": v, "prompt": "F: Enter %s" % v.display_name}
	return best
