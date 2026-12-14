extends Node3D
## Phase-8 scene: city, day/night, player, vehicles, phone, dialogue, missions, save/load.

const InputSetup := preload("res://core/input_setup.gd")
const GraphicsSettings := preload("res://core/graphics_settings.gd")
const PlayerScript := preload("res://systems/player/player.gd")
const CameraRigScript := preload("res://systems/camera/third_person_camera.gd")
const CityGenerator := preload("res://world/city_block_generator.gd")
const DayNightScript := preload("res://world/day_night.gd")
const CityMaterials := preload("res://world/city_materials.gd")
const VehicleManagerScript := preload("res://systems/vehicle/vehicle_manager.gd")
const InteractionManagerScript := preload("res://systems/interaction/interaction_manager.gd")
const MissionManagerScript := preload("res://systems/mission/mission_manager.gd")
const NpcManagerScript := preload("res://systems/npc/npc_manager.gd")
const DialogueManagerScript := preload("res://systems/dialogue/dialogue_manager.gd")
const DialogueUiScript := preload("res://systems/dialogue/dialogue_ui.gd")
const HudScript := preload("res://systems/ui/hud.gd")
const PerfMonitorScript := preload("res://systems/debug/perf_monitor.gd")
const PhoneManagerScript := preload("res://systems/phone/phone_manager.gd")
const PhoneUiScript := preload("res://systems/phone/phone_ui.gd")
const PolishScript := preload("res://world/visual_polish.gd")
const WeatherScript := preload("res://systems/weather/weather_system.gd")
const LightsScript := preload("res://world/street_lights.gd")
const AtmosphereScript := preload("res://world/atmosphere.gd")
const TreesScript := preload("res://world/street_trees.gd")
const DetailsScript := preload("res://world/street_details.gd")
const SignalsScript := preload("res://world/traffic_signals.gd")
const TrafficScript := preload("res://world/traffic_cars.gd")
const PedsScript := preload("res://world/pedestrians.gd")

var _quality_index: int = 1
var _sun: DirectionalLight3D
var _env: Environment
var _sky_material: ProceduralSkyMaterial
var _city: CityGenerator
var _day_night: DayNightScript
var _player: PlayerScript
var _rig: CameraRigScript
var _vehicle_manager: VehicleManagerScript
var _interaction: InteractionManagerScript
var _mission_manager: MissionManagerScript
var _npc_manager: NpcManagerScript
var _dialogue_manager: DialogueManagerScript
var _dialogue_ui: DialogueUiScript
var _hud: HudScript
var _perf: PerfMonitorScript
var _phone_manager: PhoneManagerScript
var _phone_ui: PhoneUiScript
var _polish: PolishScript
var _weather: WeatherScript
var _lights: LightsScript
var _atmosphere: AtmosphereScript
var _trees: TreesScript
var _details: DetailsScript
var _signals: SignalsScript
var _traffic: TrafficScript
var _peds: PedsScript


func _ready() -> void:
	InputSetup.register()
	_build_environment()
	_build_ground()
	_build_city()
	_build_day_night()
	_build_player_and_camera()
	_build_vehicles()
	_build_street_lights()
	_build_gameplay()
	_hud = HudScript.new()
	add_child(_hud)
	_perf = PerfMonitorScript.new()
	_perf.context_getter = _get_quality_text
	add_child(_perf)
	_phone_manager = PhoneManagerScript.new()
	add_child(_phone_manager)
	_phone_ui = PhoneUiScript.new()
	_phone_ui.manager = _phone_manager
	_phone_ui.can_open = _can_open_phone
	add_child(_phone_ui)
	_polish = PolishScript.new()
	_polish.environment = _env
	add_child(_polish)
	_weather = WeatherScript.new()
	_weather.polish = _polish
	_weather.actor_getter = _get_actor_position
	add_child(_weather)
	_atmosphere = AtmosphereScript.new()
	_atmosphere.environment = _env
	_atmosphere.darkness_getter = _day_night.get_darkness
	add_child(_atmosphere)
	_trees = TreesScript.new()
	add_child(_trees)
	_trees.setup(_city.get_tree_positions())
	_weather.listeners.append(_atmosphere)
	_weather.listeners.append(_trees)
	_details = DetailsScript.new()
	add_child(_details)
	_details.build_markings(_city.get_marking_transforms(), _city.get_crosswalk_transforms())
	_details.build_props(_city.get_bench_transforms(), _city.get_bin_transforms())
	_signals = SignalsScript.new()
	add_child(_signals)
	_signals.setup(_city.get_intersections())
	_traffic = TrafficScript.new()
	_traffic.darkness_getter = _day_night.get_darkness
	add_child(_traffic)
	_traffic.actor_getter = _get_actor_position
	_traffic.actor_struck.connect(_on_actor_struck)
	_traffic.setup(_city.get_traffic_lanes(), _signals)
	_peds = PedsScript.new()
	_peds.darkness_getter = _day_night.get_darkness
	add_child(_peds)
	_peds.setup(_city.get_pedestrian_paths(), _signals)
	_weather.listeners.append(_peds)
	_apply_quality()
	EventBus.dialogue_started.connect(_on_dialogue_started)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	EventBus.phone_opened.connect(_on_phone_opened)
	EventBus.phone_closed.connect(_on_phone_closed)
	EventBus.mission_completed.connect(_on_mission_completed)
	EventBus.game_started.emit()
	print("%s v%s started" % [Config.game_title, Config.build_version])


