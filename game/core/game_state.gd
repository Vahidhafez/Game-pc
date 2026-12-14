extends Node
## Runtime game state that is written to / restored from save files.

const MAX_TRANSACTIONS := 30
const MAX_RELATIONSHIP := 100

var money: int = 1000
var flags: Dictionary = {}
var active_mission: String = ""
var objective_index: int = 0
var completed_missions: Array = []
var hour: float = 20.0
var player_position: Vector3 = Vector3.ZERO
var has_player_position: bool = false

## Relationship value per NPC id, range -100..100.
var relationships: Dictionary = {}
## Unlocked phone contact ids.
var contacts: Array = []
## Delivered phone messages: {id, from, text, read}.
var messages: Array = []
## Bank history: {text, amount, balance}. Capped at MAX_TRANSACTIONS.
var transactions: Array = []

## Runtime only (not saved): true while a dialogue or the phone is open.
var input_locked: bool = false


func _ready() -> void:
	EventBus.dialogue_action.connect(_on_dialogue_action)


func set_flag(flag_name: String) -> void:
	flags[flag_name] = true


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


func add_money(amount: int, reason: String = "") -> void:
	money += amount
	if reason == "":
		return
	transactions.append({"text": reason, "amount": amount, "balance": money})
	while transactions.size() > MAX_TRANSACTIONS:
		transactions.pop_front()


func get_relationship(npc_id: String) -> int:
	return int(relationships.get(npc_id, 0))


func change_relationship(npc_id: String, delta: int) -> void:
	if npc_id == "" or delta == 0:
		return
	var value: int = clampi(get_relationship(npc_id) + delta, -MAX_RELATIONSHIP, MAX_RELATIONSHIP)
	relationships[npc_id] = value
	EventBus.relationship_changed.emit(npc_id, value)
	EventBus.notify.emit("%s: relationship %+d" % [npc_id.capitalize(), delta])


func relationship_label(value: int) -> String:
	if value <= -30:
		return "Hostile"
	if value < 0:
		return "Cold"
	if value < 10:
		return "Neutral"
	if value < 25:
		return "Friendly"
	return "Close"


func unlock_contact(contact_id: String) -> void:
	if contact_id == "" or contacts.has(contact_id):
		return
	contacts.append(contact_id)


func has_message(message_id: String) -> bool:
	for item in messages:
		var m: Dictionary = item
		if str(m.get("id", "")) == message_id:
			return true
	return false


func _on_dialogue_action(action: String) -> void:
	var parts: PackedStringArray = action.split(":")
	var cmd: String = parts[0]
	match cmd:
		"set_flag":
			if parts.size() > 1:
				set_flag(parts[1])
		"give_money":
			if parts.size() > 1:
				add_money(int(parts[1]), "Cash")
		"add_rel":
			if parts.size() > 2:
				change_relationship(parts[1], int(parts[2]))
		"unlock_contact":
			if parts.size() > 1:
				unlock_contact(parts[1])


func to_dict() -> Dictionary:
	return {
		"money": money,
		"flags": flags.duplicate(),
		"active_mission": active_mission,
		"objective_index": objective_index,
		"completed_missions": completed_missions.duplicate(),
		"hour": hour,
		"player_position": [player_position.x, player_position.y, player_position.z],
		"relationships": relationships.duplicate(),
		"contacts": contacts.duplicate(),
		"messages": _copy_dict_array(messages),
		"transactions": _copy_dict_array(transactions),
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

	relationships = {}
	var r: Variant = data.get("relationships", {})
	if typeof(r) == TYPE_DICTIONARY:
		var rd: Dictionary = r
		for key in rd.keys():
			relationships[str(key)] = int(rd[key])

	contacts = []
	var ct: Variant = data.get("contacts", [])
	if typeof(ct) == TYPE_ARRAY:
		var cta: Array = ct
		for item in cta:
			contacts.append(str(item))

	messages = _copy_dict_array(data.get("messages", []))
	transactions = _copy_dict_array(data.get("transactions", []))


func _copy_dict_array(source: Variant) -> Array:
	var result: Array = []
	if typeof(source) != TYPE_ARRAY:
		return result
	var arr: Array = source
	for item in arr:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item
			result.append(d.duplicate())
	return result
