class_name WorldTerrain
extends Node3D
## Builds the seabed in square tiles around a viewpoint and frees the ones left behind.
## Near tiles are detailed and solid; far ones are coarse and only drawn.

const SURFACE := preload("res://scenes/expedition/terrain.gdshader")
## A tile keeps what it has until it is this much further out, so edges do not flicker.
const HYSTERESIS := 40.0
const COARSE_STEP := 5
const REPLAN_DISTANCE := 16.0
## Patches of other colour on the reef, so it does not read as one painted sheet.
const REEF_PATCHES: Array[Color] = [Color(0.82, 0.30, 0.07), Color(0.40, 0.10, 0.45), Color(0.78, 0.56, 0.22), Color(0.07, 0.34, 0.28)]

var data: WorldData
## Placeholder growth for the tiles, or null for bare ground.
var props: WorldProps
## Distance from the viewpoint to a tile's nearest edge, in metres.
var near_range := 180.0
var far_range := 700.0
## Growth still to add, as Vector3i(tile east, tile north, quarter); -1 is the whole tile.
var _growing: Array[Vector3i] = []
## Tile coordinate to {"node": Node3D, "near": bool}.
var built: Dictionary = {}
var _queue: Array = []
var _planned_at := Vector2(INF, INF)
var _material := ShaderMaterial.new()
var _shade := FastNoiseLite.new()
var _patch := FastNoiseLite.new()
var _reef := -1


func setup(world: WorldData) -> void:
	data = world
	_material.shader = SURFACE
	_shade.seed = 5
	_shade.frequency = 1.0 / 26.0
	_patch.seed = 9
	_patch.noise_type = FastNoiseLite.TYPE_CELLULAR
	_patch.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	_patch.frequency = 1.0 / 14.0
	_reef = data.biome_names.find("Coral reef")


## Call every physics tick. Builds at most one tile per call.
func update(view: Vector3) -> void:
	var at := Vector2(view.x, view.z)
	if at.distance_to(_planned_at) > REPLAN_DISTANCE:
		_plan(at)
	# Ground first, then its growth, one piece of work a call.
	if not _queue.is_empty():
		_build(_queue.pop_front())
	elif not _growing.is_empty():
		_grow(_growing.pop_front())


## Builds everything wanted around a viewpoint at once, for a start or a jump.
func build_all(view: Vector3) -> void:
	_plan(Vector2(view.x, view.z))
	while not _queue.is_empty():
		_build(_queue.pop_front())
	while not _growing.is_empty():
		_grow(_growing.pop_front())


func pending() -> int:
	return _queue.size() + _growing.size()


func tile_of(x: float, z: float) -> Vector2i:
	var at := data.grid(x, z)
	return Vector2i(floori(at.x / data.tile_cells), floori(at.y / data.tile_cells))


func _plan(at: Vector2) -> void:
	_planned_at = at
	var side := data.cell * data.tile_cells
	var here := tile_of(at.x, at.y)
	var reach := ceili((far_range + HYSTERESIS) / side) + 1
	var wanted: Dictionary = {}
	var orders: Array = []
	for tn in range(here.y - reach, here.y + reach + 1):
		for tx in range(here.x - reach, here.x + reach + 1):
			var key := Vector2i(tx, tn)
			var low := Vector2(data.west + tx * side, -(data.south + (tn + 1) * side))
			var away := at.distance_to(at.clamp(low, low + Vector2(side, side)))
			var has: Dictionary = built.get(key, {})
			var near := away <= near_range + (HYSTERESIS if has.get("near", false) else 0.0)
			if not near and away > far_range + (HYSTERESIS if not has.is_empty() else 0.0):
				continue
			wanted[key] = true
			if has.is_empty() or has.near != near:
				orders.append([away, key, near])
	for key: Vector2i in built.keys():
		if not wanted.has(key):
			(built[key].node as Node3D).queue_free()
			built.erase(key)
	orders.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_queue = orders


