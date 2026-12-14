extends Node
## Atmosphere: depth fog, tonemapping, night glow and SSR (high only).
## Driven by weather gloom (set_weather) and darkness (darkness_getter).

var environment: Environment
## Returns 0.0 (day) .. 1.0 (night).
var darkness_getter: Callable

var _level: int = 1
var _gloom: float = 0.0
var _darkness: float = 0.0
var _timer: float = 0.0


func _ready() -> void:
	_apply()


## level: 0 = low, 1 = medium, 2 = high.
func set_quality(level: int) -> void:
	_level = clampi(level, 0, 2)
	_apply()


## gloom: 0 = clear sky, 1 = storm.
func set_weather(gloom: float) -> void:
	var g: float = clampf(gloom, 0.0, 1.0)
	if absf(g - _gloom) < 0.004:
		return
	_gloom = g
	_apply()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	if darkness_getter.is_valid():
		var d: float = clampf(float(darkness_getter.call()), 0.0, 1.0)
		if absf(d - _darkness) >= 0.01:
			_darkness = d
			_apply()


func _apply() -> void:
	if environment == null:
		return
	var env: Environment = environment

	var day_color := Color(0.72, 0.79, 0.88)
	var night_color := Color(0.04, 0.06, 0.11)
	var gray_day := Color(0.5, 0.53, 0.58)
	var gray_night := Color(0.03, 0.04, 0.07)
	var clear_fog: Color = day_color.lerp(night_color, _darkness)
	var storm_fog: Color = gray_day.lerp(gray_night, _darkness)

	env.fog_enabled = _level >= 1
	env.fog_light_color = clear_fog.lerp(storm_fog, _gloom)
	env.fog_density = lerpf(0.0012, 0.011, _gloom) + 0.0008 * _darkness
	env.fog_sky_affect = 0.25

	if _level >= 1:
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
	else:
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR

	env.glow_intensity = lerpf(0.8, 1.4, _darkness)
	env.glow_hdr_threshold = lerpf(1.0, 0.85, _darkness)

	# SSR is only supported by Forward+; this project currently uses Compatibility.
	var supports_ssr: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssr_enabled = _level >= 2 and supports_ssr
	if supports_ssr:
		env.ssr_max_steps = 40
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.2
