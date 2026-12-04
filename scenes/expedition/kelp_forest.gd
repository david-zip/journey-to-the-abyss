class_name KelpForest
extends Node3D
## The upper shelf's kelp forest: giant kelp over root mounds, mossy rocks, undergrowth,
## pale plume growth, faint glow points and drifting specks. Built once on load.
## Growth is soft: no collision and no sonar return. The rock mounds have both.

const GROWTH := preload("res://scenes/expedition/giant_kelp.gdshader")
const SNOW := preload("res://scenes/expedition/marine_snow.gdshader")
## Metres between giant plants, and the side of one culled block.
const SPACING := 4.3
const CELL := 24.0
## Full plants are drawn this close; a few crossed ribbons stand in beyond it.
const NEAR_RANGE := 62.0
const FAR_RANGE := 140.0
## Open lanes that wind through the forest past its two landmarks. Plain arrays:
## a constant Array[PackedVector2Array] came through with garbage coordinates.
const LANES: Array = [
	[Vector2(-300, 668), Vector2(-292, 575), Vector2(-318, 490), Vector2(-282, 405), Vector2(-250, 322), Vector2(-212, 250), Vector2(-150, 205)],
	[Vector2(-282, 405), Vector2(-212, 436), Vector2(-128, 442)],
]
const LANE_HALF := 5.0
const STIPE := Color(0.17, 0.15, 0.04)
const BLADE := Color(0.30, 0.25, 0.05)
const BLADE_DARK := Color(0.13, 0.17, 0.06)
const BLADDER := Color(0.55, 0.40, 0.07)
const ROOT := Color(0.20, 0.14, 0.06)
const MOSS := Color(0.15, 0.20, 0.10, 0.15)
const PLUME := Color(0.78, 0.68, 0.62)

## Materials that must be cut away inside the sub.
var materials: Array[ShaderMaterial] = []
var plant_count := 0
var _kelp_material: ShaderMaterial
var _plume_material: ShaderMaterial
var _snow_material: ShaderMaterial
var _tool: SurfaceTool


func _ready() -> void:
	_kelp_material = _material(1.0, 0.016)
	_plume_material = _material(0.4, 0.07)
	_build_giants()
	_build_undergrowth()
	_build_mounds()
	_build_glow()
	_build_snow()


## How far into the forest a point is, 0 outside to 1 well inside. Drives the water.
static func presence(at: Vector3) -> float:
	var reach := ((Vector2(at.x, at.z) - ExpeditionLayout.KELP_CENTRE) / ExpeditionLayout.KELP_RADIUS).length()
	var height := at.y - ExpeditionLayout.SHELF_Y
	return smoothstep(1.18, 0.86, reach) * smoothstep(55.0, 30.0, height) * smoothstep(-30.0, -15.0, height)


static func lane_distance(point: Vector2) -> float:
	var nearest := INF
	for lane: Array in LANES:
		for index in range(lane.size() - 1):
			nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, lane[index], lane[index + 1])))
	return nearest


func set_presence(value: float) -> void:
	_snow_material.set_shader_parameter(&"presence", value)


# --- Placement ---

## Jittered grid over the forest oval, ragged at the edge and clear of the landmarks.
func _sites(spacing: float, seed_value: int, lane_margin: float) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var centre := ExpeditionLayout.KELP_CENTRE
	var radius := ExpeditionLayout.KELP_RADIUS
	var sites := PackedVector2Array()
	var z := centre.y - radius.y
	while z < centre.y + radius.y:
		var x := centre.x - radius.x
		while x < centre.x + radius.x:
			var point := Vector2(x, z) + Vector2(random.randf() - 0.5, random.randf() - 0.5) * spacing * 0.9
			x += spacing
			var reach := ((point - centre) / radius).length()
			if reach > 1.0 or (reach > 0.82 and random.randf() < (reach - 0.82) * 4.0) \
					or lane_distance(point) < lane_margin \
					or point.distance_to(ExpeditionLayout.ANCHOR) < 14 or point.distance_to(ExpeditionLayout.RIB_ARCH) < 21:
				continue
			sites.append(point)
		z += spacing
	return sites