func _build(order: Array) -> void:
	var key: Vector2i = order[1]
	var near: bool = order[2]
	if built.has(key):
		(built[key].node as Node3D).queue_free()
	var side := data.cell * data.tile_cells
	var tile := Node3D.new()
	tile.name = "Tile_%d_%d_%s" % [key.x, key.y, "near" if near else "far"]
	tile.position = Vector3(data.west + key.x * side, 0, -(data.south + key.y * side))
	var mesh := MeshInstance3D.new()
	mesh.mesh = _mesh(key, 1 if near else COARSE_STEP)
	mesh.material_override = _material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(mesh)
	if near:
		# A height shape cannot have a hole, so the mouth's tile uses its own triangles.
		var side_cells := data.tile_cells
		if data.is_cut(key.x * side_cells, key.y * side_cells, side_cells):
			tile.add_child(_mesh_body(mesh.mesh))
		else:
			tile.add_child(_body(key))
	add_child(tile)
	built[key] = {"node": tile, "near": near}
	if props == null:
		return
	_growing = _growing.filter(func(job: Vector3i) -> bool: return job.x != key.x or job.y != key.y)
	# A near tile is dense enough to grow a quarter at a time.
	for part: int in range(4) if near else [-1]:
		_growing.append(Vector3i(key.x, key.y, part))


func _grow(job: Vector3i) -> void:
	var key := Vector2i(job.x, job.y)
	if not built.has(key):
		return
	var tile: Node3D = built[key].node
	var growth := props.build(key, built[key].near, job.z)
	# Props are placed in world space; the tile is not at the origin.
	growth.position = -tile.position
	tile.add_child(growth)


func _mesh(key: Vector2i, step: int) -> ArrayMesh:
	var count := data.tile_cells / step + 1
	var spacing := data.cell * step
	var first := key * data.tile_cells
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(count * count)
	normals.resize(count * count)
	colors.resize(count * count)
	for b in range(count):
		var j := first.y + b * step
		for a in range(count):
			var i := first.x + a * step
			var index := b * count + a
			vertices[index] = Vector3(a * spacing, data.sample(i, j), -b * spacing)
			# Slopes from neighbouring samples, across tile borders, so tiles join smoothly.
			normals[index] = Vector3(data.sample(i - step, j) - data.sample(i + step, j), 2.0 * spacing,
				data.sample(i, j + step) - data.sample(i, j - step)).normalized()
			colors[index] = _ground_color(i, j)
	for b in range(count - 1):
		for a in range(count - 1):
			if data.is_cut(first.x + a * step, first.y + b * step, step):
				continue
			var low := b * count + a
			var high := low + count
			indices.append_array([low, high, high + 1, low, high + 1, low + 1])
	# A skirt hangs from every edge to hide the gap where detail levels meet.
	var depth := 8.0 if step == 1 else 40.0
	var edges: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for a in range(count):
		edges[0].append(a)
		edges[1].append((count - 1) * count + a)
		edges[2].append(a * count)
		edges[3].append(a * count + count - 1)
	for edge in edges:
		var base := vertices.size()
		for index in edge:
			vertices.append(vertices[index] + Vector3.DOWN * depth)
			normals.append(normals[index])
			colors.append(colors[index])
		for a in range(count - 1):
			indices.append_array([edge[a], edge[a + 1], base + a + 1, edge[a], base + a + 1, base + a])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _mesh_body(mesh: ArrayMesh) -> StaticBody3D:
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(collider)
	return body


## The biome's floor colour, mottled by position so tiles agree along their borders.
func _ground_color(i: int, j: int) -> Color:
	var biome := data.biome_at_sample(i, j)
	var color := data.colors[biome]
	var x := data.west + i * data.cell
	var z := -(data.south + j * data.cell)
	if biome == _reef:
		var pick := (_patch.get_noise_2d(x, z) + 1.0) * 0.5
		var which := int(pick * 11.0)
		if which < REEF_PATCHES.size():
			color = Color(REEF_PATCHES[which], color.a)
	var shade := 1.0 + 0.55 * _shade.get_noise_2d(x, z)
	# Rock fades to black down the chasm, so it reads as bottomless.
	shade *= lerpf(1.0, 0.08, smoothstep(260.0, 520.0, -data.sample(i, j)))
	return Color(color.r * shade, color.g * shade, color.b * shade, color.a)


## Collision and sonar surface from the same samples. The shape has one metre cells,
## so it is scaled evenly up to the grid spacing.
func _body(key: Vector2i) -> StaticBody3D:
	var count := data.tile_cells + 1
	var first := key * data.tile_cells
	var heights := PackedFloat32Array()
	heights.resize(count * count)
	for row in range(count):
		# Shape rows run toward +z, which is south.
		var j := first.y + data.tile_cells - row
		for a in range(count):
			heights[row * count + a] = data.sample(first.x + a, j) / data.cell
	var shape := HeightMapShape3D.new()
	shape.map_width = count
	shape.map_depth = count
	shape.map_data = heights
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * data.cell
	var half := data.cell * data.tile_cells * 0.5
	collider.position = Vector3(half, 0, -half)
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(collider)
	return body
