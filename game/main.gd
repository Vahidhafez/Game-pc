extends Node3D
## Test scene built from code: ground, props, player, third-person camera.

const InputSetup := preload("res://core/input_setup.gd")
const PlayerScript := preload("res://systems/player/player.gd")
const CameraRigScript := preload("res://systems/camera/third_person_camera.gd")

var _info_label: Label


func _ready() -> void:
	InputSetup.register()
	_build_environment()
	_build_ground()
	_build_props()
	_build_player_and_camera()
	_build_ui()
	EventBus.game_started.emit()
	print("%s v%s started" % [Config.game_title, Config.build_version])


func _process(_delta: float) -> void:
	_info_label.text = "%s\nv%s\nFPS: %d" % [
		Config.game_title, Config.build_version, Engine.get_frames_per_second()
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
	add_child(sun)


func _build_ground() -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200.0, 1.0, 200.0)
	col.shape = shape
	col.position.y = -0.5
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	mesh_inst.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.18, 0.2)
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	add_child(body)


func _build_props() -> void:
	for i in range(5):
		var height: float = 3.0 + i
		var body := StaticBody3D.new()
		body.position = Vector3(-8.0 + i * 4.0, height / 2.0, -6.0)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.0, height, 2.0)
		col.shape = shape
		body.add_child(col)
		var mesh_inst := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(2.0, height, 2.0)
		mesh_inst.mesh = mesh
		body.add_child(mesh_inst)
		add_child(body)


func _build_player_and_camera() -> void:
	var player := PlayerScript.new()
	player.position = Vector3(0.0, 1.0, 4.0)
	add_child(player)

	var rig := CameraRigScript.new()
	rig.target = player
	add_child(rig)
	player.camera_rig = rig


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_info_label = Label.new()
	_info_label.position = Vector2(16.0, 12.0)
	layer.add_child(_info_label)
	var hint := Label.new()
	hint.text = "WASD move | Shift run | Space jump | Mouse look | Esc free mouse"
	hint.position = Vector2(16.0, 80.0)
	layer.add_child(hint)
