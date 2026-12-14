extends Node
## Simple day/night cycle: drives sun, sky, fog and window lights.

@export var day_length_seconds: float = 300.0
@export var hour: float = 20.0
@export var paused: bool = false
var sun: DirectionalLight3D
var environment: Environment
var sky_material: ProceduralSkyMaterial
var facade_material: ShaderMaterial
const NIGHT_TOP := Color(0.03, 0.05, 0.12)
const NIGHT_HORIZON := Color(0.08, 0.10, 0.20)
const DAY_TOP := Color(0.25, 0.45, 0.80)
const DAY_HORIZON := Color(0.60, 0.72, 0.85)
const DUSK_COLOR := Color(0.90, 0.45, 0.25)

func _process(delta: float) -> void:
	if not paused:
		hour = fposmod(hour + delta * 24.0 / day_length_seconds, 24.0)
	_apply()

func advance_hours(amount: float) -> void:
	hour = fposmod(hour + amount, 24.0)

func get_darkness() -> float:
	if hour >= 7.0 and hour <= 17.5:
		return 0.0
	if hour >= 20.0 or hour < 5.5:
		return 1.0
	if hour > 17.5:
		return smoothstep(17.5, 20.0, hour)
	return 1.0 - smoothstep(5.5, 7.0, hour)


func get_time_text() -> String:
	var h: int = int(floor(hour))
	var m: int = int((hour - floor(hour)) * 60.0)
	return "%02d:%02d" % [h, m]

func _apply() -> void:
	if sun == null or environment == null:
		return
	var elev: float = sin((hour - 6.0) / 24.0 * TAU)
	var day: float = smoothstep(-0.05, 0.25, elev)
	var dusk: float = 1.0 - smoothstep(0.0, 0.3, absf(elev))
	sun.rotation_degrees = Vector3(-maxf(elev, 0.05) * 75.0, -30.0, 0.0)
	sun.light_energy = lerpf(0.0, 1.1, day)
	sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.55, 0.3), dusk)
	var horizon: Color = NIGHT_HORIZON.lerp(DAY_HORIZON, day).lerp(DUSK_COLOR, dusk * 0.6)
	var top: Color = NIGHT_TOP.lerp(DAY_TOP, day)
	if sky_material != null:
		sky_material.sky_top_color = top
		sky_material.sky_horizon_color = horizon
		sky_material.ground_horizon_color = horizon
		sky_material.ground_bottom_color = top.darkened(0.5)
	environment.ambient_light_energy = lerpf(0.5, 1.0, day)
	# Fog is owned by atmosphere.gd so day/night updates do not overwrite weather fog.
	if facade_material != null:
		facade_material.set_shader_parameter("night", 1.0 - day)
