extends Node3D
## Phase-5 scene: procedural city block, day/night, player, vehicles and third-person camera.

const InputSetup := preload("res://core/input_setup.gd")
const GraphicsSettings := preload("res://core/graphics_settings.gd")
const PlayerScript := preload("res://systems/player/player.gd")
const CameraRigScript := preload("res://systems/camera/third_person_camera.gd")
const CityGenerator := preload("res://world/city_block_generator.gd")
const DayNightScript := preload("res://world/day_night.gd")
const CityMaterials := preload("res://world/city_materials.gd")
const VehicleManagerScript := preload("res://systems/vehicle/vehicle_manager.gd")

var _info_label: Label
var _hint_label: Label
var _speed_label: Label
var _quality_index: int = 1
var _sun: DirectionalLight3D
var _env: Environment
var _sky_material: ProceduralSkyMaterial
var _city: CityGenerator
var _day_night: DayNightScript
var _player: PlayerScript
var _rig: CameraRigScript
var _vehicle_manager: VehicleManagerScript


func _ready() -> void:
	InputSetup.register()
	_build_environment()
	_build_ground()
	_build_city()
	_build_day_night()
	_build_player_and_camera()
	_build_vehicles()
	_build_ui()
	_apply_quality()
	EventBus.game_started.emit()
	print("%s v%s started" % [Config.game_title, Config.build_version])


func _process(_delta: float) -> void:
	_info_label.text = "%s  v%s\nFPS: %d\nTime: %s\nQuality: %s" % [
		Config.game_title,
		Config.build_version,
		Engine.get_frames_per_second(),
		_day_night.get_time_text(),
		GraphicsSettings.ORDER[_quality_index],
	]
	_hint_label.text = _vehicle_manager.get_hint()
	if _vehicle_manager.current_vehicle != null:
		_speed_label.text = "%d km/h" % int(_vehicle_manager.get_speed_kmh())
	else:
		_speed_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_quality"):
		_quality_index = (_quality_index + 1) % GraphicsSettings.ORDER.size()
		_apply_quality()
	elif event.is_action_pressed("time_plus"):
		_day_night.advance_hours(2.0)


func _apply_quality() -> void:
	GraphicsSettings.apply(GraphicsSettings.ORDER[_quality_index], get_viewport(), _sun, _env)


func _build_environment() -> void:
	_sky_material = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky_material
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.glow_enabled = true
	_env.glow_intensity = 0.8
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(_sun)


func _build_ground() -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(300.0, 1.0, 300.0)
	col.shape = shape
	col.position.y = -0.5
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300.0, 300.0)
	mesh_inst.mesh = plane
	mesh_inst.material_override = CityMaterials.make_flat(Color(0.12, 0.12, 0.13), 0.95)
	body.add_child(mesh_inst)
	add_child(body)


func _build_city() -> void:
	_city = CityGenerator.new()
	add_child(_city)
	_city.build()


func _build_day_night() -> void:
	_day_night = DayNightScript.new()
	_day_night.sun = _sun
	_day_night.environment = _env
	_day_night.sky_material = _sky_material
	_day_night.facade_material = _city.facade_material
	add_child(_day_night)


func _build_player_and_camera() -> void:
	_player = PlayerScript.new()
	_player.position = _city.get_spawn_position()
	add_child(_player)

	_rig = CameraRigScript.new()
	_rig.target = _player
	add_child(_rig)
	_player.camera_rig = _rig


func _build_vehicles() -> void:
	_vehicle_manager = VehicleManagerScript.new()
	_vehicle_manager.player = _player
	_vehicle_manager.camera_rig = _rig
	add_child(_vehicle_manager)

	var defs: Array = _vehicle_manager.load_definitions()
	var spawn: Vector3 = _city.get_spawn_position()
	var offsets: Array[Vector2] = [Vector2(4.0, -12.0), Vector2(-4.0, -12.0), Vector2(4.0, -26.0)]
	for k in range(mini(defs.size(), offsets.size())):
		var def: Dictionary = defs[k]
		var pos := Vector3(spawn.x + offsets[k].x, 0.3, spawn.z + offsets[k].y)
		_vehicle_manager.spawn_vehicle(def, pos, 0.0)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_info_label = Label.new()
	_info_label.position = Vector2(16.0, 12.0)
	layer.add_child(_info_label)

	var hint := Label.new()
	hint.text = "WASD move | Shift run | Space jump | Mouse look | F enter/exit car | Esc free mouse | T: +2h | F2: quality"
	hint.position = Vector2(16.0, 110.0)
	layer.add_child(hint)

	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 22)
	_hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(_hint_label)
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 80)

	_speed_label = Label.new()
	_speed_label.add_theme_font_size_override("font_size", 32)
	_speed_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_speed_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(_speed_label)
	_speed_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
