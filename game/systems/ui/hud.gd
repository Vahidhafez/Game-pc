extends CanvasLayer
## HUD: info, controls, interaction hint, speed, objective and toast messages.
var _info: Label
var _controls: Label
var _hint: Label
var _speed: Label
var _objective: Label
var _toast: Label
var _toast_tween: Tween

func _ready() -> void:
	layer = 5
	_info = _make_label(16)
	_info.position = Vector2(16.0, 12.0)
	_controls = _make_label(13)
	_controls.position = Vector2(16.0, 150.0)
	_controls.text = "WASD move | Shift run | Space jump | Mouse look | F interact | F5 save | F9 load | T +2h | F2 quality | F3 perf | F4 report | Esc free mouse"
	_hint = _make_label(22)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 80)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_speed = _make_label(32)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
	_speed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_speed.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_objective = _make_label(20)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_objective.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast = _make_label(24)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 60)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.modulate.a = 0.0
	EventBus.notify.connect(_on_notify)

func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	return l

func set_info(text: String) -> void:
	_info.text = text
func set_hint(text: String) -> void:
	_hint.text = text
func set_speed(text: String) -> void:
	_speed.text = text
func set_objective(text: String) -> void:
	_objective.text = text

func _on_notify(message: String) -> void:
	_toast.text = message
	_toast.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.0)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)
