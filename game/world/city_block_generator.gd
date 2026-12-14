extends Node3D
## Builds a procedural grid of city blocks: streets, sidewalks, buildings and lamps.
const CityMaterials := preload("res://world/city_materials.gd")
const WALL_COLORS: Array[Color] = [
	Color(0.42, 0.40, 0.38), Color(0.55, 0.50, 0.44), Color(0.35, 0.38, 0.42),
	Color(0.48, 0.44, 0.40), Color(0.30, 0.31, 0.34), Color(0.60, 0.56, 0.50),
]
@export var grid_size: int = 3
@export var block_size: float = 40.0
@export var street_width: float = 12.0
@export var city_seed: int = 7
var facade_material: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _pitch: float = 0.0
var _origin: float = 0.0
var _roof_material: StandardMaterial3D
var _building_bounds: Array[Rect2] = []

func build() -> void:
	_rng.seed = city_seed
	_building_bounds.clear()
	_pitch = block_size + street_width
	_origin = -grid_size * _pitch / 2.0
	facade_material = CityMaterials.make_facade_material()
	_roof_material = CityMaterials.make_flat(Color(0.12, 0.12, 0.13))
	_build_streets()
	_build_blocks()

func get_spawn_position() -> Vector3:
	return Vector3(_origin + _pitch, 1.0, _origin + _pitch)

func _block_center(i: int, j: int) -> Vector3:
	return Vector3(_origin + (i + 0.5) * _pitch, 0.0, _origin + (j + 0.5) * _pitch)

func _build_streets() -> void:
	var asphalt := CityMaterials.make_flat(Color(0.07, 0.07, 0.08))
	var road_mat := CityMaterials.make_road_material(block_size, street_width)
	for i in range(grid_size + 1):
		for j in range(grid_size + 1):
			var inst := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(street_width, street_width)
			inst.mesh = plane
			inst.material_override = asphalt
			inst.position = Vector3(_origin + i * _pitch, 0.03, _origin + j * _pitch)
			add_child(inst)
	for j in range(grid_size + 1):
		for i in range(grid_size):
			_add_road_segment(Vector3(_origin + (i + 0.5) * _pitch, 0.03, _origin + j * _pitch), true, road_mat)
	for i in range(grid_size + 1):
		for j in range(grid_size):
			_add_road_segment(Vector3(_origin + i * _pitch, 0.03, _origin + (j + 0.5) * _pitch), false, road_mat)

func _add_road_segment(pos: Vector3, along_x: bool, mat: Material) -> void:
	var inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(street_width, block_size)
	inst.mesh = plane
	inst.material_override = mat
	inst.position = pos
	if along_x:
		inst.rotation_degrees.y = 90.0
	add_child(inst)

func _build_blocks() -> void:
	var sidewalk_mat := CityMaterials.make_flat(Color(0.42, 0.42, 0.44), 0.95)
	var max_dist: float = maxf(1.0, float(grid_size) * 0.5)
	var mid: float = (grid_size - 1) / 2.0
	for i in range(grid_size):
		for j in range(grid_size):
			var c := _block_center(i, j)
			var walk := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(block_size, block_size)
			walk.mesh = plane
			walk.material_override = sidewalk_mat
			walk.position = Vector3(c.x, 0.05, c.z)
			add_child(walk)
			var dist: float = Vector2(i - mid, j - mid).length() / max_dist
			var downtown: float = clampf(1.0 - dist, 0.0, 1.0)
			var lot := block_size / 2.0
			for lx in [-1.0, 1.0]:
				for lz in [-1.0, 1.0]:
					var lot_center := Vector3(c.x + lx * lot / 2.0, 0.0, c.z + lz * lot / 2.0)
					_add_building(lot_center, downtown)

