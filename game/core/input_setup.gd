extends RefCounted
## Registers input actions from code so project.godot stays minimal.


static func register() -> void:
	# Do not return early: actions added in later phases must also be registered.
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("jump", KEY_SPACE)
	_add_key("sprint", KEY_SHIFT)
	_add_key("toggle_mouse", KEY_ESCAPE)
	_add_key("time_plus", KEY_T)
	_add_key("cycle_quality", KEY_F2)
	_add_key("perf_toggle", KEY_F3)
	_add_key("perf_report", KEY_F4)
	_add_key("interact", KEY_F)
	_add_key("quick_save", KEY_F5)
	_add_key("quick_load", KEY_F9)
	_add_key("choice_1", KEY_1)
	_add_key("choice_2", KEY_2)
	_add_key("choice_3", KEY_3)


static func _add_key(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)
