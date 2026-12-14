extends Node
## Runtime game state that is written to / restored from save files.

var money: int = 1000
var flags: Dictionary = {}
var active_mission: String = ""
var objective_index: int = 0
var completed_missions: Array = []
var hour: float = 20.0
var player_position: Vector3 = Vector3.ZERO
var has_player_position: bool = false
## Runtime only (not saved): true while a dialogue is open.
var input_locked: bool = false

func _ready() -> void:
	EventBus.dialogue_action.connect(_on_dialogue_action)

func set_flag(flag_name: String) -> void:
	flags[flag_name] = true

func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))

func _on_dialogue_action(action: String) -> void:
	var parts := action.split(":", true, 1)
	var cmd: String = parts[0]
	var arg: String = ""
	if parts.size() > 1:
		arg = parts[1]
	match cmd:
		"set_flag":
			set_flag(arg)
		"give_money":
			money += int(arg)

func to_dict() -> Dictionary:
	return {
		"money": money,
		"flags": flags.duplicate(),
		"active_mission": active_mission,
		"objective_index": objective_index,
		"completed_missions": completed_missions.duplicate(),
		"hour": hour,
		"player_position": [player_position.x, player_position.y, player_position.z],
	}

func from_dict(data: Dictionary) -> void:
	money = int(data.get("money", 1000))
	flags = {}
	var f: Variant = data.get("flags", {})
	if typeof(f) == TYPE_DICTIONARY:
		var fd: Dictionary = f
		flags = fd.duplicate()
	active_mission = str(data.get("active_mission", ""))
	objective_index = int(data.get("objective_index", 0))
	completed_missions = []
	var c: Variant = data.get("completed_missions", [])
	if typeof(c) == TYPE_ARRAY:
		var ca: Array = c
		completed_missions = ca.duplicate()
	hour = float(data.get("hour", 20.0))
	has_player_position = false
	var p: Variant = data.get("player_position", null)
	if typeof(p) == TYPE_ARRAY:
		var pa: Array = p
		if pa.size() >= 3:
			player_position = Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
			has_player_position = true
