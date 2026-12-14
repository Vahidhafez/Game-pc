extends RefCounted
## Graphics quality presets (Low / Medium / High).

const ORDER: Array[String] = ["Low", "Medium", "High"]
const PRESETS := {
	"Low": {"scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "shadow_atlas": 2048, "shadow_distance": 60.0, "glow": false},
	"Medium": {"scale": 1.0, "msaa": Viewport.MSAA_DISABLED, "shadow_atlas": 4096, "shadow_distance": 120.0, "glow": true},
	"High": {"scale": 1.0, "msaa": Viewport.MSAA_2X, "shadow_atlas": 4096, "shadow_distance": 200.0, "glow": true},
}

static func apply(preset_name: String, viewport: Viewport, sun: DirectionalLight3D, env: Environment) -> void:
	if not PRESETS.has(preset_name):
		push_warning("Unknown graphics preset: %s" % preset_name)
		return
	var p: Dictionary = PRESETS[preset_name]
	viewport.scaling_3d_scale = float(p["scale"])
	viewport.msaa_3d = int(p["msaa"]) as Viewport.MSAA
	RenderingServer.directional_shadow_atlas_set_size(int(p["shadow_atlas"]), true)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = float(p["shadow_distance"])
	env.glow_enabled = bool(p["glow"])
