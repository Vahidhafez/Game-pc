extends CanvasLayer
## Dialogue panel built from code.
const DialogueManagerScript := preload("res://systems/dialogue/dialogue_manager.gd")
var manager: DialogueManagerScript
var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _choices_box: VBoxContainer
var _hint: Label

func _ready() -> void:
	layer = 20
	_build()
	_panel.visible = false
	manager.node_shown.connect(_on_node_shown)
	manager.dialogue_finished.connect(_on_finished)

func _build() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.08, 0.92)
	style.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	margin.add_child(box)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 24)
	_speaker.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
	box.add_child(_speaker)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 22)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(0.0, 70.0)
	box.add_child(_text)
	_choices_box = VBoxContainer.new()
	box.add_child(_choices_box)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	box.add_child(_hint)

func _on_node_shown(speaker: String, text: String, choices: Array) -> void:
	_panel.visible = true
	_speaker.text = speaker
	_text.text = text
	for child in _choices_box.get_children():
		_choices_box.remove_child(child)
		child.queue_free()
	if choices.is_empty():
		_hint.text = "[Enter] Continue"
		return
	_hint.text = "Press 1-3 or click a choice"
	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, str(ch.get("text", ""))]
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(manager.choose.bind(i))
		_choices_box.add_child(b)

func _on_finished() -> void:
	_panel.visible = false
