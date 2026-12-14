extends Node
## Data-driven phone logic: contacts, messages and event triggers (data/phone.json).

const PHONE_PATH := "res://data/phone.json"

var _contacts: Dictionary = {}
var _messages: Dictionary = {}
var _triggers: Array = []


func _ready() -> void:
	_load()
	EventBus.game_started.connect(_on_game_started)
	EventBus.game_loaded.connect(_on_game_loaded)
	EventBus.mission_started.connect(_on_mission_event.bind("mission_started"))
	EventBus.mission_completed.connect(_on_mission_event.bind("mission_completed"))
	EventBus.dialogue_action.connect(_on_dialogue_action)


func _load() -> void:
	var file := FileAccess.open(PHONE_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot open phone data: %s" % PHONE_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Phone data is not a JSON object.")
		return
	var data: Dictionary = parsed
	var c: Variant = data.get("contacts", {})
	if typeof(c) == TYPE_DICTIONARY:
		_contacts = c
	var m: Variant = data.get("messages", {})
	if typeof(m) == TYPE_DICTIONARY:
		_messages = m
	var t: Variant = data.get("triggers", [])
	if typeof(t) == TYPE_ARRAY:
		_triggers = t


func get_contact_name(contact_id: String) -> String:
	if _contacts.has(contact_id):
		var def: Dictionary = _contacts[contact_id]
		return str(def.get("name", contact_id.capitalize()))
	return contact_id.capitalize()


func get_contact_role(contact_id: String) -> String:
	if _contacts.has(contact_id):
		var def: Dictionary = _contacts[contact_id]
		return str(def.get("role", ""))
	return ""


func unread_count() -> int:
	var count: int = 0
	for item in GameState.messages:
		var m: Dictionary = item
		if not bool(m.get("read", false)):
			count += 1
	return count


func get_status_text() -> String:
	var n: int = unread_count()
	if n == 0:
		return "no new messages"
	if n == 1:
		return "1 new message"
	return "%d new messages" % n


func find_message(message_id: String) -> Dictionary:
	for item in GameState.messages:
		var m: Dictionary = item
		if str(m.get("id", "")) == message_id:
			return m
	return {}


func mark_read(message_id: String) -> void:
	var m: Dictionary = find_message(message_id)
	if not m.is_empty():
		m["read"] = true


func deliver(message_id: String) -> void:
	if not _messages.has(message_id):
		push_warning("Unknown phone message: %s" % message_id)
		return
	if GameState.has_message(message_id):
		return
	var def: Dictionary = _messages[message_id]
	var from_id: String = str(def.get("from", ""))
	GameState.unlock_contact(from_id)
	GameState.messages.append({
		"id": message_id,
		"from": from_id,
		"text": str(def.get("text", "")),
		"read": false,
	})
	EventBus.message_received.emit(message_id)
	EventBus.notify.emit("New message from %s" % get_contact_name(from_id))


func _run_triggers(event_name: String, subject: String) -> void:
	for item in _triggers:
		var t: Dictionary = item
		if str(t.get("event", "")) != event_name:
			continue
		if t.has("id") and str(t["id"]) != subject:
			continue
		if t.has("flag") and not GameState.has_flag(str(t["flag"])):
			continue
		if t.has("no_flag") and GameState.has_flag(str(t["no_flag"])):
			continue
		deliver(str(t.get("message", "")))


func _on_game_started() -> void:
	_run_triggers("game_started", "")


func _on_game_loaded(_slot: int) -> void:
	_run_triggers("game_started", "")


func _on_mission_event(mission_id: String, event_name: String) -> void:
	_run_triggers(event_name, mission_id)


func _on_dialogue_action(action: String) -> void:
	var parts: PackedStringArray = action.split(":")
	if parts[0] == "send_message" and parts.size() > 1:
		deliver(parts[1])