## One MultiMesh per block and mesh, so distant blocks are skipped whole.
func _scatter(label: String, sites: PackedVector2Array, meshes: Array[ArrayMesh], begin: float, end: float,
		seed_value: int, scale_range := Vector2(0.8, 1.2), lift := -0.2) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var blocks: Dictionary = {}
	for point in sites:
		var variant := random.randi() % meshes.size()
		var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(scale_range.x, scale_range.y))
		var key := Vector3i(floori(point.x / CELL), floori(point.y / CELL), variant)
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(Transform3D(basis, Vector3(point.x, UpperShelf.floor_y(point.x, point.y) + lift, point.y)))
	for key: Vector3i in blocks:
		var origin := Vector3((key.x + 0.5) * CELL, ExpeditionLayout.SHELF_Y, (key.y + 0.5) * CELL)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = meshes[key.z]
		multimesh.instance_count = blocks[key].size()
		for index in range(multimesh.instance_count):
			var placed: Transform3D = blocks[key][index]
			placed.origin -= origin
			multimesh.set_instance_transform(index, placed)
		var instance := MultiMeshInstance3D.new()
		instance.name = "%s_%d_%d_%d" % [label, key.x, key.y, key.z]
		instance.multimesh = multimesh
		instance.position = origin
		instance.visibility_range_begin = begin
		instance.visibility_range_end = end
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Sway moves tips outside the built bounds.
		instance.extra_cull_margin = 2.0
		add_child(instance)


func _build_giants() -> void:
	var near: Array[ArrayMesh] = []
	var far: Array[ArrayMesh] = []
	var heights: Array[float] = [13.0, 19.0, 25.0, 31.0]
	for index in range(heights.size()):
		near.append(_plant(heights[index], 40 + index))
		far.append(_distant_plant(heights[index], 40 + index))
	var sites := _sites(SPACING, 404, LANE_HALF)
	plant_count = sites.size()
	# The same seed picks the same variant and turn for both levels of detail.
	_scatter("Giant", sites, near, 0.0, NEAR_RANGE, 5)
	_scatter("Distant", sites, far, NEAR_RANGE, FAR_RANGE, 5)


func _build_undergrowth() -> void:
	var tufts: Array[ArrayMesh] = [_tuft(1.4, 7), _tuft(2.6, 8), _tuft(0.8, 9)]
	_scatter("Tuft", _sites(2.4, 405, LANE_HALF - 2.0), tufts, 0.0, 50.0, 6, Vector2(0.6, 1.4), -0.1)


## Mossy mounds along the lanes and among the plants, with plume growth on top.
func _build_mounds() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 612
	var builders: Dictionary = {}
	var plumes := PackedVector3Array()
	var sites := _sites(15.0, 613, 3.0)
	# A tighter run of mounds frames each lane.
	for lane: Array in LANES:
		for index in range(lane.size() - 1):
			var heading: Vector2 = (lane[index + 1] - lane[index]).normalized()
			var along := 6.0
			while along < lane[index].distance_to(lane[index + 1]):
				var side: Vector2 = heading.orthogonal() * (1.0 if random.randf() < 0.5 else -1.0)
				var point: Vector2 = lane[index] + heading * along + side * random.randf_range(LANE_HALF + 0.5, LANE_HALF + 3.0)
				if point.distance_to(ExpeditionLayout.ANCHOR) > 14 and point.distance_to(ExpeditionLayout.RIB_ARCH) > 21:
					sites.append(point)
				along += 9.0
	for number in range(sites.size()):
		var point := sites[number]
		var radii := Vector3(random.randf_range(1.6, 3.8), random.randf_range(0.9, 2.4), random.randf_range(1.6, 3.8))
		var key := Vector2i(floori(point.x / 60.0), floori(point.y / 60.0))
		if not builders.has(key):
			builders[key] = BlockoutMesh.new()
		var centre := Vector3(point.x, UpperShelf.floor_y(point.x, point.y), point.y)
		(builders[key] as BlockoutMesh).rock(centre, radii, MOSS.lerp(UpperShelf.ROCK, random.randf() * 0.6), 700 + number, 0.3, random.randf() * TAU)
		if random.randf() < 0.55:
			for plume in range(random.randi_range(2, 6)):
				var offset := Vector2.from_angle(random.randf() * TAU) * random.randf() * 0.6
				plumes.append(centre + Vector3(offset.x * radii.x, radii.y * sqrt(1.0 - offset.length_squared()) * 0.8, offset.y * radii.z))
	for key: Vector2i in builders:
		(builders[key] as BlockoutMesh).commit(self, "Mound_%d_%d" % [key.x, key.y], true, 130.0)
	_build_plumes(plumes)


