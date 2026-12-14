extends Node
## Data-driven dialogue runner (data/dialogues.json).
signal node_shown(speaker: String, text: String, choices: Array)
signal dialogue_finished
const DIALOGUES_PATH := "res://data/dialogues.json"
var active: bool = false
var _data: Dictionary = {}
var _current: Dictionary = {}
var _current_node: Dictionary = {}
var _npc_id: String = ""
var _dialogue_id: String = ""

func _ready() -> void:
	_load()
	EventBus.npc_talk_requested.connect(start)

func _load() -> void:
	var file := FileAccess.open(DIALOGUES_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot open dialogue data: %s" % DIALOGUES_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Dialogue data is not a JSON object.")
		return
	_data = parsed

func start(npc_id: String, dialogue_id: String) -> void:
	if active:
		return
	if not _data.has(dialogue_id):
		push_error("Unknown dialogue: %s" % dialogue_id)
		return
	_current = _data[dialogue_id]
	_npc_id = npc_id
	_dialogue_id = dialogue_id
	active = true
	GameState.input_locked = true
	EventBus.dialogue_started.emit(npc_id, dialogue_id)
	_show(str(_current.get("start", "")))

func _show(node_id: String) -> void:
	var nodes: Dictionary = _current.get("nodes", {})
	if not nodes.has(node_id):
		_end()
		return
	_current_node = nodes[node_id]
	for action in _current_node.get("actions", []):
		EventBus.dialogue_action.emit(str(action))
	var choices: Array = _current_node.get("choices", [])
	node_shown.emit(str(_current_node.get("speaker", "")), str(_current_node.get("text", "")), choices)

func advance() -> void:
	if not active:
		return
	var choices: Array = _current_node.get("choices", [])
	if not choices.is_empty():
		return
	var next_id := str(_current_node.get("next", ""))
	if next_id == "":
		_end()
	else:
		_show(next_id)

func choose(index: int) -> void:
	if not active:
		return
	var choices: Array = _current_node.get("choices", [])
	if index < 0 or index >= choices.size():
		return
	var choice: Dictionary = choices[index]
	for action in choice.get("actions", []):
		EventBus.dialogue_action.emit(str(action))
	var next_id := str(choice.get("next", ""))
	if next_id == "":
		_end()
	else:
		_show(next_id)

func _end() -> void:
	active = false
	GameState.input_locked = false
	_current_node = {}
	dialogue_finished.emit()
	EventBus.dialogue_ended.emit(_npc_id, _dialogue_id)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed("ui_accept"):
		advance()
		get_viewport().set_input_as_handled()
		return
	for i in range(3):
		if event.is_action_pressed("choice_%d" % (i + 1)):
			choose(i)
			get_viewport().set_input_as_handled()
			return
