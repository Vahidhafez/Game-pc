extends StaticBody3D
## Placeholder NPC (capsule). Dialogue is chosen from data rules.
var npc_id: String = ""
var display_name: String = "NPC"
var body_color: Color = Color(0.3, 0.5, 0.8)
var rules: Array = []
var condition_checker: Callable

func setup(def: Dictionary) -> void:
	npc_id = str(def.get("id", ""))
	display_name = str(def.get("name", "NPC"))
	var c: Variant = def.get("color", null)
	if typeof(c) == TYPE_ARRAY and (c as Array).size() >= 3:
		var arr: Array = c
		body_color = Color(float(arr[0]), float(arr[1]), float(arr[2]))
	var r: Variant = def.get("dialogues", [])
	if typeof(r) == TYPE_ARRAY:
		rules = r

func _ready() -> void:
	add_to_group("interactables")
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	add_child(col)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	body.mesh = capsule
	body.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_color
	body.material_override = mat
	add_child(body)
	var nose := MeshInstance3D.new()
	var nose_mesh := BoxMesh.new()
	nose_mesh.size = Vector3(0.2, 0.2, 0.3)
	nose.mesh = nose_mesh
	nose.position = Vector3(0.0, 1.4, -0.4)
	add_child(nose)
	var label := Label3D.new()
	label.text = display_name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.005
	label.font_size = 64
	label.outline_size = 12
	label.no_depth_test = true
	label.position.y = 2.2
	add_child(label)

func get_prompt() -> String:
	return "F: Talk to %s" % display_name

func face_towards(pos: Vector3) -> void:
	var flat := Vector3(pos.x, global_position.y, pos.z)
	if flat.distance_to(global_position) > 0.1:
		look_at(flat, Vector3.UP)

func interact() -> void:
	var dialogue_id := _pick_dialogue()
	if dialogue_id == "":
		return
	EventBus.npc_talk_requested.emit(npc_id, dialogue_id)

func _pick_dialogue() -> String:
	for item in rules:
		var rule: Dictionary = item
		var cond: Dictionary = rule.get("when", {})
		if condition_checker.is_null() or bool(condition_checker.call(cond)):
			return str(rule.get("dialogue", ""))
	return ""
