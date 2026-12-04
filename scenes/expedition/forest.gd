class_name DeepForest
extends Node3D
## The forest around 2,000 m: floor, boundary walls, forked ridge, tall growth,
## suspended lure lights and the station's clearing and approach.

const KELP := preload("res://scenes/expedition/kelp.gdshader")
const FLOOR := Color(0.17, 0.19, 0.21, 0.35)
const WALL := Color(0.15, 0.17, 0.19, 0.0)
const RIDGE := Color(0.36, 0.34, 0.38, 0.0)
const RIDGE_TOP := Color(0.58, 0.55, 0.58, 0.0)
const TRUNK := Color(0.12, 0.16, 0.17, 0.0)
const POST := Color(0.55, 0.45, 0.20, 0.0)
const CHUNK := 100.0
const CELL := 5.0
const VIEW_RANGE := 190.0

static var _noise: FastNoiseLite

var _chunks: Dictionary = {}
var _fronds: Dictionary = {}
var trunk_count := 0
var frond_material: ShaderMaterial


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_ridge()
	_build_growth()
	_build_walk_posts()
	for key: Vector2i in _chunks:
		_chunks[key].commit(self, "Solid_%d_%d" % [key.x, key.y], true, VIEW_RANGE)
	_chunks.clear()
	_build_fronds()
	_build_lures()


static func floor_y(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 2000
		_noise.frequency = 0.012
	var point := Vector2(x, z)
	var flat := smoothstep(ExpeditionLayout.BASE_FLAT_RADIUS, ExpeditionLayout.BASE_FLAT_RADIUS + 40.0, point.distance_to(ExpeditionLayout.CLEARING + Vector2(0, -25)))
	flat *= smoothstep(ExpeditionLayout.FOREST_SOUTH_Z - 25.0, ExpeditionLayout.FOREST_SOUTH_Z - 80.0, z)
	return ExpeditionLayout.FOREST_Y + _noise.get_noise_2d(x, z) * 5.0 * flat


func _chunk(x: float, z: float) -> BlockoutMesh:
	var key := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
	if not _chunks.has(key):
		_chunks[key] = BlockoutMesh.new()
	return _chunks[key]


func _build_floor() -> void:
	var columns := int((ExpeditionLayout.FOREST_MAX_X - ExpeditionLayout.FOREST_MIN_X) / CELL)
	var rows := int((ExpeditionLayout.FOREST_SOUTH_Z - ExpeditionLayout.FOREST_NORTH_Z) / CELL)
	for row in range(rows):
		var z := ExpeditionLayout.FOREST_NORTH_Z + row * CELL
		for column in range(columns):
			var x := ExpeditionLayout.FOREST_MIN_X + column * CELL
			var a := Vector3(x, floor_y(x, z), z)
			var b := Vector3(x + CELL, floor_y(x + CELL, z), z)
			var c := Vector3(x + CELL, floor_y(x + CELL, z + CELL), z + CELL)
			var d := Vector3(x, floor_y(x, z + CELL), z + CELL)
			_chunk(x + 1, z + 1).quad(a, b, c, d, FLOOR, Vector3.UP)


func _build_walls() -> void:
	var low := ExpeditionLayout.FOREST_Y - 10.0
	var top := ExpeditionLayout.FOREST_Y + 90.0
	var west := ExpeditionLayout.FOREST_MIN_X
	var east := ExpeditionLayout.FOREST_MAX_X
	var south := ExpeditionLayout.FOREST_SOUTH_Z
	var north := ExpeditionLayout.FOREST_NORTH_Z
	# South face, with the opening where the passage arrives.
	var section: Array = ExpeditionLayout.CAVE[ExpeditionLayout.CAVE.size() - 1]
	var door: Vector3 = section[0]
	var half := 31.0
	var lintel := door.y + 30.0
	var builder := _chunk(door.x, south - 1)
	for span: Vector2 in [Vector2(west, door.x - half), Vector2(door.x + half, east)]:
		builder.quad(Vector3(span.x, top, south), Vector3(span.y, top, south), Vector3(span.y, low, south), Vector3(span.x, low, south), WALL, Vector3(0, 0, -1))
	builder.quad(Vector3(door.x - half, top, south), Vector3(door.x + half, top, south), Vector3(door.x + half, lintel, south), Vector3(door.x - half, lintel, south), WALL, Vector3(0, 0, -1))
	var x := west
	var number := 0
	while x < east:
		_chunk(x, north + 1).rock(Vector3(x, ExpeditionLayout.FOREST_Y + 8, north), Vector3(26, 34 + 14 * (number % 3), 14), WALL, 700 + number, 0.2)
		x += 34.0
		number += 1
	var z := north
	while z < south - 10.0:
		for edge: float in [west, east]:
			_chunk(edge + (1 if edge == west else -1), z).rock(Vector3(edge, ExpeditionLayout.FOREST_Y + 8, z), Vector3(14, 30 + 12 * (number % 3), 26), WALL, 800 + number, 0.2)
			number += 1
		z += 34.0


## A Y of tall rock: the stem points north, the two prongs part around open ground.
func _build_ridge() -> void:
	var limbs: Array[Array] = [
		[ExpeditionLayout.RIDGE_STEM, ExpeditionLayout.RIDGE_FORK],
		[ExpeditionLayout.RIDGE_FORK, ExpeditionLayout.RIDGE_WEST_TIP],
		[ExpeditionLayout.RIDGE_FORK, ExpeditionLayout.RIDGE_EAST_TIP],
	]
	var number := 0
	for limb: Array in limbs:
		var from: Vector2 = limb[0]
		var to: Vector2 = limb[1]
		var steps := ceili(from.distance_to(to) / 8.0)
		for step in range(steps + 1):
			var at := from.lerp(to, float(step) / steps)
			var height := 17.0 + 5.0 * sin(number * 1.9)
			if step == steps:
				height += 9.0
			var base := ExpeditionLayout.FOREST_Y
			var builder := _chunk(at.x, at.y)
			builder.rock(Vector3(at.x, base + height * 0.35, at.y), Vector3(6, height * 0.7, 6), RIDGE, 1200 + number, 0.2, number * 0.9)
			builder.column(Vector3(at.x, base + height * 0.8, at.y), Vector3(at.x + sin(number), base + height + 6.0, at.y), 2.4, 0.3, RIDGE_TOP, 5)
			number += 1


## Open ground the growth must leave alone.
static func is_kept_clear(point: Vector2, margin: float) -> bool:
	var clearing := ExpeditionLayout.CLEARING
	var airlock := Vector2(ExpeditionLayout.AIRLOCK.x, ExpeditionLayout.AIRLOCK.z)
	if point.distance_to(clearing) < ExpeditionLayout.CLEARING_RADIUS + margin:
		return true
	# The walk to the airlock, and the station's footprint behind it.
	if absf(point.x - airlock.x) < 3.5 + margin and point.y < clearing.y and point.y > airlock.y - 1.0:
		return true
	if absf(point.x - airlock.x) < 17.0 + margin and point.y <= airlock.y + 1.0 and point.y > airlock.y - 36.0 - margin:
		return true
	# Two gaps through the thick ring: south-west from the ridge, and due east.
	for direction: Vector2 in [Vector2(-1, 1).normalized(), Vector2(1, 0)]:
		var end := clearing + direction * 100.0
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, clearing, end)) < 9.0 + margin:
			return true
	# Room outside the passage.
	return point.distance_to(Vector2(-180, ExpeditionLayout.FOREST_SOUTH_Z)) < 50.0 + margin


