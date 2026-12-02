extends SceneTree
## Rock collision and route checks, run inside the full dive.

const DIVE := preload("res://scenes/dive/Dive.tscn")
const LARGE := ["RidgeNorth", "RidgeSouth", "LipRock01", "LipRock02", "LipRock03", "ShelfRock05", "ApproachSpire"]
const SHELF := ["ShelfRock01", "ShelfRock02", "ShelfRock03", "ShelfRock04", "ShelfRock06", "ShelfRock07", "ShelfRock08"]
const SUB_SIZE := Vector3(2.96, 2.78, 5.82)

var _failures := 0
var _dive: Node3D
var _vessel: PrototypeVessel


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_dive = DIVE.instantiate()
	root.add_child(_dive)
	_vessel = _dive.get_node("Submarine")
	await _ticks(3)
	_check_shapes()
	_check_routes()
	await _check_room()
	# name, start, heading in degrees (0 faces -Z, -90 faces +X)
	await _drive("head-on into ShelfRock05", "ShelfRock05", Vector3(-25, -498, 150), 0.0)
	await _drive("into the RidgeNorth face", "RidgeNorth", Vector3(-55, -493, 72), -90.0)
	await _drive("glancing RidgeNorth", "RidgeNorth", Vector3(-55, -493, 94), -65.0)
	await _drive("head-on into ShelfRock02", "ShelfRock02", Vector3(-99, -498, 45), 0.0)
	await _drive("glancing ShelfRock02", "ShelfRock02", Vector3(-92, -498, 45), 0.0)
	await _drive("head-on into ShelfRock03", "ShelfRock03", Vector3(-41, -498, 70), 0.0)
	await _drive("glancing ShelfRock03", "ShelfRock03", Vector3(-37.5, -498, 70), 0.0)
	print("Rock check: %s" % ("PASS" if _failures == 0 else "%d FAILURE(S)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_shapes() -> void:
	var body: StaticBody3D = _dive.get_node("Trench/RockColliders")
	_check("rock body is on layer 1 with no mask", body.collision_layer == 1 and body.collision_mask == 0)
	var drawn_rocks := _dive.get_node("Trench/StoneScatter").get_child_count()
	_check("every drawn rock has a shape (%d)" % drawn_rocks, body.get_child_count() == drawn_rocks and drawn_rocks == LARGE.size() + SHELF.size())
	for rock_name: String in LARGE + SHELF:
		var rock: MeshInstance3D = _dive.get_node("Trench/StoneScatter/" + rock_name)
		var shape_node: CollisionShape3D = body.get_node(rock_name)
		var points := (shape_node.shape as ConvexPolygonShape3D).points
		var worst := 0.0
		for vertex: Vector3 in rock.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var drawn := rock.global_transform * vertex
			var nearest := INF
			for point: Vector3 in points:
				nearest = minf(nearest, drawn.distance_to(shape_node.global_transform * point))
			worst = maxf(worst, nearest)
		_check("%s hull matches its mesh (worst %.4f m)" % [rock_name, worst], worst < 0.01)
		# A sonar-style ray from above must stop on this shape.
		var centre := rock.global_position
		var query := PhysicsRayQueryParameters3D.create(centre + Vector3.UP * 40.0, centre, 1)
		var hit := _space().intersect_ray(query)
		_check("a ray from above is blocked by %s" % rock_name, _rock_hit(hit) == rock_name)
		# Sideways, low over the floor, through the same call that sonar and creature senses use.
		var reach := maxf(rock.scale.x, rock.scale.z) + 3.0
		var level := Vector3(centre.x, maxf(centre.y, -498.5), centre.z)
		var across := _vessel.sonar.ray(level + Vector3.LEFT * reach, level + Vector3.RIGHT * reach, 1)
		_check("sight across %s is blocked" % rock_name, _rock_hit(across) == rock_name)


func _check_routes() -> void:
	var trench: Node3D = _dive.get_node("Trench")
	var start := (trench.get_node("DiveStart") as Marker3D).global_position
	var gate := (trench.get_node("DescentGate") as Marker3D).global_position
	var home := (trench.get_node("ReturnMarker") as Marker3D).global_position
	var plate := (_dive.get_node("Wreck/SurveyPlate") as Marker3D).global_position
	var standoff := plate + Vector3(0, 0.3, 5.0)
	_clear_route("descent column", [start, gate])
	_clear_route("gate to survey plate", [gate, Vector3(plate.x, standoff.y, 55), standoff])
	_clear_route("plate back to return marker", [standoff, Vector3(plate.x, -472, 30), home])
	_clear_route("over the wreck to the drop lip", [Vector3(-60, -472, 30), Vector3(-60, -478, -40), Vector3(-60, -488, -105)])


func _clear_route(label: String, points: Array) -> void:
	var shape := BoxShape3D.new()
	shape.size = SUB_SIZE + Vector3.ONE  # half a metre of margin on every side
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	for leg in range(points.size() - 1):
		var from: Vector3 = points[leg]
		var to: Vector3 = points[leg + 1]
		var flat := Vector3(to.x - from.x, 0, to.z - from.z)
		var facing := Basis.IDENTITY if flat.is_zero_approx() else Basis.looking_at(flat)
		var steps := ceili(from.distance_to(to) / 0.5)
		for step in range(steps + 1):
			query.transform = Transform3D(facing, from.lerp(to, float(step) / steps))
			var hits := _space().intersect_shape(query, 1)
			if not hits.is_empty():
				print("  blocked at %s by %s" % [query.transform.origin, hits[0].collider.name])
				_check("route clear: %s" % label, false)
				return
	_check("route clear: %s" % label, true)


## Flood-fills where a sub of any heading fits while skimming the floor, with and without the shelf rocks.
func _check_room() -> void:
	var body: StaticBody3D = _dive.get_node("Trench/RockColliders")
	var with_rocks := _reachable()
	for rock_name: String in SHELF:
		(body.get_node(rock_name) as CollisionShape3D).disabled = true
	await _ticks(2)
	var without := _reachable()
	for rock_name: String in SHELF:
		(body.get_node(rock_name) as CollisionShape3D).disabled = false
	await _ticks(2)
	var sealed := 0
	for cell: Vector2i in with_rocks.free:
		if without.reached.has(cell) and not with_rocks.reached.has(cell):
			sealed += 1
	print("ROOM floor cells reachable %d of %d free (before: %d of %d), newly sealed %d" % [with_rocks.reached.size(), with_rocks.free.size(), without.reached.size(), without.free.size(), sealed])
	_check("shelf rocks seal off no floor-level pocket", sealed == 0 and with_rocks.reached.size() > 1000)


func _reachable() -> Dictionary:
	var shape := BoxShape3D.new()
	shape.size = Vector3(SUB_SIZE.z, SUB_SIZE.y, SUB_SIZE.z)  # long side both ways: any heading fits
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var free := {}
	# 2 m grid over the shelf: x -116..-4, z -96..156.
	for column in range(57):
		for row in range(127):
			query.transform = Transform3D(Basis.IDENTITY, Vector3(-116 + column * 2, -498.4, -96 + row * 2))
			if _space().intersect_shape(query, 1).is_empty():
				free[Vector2i(column, row)] = true
	var start := Vector2i(28, 93)  # below the descent column, (-60, 90)
	var reached := {}
	var queue: Array[Vector2i] = []
	if free.has(start):
		reached[start] = true
		queue.append(start)
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if free.has(next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	return {"free": free, "reached": reached}


func _rock_hit(hit: Dictionary) -> String:
	var body: StaticBody3D = _dive.get_node("Trench/RockColliders")
	if hit.is_empty() or hit.collider != body:
		return ""
	return body.shape_owner_get_owner(body.shape_find_owner(hit.shape)).name


## Drives the real vessel at half ahead for 15 s, then repeats with that rock's shape disabled.
func _drive(label: String, rock_name: String, start: Vector3, heading: float) -> void:
	var shape_node: CollisionShape3D = _dive.get_node("Trench/RockColliders/" + rock_name)
	var solid := await _run_leg(start, heading)
	shape_node.disabled = true
	var ghost := await _run_leg(start, heading)
	shape_node.disabled = false
	var gap: float = (solid.end as Vector3).distance_to(ghost.end)
	print("DRIVE %s: contacts %d, end %s, free end %s, final second moved %.2f m at actual_velocity %.2f m/s, %.1f m apart" % [label, solid.contacts, solid.end, ghost.end, solid.moved, solid.reported, gap])
	_check("%s: the sub touches the rock and is deflected or stopped" % label, solid.contacts > 0 and gap > 3.0)
	_check("%s: the hull never ends a tick inside the rock" % label, solid.inside == 0)


func _run_leg(start: Vector3, heading: float) -> Dictionary:
	_vessel.all_stop()
	_vessel.velocity = Vector3.ZERO
	_vessel.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(heading)), start)
	_vessel.reset_physics_interpolation()
	await _ticks(2)
	_vessel.step_detents(2, 0)
	var shape := BoxShape3D.new()
	shape.size = SUB_SIZE - Vector3.ONE * 0.2  # tolerate touching, not 10 cm of overlap
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var contacts := 0
	var inside := 0
	var late := Vector3.ZERO
	for tick in range(900):
		await physics_frame
		query.transform = _vessel.global_transform
		if not _space().intersect_shape(query, 1).is_empty():
			inside += 1
		if _vessel.get_slide_collision_count() > 0:
			contacts += 1
		if tick == 839:
			late = _vessel.global_position
	var end := _vessel.global_position
	var moved := late.distance_to(end)  # over the final second
	var reported := _vessel.actual_velocity.length()
	_vessel.all_stop()
	return {"end": end, "contacts": contacts, "inside": inside, "moved": moved, "reported": reported}


func _space() -> PhysicsDirectSpaceState3D:
	return _dive.get_world_3d().direct_space_state


func _ticks(count: int) -> void:
	for tick in range(count):
		await physics_frame


func _check(label: String, passed: bool) -> void:
	if passed:
		print("PASS %s" % label)
	else:
		_failures += 1
		printerr("FAIL %s" % label)
