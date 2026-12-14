extends CanvasLayer
## In-game phone (P): Messages, Contacts and Bank. Built from code.

const PhoneManagerScript := preload("res://systems/phone/phone_manager.gd")

var manager: PhoneManagerScript
var can_open: Callable
var is_open: bool = false

var _panel: PanelContainer
var _title: Label
var _back_button: Button
var _content: VBoxContainer
var _page: String = "home"
var _page_arg: String = ""


func _ready() -> void:
	layer = 30
	_build()
	_panel.visible = false
	EventBus.message_received.connect(_on_message_received)


static func format_money(amount: int) -> String:
	var digits: String = str(absi(amount))
	var out: String = ""
	var count: int = 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	if amount < 0:
		return "-$" + out
	return "$" + out


func open_phone() -> void:
	is_open = true
	GameState.input_locked = true
	_open_page("home")
	_panel.visible = true
	EventBus.phone_opened.emit()


func close_phone() -> void:
	is_open = false
	GameState.input_locked = false
	_panel.visible = false
	EventBus.phone_closed.emit()


func _can_open_now() -> bool:
	if GameState.input_locked:
		return false
	if can_open.is_null():
		return true
	return bool(can_open.call())


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("toggle_mouse"):
		close_phone()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("phone_toggle"):
		return
	if is_open:
		close_phone()
	elif _can_open_now():
		open_phone()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_message_received(_message_id: String) -> void:
	if is_open:
		_refresh()


func _build() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.09, 0.96)
	style.set_corner_radius_all(24)
	style.set_border_width_all(3)
	style.border_color = Color(0.25, 0.28, 0.35)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(440.0, 580.0)
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)

	_back_button = Button.new()
	_back_button.text = "< Back"
	_back_button.focus_mode = Control.FOCUS_NONE
	_back_button.custom_minimum_size = Vector2(80.0, 0.0)
	_back_button.pressed.connect(_on_back)
	header.add_child(_back_button)

	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 22)
	header.add_child(_title)

	var close_button := Button.new()
	close_button.text = "X"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(80.0, 0.0)
	close_button.pressed.connect(close_phone)
	header.add_child(close_button)

	box.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_content)

	var hint := Label.new()
	hint.text = "P / Esc: close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	box.add_child(hint)


func _open_page(page: String, arg: String = "") -> void:
	_page = page
	_page_arg = arg
	_refresh()


func _on_back() -> void:
	match _page:
		"message":
			_open_page("messages")
		"contact":
			_open_page("contacts")
		_:
			_open_page("home")


func _refresh() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_back_button.disabled = _page == "home"
	_back_button.modulate.a = 0.0 if _page == "home" else 1.0
	match _page:
		"messages":
			_build_messages()
		"message":
			_build_message(_page_arg)
		"contacts":
			_build_contacts()
		"contact":
			_build_contact(_page_arg)
		"bank":
			_build_bank()
		_:
			_build_home()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(300.0, 0.0)
	return l