static func _near_ridge(point: Vector2, margin: float) -> bool:
	for limb: Array in [[ExpeditionLayout.RIDGE_STEM, ExpeditionLayout.RIDGE_FORK],
			[ExpeditionLayout.RIDGE_FORK, ExpeditionLayout.RIDGE_WEST_TIP],
			[ExpeditionLayout.RIDGE_FORK, ExpeditionLayout.RIDGE_EAST_TIP]]:
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, limb[0], limb[1])) < margin:
			return true
	return false


func _build_growth() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 90
	# Sparse stand across the whole floor, with dark gaps. Spacing leaves room for the larger sub.
	var gaps: Array[Vector2] = [Vector2(-330, -2700), Vector2(20, -2680), Vector2(-390, -3000), Vector2(-150, -3060)]
	var z := ExpeditionLayout.FOREST_NORTH_Z + 30.0
	while z < ExpeditionLayout.FOREST_SOUTH_Z - 15.0:
		var x := ExpeditionLayout.FOREST_MIN_X + 30.0
		while x < ExpeditionLayout.FOREST_MAX_X - 20.0:
			var at := Vector2(x + random.randf_range(-6, 6), z + random.randf_range(-6, 6))
			x += 22.0
			if is_kept_clear(at, 2.0) or _near_ridge(at, 16.0) or gaps.any(func(gap: Vector2) -> bool: return at.distance_to(gap) < 48.0):
				continue
			if random.randf() < 0.18:
				continue
			_trunk(at, random.randf_range(13.0, 40.0), random.randf_range(0.5, 1.3), random)
		z += 22.0
	# A thick ring that screens the station until it is close.
	var centre := ExpeditionLayout.CLEARING + Vector2(0, -22)
	for index in range(1400):
		var at := centre + Vector2.from_angle(random.randf() * TAU) * random.randf_range(24.0, 66.0)
		if is_kept_clear(at, 1.5) or _near_ridge(at, 12.0):
			continue
		_trunk(at, random.randf_range(9.0, 34.0), random.randf_range(0.3, 0.8), random)
		if trunk_count > 1100:
			break