func _build_plumes(at: PackedVector3Array) -> void:
	var mesh := _plume()
	var random := RandomNumberGenerator.new()
	random.seed = 88
	var blocks: Dictionary = {}
	for point in at:
		var key := Vector2i(floori(point.x / CELL), floori(point.z / CELL))
		if not blocks.has(key):
			blocks[key] = []
		var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.5, 1.5))
		blocks[key].append(Transform3D(basis, point))
	for key: Vector2i in blocks:
		var origin := Vector3((key.x + 0.5) * CELL, ExpeditionLayout.SHELF_Y, (key.y + 0.5) * CELL)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = blocks[key].size()
		for index in range(multimesh.instance_count):
			var placed: Transform3D = blocks[key][index]
			placed.origin -= origin
			multimesh.set_instance_transform(index, placed)
		var instance := MultiMeshInstance3D.new()
		instance.name = "Plume_%d_%d" % [key.x, key.y]
		instance.multimesh = multimesh
		instance.position = origin
		instance.visibility_range_end = 60.0
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)


## Small cold and warm points in clusters near the floor. They light nothing.
func _build_glow() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 240
	var tints: Array[Color] = [Color(0.25, 0.85, 0.80), Color(0.95, 0.58, 0.20)]
	var clusters := _sites(19.0, 241, 2.0)
	for tint in range(tints.size()):
		var builders: Dictionary = {}
		for number in range(clusters.size()):
			if (number % 4 == 0) != (tint == 1):
				continue
			var key := Vector2i(floori(clusters[number].x / 60.0), floori(clusters[number].y / 60.0))
			if not builders.has(key):
				builders[key] = BlockoutMesh.new()
			for spark in range(random.randi_range(3, 8)):
				var point := clusters[number] + Vector2(random.randf_range(-2.2, 2.2), random.randf_range(-2.2, 2.2))
				var at := Vector3(point.x, UpperShelf.floor_y(point.x, point.y) + random.randf_range(0.2, 2.6), point.y)
				(builders[key] as BlockoutMesh).rock(at, Vector3.ONE * random.randf_range(0.07, 0.15), Color.WHITE, spark, 0.0)
		var material := BlockoutMesh.glow_material(tints[tint], 0.95)
		for key: Vector2i in builders:
			(builders[key] as BlockoutMesh).commit(self, "Glow%d_%d_%d" % [tint, key.x, key.y], false, 60.0, material)


func _build_snow() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 31
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(2600):
		var home := Vector3(random.randf(), random.randf(), random.randf()) * 36.0
		var order := random.randf()
		for corner in corners:
			_tool.set_uv(corner)
			_tool.set_uv2(Vector2(order, 0))
			_tool.add_vertex(home)
	_snow_material = ShaderMaterial.new()
	_snow_material.shader = SNOW
	materials.append(_snow_material)
	var instance := MeshInstance3D.new()
	instance.name = "Snow"
	instance.mesh = _tool.commit()
	instance.material_override = _snow_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader moves every speck to the camera, so cull against the whole forest.
	var centre := ExpeditionLayout.KELP_CENTRE
	var radius := ExpeditionLayout.KELP_RADIUS
	instance.custom_aabb = AABB(Vector3(centre.x - radius.x - 40, ExpeditionLayout.SHELF_Y - 30, centre.y - radius.y - 40),
		Vector3(radius.x * 2 + 80, 120, radius.y * 2 + 80))
	add_child(instance)


# --- Meshes ---

