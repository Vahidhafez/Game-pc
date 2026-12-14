extends Node
## Weather: clear / overcast / rain / storm.
## Rain particles, procedural rain and thunder audio, lightning flash and gloom (via visual_polish).
## F6 cycles the weather for testing; it also changes automatically every few minutes.

const PolishScript := preload("res://world/visual_polish.gd")

const STATES: Array[String] = ["clear", "overcast", "rain", "storm"]
const LABELS := {"clear": "Clear", "overcast": "Overcast", "rain": "Rain", "storm": "Storm"}
const TARGET_GLOOM := {"clear": 0.0, "overcast": 0.5, "rain": 0.8, "storm": 1.0}
const TARGET_RAIN := {"clear": 0.0, "overcast": 0.0, "rain": 0.6, "storm": 1.0}
const RAIN_AMOUNT: Array[int] = [500, 1400, 2600]
const MIX_RATE := 22050.0

var polish: PolishScript
var actor_getter: Callable
var listeners: Array[Node] = []

var _state: String = "clear"
var _gloom: float = 0.0
var _rain_amount: float = 0.0
var _level: int = 1
var _change_timer: float = 150.0
var _lightning_timer: float = 8.0
var _thunder_delay: float = -1.0
var _thunder_env: float = 0.0
var _hiss_lp: float = 0.0
var _rumble_lp: float = 0.0

var _rain: GPUParticles3D
var _audio: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _flash_layer: CanvasLayer
var _flash: ColorRect
var _flash_tween: Tween


func _ready() -> void:
	_build_rain()
	_build_audio()
	_build_flash()


func get_state_label() -> String:
	return str(LABELS[_state])


func set_quality(level: int) -> void:
	_level = clampi(level, 0, 2)
	if _rain != null:
		_rain.amount = RAIN_AMOUNT[_level]


func set_state(new_state: String) -> void:
	if not STATES.has(new_state) or new_state == _state:
		return
	_state = new_state
	_lightning_timer = randf_range(4.0, 9.0)
	EventBus.notify.emit("Weather: %s" % get_state_label())


func _unhandled_input(event: InputEvent) -> void:
	if GameState.input_locked:
		return
	if event.is_action_pressed("weather_cycle"):
		var idx: int = STATES.find(_state)
		set_state(STATES[(idx + 1) % STATES.size()])


func _process(delta: float) -> void:
	var target_gloom: float = float(TARGET_GLOOM[_state])
	var target_rain: float = float(TARGET_RAIN[_state])
	_gloom = move_toward(_gloom, target_gloom, delta * 0.12)
	_rain_amount = move_toward(_rain_amount, target_rain, delta * 0.15)
	if polish != null:
		polish.set_weather(_gloom)
	for listener in listeners:
		if is_instance_valid(listener):
			listener.set_weather(_gloom)
	_update_rain()
	_update_cycle(delta)
	_update_lightning(delta)
	_update_audio(delta)


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = RAIN_AMOUNT[_level]
	_rain.lifetime = 0.7
	_rain.preprocess = 1.0
	_rain.emitting = false
	_rain.visibility_aabb = AABB(Vector3(-30.0, -25.0, -30.0), Vector3(60.0, 50.0, 60.0))
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22.0, 0.5, 22.0)
	pm.direction = Vector3(0.1, -1.0, 0.0)
	pm.spread = 2.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	_rain.process_material = pm

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.015, 0.55, 0.015)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.82, 0.95, 0.35)
	mesh.material = mat
	_rain.draw_pass_1 = mesh

	add_child(_rain)


func _build_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	_audio = AudioStreamPlayer.new()
	_audio.stream = gen
	_audio.volume_db = -6.0
	add_child(_audio)
	_audio.play()
	_playback = _audio.get_stream_playback() as AudioStreamGeneratorPlayback


func _build_flash() -> void:
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 3
	add_child(_flash_layer)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_layer.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _update_rain() -> void:
	_rain.emitting = _rain_amount > 0.02
	_rain.amount_ratio = clampf(_rain_amount, 0.05, 1.0)
	var actor: Vector3 = Vector3.ZERO
	if actor_getter.is_valid():
		actor = actor_getter.call()
	_rain.global_position = actor + Vector3(0.0, 18.0, 0.0)


func _update_cycle(delta: float) -> void:
	_change_timer -= delta
	if _change_timer > 0.0:
		return
	_change_timer = randf_range(120.0, 240.0)
	var roll: float = randf()
	var next_state: String = "storm"
	if roll < 0.4:
		next_state = "clear"
	elif roll < 0.65:
		next_state = "overcast"
	elif roll < 0.9:
		next_state = "rain"
	if next_state == _state:
		next_state = STATES[(STATES.find(_state) + 1) % STATES.size()]
	set_state(next_state)


func _update_lightning(delta: float) -> void:
	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay < 0.0:
			_thunder_env = 1.0
			_thunder_delay = -1.0
	if _state != "storm" or _rain_amount < 0.5:
		return
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = randf_range(6.0, 16.0)
		_flash_lightning()
		_thunder_delay = randf_range(0.4, 2.5)


func _flash_lightning() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.55, 0.05)
	_flash_tween.tween_property(_flash, "color:a", 0.1, 0.08)
	_flash_tween.tween_property(_flash, "color:a", 0.45, 0.04)
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.35)


func _update_audio(delta: float) -> void:
	_thunder_env = move_toward(_thunder_env, 0.0, delta / 3.5)
	if _playback == null:
		return
	var hiss_gain: float = _rain_amount * 0.35
	if hiss_gain < 0.002 and _thunder_env < 0.002:
		return
	var frames: int = _playback.get_frames_available()
	for _i in range(frames):
		var n: float = randf() * 2.0 - 1.0
		_hiss_lp += (n - _hiss_lp) * 0.4
		_rumble_lp += (n - _rumble_lp) * 0.03
		var s: float = _hiss_lp * hiss_gain + _rumble_lp * 8.0 * _thunder_env
		s = clampf(s, -1.0, 1.0)
		_playback.push_frame(Vector2(s, s))
