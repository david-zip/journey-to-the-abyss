class_name UpperShelf
extends Node3D
## The finite first seabed: coral ridge, kelp forest, open sand, landmarks and edges.
## Built once on load. Nothing here runs per frame.

const CHUNK := 100.0
const CELL := 4.0
const VIEW_RANGE := 190.0
const GROUND := Color(0.27, 0.30, 0.28, 0.55)
const SAND := Color(0.40, 0.37, 0.27, 1.0)
const CORAL_GROUND := Color(0.33, 0.27, 0.25, 0.3)
const KELP_GROUND := Color(0.14, 0.21, 0.15, 0.1)
const ROCK := Color(0.23, 0.28, 0.27, 0.0)
const LANDMARK := Color(0.42, 0.46, 0.42, 0.0)
const CORAL_PINK := Color(0.62, 0.30, 0.27, 0.0)
const CORAL_PALE := Color(0.66, 0.55, 0.36, 0.0)
const BONE := Color(0.62, 0.60, 0.48, 0.0)

static var _broad: FastNoiseLite
static var _fine: FastNoiseLite

var _chunks: Dictionary = {}
var kelp: KelpForest


func _ready() -> void:
	_build_ground()
	_build_scatter()
	_build_coral()
	_build_landmarks()
	_build_edges()
	for key: Vector2i in _chunks:
		_chunks[key].commit(self, "Solid_%d_%d" % [key.x, key.y], true, VIEW_RANGE)
	_chunks.clear()
	kelp = KelpForest.new()
	kelp.name = "KelpForest"
	add_child(kelp)


## Seabed height at a point on the shelf.
static func floor_y(x: float, z: float) -> float:
	if _broad == null:
		_broad = FastNoiseLite.new()
		_broad.seed = 320
		_broad.frequency = 0.0075
		_fine = FastNoiseLite.new()
		_fine.seed = 321
		_fine.frequency = 0.034
	var relief := _broad.get_noise_2d(x, z) * 9.0 + _fine.get_noise_2d(x, z) * 1.6
	relief += 4.5 * _bump(x, z, Vector2(-170, 520), 90.0)
	relief -= 5.0 * _bump(x, z, Vector2(230, 520), 110.0)
	relief += 3.5 * _bump(x, z, Vector2(90, 260), 60.0)
	relief = clampf(relief, -8.0, 8.0)
	# Ease down to an even rim so the cliff edge reads as one line.
	return ExpeditionLayout.SHELF_Y + relief * smoothstep(0.0, 55.0, z)


static func _bump(x: float, z: float, centre: Vector2, radius: float) -> float:
	return smoothstep(radius, 0.0, Vector2(x, z).distance_to(centre))


static func ground_color(x: float, z: float) -> Color:
	var point := Vector2(x, z)
	var color := GROUND
	color = color.lerp(SAND, _inside(point, ExpeditionLayout.SAND_CENTRE, ExpeditionLayout.SAND_RADIUS))
	color = color.lerp(KELP_GROUND, _inside(point, ExpeditionLayout.KELP_CENTRE, ExpeditionLayout.KELP_RADIUS))
	if KelpForest.lane_distance(point) < 9.0:
		color = color.lerp(SAND, smoothstep(9.0, 3.0, KelpForest.lane_distance(point)) * 0.65)
	var to_trail := INF
	var trail := ExpeditionLayout.CORAL_TRAIL
	for index in range(trail.size() - 1):
		to_trail = minf(to_trail, point.distance_to(Geometry2D.get_closest_point_to_segment(point, trail[index], trail[index + 1])))
	return color.lerp(CORAL_GROUND, smoothstep(60.0, 20.0, to_trail))


## 1 inside the ellipse, fading to 0 just outside it.
static func _inside(point: Vector2, centre: Vector2, radius: Vector2) -> float:
	return smoothstep(1.15, 0.8, ((point - centre) / radius).length())


func _chunk(x: float, z: float) -> BlockoutMesh:
	var key := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
	if not _chunks.has(key):
		_chunks[key] = BlockoutMesh.new()
	return _chunks[key]