func _trunk(at: Vector2, height: float, radius: float, random: RandomNumberGenerator) -> void:
	var base := Vector3(at.x, floor_y(at.x, at.y) - 0.5, at.y)
	var middle := base + Vector3(random.randf_range(-1.6, 1.6), height * 0.55, random.randf_range(-1.6, 1.6))
	var top := middle + Vector3(random.randf_range(-2.2, 2.2), height * 0.45, random.randf_range(-2.2, 2.2))
	var builder := _chunk(at.x, at.y)
	builder.column(base, middle, radius, radius * 0.7, TRUNK, 5)
	builder.column(middle, top, radius * 0.7, radius * 0.15, TRUNK, 5)
	trunk_count += 1
	# Hanging fronds are drawn only.
	for frond in range(2):
		var from := middle.lerp(top, random.randf_range(0.2, 0.95))
		var length := random.randf_range(3.0, 8.0)
		var basis := Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, random.randf_range(2.3, 2.9))
		basis = basis.scaled_local(Vector3(1.4, length, 1.4))
		var key := Vector2i(floori(at.x / 80.0), floori(at.y / 80.0))
		if not _fronds.has(key):
			_fronds[key] = []
		_fronds[key].append(Transform3D(basis, from))


func _build_walk_posts() -> void:
	var airlock := ExpeditionLayout.AIRLOCK
	var edge_z := ExpeditionLayout.CLEARING.y - ExpeditionLayout.CLEARING_RADIUS
	var z := edge_z
	while z > airlock.z + 1.0:
		for side: float in [-2.2, 2.2]:
			var base := Vector3(airlock.x + side, ExpeditionLayout.FOREST_Y, z)
			_chunk(base.x, base.z).column(base, base + Vector3(0, 1.1, 0), 0.09, 0.07, POST, 5)
		z -= 4.0


func _build_fronds() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in range(5):
		var low := segment / 5.0
		var high := (segment + 1) / 5.0
		var low_width := 0.5 * (1.0 - low) + 0.05
		var high_width := 0.5 * (1.0 - high) + 0.05
		var a := Vector3(-low_width, low, 0)
		var b := Vector3(-high_width, high, 0)
		var c := Vector3(high_width, high, 0)
		var d := Vector3(low_width, low, 0)
		for point: Vector3 in [a, b, c, a, c, d]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(point)
	frond_material = ShaderMaterial.new()
	frond_material.shader = KELP
	frond_material.set_shader_parameter(&"base_color", Color(0.08, 0.13, 0.15))
	frond_material.set_shader_parameter(&"tip_color", Color(0.20, 0.24, 0.30))
	tool.set_material(frond_material)
	var mesh := tool.commit()
	for key: Vector2i in _fronds:
		_scatter("Fronds_%d_%d" % [key.x, key.y], mesh, _fronds[key], 150.0)
	_fronds.clear()


func _scatter(label: String, mesh: Mesh, transforms: Array, view_range: float) -> void:
	var origin: Vector3 = transforms[0].origin
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		var placed: Transform3D = transforms[index]
		placed.origin -= origin
		multimesh.set_instance_transform(index, placed)
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multimesh
	instance.position = origin
	instance.visibility_range_end = view_range
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Points of light hung at many heights, and a few that actually light what is near them.
func _build_lures() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 31
	var colors: Array[Color] = [Color(0.25, 0.9, 0.72), Color(0.3, 0.55, 1.0), Color(1.0, 0.72, 0.3)]
	for tint in range(colors.size()):
		var cells: Dictionary = {}
		for index in range(230 if tint < 2 else 70):
			var at := Vector2(random.randf_range(ExpeditionLayout.FOREST_MIN_X + 25, ExpeditionLayout.FOREST_MAX_X - 25),
				random.randf_range(ExpeditionLayout.FOREST_NORTH_Z + 25, ExpeditionLayout.FOREST_SOUTH_Z - 20))
			if at.distance_to(ExpeditionLayout.CLEARING) < ExpeditionLayout.CLEARING_RADIUS:
				continue
			var point := Vector3(at.x, ExpeditionLayout.FOREST_Y + random.randf_range(3.0, 34.0), at.y)
			var key := Vector2i(floori(at.x / 120.0), floori(at.y / 120.0))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D(Basis.from_scale(Vector3.ONE * random.randf_range(0.6, 1.7)), point))
			if index % 19 == 0:
				var light := OmniLight3D.new()
				light.position = point
				light.light_color = colors[tint]
				light.light_energy = 0.9
				light.omni_range = 11.0
				light.light_cull_mask = 1
				light.distance_fade_enabled = true
				light.distance_fade_begin = 90.0
				light.distance_fade_length = 30.0
				add_child(light)
		var globe := SphereMesh.new()
		globe.radius = 0.3
		globe.height = 0.6
		globe.radial_segments = 8
		globe.rings = 4
		globe.material = BlockoutMesh.glow_material(colors[tint], 0.95)
		for key: Vector2i in cells:
			_scatter("Lures_%d_%d_%d" % [tint, key.x, key.y], globe, cells[key], 170.0)