func _make_button(text: String, min_height: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0.0, min_height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	return b


func _app_button(text: String, enabled: bool) -> Button:
	var b := _make_button(text, 90.0)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.disabled = not enabled
	return b


func _build_home() -> void:
	_title.text = "Phone"
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content.add_child(grid)

	var unread: int = manager.unread_count()
	var messages_text: String = "Messages"
	if unread > 0:
		messages_text += "  (%d)" % unread
	var messages_button := _app_button(messages_text, true)
	messages_button.pressed.connect(_open_page.bind("messages"))
	grid.add_child(messages_button)

	var contacts_button := _app_button("Contacts", true)
	contacts_button.pressed.connect(_open_page.bind("contacts"))
	grid.add_child(contacts_button)

	var bank_button := _app_button("Bank", true)
	bank_button.pressed.connect(_open_page.bind("bank"))
	grid.add_child(bank_button)

	grid.add_child(_app_button("Map (soon)", false))
	grid.add_child(_app_button("Camera (soon)", false))
	grid.add_child(_app_button("Social (soon)", false))


func _build_messages() -> void:
	_title.text = "Messages"
	var list: Array = GameState.messages
	if list.is_empty():
		_content.add_child(_make_label("No messages yet.", 18, Color(0.6, 0.6, 0.65)))
		return
	for i in range(list.size() - 1, -1, -1):
		var m: Dictionary = list[i]
		var is_unread: bool = not bool(m.get("read", false))
		var preview: String = str(m.get("text", ""))
		if preview.length() > 44:
			preview = preview.substr(0, 44) + "..."
		var sender: String = manager.get_contact_name(str(m.get("from", "")))
		var prefix: String = "* " if is_unread else ""
		var b := _make_button("%s%s\n%s" % [prefix, sender, preview], 64.0)
		if is_unread:
			b.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
		b.pressed.connect(_open_page.bind("message", str(m.get("id", ""))))
		_content.add_child(b)


func _build_message(message_id: String) -> void:
	var m: Dictionary = manager.find_message(message_id)
	if m.is_empty():
		_open_page("messages")
		return
	manager.mark_read(message_id)
	_title.text = "Message"
	_content.add_child(_make_label(manager.get_contact_name(str(m.get("from", ""))), 22, Color(1.0, 0.8, 0.4)))
	_content.add_child(_make_label(str(m.get("text", "")), 20, Color(0.92, 0.92, 0.95)))


func _build_contacts() -> void:
	_title.text = "Contacts"
	if GameState.contacts.is_empty():
		_content.add_child(_make_label("No contacts yet.", 18, Color(0.6, 0.6, 0.65)))
		return
	for item in GameState.contacts:
		var contact_id: String = str(item)
		var text: String = manager.get_contact_name(contact_id)
		var role: String = manager.get_contact_role(contact_id)
		if role != "":
			text += "\n" + role
		var b := _make_button(text, 64.0)
		b.pressed.connect(_open_page.bind("contact", contact_id))
		_content.add_child(b)


func _build_contact(contact_id: String) -> void:
	_title.text = "Contact"
	_content.add_child(_make_label(manager.get_contact_name(contact_id), 26, Color(1.0, 0.8, 0.4)))
	var role: String = manager.get_contact_role(contact_id)
	if role != "":
		_content.add_child(_make_label(role, 18, Color(0.7, 0.7, 0.75)))
	_content.add_child(HSeparator.new())
	var rel: int = GameState.get_relationship(contact_id)
	_content.add_child(_make_label("Relationship: %s (%+d)" % [GameState.relationship_label(rel), rel], 20, Color(0.92, 0.92, 0.95)))
	var bar := ProgressBar.new()
	bar.min_value = -100.0
	bar.max_value = 100.0
	bar.value = float(rel)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 18.0)
	_content.add_child(bar)


func _build_bank() -> void:
	_title.text = "Bank"
	_content.add_child(_make_label("Balance", 16, Color(0.6, 0.6, 0.65)))
	_content.add_child(_make_label(format_money(GameState.money), 40, Color(0.5, 1.0, 0.6)))
	_content.add_child(HSeparator.new())
	_content.add_child(_make_label("Recent activity", 16, Color(0.6, 0.6, 0.65)))
	var tx: Array = GameState.transactions
	if tx.is_empty():
		_content.add_child(_make_label("No transactions yet.", 18, Color(0.6, 0.6, 0.65)))
		return
	var shown: int = 0
	for i in range(tx.size() - 1, -1, -1):
		if shown >= 10:
			break
		shown += 1
		var t: Dictionary = tx[i]
		var amount: int = int(t.get("amount", 0))
		var color: Color = Color(0.5, 1.0, 0.6)
		var amount_text: String = "+" + format_money(amount)
		if amount < 0:
			color = Color(1.0, 0.5, 0.5)
			amount_text = format_money(amount)
		_content.add_child(_make_label("%s   %s" % [amount_text, str(t.get("text", ""))], 18, color))