func _build_ground() -> void:
	var columns := int((ExpeditionLayout.SHELF_MAX_X - ExpeditionLayout.SHELF_MIN_X) / CELL)
	var rows := int((ExpeditionLayout.SHELF_SOUTH_Z - ExpeditionLayout.SHELF_NORTH_Z) / CELL)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	points.resize((columns + 1) * (rows + 1))
	normals.resize(points.size())
	colors.resize(points.size())
	for row in range(rows + 1):
		var z := ExpeditionLayout.SHELF_NORTH_Z + row * CELL
		for column in range(columns + 1):
			var x := ExpeditionLayout.SHELF_MIN_X + column * CELL
			var index := row * (columns + 1) + column
			points[index] = Vector3(x, floor_y(x, z), z)
			normals[index] = Vector3(floor_y(x - 1, z) - floor_y(x + 1, z), 2.0, floor_y(x, z - 1) - floor_y(x, z + 1)).normalized()
			colors[index] = ground_color(x, z)
	for row in range(rows):
		for column in range(columns):
			var a := row * (columns + 1) + column
			var b := a + 1
			var c := a + columns + 2
			var d := a + columns + 1
			var builder := _chunk(points[a].x + 0.5, points[a].z + 0.5)
			# Clockwise seen from above.
			for corners: Array in [[a, b, c], [a, c, d]]:
				builder.smooth_triangle(
					PackedVector3Array([points[corners[0]], points[corners[1]], points[corners[2]]]),
					PackedVector3Array([normals[corners[0]], normals[corners[1]], normals[corners[2]]]),
					PackedColorArray([colors[corners[0]], colors[corners[1]], colors[corners[2]]]))


func _build_scatter() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1983
	var placed := 0
	while placed < 420:
		var x := random.randf_range(ExpeditionLayout.SHELF_MIN_X + 20, ExpeditionLayout.SHELF_MAX_X - 20)
		var z := random.randf_range(30, ExpeditionLayout.SHELF_SOUTH_Z - 20)
		# Keep the arrival column, the coral lane and the kelp lanes open.
		if Vector2(x, z).distance_to(ExpeditionLayout.ARRIVAL) < 25 or _near_trail(Vector2(x, z), 10.0) \
				or KelpForest.lane_distance(Vector2(x, z)) < 8.0:
			continue
		placed += 1
		var size := random.randf_range(0.5, 1.8) if placed % 9 != 0 else random.randf_range(2.5, 5.0)
		_rock(Vector2(x, z), Vector3(size, size * 0.6, size * random.randf_range(0.7, 1.5)), ROCK, placed, size * 0.15)


func _near_trail(point: Vector2, margin: float) -> bool:
	var trail := ExpeditionLayout.CORAL_TRAIL
	for index in range(trail.size() - 1):
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, trail[index], trail[index + 1])) < margin:
			return true
	return false


func _rock(at: Vector2, radii: Vector3, color: Color, seed_value: int, lift := 0.0) -> void:
	_chunk(at.x, at.y).rock(Vector3(at.x, floor_y(at.x, at.y) + lift, at.y), radii, color, seed_value, 0.28, seed_value * 1.7)


func _build_coral() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var trail := ExpeditionLayout.CORAL_TRAIL
	var total := 0.0
	for index in range(trail.size() - 1):
		total += trail[index].distance_to(trail[index + 1])
	# Outcrops alternate either side of a clear lane and grow taller toward the cliff.
	var along := 8.0
	var number := 0
	while along < total:
		var remaining := along
		var index := 0
		while remaining > trail[index].distance_to(trail[index + 1]):
			remaining -= trail[index].distance_to(trail[index + 1])
			index += 1
		var heading := (trail[index + 1] - trail[index]).normalized()
		var side := heading.orthogonal() * (1.0 if number % 2 == 0 else -1.0)
		var at := trail[index] + heading * remaining + side * random.randf_range(13.0, 17.0)
		_coral_outcrop(at, lerpf(0.7, 2.1, along / total), random)
		number += 1
		along += 19.0
	var extra := 0
	while extra < 60:
		var at := Vector2(random.randf_range(-130, 140), random.randf_range(40, 560))
		if _near_trail(at, 18.0) or at.distance_to(ExpeditionLayout.ARRIVAL) < 25:
			continue
		extra += 1
		_coral_outcrop(at, random.randf_range(0.5, 1.1), random)
	# The crown: the biggest outcrop, worth a detour of its own.
	for lobe in range(6):
		var at := Vector2(-92, 205) + Vector2.from_angle(TAU * lobe / 6.0) * 11.0
		_coral_outcrop(at, 2.2, random)


