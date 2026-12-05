class_name StationNav
extends RefCounted
## A walking grid over the station, sampled from its real collision with a
## person-sized capsule. Used by the checks to plan walks for the real walker.

const CELL := 0.4
const WEST := -80.0
const NORTH := -80.0
const EAST := 70.0
const SOUTH := 48.0

var grid := AStarGrid2D.new()
var floor_y: float
var _open: Dictionary = {}


## `radius` is the half width the planned path must keep clear.
func build(base: WorldBase, space: PhysicsDirectSpaceState3D, radius: float) -> void:
	floor_y = base.centre_of("hub").y
	_open.clear()
	grid.region = Rect2i(0, 0, ceili((EAST - WEST) / CELL), ceili((SOUTH - NORTH) / CELL))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(WEST, NORTH)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, true)
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = DiverHarness.TALL
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	for id in _floor_cells(base, radius):
		var at := point(id)
		# Lifted just off the deck so the floor itself does not count.
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (DiverHarness.TALL * 0.5 + 0.06))
		if space.intersect_shape(query, 1).is_empty():
			grid.set_point_solid(id, false)
			_open[id] = true


func point(id: Vector2i) -> Vector3:
	return Vector3(WEST + id.x * CELL, floor_y, NORTH + id.y * CELL)


func cell_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi((at.x - WEST) / CELL), roundi((at.z - NORTH) / CELL))


## The open cell closest to a point, searching outwards.
func nearest(at: Vector3) -> Vector2i:
	var from := cell_of(at)
	for ring in range(0, 40):
		var best := Vector2i(-1, -1)
		var best_distance := INF
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				var id := from + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == ring and _open.has(id):
					var distance := point(id).distance_squared_to(at)
					if distance < best_distance:
						best = id
						best_distance = distance
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## Points to walk through the listed spots in order. Empty if any leg is cut off.
func path(stops: Array[Vector3]) -> PackedVector3Array:
	var found := PackedVector3Array()
	for index in range(stops.size() - 1):
		var leg := grid.get_id_path(nearest(stops[index]), nearest(stops[index + 1]))
		if leg.is_empty():
			return PackedVector3Array()
		for id in leg:
			found.append(point(id))
	return found


## The stops that take a walk along the corridors between the listed rooms.
static func stops_for(base: WorldBase, from: Vector3, rooms: Array, to: Vector3) -> Array[Vector3]:
	var stops: Array[Vector3] = [from]
	for index in range(rooms.size() - 1):
		stops.append((base.centre_of(rooms[index]) + base.centre_of(rooms[index + 1])) * 0.5)
		# A room entered and left by the same corridor is a visit: go in properly.
		if index + 2 < rooms.size() and rooms[index + 2] == rooms[index]:
			var out := (base.centre_of(rooms[index]) - base.centre_of(rooms[index + 1])).normalized()
			stops.append(base.centre_of(rooms[index + 1]) + out * base.radius_of(rooms[index + 1]) * 0.45)
	stops.append(to)
	return stops


static func length_of(points: PackedVector3Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total


## Cells over a room deck or a corridor deck.
func _floor_cells(base: WorldBase, radius: float) -> Array:
	var cells: Dictionary = {}
	for key: String in StationLayout.ROOMS:
		var middle := base.centre_of(key)
		var reach := base.radius_of(key)
		_add_cells(cells, middle, middle, reach)
	for link: Array in StationLayout.LINKS:
		_add_cells(cells, base.centre_of(link[0]), base.centre_of(link[1]), WorldBase.HALF - radius * 0.5)
	return cells.keys()


func _add_cells(cells: Dictionary, a: Vector3, b: Vector3, reach: float) -> void:
	var from := cell_of(Vector3(minf(a.x, b.x) - reach, 0, minf(a.z, b.z) - reach))
	var to := cell_of(Vector3(maxf(a.x, b.x) + reach, 0, maxf(a.z, b.z) + reach))
	var start := Vector2(a.x, a.z)
	var end := Vector2(b.x, b.z)
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var at := point(Vector2i(x, y))
			var flat := Vector2(at.x, at.z)
			var closest := start if start == end else Geometry2D.get_closest_point_to_segment(flat, start, end)
			if flat.distance_to(closest) <= reach:
				cells[Vector2i(x, y)] = true
