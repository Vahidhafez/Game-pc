extends Node3D
## Collectible item used by "collect" objectives.
signal collected
var item_name: String = "Item"

func _ready() -> void:
	add_to_group("interactables")
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.1, 0.32)
	mesh_inst.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.5, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.9, 0.3)
	mat.emission_energy_multiplier = 1.5
	mesh_inst.material_override = mat
	mesh_inst.position.y = 0.9
	add_child(mesh_inst)
	var label := Label3D.new()
	label.text = item_name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.005
	label.font_size = 56
	label.outline_size = 12
	label.no_depth_test = true
	label.position.y = 1.6
	add_child(label)

func _process(delta: float) -> void:
	rotate_y(delta)

func get_prompt() -> String:
	return "F: Pick up %s" % item_name

func interact() -> void:
	EventBus.notify.emit("Picked up: %s" % item_name)
	collected.emit()
	queue_free()