func _coral_outcrop(at: Vector2, scale: float, random: RandomNumberGenerator) -> void:
	var builder := _chunk(at.x, at.y)
	var ground := floor_y(at.x, at.y)
	var centre := Vector3(at.x, ground, at.y)
	builder.rock(centre, Vector3(2.8, 1.5, 2.8) * scale, ROCK.lerp(CORAL_PINK, 0.3), random.randi(), 0.3)
	var color := CORAL_PINK if random.randf() < 0.55 else CORAL_PALE
	for finger in range(random.randi_range(5, 8)):
		var root := centre + Vector3(random.randf_range(-1.8, 1.8), 0.4, random.randf_range(-1.8, 1.8)) * scale
		var elbow := root + Vector3(random.randf_range(-0.7, 0.7), random.randf_range(1.2, 2.8), random.randf_range(-0.7, 0.7)) * scale
		var tip := elbow + Vector3(random.randf_range(-1.0, 1.0), random.randf_range(0.8, 2.0), random.randf_range(-1.0, 1.0)) * scale
		builder.column(root, elbow, 0.36 * scale, 0.24 * scale, color, 5)
		builder.column(elbow, tip, 0.24 * scale, 0.1 * scale, color, 5)
	if random.randf() < 0.6:
		var yaw := Basis(Vector3.UP, random.randf() * PI)
		builder.box(centre + yaw * Vector3(1.9, 2.0, 0) * scale, Vector3(2.6, 2.4, 0.18) * scale, color.lerp(CORAL_PALE, 0.4), yaw)


func _build_landmarks() -> void:
	_build_anvil()
	_build_rib_arch()
	_build_anchor()
	_build_chimneys()
	_build_whale_fall()
	_build_standing_stone()
	# A broken lip of rock marks the whole cliff edge, with a gap at the Anvil.
	var x := ExpeditionLayout.SHELF_MIN_X + 8
	var number := 0
	while x < ExpeditionLayout.SHELF_MAX_X:
		if absf(x - ExpeditionLayout.ANVIL.x) > 24.0:
			_rock(Vector2(x, 4.0 + 3.0 * (number % 2)), Vector3(4.5, 1.6 + 1.2 * (number % 3), 3.0), ROCK, 900 + number, 0.5)
		x += 13.0
		number += 1


## A leaning pillar with a wide flat head, on the rim where the crossing starts.
func _build_anvil() -> void:
	var at := ExpeditionLayout.ANVIL
	var ground := floor_y(at.x, at.y)
	var base := Vector3(at.x, ground - 1, at.y)
	var builder := _chunk(at.x, at.y)
	builder.column(base, base + Vector3(0, 21, -1), 4.6, 2.6, LANDMARK, 7)
	builder.box(base + Vector3(0, 23.5, -1), Vector3(15, 5, 7), LANDMARK)
	# The horn points out over the drop.
	builder.column(base + Vector3(0, 23.5, -4), base + Vector3(0, 24.5, -15), 2.4, 0.4, LANDMARK, 6)


func _build_rib_arch() -> void:
	var at := ExpeditionLayout.RIB_ARCH
	var builder := _chunk(at.x, at.y)
	var ground := floor_y(at.x, at.y)
	for rib: Vector2 in [Vector2(0, 14.0), Vector2(13, 9.0)]:
		var previous := Vector3(at.x - rib.y, ground - 1, at.y + rib.x)
		for step in range(1, 9):
			var angle := PI - PI * step / 8.0
			var next := Vector3(at.x + cos(angle) * rib.y, ground - 1 + sin(angle) * rib.y, at.y + rib.x)
			builder.column(previous, next, rib.y * 0.16, rib.y * 0.16, LANDMARK, 6)
			previous = next


func _build_anchor() -> void:
	var at := ExpeditionLayout.ANCHOR
	var builder := _chunk(at.x, at.y)
	var base := Vector3(at.x, floor_y(at.x, at.y), at.y)
	var iron := Color(0.30, 0.17, 0.11, 0.0)
	builder.column(base, base + Vector3(2.5, 10, 0), 0.7, 0.55, iron)
	builder.column(base + Vector3(-1.2, 8.5, 0), base + Vector3(5.2, 6.8, 0), 0.4, 0.4, iron)
	builder.column(base, base + Vector3(-4.5, 2.8, 0), 0.8, 0.25, iron)
	builder.column(base, base + Vector3(4.8, 1.2, 0), 0.8, 0.25, iron)
	builder.column(base + Vector3(2.5, 10, 0), base + Vector3(2.9, 11.8, 0), 1.1, 1.1, iron, 8)


