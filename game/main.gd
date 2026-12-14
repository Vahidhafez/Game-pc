extends Node3D
## Phase-1 test scene, built entirely from code.

var _info_label: Label


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_props()
	_build_camera()
	_build_ui()
	EventBus.game_started.emit()
	print("%s v%s started" % [Config.game_title, Config.build_version])


func _process(_delta: float) -> void:
	if _info_label != null:
		_info_label.text = "%s\nv%s\nFPS: %d" % [
			Config.game_title,
			Config.build_version,
			Engine.get_frames_per_second()
		]


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.07, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.45, 0.55)

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.shadow_enabled = false
	add_child(sun)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100.0, 100.0)
	ground.mesh = plane

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.18, 0.2)
	ground.material_override = material
	add_child(ground)


func _build_props() -> void:
	for i in range(5):
		var box := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(2.0, 3.0 + i, 2.0)
		box.mesh = mesh
		box.position = Vector3(-8.0 + i * 4.0, (3.0 + i) / 2.0, -6.0)
		add_child(box)


func _build_camera() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.look_at_from_position(
		Vector3(0.0, 6.0, 14.0),
		Vector3(0.0, 2.0, 0.0)
	)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_info_label = Label.new()
	_info_label.position = Vector2(16.0, 12.0)
	_info_label.modulate = Color(0.92, 0.95, 1.0)
	_info_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_info_label)
