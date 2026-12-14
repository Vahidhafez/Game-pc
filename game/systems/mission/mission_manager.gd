extends Node
## Data-driven missions (data/missions.json). Objective types: reach, collect, talk.
const MISSIONS_PATH := "res://data/missions.json"
const PickupScript := preload("res://systems/mission/pickup.gd")
var world_origin: Vector3 = Vector3.ZERO
var actor_position_getter: Callable
var _missions: Dictionary = {}
var _marker: Node3D = null
var _pickup: Node3D = null

func _ready() -> void:
	_load_missions()
	EventBus.dialogue_action.connect(_on_dialogue_action)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)

func _load_missions() -> void:
	var file := FileAccess.open(MISSIONS_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot open mission data: %s" % MISSIONS_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Mission data is not a JSON array.")
		return
	for item in parsed:
		var def: Dictionary = item
		_missions[str(def.get("id", ""))] = def

func mission_state(mission_id: String) -> String:
	if GameState.completed_missions.has(mission_id):
		return "completed"
	if GameState.active_mission == mission_id:
		return "active"
	return "not_started"

## Used by NPCs to pick dialogue. All given keys must match.
func matches(cond: Dictionary) -> bool:
	if cond.has("flag") and not GameState.has_flag(str(cond["flag"])):
		return false
	if cond.has("no_flag") and GameState.has_flag(str(cond["no_flag"])):
		return false
	if cond.has("rel_min") and GameState.get_relationship(str(cond.get("rel_npc", ""))) < int(cond["rel_min"]):
		return false
	var mission_id := str(cond.get("mission", ""))
	if mission_id == "":
		return true
	var state := mission_state(mission_id)
	if state != str(cond.get("state", "active")):
		return false
	if cond.has("objective") and state == "active":
		if GameState.objective_index != int(cond["objective"]):
			return false
	return true

func get_objective_text() -> String:
	var obj := _current_objective()
	if obj.is_empty():
		return ""
	var m: Dictionary = _missions[GameState.active_mission]
	return "%s\n- %s" % [str(m.get("title", "")), str(obj.get("text", ""))]

func start_mission(mission_id: String) -> void:
	if not _missions.has(mission_id):
		push_warning("Unknown mission: %s" % mission_id)
		return
	if GameState.active_mission != "" or mission_state(mission_id) != "not_started":
		return
	GameState.active_mission = mission_id
	GameState.objective_index = 0
	var m: Dictionary = _missions[mission_id]
	EventBus.mission_started.emit(mission_id)
	EventBus.notify.emit("Mission started: %s" % str(m.get("title", mission_id)))
	_enter_objective()

## Call after loading a save to rebuild markers and pickups.
func refresh() -> void:
	_enter_objective()

func _current_objective() -> Dictionary:
	if GameState.active_mission == "" or not _missions.has(GameState.active_mission):
		return {}
	var m: Dictionary = _missions[GameState.active_mission]
	var objs: Array = m.get("objectives", [])
	if GameState.objective_index < 0 or GameState.objective_index >= objs.size():
		return {}
	var o: Dictionary = objs[GameState.objective_index]
	return o

func _objective_position(obj: Dictionary) -> Vector3:
	var off: Variant = obj.get("offset", [0.0, 0.0])
	if typeof(off) == TYPE_ARRAY and (off as Array).size() >= 2:
		var a: Array = off
		return Vector3(world_origin.x + float(a[0]), 0.0, world_origin.z + float(a[1]))
	return Vector3(world_origin.x, 0.0, world_origin.z)

func _enter_objective() -> void:
	_clear_visuals()
	var obj := _current_objective()
	if obj.is_empty():
		return
	EventBus.objective_changed.emit(GameState.active_mission, GameState.objective_index)
	var obj_type := str(obj.get("type", ""))
	var pos := _objective_position(obj)
	if obj_type == "reach":
		_marker = _make_marker(pos, str(obj.get("text", "")))
	elif obj_type == "collect":
		_marker = _make_marker(pos, "")
		var p := PickupScript.new()
		p.item_name = str(obj.get("item", "Item"))
		p.position = pos
		p.collected.connect(_on_pickup_collected)
		add_child(p)
		_pickup = p

func _clear_visuals() -> void:
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null
	if _pickup != null and is_instance_valid(_pickup):
		_pickup.queue_free()
	_pickup = null

func _make_marker(pos: Vector3, text: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 1.2
	cyl.height = 40.0
	beam.mesh = cyl
	beam.position.y = 20.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.2, 1.0, 0.4, 0.22)
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	if text != "":
		var label := Label3D.new()
		label.text = text
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.01
		label.font_size = 72
		label.outline_size = 16
		label.no_depth_test = true
		label.position.y = 4.0
		root.add_child(label)
	add_child(root)
	return root

func _process(_delta: float) -> void:
	var obj := _current_objective()
	if obj.is_empty() or str(obj.get("type", "")) != "reach":
		return
	if not actor_position_getter.is_valid():
		return
	var actor: Vector3 = actor_position_getter.call()
	var target := _objective_position(obj)
	var dist: float = Vector2(actor.x - target.x, actor.z - target.z).length()
	if dist <= float(obj.get("radius", 5.0)):
		_advance()

func _advance() -> void:
	if GameState.active_mission == "":
		return
	var m: Dictionary = _missions[GameState.active_mission]
	GameState.objective_index += 1
	var objs: Array = m.get("objectives", [])
	if GameState.objective_index >= objs.size():
		_complete(m)
	else:
		_enter_objective()
		EventBus.notify.emit("Objective: %s" % str(_current_objective().get("text", "")))

func _complete(m: Dictionary) -> void:
	var mission_id := GameState.active_mission
	_clear_visuals()
	GameState.active_mission = ""
	GameState.objective_index = 0
	GameState.completed_missions.append(mission_id)
	var reward: Dictionary = m.get("reward", {})
	var money: int = int(reward.get("money", 0))
	GameState.add_money(money, "Mission: %s" % str(m.get("title", mission_id)))
	for f in reward.get("flags", []):
		GameState.set_flag(str(f))
	EventBus.mission_completed.emit(mission_id)
	EventBus.notify.emit("Mission complete: %s (+$%d)" % [str(m.get("title", mission_id)), money])

func _on_pickup_collected() -> void:
	if str(_current_objective().get("type", "")) == "collect":
		_advance()

func _on_dialogue_action(action: String) -> void:
	var parts := action.split(":", true, 1)
	if parts[0] == "start_mission" and parts.size() > 1:
		start_mission(parts[1])

func _on_dialogue_ended(npc_id: String, _dialogue_id: String) -> void:
	var obj := _current_objective()
	if obj.is_empty():
		return
	if str(obj.get("type", "")) == "talk" and str(obj.get("npc_id", "")) == npc_id:
		_advance()
