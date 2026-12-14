extends Node3D
## Road markings and street furniture, batched into MultiMeshes.

const FULL: Array[float] = [1.0, 1.0, 1.0]
const PROP_FRACTION: Array[float] = [0.4, 0.8, 1.0]

var _layers: Array[Dictionary] = []
var _level: int = 1


func set_quality(level: int) -> void:
	_level = clampi(level, 0, 2)
	for layer in _layers:
		_apply_layer(layer)


## dashes / stripes: one Transform3D per piece (origin on the road surface, local Z along the piece).
func build_markings(dashes: Array[Transform3D], stripes: Array[Transform3D]) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.88, 0.82)
	mat.roughness = 0.7

	var dash := BoxMesh.new()
	dash.size = Vector3(0.15, 0.02, 2.0)
	dash.material = mat
	_add_layer(dash, dashes, FULL)

	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.5, 0.02, 2.4)
	stripe.material = mat
	_add_layer(stripe, stripes, FULL)


func build_props(benches: Array[Transform3D], bins: Array[Transform3D]) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.24, 0.14)
	wood.roughness = 0.9
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.2, 0.15)
	metal.roughness = 0.6

	var seat := BoxMesh.new()
	seat.size = Vector3(1.6, 0.08, 0.5)
	seat.material = wood
	var seats: Array[Transform3D] = []
	var backs: Array[Transform3D] = []
	for t in benches:
		seats.append(Transform3D(t.basis, t.origin + Vector3(0.0, 0.45, 0.0)))
		backs.append(Transform3D(t.basis, t.origin + t.basis * Vector3(0.0, 0.78, 0.22)))
	_add_layer(seat, seats, PROP_FRACTION)

	var back := BoxMesh.new()
	back.size = Vector3(1.6, 0.45, 0.07)
	back.material = wood
	_add_layer(back, backs, PROP_FRACTION)

	var bin := CylinderMesh.new()
	bin.top_radius = 0.25
	bin.bottom_radius = 0.22
	bin.height = 0.9
	bin.radial_segments = 8
	bin.rings = 1
	bin.material = metal
	var bin_transforms: Array[Transform3D] = []
	for t in bins:
		bin_transforms.append(Transform3D(Basis.IDENTITY, t.origin + Vector3(0.0, 0.45, 0.0)))
	_add_layer(bin, bin_transforms, PROP_FRACTION)


func _add_layer(mesh: Mesh, transforms: Array[Transform3D], fractions: Array[float]) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	var layer := {"mm": mm, "count": transforms.size(), "fractions": fractions}
	_layers.append(layer)
	_apply_layer(layer)


func _apply_layer(layer: Dictionary) -> void:
	var mm: MultiMesh = layer["mm"]
	var fractions: Array[float] = layer["fractions"]
	var count: int = layer["count"]
	mm.visible_instance_count = int(float(count) * fractions[_level])