func _process(_delta: float) -> void:
	_hud.set_info("%s  v%s\nFPS: %d\nTime: %s (%s)\nQuality: %s\nMoney: $%d\nPhone [P]: %s" % [
		Config.game_title,
		Config.build_version,
		Engine.get_frames_per_second(),
		_day_night.get_time_text(),
		_weather.get_state_label(),
		GraphicsSettings.ORDER[_quality_index],
		GameState.money,
		_phone_manager.get_status_text(),
	])
	_hud.set_hint(_interaction.get_hint())
	if _vehicle_manager.is_driving():
		_hud.set_speed("%d km/h" % int(_vehicle_manager.get_speed_kmh()))
	else:
		_hud.set_speed("")
	_hud.set_objective(_mission_manager.get_objective_text())


func _unhandled_input(event: InputEvent) -> void:
	if GameState.input_locked:
		return
	if event.is_action_pressed("cycle_quality"):
		_quality_index = (_quality_index + 1) % GraphicsSettings.ORDER.size()
		_apply_quality()
	elif event.is_action_pressed("time_plus"):
		_day_night.advance_hours(2.0)
	elif event.is_action_pressed("quick_save"):
		_save_game(false)
	elif event.is_action_pressed("quick_load"):
		_load_game()


func _apply_quality() -> void:
	GraphicsSettings.apply(GraphicsSettings.ORDER[_quality_index], get_viewport(), _sun, _env)
	if _polish != null:
		_polish.set_quality(_quality_level())
	if _weather != null:
		_weather.set_quality(_quality_level())
	if _lights != null:
		_lights.set_quality(_quality_level())
	if _atmosphere != null:
		_atmosphere.set_quality(_quality_level())
	if _trees != null:
		_trees.set_quality(_quality_level())
	if _details != null:
		_details.set_quality(_quality_level())
	if _traffic != null:
		_traffic.set_quality(_quality_level())
	if _peds != null:
		_peds.set_quality(_quality_level())


func _get_quality_text() -> String:
	return str(GraphicsSettings.ORDER[_quality_index])


func _quality_level() -> int:
	if _quality_index <= 0:
		return 0
	if _quality_index >= GraphicsSettings.ORDER.size() - 1:
		return 2
	return 1


func _on_actor_struck(speed: float) -> void:
	EventBus.notify.emit("Hit by a car! (%d km/h)" % int(speed * 3.6))


func _get_actor_position() -> Vector3:
	return _vehicle_manager.get_actor_position()


func _can_open_phone() -> bool:
	return not _vehicle_manager.is_driving()


func _on_phone_opened() -> void:
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_phone_closed() -> void:
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_dialogue_started(_npc_id: String, _dialogue_id: String) -> void:
	_player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_dialogue_ended(_npc_id: String, _dialogue_id: String) -> void:
	_player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_mission_completed(_mission_id: String) -> void:
	_save_game(true)


func _save_game(is_auto: bool) -> void:
	if _vehicle_manager.is_driving():
		EventBus.notify.emit("Exit the vehicle to save.")
		return
	GameState.player_position = _player.global_position
	GameState.has_player_position = true
	GameState.hour = _day_night.hour
	if SaveSystem.save_game(1, GameState.to_dict()):
		if is_auto:
			EventBus.notify.emit("Autosaved")
		else:
			EventBus.notify.emit("Game saved (slot 1)")
	else:
		EventBus.notify.emit("Save failed!")


func _load_game() -> void:
	if _vehicle_manager.is_driving():
		EventBus.notify.emit("Exit the vehicle to load.")
		return
	var state: Dictionary = SaveSystem.load_game(1)
	if state.is_empty():
		EventBus.notify.emit("No save found (slot 1).")
		return
	GameState.from_dict(state)
	EventBus.game_loaded.emit(1)
	if GameState.has_player_position:
		_player.teleport(GameState.player_position, 0.0)
	_day_night.hour = GameState.hour
	_mission_manager.refresh()
	EventBus.notify.emit("Game loaded (slot 1)")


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


func _build_street_lights() -> void:
	_lights = LightsScript.new()
	_lights.darkness_getter = _day_night.get_darkness
	_lights.actor_getter = _get_actor_position
	add_child(_lights)
	_lights.setup(_city.get_lamp_positions())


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


func _build_gameplay() -> void:
	var origin: Vector3 = _city.get_spawn_position()
	_mission_manager = MissionManagerScript.new()
	_mission_manager.world_origin = origin
	_mission_manager.actor_position_getter = _get_actor_position
	add_child(_mission_manager)
	_npc_manager = NpcManagerScript.new()
	_npc_manager.world_origin = origin
	_npc_manager.condition_checker = _mission_manager.matches
	add_child(_npc_manager)
	_npc_manager.spawn_all()
	_dialogue_manager = DialogueManagerScript.new()
	add_child(_dialogue_manager)
	_dialogue_ui = DialogueUiScript.new()
	_dialogue_ui.manager = _dialogue_manager
	add_child(_dialogue_ui)
	_interaction = InteractionManagerScript.new()
	_interaction.player = _player
	_interaction.vehicle_manager = _vehicle_manager
	add_child(_interaction)
	var _phase16_ci_probe = definitely_missing_identifier