func _material(sway: float, self_light: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GROWTH
	material.set_shader_parameter(&"sway", sway)
	material.set_shader_parameter(&"self_light", self_light)
	materials.append(material)
	return material


func _begin() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish(material: Material) -> ArrayMesh:
	_tool.set_material(material)
	return _tool.commit()


func _vertex(point: Vector3, normal: Vector3, color: Color, uv := Vector2.ZERO) -> void:
	_tool.set_color(color)
	_tool.set_normal(normal)
	_tool.set_uv(uv)
	_tool.add_vertex(point)


## A tapered tube through the points, smooth shaded.
func _cord(points: PackedVector3Array, base_radius: float, tip_radius: float, color: Color, sides := 4) -> void:
	for index in range(points.size() - 1):
		var axis := (points[index + 1] - points[index]).normalized()
		var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
		var other := axis.cross(side)
		var low := lerpf(base_radius, tip_radius, float(index) / (points.size() - 1))
		var high := lerpf(base_radius, tip_radius, float(index + 1) / (points.size() - 1))
		for face in range(sides):
			var first := side * cos(TAU * face / sides) + other * sin(TAU * face / sides)
			var second := side * cos(TAU * (face + 1) / sides) + other * sin(TAU * (face + 1) / sides)
			var a := points[index] + first * low
			var b := points[index] + second * low
			var c := points[index + 1] + second * high
			var d := points[index + 1] + first * high
			for corner: Array in [[a, first], [b, second], [c, second], [a, first], [c, second], [d, first]]:
				_vertex(corner[0], corner[1], color)


## A long ribbon leaf that leaves `root` along `out`, arcs, droops and twists.
func _leaf(root: Vector3, out: Vector3, length: float, width: float, rise: float, color: Color, random: RandomNumberGenerator, segments := 7) -> void:
	var across := out.cross(Vector3.UP).normalized()
	var twist := random.randf_range(-2.4, 2.4)
	var wave := random.randf_range(0.15, 0.5)
	var phase := random.randf() * TAU
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for step in range(segments + 1):
		var s := float(step) / segments
		var spine := root + out * length * s * 0.72 + Vector3.UP * length * (rise * s - 0.62 * s * s) \
			+ across * sin(s * 7.0 + phase) * wave * s
		var side := across.rotated(out, twist * s) * width * (0.12 + sin(PI * minf(s * 0.92 + 0.04, 1.0)))
		left.append(spine - side * 0.5)
		right.append(spine + side * 0.5)
	for step in range(segments):
		var v := float(step) / segments
		var w := float(step + 1) / segments
		var normal := (right[step] - left[step]).cross(left[step + 1] - left[step]).normalized()
		_vertex(left[step], normal, color, Vector2(-1, v))
		_vertex(right[step], normal, color, Vector2(1, v))
		_vertex(right[step + 1], normal, color, Vector2(1, w))
		_vertex(left[step], normal, color, Vector2(-1, v))
		_vertex(right[step + 1], normal, color, Vector2(1, w))
		_vertex(left[step + 1], normal, color, Vector2(-1, w))


## A rounded gas float.
func _bulb(centre: Vector3, radius: float) -> void:
	var rings := 4
	var sides := 6
	var grid: Array[PackedVector3Array] = []
	for ring in range(rings + 1):
		var polar := PI * ring / rings
		var row := PackedVector3Array()
		for side in range(sides):
			row.append(Vector3(sin(polar) * cos(TAU * side / sides), cos(polar) * 1.25, sin(polar) * sin(TAU * side / sides)))
		grid.append(row)
	for ring in range(rings):
		for side in range(sides):
			var next := (side + 1) % sides
			for unit: Vector3 in [grid[ring][side], grid[ring][next], grid[ring + 1][next], grid[ring][side], grid[ring + 1][next], grid[ring + 1][side]]:
				_vertex(centre + unit * radius, unit.normalized(), BLADDER)


## The stem's centre line: a slow lean and wander on the way up.
func _spine(t: float, height: float, phase: float) -> Vector3:
	return Vector3(sin(t * 4.2 + phase) * 0.9 * t, t * height, cos(t * 3.1 + phase * 1.7) * 0.8 * t)


func _plant(height: float, seed_value: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var phase := random.randf() * TAU
	_begin()
	# Three cords wound around one another.
	for strand in range(3):
		var points := PackedVector3Array()
		var segments := 14
		for step in range(segments + 1):
			var t := float(step) / segments
			var angle := TAU * strand / 3.0 + t * height * 0.42
			var spread := lerpf(0.42, 0.10, minf(t * 2.2, 1.0))
			points.append(_spine(t, height, phase) + Vector3(cos(angle), 0, sin(angle)) * spread)
		_cord(points, 0.13, 0.045, STIPE)
	# Leaves all the way up, each on a bulb.
	var leaves := int(height * 1.7)
	for index in range(leaves):
		var t := (index + random.randf()) / leaves * 0.96 + 0.04
		var root := _spine(t, height, phase)
		var angle := index * 2.4 + random.randf_range(-0.5, 0.5)
		var out := Vector3(cos(angle), random.randf_range(-0.1, 0.35), sin(angle)).normalized()
		var length := random.randf_range(2.0, 4.6)
		var neck := root + out * 0.4
		_leaf(neck, out, length, random.randf_range(0.34, 0.72), random.randf_range(0.15, 0.7),
			BLADE.lerp(BLADE_DARK, random.randf()), random)
		if index % 3 == 0:
			_bulb(neck, random.randf_range(0.13, 0.24))
	# A crown of leaves streaming from the top.
	for index in range(6):
		var angle := TAU * index / 6.0 + random.randf()
		_leaf(_spine(1.0, height, phase), Vector3(cos(angle), 0.8, sin(angle)).normalized(), random.randf_range(3.0, 5.0), 0.55, 0.5, BLADE, random)
	# The holdfast: roots splaying over a low knot.
	for index in range(16):
		var angle := TAU * index / 16.0 + random.randf_range(-0.2, 0.2)
		var out := Vector3(cos(angle), 0, sin(angle))
		var reach := random.randf_range(1.2, 2.6)
		var knee := out * reach * 0.45 + Vector3.UP * random.randf_range(0.4, 1.1)
		_cord(PackedVector3Array([Vector3.UP * random.randf_range(0.9, 2.2), knee, out * reach + Vector3.DOWN * 0.1]), 0.14, 0.04, ROOT, 3)
	return _finish(_kelp_material)


## The same silhouette in a few dozen triangles.
func _distant_plant(height: float, seed_value: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var phase := random.randf() * TAU
	_begin()
	var segments := 7
	for blade: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for step in range(segments):
			var low := float(step) / segments
			var high := float(step + 1) / segments
			var a := _spine(low, height, phase)
			var b := _spine(high, height, phase)
			var wide := blade * (1.5 if step % 2 == 0 else 0.5)
			var narrow := blade * (0.5 if step % 2 == 0 else 1.5)
			var normal := blade.cross(Vector3.UP)
			for corner: Vector3 in [a - wide, a + wide, b + narrow, a - wide, b + narrow, b - narrow]:
				_vertex(corner, normal, BLADE_DARK)
	return _finish(_kelp_material)


func _tuft(height: float, seed_value: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	_begin()
	for index in range(7):
		var angle := TAU * index / 7.0 + random.randf()
		var root := Vector3(cos(angle), 0, sin(angle)) * random.randf_range(0.05, 0.5)
		_leaf(root, Vector3(cos(angle) * 0.5, 1.0, sin(angle) * 0.5).normalized(), height * random.randf_range(0.7, 1.3),
			0.17, 0.45, BLADE_DARK.lerp(BLADE, random.randf() * 0.5), random, 3)
	return _finish(_kelp_material)


## A pale stalk topped by a fan of fine arms.
func _plume() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	_begin()
	var head := Vector3(0.08, 0.85, 0.0)
	_cord(PackedVector3Array([Vector3.ZERO, Vector3(0.02, 0.45, 0.03), head]), 0.09, 0.05, PLUME.darkened(0.25), 5)
	for index in range(22):
		var angle := index * 2.4
		var lift := random.randf_range(0.2, 1.0)
		var out := Vector3(cos(angle) * (1.1 - lift), lift, sin(angle) * (1.1 - lift)).normalized()
		var length := random.randf_range(0.35, 0.65)
		_cord(PackedVector3Array([head, head + out * length * 0.6 + Vector3.UP * 0.05, head + out * length + Vector3.UP * 0.18]),
			0.016, 0.005, PLUME, 3)
	return _finish(_plume_material)
