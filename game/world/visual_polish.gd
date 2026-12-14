extends Node
## Post-processing polish by quality level: SSAO, glow, color grading and vignette.
## Applied after GraphicsSettings so it can refine the environment without replacing it.

const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.3;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float v = smoothstep(0.1, 0.62, dot(p, p) * 2.0) * strength;
	COLOR = vec4(0.0, 0.0, 0.0, v);
}
"""

var environment: Environment

var _level: int = 1
var _gloom: float = 0.0
var _layer: CanvasLayer
var _vignette_material: ShaderMaterial


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 2
	add_child(_layer)

	var shader := Shader.new()
	shader.code = VIGNETTE_SHADER
	_vignette_material = ShaderMaterial.new()
	_vignette_material.shader = shader

	var rect := ColorRect.new()
	rect.material = _vignette_material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_apply()


## level: 0 = low, 1 = medium, 2 = high.
func set_quality(level: int) -> void:
	_level = clampi(level, 0, 2)
	_apply()


## gloom: 0 = clear sky, 1 = storm.
func set_weather(gloom: float) -> void:
	var g: float = clampf(gloom, 0.0, 1.0)
	if absf(g - _gloom) < 0.002:
		return
	_gloom = g
	_apply()


func _apply() -> void:
	if _vignette_material != null:
		_layer.visible = _level >= 1
		_vignette_material.set_shader_parameter("strength", lerpf(0.3, 0.55, _gloom))

	if environment == null:
		return
	var env: Environment = environment

	env.glow_enabled = _level >= 1
	env.glow_bloom = 0.08 if _level >= 2 else 0.0

	env.ssao_enabled = _level >= 2
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.0
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.2

	env.adjustment_enabled = _level >= 1
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = lerpf(1.12, 0.78, _gloom)
	env.adjustment_brightness = lerpf(1.0, 0.9, _gloom)
