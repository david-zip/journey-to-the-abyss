class_name WorldProps
extends RefCounted
## Placeholder plants and rocks, scattered per terrain tile from the biome under
## each spot. The same tile always grows the same things. Rocks are solid and
## return sonar; soft growth does neither.

const GROWTH := preload("res://scenes/world/growth.gdshader")
## Candidate spacing for a near tile and for the tall shapes of a far one.
const NEAR_GRID := 5.0
const FAR_GRID := 15.0
## Draw blocks within a tile, so small growth can be skipped when distant.
const CHUNK := 50.0
## Where the stone needles stand, east and north.
const NEEDLES := Vector2(1420, -1040)

var data: WorldData
var soft := ShaderMaterial.new()
## Circles kept clear of solid things: Vector3(x, z, radius).
var clearings: Array[Vector3] = []
## Patches of larger and smaller things, so no stretch of seabed is all one size.
var _stands := FastNoiseLite.new()
var _meshes: Dictionary = {}
var _ranges: Dictionary = {}
var _shapes: Dictionary = {}
var _kinds: Array = []
var _numbers: Dictionary = {}
# The build in progress.
var _random := RandomNumberGenerator.new()
var _near := true
var _step := NEAR_GRID
var _spot := Vector3.ZERO
var _placed: Dictionary = {}
var _solid: Array = []


func _init(world: WorldData) -> void:
	data = world
	_stands.seed = 11
	_stands.frequency = 0.016
	soft.shader = GROWTH
	soft.set_shader_parameter(&"clip_to_sub", true)
	_build_meshes()
	_kinds = _meshes.keys()
	for number in range(_kinds.size()):
		_numbers[_kinds[number]] = number