func _add_building(lot_center: Vector3, downtown: float) -> void:
	var w: float = _rng.randf_range(12.0, 16.0)
	var d: float = _rng.randf_range(12.0, 16.0)
	var raw_h: float = _rng.randf_range(10.0, 26.0) + downtown * _rng.randf_range(0.0, 50.0)
	var h: float = maxf(6.4, snappedf(raw_h, 3.2))
	_building_bounds.append(Rect2(Vector2(lot_center.x - w * 0.5, lot_center.z - d * 0.5), Vector2(w, d)))
	var body := StaticBody3D.new()
	body.position = Vector3(lot_center.x, h / 2.0, lot_center.z)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	col.shape = shape
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, h, d)
	mesh_inst.mesh = box
	mesh_inst.material_override = facade_material
	mesh_inst.set_instance_shader_parameter("wall_color", WALL_COLORS[_rng.randi() % WALL_COLORS.size()])
	mesh_inst.set_instance_shader_parameter("seed", _rng.randf_range(0.0, 100.0))
	body.add_child(mesh_inst)
	var roof := MeshInstance3D.new()
	var roof_box := BoxMesh.new()
	roof_box.size = Vector3(w * 0.4, 1.5, d * 0.4)
	roof.mesh = roof_box
	roof.material_override = _roof_material
	roof.position = Vector3(0.0, h / 2.0 + 0.75, 0.0)
	body.add_child(roof)
	add_child(body)


## Returns lamp base positions along both sides of each street segment.
func get_lamp_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	var side_offset: float = street_width * 0.5 + 1.5
	for j in range(grid_size + 1):
		var road_z: float = _origin + j * _pitch
		for i in range(grid_size):
			var start_x: float = _origin + i * _pitch
			for distance_along in [7.5, 26.0]:
				var lamp_x: float = start_x + distance_along
				for side in [-1.0, 1.0]:
					_append_lamp_if_clear(result, Vector3(lamp_x, 0.05, road_z + side * side_offset))
	for i in range(grid_size + 1):
		var road_x: float = _origin + i * _pitch
		for j in range(grid_size):
			var start_z: float = _origin + j * _pitch
			for distance_along in [7.5, 26.0]:
				var lamp_z: float = start_z + distance_along
				for side in [-1.0, 1.0]:
					_append_lamp_if_clear(result, Vector3(road_x + side * side_offset, 0.05, lamp_z))
	return result


func _append_lamp_if_clear(result: Array[Vector3], position: Vector3) -> void:
	var point := Vector2(position.x, position.z)
	for bounds in _building_bounds:
		if bounds.has_point(point):
			return
	for existing in result:
		if existing.distance_squared_to(position) < 0.25:
			return
	result.append(position)

## Returns street-tree base positions on sidewalks, clear of lamps and junctions.
func get_tree_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	var lamp_positions: Array[Vector3] = get_lamp_positions()
	var side_offset: float = street_width * 0.5 + 1.5
	var samples: Array[float] = [16.5, 34.5]
	for j in range(grid_size + 1):
		var road_z: float = _origin + j * _pitch
		for i in range(grid_size):
			var start_x: float = _origin + i * _pitch
			for distance_along in samples:
				for side in [-1.0, 1.0]:
					_append_tree_if_clear(result, Vector3(start_x + distance_along, 0.05, road_z + side * side_offset), lamp_positions)
	for i in range(grid_size + 1):
		var road_x: float = _origin + i * _pitch
		for j in range(grid_size):
			var start_z: float = _origin + j * _pitch
			for distance_along in samples:
				for side in [-1.0, 1.0]:
					_append_tree_if_clear(result, Vector3(road_x + side * side_offset, 0.05, start_z + distance_along), lamp_positions)
	return result


func _append_tree_if_clear(result: Array[Vector3], position: Vector3, lamp_positions: Array[Vector3]) -> void:
	var point := Vector2(position.x, position.z)
	for bounds in _building_bounds:
		if bounds.has_point(point):
			return
	for lamp in lamp_positions:
		if lamp.distance_squared_to(position) < 16.0:
			return
	for ix in range(grid_size + 1):
		for iz in range(grid_size + 1):
			var junction := Vector2(_origin + ix * _pitch, _origin + iz * _pitch)
			if point.distance_squared_to(junction) < 64.0:
				return
	for existing in result:
		if existing.distance_squared_to(position) < 1.0:
			return
	result.append(position)