## Three vent chimneys of different heights, the sand flats' landmark.
func _build_chimneys() -> void:
	var offsets: Array[Vector3] = [Vector3(0, 24, 0), Vector3(11, 17, 4), Vector3(-6, 11, 9)]
	for index in range(offsets.size()):
		var at := ExpeditionLayout.CHIMNEYS + Vector2(offsets[index].x, offsets[index].z)
		var builder := _chunk(at.x, at.y)
		var base := Vector3(at.x, floor_y(at.x, at.y) - 1, at.y)
		var top := base + Vector3(0, offsets[index].y, 0)
		builder.column(base, top, 3.0, 1.2, LANDMARK.darkened(0.25), 7)
		builder.column(top, top + Vector3(0, 1.2, 0), 1.9, 1.7, CORAL_PALE, 7)


func _build_whale_fall() -> void:
	var at := ExpeditionLayout.WHALE_FALL
	var builder := _chunk(at.x, at.y)
	var ground := floor_y(at.x, at.y)
	for index in range(14):
		var z := at.y - 16.0 + index * 2.4
		var base_y := floor_y(at.x, z) + 0.6
		builder.box(Vector3(at.x, base_y, z), Vector3(1.3, 1.1, 1.7), BONE)
		if index < 2 or index > 10:
			continue
		var span := 6.5 - absf(index - 6) * 0.5
		for side: float in [-1.0, 1.0]:
			var knee := Vector3(at.x + side * span, ground + span * 0.8, z)
			builder.column(Vector3(at.x, base_y, z), knee, 0.45, 0.35, BONE, 5)
			builder.column(knee, Vector3(at.x + side * span * 1.1, ground, z + 0.6), 0.35, 0.18, BONE, 5)
	builder.rock(Vector3(at.x, ground + 2.0, at.y - 22.0), Vector3(3.2, 2.4, 5.0), BONE, 55, 0.15)


func _build_standing_stone() -> void:
	var at := ExpeditionLayout.STANDING_STONE
	var base := Vector3(at.x, floor_y(at.x, at.y) - 2, at.y)
	var lean := Basis(Vector3.BACK, deg_to_rad(11.0))
	_chunk(at.x, at.y).box(base + lean * Vector3(0, 15, 0), Vector3(9, 32, 3.5), LANDMARK, lean)


## Each far edge has its own shape so an off-course player can tell them apart:
## terraced headwall south, tall upright slabs west, heaped boulders east.
func _build_edges() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var ground := ExpeditionLayout.SHELF_Y
	var south := ExpeditionLayout.SHELF_SOUTH_Z
	var x := ExpeditionLayout.SHELF_MIN_X
	while x < ExpeditionLayout.SHELF_MAX_X:
		var builder := _chunk(x + 25, south - 1)
		for tier in range(3):
			var height := 16.0 + 17.0 * tier
			builder.box(Vector3(x + 25, ground - 14 + height * 0.5, south + 4 + 9 * tier), Vector3(50.5, height + 8, 10),
				LANDMARK.darkened(0.15 + 0.18 * (tier % 2)))
		x += 50.0
	var z := 0.0
	while z < south:
		var builder := _chunk(ExpeditionLayout.SHELF_MIN_X + 1, z + 1)
		var height := random.randf_range(32.0, 66.0)
		var lean := Basis(Vector3.RIGHT, random.randf_range(-0.14, 0.14))
		builder.box(Vector3(ExpeditionLayout.SHELF_MIN_X + random.randf_range(-1, 5), ground - 10 + height * 0.5, z + 8),
			Vector3(7, height + 10, 9), ROCK.lerp(LANDMARK, random.randf() * 0.5), lean)
		builder.box(Vector3(ExpeditionLayout.SHELF_MIN_X - 6, ground, z + 8), Vector3(10, 62, 17), ROCK.darkened(0.3))
		z += 16.0
	z = 12.0
	var number := 0
	while z < south:
		var radius := random.randf_range(11.0, 24.0)
		_rock(Vector2(ExpeditionLayout.SHELF_MAX_X - 3, z), Vector3(radius, radius * 0.85, radius), ROCK, 400 + number, 4.0)
		_rock(Vector2(ExpeditionLayout.SHELF_MAX_X + 12, z + 12), Vector3(radius, radius * 1.4, radius), ROCK.darkened(0.2), 500 + number, 20.0)
		_rock(Vector2(ExpeditionLayout.SHELF_MAX_X - random.randf_range(35, 80), z + 9), Vector3(5, 4, 6) * random.randf_range(0.6, 1.4), ROCK, 600 + number, 1.5)
		z += 19.0
		number += 1