## Everything growing on one tile. `near` gives the full set with collision;
## otherwise only the tall shapes that read from a distance. `part` builds one quarter
## of the tile (0 to 3), so the work can be spread over several ticks; -1 builds it all.
func build(key: Vector2i, near: bool, part := -1) -> Node3D:
	var root := Node3D.new()
	root.name = "Props%d" % part
	var side := data.cell * data.tile_cells
	var origin := Vector3(data.west + key.x * side, 0, -(data.south + key.y * side))
	_near = near
	_step = NEAR_GRID if near else FAR_GRID
	_placed = {}
	_solid = []
	var count := int(side / _step)
	var half := count / 2
	for quarter: int in range(4) if part < 0 else range(part, part + 1):
		_random.seed = hash(Vector3i(key.x, key.y, quarter)) + (0 if near else 7)
		var east: int = quarter % 2
		var north: int = quarter / 2
		for row in range(north * half, count if north == 1 else half):
			for column in range(east * half, count if east == 1 else half):
				_grow(origin.x + (column + _random.randf()) * _step, origin.z - (row + _random.randf()) * _step)
	for id: Vector3i in _placed:
		var kind: String = _kinds[id.x]
		var items: Array = _placed[id]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = _meshes[kind]
		multimesh.instance_count = items.size()
		var centre := Vector3((id.y + 0.5) * CHUNK, items[0][0].origin.y, -(id.z + 0.5) * CHUNK)
		for index in range(items.size()):
			var transform: Transform3D = items[index][0]
			transform.origin -= centre
			multimesh.set_instance_transform(index, transform)
			multimesh.set_instance_color(index, items[index][1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		instance.position = centre
		instance.visibility_range_end = _ranges[kind]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.extra_cull_margin = 2.0
		root.add_child(instance)
	if not _solid.is_empty():
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		for item: Array in _solid:
			var collider := CollisionShape3D.new()
			collider.shape = _shapes[item[0]]
			collider.transform = item[1]
			body.add_child(collider)
		root.add_child(body)
	return root


## Expected copies of a thing at this candidate, given its usual spacing.
func _every(spacing: float) -> int:
	var expected := _step * _step / (spacing * spacing)
	return int(expected) + (1 if _random.randf() < expected - int(expected) else 0)


func _pick(colors: Array) -> Color:
	return (colors[_random.randi() % colors.size()] as Color) * _random.randf_range(0.85, 1.15)


func _add(kind: String, scale: Vector3, color: Color, sink := 0.1) -> void:
	var base := _spot + Vector3(_random.randf_range(-0.5, 0.5), 0, _random.randf_range(-0.5, 0.5)) * _step
	base.y = data.floor_y(base.x, base.z) - sink
	var is_solid := _shapes.has(kind)
	if is_solid:
		for clear in clearings:
			if absf(base.x - clear.x) < clear.z and Vector2(base.x - clear.x, base.z - clear.y).length() < clear.z:
				return
	if kind == "kelp" or kind == "giant":
		for entry: Array in data.outposts:
			if Vector2(base.x - entry[1], base.z + entry[2]).length_squared() < 1225.0:
				return
	var basis := Basis(Vector3.UP, _random.randf() * TAU)
	scale = _vary(kind, scale, base)
	var id := Vector3i(_numbers[kind], floori(base.x / CHUNK), floori(-base.z / CHUNK))
	if not _placed.has(id):
		_placed[id] = []
	_placed[id].append([Transform3D(basis.scaled_local(scale), base), color.srgb_to_linear()])
	if is_solid and _near:
		_solid.append([kind, Transform3D(basis.scaled_local(Vector3.ONE * scale.x), base)])


## Most things are modest, a few are far bigger, and whole patches run large or small.
## What stretches up to the surface keeps its height.
func _vary(kind: String, scale: Vector3, base: Vector3) -> Vector3:
	if kind == "giant" or kind == "giant_far":
		return scale
	var stature := exp(_stands.get_noise_2d(base.x, base.z) * 0.9) * (0.55 + 1.2 * pow(_random.randf(), 2.5))
	var room := -base.y - 2.0
	if kind == "kelp":
		return Vector3(scale.x, clampf(scale.y * stature, 2.0, maxf(room - 3.0, 2.0)), scale.z)
	# Scaled evenly, so solid things still match what they collide with.
	if kind == "spire" or kind == "chimney" or kind == "mushroom":
		stature = minf(stature, maxf(room, 1.0) / scale.y)
	return scale * stature


## A needle's height: a share of the water above, from stubs to near the surface.
func _needle(depth: float) -> float:
	return maxf(depth - 2.0, 2.0) * lerpf(0.1, 0.95, pow(_random.randf(), 1.7))


func _grow(x: float, z: float) -> void:
	var at := data.grid(x, z)
	var biome: String = data.biome_names[data.biome_at_sample(roundi(at.x), roundi(at.y))]
	var depth := -data.floor_y(x, z)
	_spot = Vector3(x, -depth, z)
	var random := _random
	var near := _near

	if not near:
		# Only what is big enough to matter from far off.
		match biome:
			"Giant kelp to the surface":
				for n in range(_every(10.0)):
					_add("giant_far", Vector3(1.6, depth - 1.0, 1.6), _pick([Color(0.35, 0.42, 0.1), Color(0.45, 0.4, 0.08)]))
			"Kelp forest":
				for n in range(_every(8.0)):
					_add("giant_far", Vector3(1.2, clampf(random.randf_range(8.0, 17.0), 3.0, depth - 5.0), 1.2), Color(0.45, 0.42, 0.1))
			"Giant mushroom grove":
				for n in range(_every(17.0)):
					var tall := random.randf_range(6.0, 18.0)
					_add("mushroom", Vector3.ONE * minf(tall, depth - 4.0), _pick([Color(0.75, 0.45, 0.85), Color(0.35, 0.65, 0.85), Color(0.9, 0.55, 0.45)]), 0.3)
			"Bare ridges and canyons":
				if Vector2(x, -z).distance_to(NEEDLES) < 380.0:
					for n in range(_every(20.0)):
						var tall := _needle(depth)
						_add("spire", Vector3.ONE * tall, Color(0.5, 0.45, 0.42), 0.5)
		return

	match biome:
		"Coral reef":
			var hues := [Color(1.0, 0.45, 0.42), Color(1.0, 0.62, 0.2), Color(0.72, 0.35, 0.9), Color(0.98, 0.85, 0.3), Color(0.25, 0.8, 0.7), Color(0.95, 0.4, 0.7)]
			for n in range(_every(4.5)):
				_add("branch", Vector3.ONE * random.randf_range(0.7, 2.2), _pick(hues))
			for n in range(_every(6.0)):
				_add("dome", Vector3.ONE * random.randf_range(0.5, 1.8), _pick(hues))
			for n in range(_every(8.0)):
				_add("fan", Vector3.ONE * random.randf_range(0.8, 2.0), _pick(hues))
			for n in range(_every(17.0)):
				_add("boulder", Vector3.ONE * random.randf_range(1.0, 2.8), Color(0.6, 0.5, 0.45), 0.4)
		"Seagrass meadow":
			for n in range(_every(2.6)):
				_add("grass", Vector3.ONE * random.randf_range(0.7, 1.5), _pick([Color(0.4, 0.72, 0.2), Color(0.55, 0.7, 0.22)]))
		"White sand flats":
			for n in range(_every(22.0)):
				_add("pebbles", Vector3.ONE * random.randf_range(0.6, 1.6), Color(0.75, 0.68, 0.52))
			for n in range(_every(35.0)):
				_add("grass", Vector3.ONE * random.randf_range(0.4, 0.8), Color(0.5, 0.65, 0.25))
		"Rock channels":
			for n in range(_every(10.0)):
				_add("boulder", Vector3.ONE * random.randf_range(0.8, 3.0), _pick([Color(0.62, 0.5, 0.4), Color(0.5, 0.42, 0.36)]), 0.5)
			for n in range(_every(9.0)):
				_add("grass", Vector3.ONE * random.randf_range(0.6, 1.0), Color(0.5, 0.55, 0.2))
		"Kelp forest":
			var greens := [Color(0.55, 0.5, 0.1), Color(0.4, 0.46, 0.12), Color(0.3, 0.42, 0.14)]
			# Canopy.
			for n in range(_every(3.6)):
				var tall := clampf(random.randf_range(10.0, 26.0), 3.0, depth - 3.0)
				_add("kelp", Vector3(random.randf_range(0.9, 1.5), tall, random.randf_range(0.9, 1.5)), _pick(greens))
			# Younger stems filling the middle.
			for n in range(_every(3.8)):
				var tall := clampf(random.randf_range(3.0, 9.0), 2.0, depth - 3.0)
				_add("kelp", Vector3(0.9, tall, 0.9), _pick(greens))
			# Undergrowth.
			for n in range(_every(2.8)):
				_add("grass", Vector3.ONE * random.randf_range(1.0, 2.8), _pick([Color(0.42, 0.45, 0.12), Color(0.24, 0.36, 0.1)]))
			for n in range(_every(9.0)):
				_add("fan", Vector3.ONE * random.randf_range(1.0, 2.4), _pick([Color(0.5, 0.3, 0.1), Color(0.35, 0.45, 0.2)]))
		"Giant kelp to the surface":
			for n in range(_every(5.0)):
				_add("giant", Vector3(1.4, depth - 1.0, 1.4), _pick([Color(0.35, 0.42, 0.1), Color(0.45, 0.4, 0.08), Color(0.28, 0.4, 0.14)]))
			for n in range(_every(5.0)):
				_add("grass", Vector3.ONE * random.randf_range(1.0, 2.2), Color(0.3, 0.38, 0.1))
		"Boulder field and arches":
			for n in range(_every(9.0)):
				_add("boulder", Vector3.ONE * random.randf_range(1.0, 4.5), _pick([Color(0.55, 0.5, 0.45), Color(0.45, 0.43, 0.4)]), 0.8)
		"Sponge gardens and sea fans":
			var hues := [Color(0.95, 0.65, 0.2), Color(0.85, 0.35, 0.2), Color(0.9, 0.8, 0.4), Color(0.7, 0.3, 0.55)]
			for n in range(_every(6.0)):
				_add("sponge", Vector3.ONE * random.randf_range(0.7, 2.4), _pick(hues))
			for n in range(_every(7.0)):
				_add("fan", Vector3.ONE * random.randf_range(1.2, 3.0), _pick(hues))
		"Pink algae nodule beds":
			for n in range(_every(3.5)):
				_add("pebbles", Vector3.ONE * random.randf_range(0.5, 1.3), _pick([Color(0.9, 0.45, 0.65), Color(0.75, 0.4, 0.6)]))
		"Sinkholes":
			for n in range(_every(13.0)):
				_add("boulder", Vector3.ONE * random.randf_range(0.8, 3.0), Color(0.4, 0.45, 0.55), 0.6)
		"Silt plains":
			for n in range(_every(14.0)):
				_add("stalk", Vector3.ONE * random.randf_range(0.7, 1.8), Color(0.75, 0.72, 0.62))
		"Bare ridges and canyons":
			if Vector2(x, -z).distance_to(NEEDLES) < 380.0:
				for n in range(_every(13.0)):
					var tall := _needle(depth)
					_add("spire", Vector3.ONE * tall, Color(0.5, 0.45, 0.42), 0.5)
			else:
				for n in range(_every(15.0)):
					_add("spire", Vector3.ONE * random.randf_range(2.0, 8.0), Color(0.45, 0.38, 0.34), 0.5)
				for n in range(_every(10.0)):
					_add("boulder", Vector3.ONE * random.randf_range(0.6, 2.0), Color(0.45, 0.38, 0.34), 0.4)
		"Vents and cold seeps":
			for n in range(_every(11.0)):
				_add("chimney", Vector3.ONE * random.randf_range(1.5, 6.0), _pick([Color(0.6, 0.35, 0.2), Color(0.4, 0.3, 0.26)]), 0.2)
			for n in range(_every(5.0)):
				_add("stalk", Vector3.ONE * random.randf_range(0.5, 1.0), Color(0.9, 0.35, 0.25))
		"Mixed sand and rock":
			for n in range(_every(16.0)):
				_add("boulder", Vector3.ONE * random.randf_range(0.5, 2.2), Color(0.55, 0.52, 0.42), 0.4)
			for n in range(_every(9.0)):
				_add("grass", Vector3.ONE * random.randf_range(0.5, 1.0), Color(0.5, 0.56, 0.26))
			for n in range(_every(12.0)):
				_add("pebbles", Vector3.ONE * random.randf_range(0.6, 1.4), Color(0.62, 0.58, 0.46))
		"Giant mushroom grove":
			var hues := [Color(0.75, 0.45, 0.85), Color(0.35, 0.65, 0.85), Color(0.9, 0.55, 0.45)]
			for n in range(_every(13.0)):
				_add("mushroom", Vector3.ONE * minf(random.randf_range(4.0, 18.0), depth - 4.0), _pick(hues), 0.3)
			for n in range(_every(5.0)):
				_add("mushroom", Vector3.ONE * random.randf_range(0.5, 2.0), _pick(hues))
		"Bare rock":
			# Only the shelf under the overhang is strewn; the chasm walls stay bare.
			if absf(x + 170.0) < 330.0 and depth > 215.0 and depth < 245.0:
				for n in range(_every(9.0)):
					_add("boulder", Vector3.ONE * random.randf_range(0.8, 4.0), Color(0.5, 0.5, 0.52), 0.6)


# --- Shapes ---
# Soft shapes are built here vertex by vertex. Solid ones reuse BlockoutMesh.

func _build_meshes() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 21
	_add_soft("branch", _branch(random), 130.0)
	_add_soft("fan", _fan(), 130.0)
	_add_soft("grass", _blades(random, 9, 0.9, 0.09, 0.35), 80.0)
	_add_soft("kelp", _kelp(random, 16, 0.55), 170.0)
	_add_soft("giant", _kelp(random, 24, 0.7), 190.0)
	_add_soft("giant_far", _kelp(random, 5, 1.1), 0.0)
	_add_soft("stalk", _blades(random, 4, 1.1, 0.05, 0.15), 80.0)

	var dome := BlockoutMesh.new()
	dome.rock(Vector3(0, 0.3, 0), Vector3(0.7, 0.5, 0.7), Color(1, 1, 1, 0), 3, 0.18)
	_add_solid("dome", dome, 130.0)
	var pebbles := BlockoutMesh.new()
	for index in range(6):
		var out := Vector2.from_angle(index * 2.4) * (0.2 + 0.16 * index)
		pebbles.rock(Vector3(out.x, 0.12, out.y), Vector3(0.22, 0.16, 0.2), Color(1, 1, 1, 0), index, 0.3)
	_add_solid("pebbles", pebbles, 90.0)
	var sponge := BlockoutMesh.new()
	for tube: Array in [[Vector3.ZERO, Vector3(0.05, 1.1, 0), 0.22], [Vector3(0.35, 0, 0.1), Vector3(0.5, 0.75, 0.2), 0.17], [Vector3(-0.3, 0, -0.15), Vector3(-0.45, 0.6, -0.2), 0.15]]:
		sponge.column(tube[0], tube[1], tube[2] * 0.7, tube[2], Color(1, 1, 1, 0), 7)
	_add_solid("sponge", sponge, 130.0)

	var boulder := BlockoutMesh.new()
	boulder.rock(Vector3(0, 0.45, 0), Vector3(1.0, 0.75, 0.9), Color(1, 1, 1, 0), 11, 0.3)
	_add_solid("boulder", boulder, 260.0)
	var ball := SphereShape3D.new()
	ball.radius = 0.85
	_shapes["boulder"] = _offset_shape(ball, 0.45)
	var spire := BlockoutMesh.new()
	spire.column(Vector3.ZERO, Vector3(0.03, 0.55, 0), 0.17, 0.1, Color(1, 1, 1, 0), 6)
	spire.column(Vector3(0.03, 0.5, 0), Vector3(-0.01, 1.0, 0.02), 0.11, 0.015, Color(1, 1, 1, 0), 6)
	spire.rock(Vector3(0, 0.02, 0), Vector3(0.26, 0.08, 0.26), Color(1, 1, 1, 0), 12, 0.3)
	_add_solid("spire", spire, 0.0)
	_shapes["spire"] = _cylinder(0.12, 1.0)
	var chimney := BlockoutMesh.new()
	chimney.column(Vector3.ZERO, Vector3(0.02, 0.6, 0), 0.2, 0.13, Color(1, 1, 1, 0), 7)
	chimney.column(Vector3(0.02, 0.6, 0), Vector3(0, 1.0, 0.02), 0.13, 0.09, Color(0.55, 0.55, 0.55, 0), 7)
	_add_solid("chimney", chimney, 220.0)
	_shapes["chimney"] = _cylinder(0.16, 1.0)
	var mushroom := BlockoutMesh.new()
	mushroom.column(Vector3.ZERO, Vector3(0.03, 0.82, 0), 0.09, 0.055, Color(0.85, 0.85, 0.8, 0), 7)
	mushroom.rock(Vector3(0.03, 0.86, 0), Vector3(0.42, 0.14, 0.42), Color(1, 1, 1, 0), 13, 0.12)
	mushroom.rock(Vector3(0.03, 0.93, 0), Vector3(0.26, 0.11, 0.26), Color(1.15, 1.15, 1.15, 0), 14, 0.12)
	_add_solid("mushroom", mushroom, 0.0)
	_shapes["mushroom"] = _cylinder(0.12, 1.0)


func _cylinder(radius: float, height: float) -> Shape3D:
	var points := PackedVector3Array()
	for index in range(8):
		var rim := Vector2.from_angle(TAU * index / 8.0) * radius
		points.append(Vector3(rim.x, 0, rim.y))
		points.append(Vector3(rim.x, height, rim.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape


## A sphere raised off the ground, as points, so one transform places mesh and collider.
func _offset_shape(sphere: SphereShape3D, lift: float) -> Shape3D:
	var points := PackedVector3Array()
	for ring in range(1, 5):
		for index in range(8):
			var polar := PI * ring / 5.0
			var around := TAU * index / 8.0
			points.append(Vector3(sin(polar) * cos(around), cos(polar) * 0.85, sin(polar) * sin(around)) * sphere.radius + Vector3(0, lift, 0))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape


func _add_soft(kind: String, mesh: ArrayMesh, view_range: float) -> void:
	mesh.surface_set_material(0, soft)
	_meshes[kind] = mesh
	_ranges[kind] = view_range


func _add_solid(kind: String, builder: BlockoutMesh, view_range: float) -> void:
	var holder := Node3D.new()
	var instance := builder.commit(holder, kind, false) as MeshInstance3D
	_meshes[kind] = instance.mesh
	_ranges[kind] = view_range
	holder.free()


func _triangle(tool: SurfaceTool, points: Array, sway: float) -> void:
	var normal: Vector3 = ((points[2] - points[0]) as Vector3).cross(points[1] - points[0]).normalized()
	for point: Vector3 in points:
		tool.set_color(Color.WHITE)
		tool.set_normal(normal)
		tool.set_uv(Vector2(clampf(point.y, 0.0, 1.0), sway))
		tool.add_vertex(point)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, sway: float) -> void:
	_triangle(tool, [a, b, c], sway)
	_triangle(tool, [a, c, d], sway)


func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## Tapering blades from one root, one metre tall.
func _blades(random: RandomNumberGenerator, count: int, height: float, width: float, spread: float) -> ArrayMesh:
	var tool := _begin()
	for index in range(count):
		var angle := TAU * index / count + random.randf()
		var out := Vector3(cos(angle), 0, sin(angle))
		var across := out.cross(Vector3.UP) * width
		var root := out * random.randf_range(0.02, 0.3)
		var top := root + out * spread * random.randf() + Vector3.UP * height * random.randf_range(0.6, 1.2)
		var middle := root.lerp(top, 0.55) + out * 0.05
		_quad(tool, root - across, root + across, middle + across * 0.8, middle - across * 0.8, 0.5)
		_triangle(tool, [middle - across * 0.8, middle + across * 0.8, top], 0.5)
	return tool.commit()


## A stem with long leaves up it, one metre tall so the instance sets the height.
## Widths stay in metres because instances scale mostly in height.
func _kelp(random: RandomNumberGenerator, leaves: int, leaf: float) -> ArrayMesh:
	var tool := _begin()
	var segments := 6
	for across: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for step in range(segments):
			var low := Vector3(sin(step * 1.3) * 0.25, float(step) / segments, cos(step * 0.9) * 0.2)
			var high := Vector3(sin((step + 1) * 1.3) * 0.25, float(step + 1) / segments, cos((step + 1) * 0.9) * 0.2)
			_quad(tool, low - across * 0.09, low + across * 0.09, high + across * 0.09, high - across * 0.09, 1.1)
	for index in range(leaves):
		var t := (index + random.randf()) / leaves
		var angle := index * 2.4
		var out := Vector3(cos(angle), 0, sin(angle))
		var root := Vector3(sin(t * segments * 1.3) * 0.25, t, cos(t * segments * 0.9) * 0.2)
		var side := out.cross(Vector3.UP) * leaf * 0.35
		var length := random.randf_range(1.2, 2.6) * (0.6 + leaf * 0.6)
		var middle := root + out * length * 0.55 + Vector3.UP * 0.035
		var tip := root + out * length + Vector3.UP * 0.01
		_quad(tool, root, middle - side, tip, middle + side, 1.1)
	return tool.commit()


## A forking coral, about a metre tall.
func _branch(random: RandomNumberGenerator) -> ArrayMesh:
	var tool := _begin()
	for index in range(7):
		var angle := TAU * index / 7.0 + random.randf()
		var elbow := Vector3(cos(angle) * 0.25, random.randf_range(0.3, 0.6), sin(angle) * 0.25)
		var tip := elbow + Vector3(cos(angle) * 0.15, random.randf_range(0.25, 0.55), sin(angle) * 0.15)
		for pair: Array in [[Vector3.ZERO, elbow, 0.08, 0.05], [elbow, tip, 0.05, 0.025], [elbow, elbow + Vector3(-sin(angle) * 0.25, 0.3, cos(angle) * 0.25), 0.04, 0.02]]:
			for across: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
				_quad(tool, pair[0] - across * pair[2], pair[0] + across * pair[2], pair[1] + across * pair[3], pair[1] - across * pair[3], 0.03)
	return tool.commit()


## A flat sea fan on a short foot.
func _fan() -> ArrayMesh:
	var tool := _begin()
	_quad(tool, Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0), Vector3(0.03, 0.3, 0), Vector3(-0.03, 0.3, 0), 0.05)
	var hub := Vector3(0, 0.28, 0)
	for index in range(10):
		var from := PI * (0.05 + 0.9 * index / 10.0)
		var to := PI * (0.05 + 0.9 * (index + 0.75) / 10.0)
		_triangle(tool, [hub, hub + Vector3(cos(from), sin(from), 0) * 0.75, hub + Vector3(cos(to), sin(to), 0.04) * 0.72], 0.05)
	return tool.commit()
