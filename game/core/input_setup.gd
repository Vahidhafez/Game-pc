extends RefCounted
## Registers input actions from code so project.godot stays minimal.


static func register() -> void:
	if InputMap.has_action("move_forward"):
		return
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("jump", KEY_SPACE)
	_add_key("sprint", KEY_SHIFT)
	_add_key("toggle_mouse", KEY_ESCAPE)
	_add_key("time_plus", KEY_T)
	_add_key("cycle_quality", KEY_F2)
	_add_key("interact", KEY_F)


static func _add_key(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)
