extends SceneTree
## Rock collision and route checks, run inside the full dive.

const DIVE := preload("res://scenes/dive/Dive.tscn")
const LARGE := ["RidgeNorth", "RidgeSouth", "LipRock01", "LipRock02", "LipRock03", "ShelfRock05"]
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
	# name, start, heading in degrees (0 faces -Z, -90 faces +X)
	await _drive("head-on into ShelfRock05", "ShelfRock05", Vector3(-25, -498, 150), 0.0)
	await _drive("into the RidgeNorth face", "RidgeNorth", Vector3(-55, -493, 72), -90.0)
	await _drive("glancing RidgeNorth", "RidgeNorth", Vector3(-55, -493, 94), -65.0)
	print("Rock check: %s" % ("PASS" if _failures == 0 else "%d FAILURE(S)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_shapes() -> void:
	var body: StaticBody3D = _dive.get_node("Trench/RockColliders")
	_check("rock body is on layer 1 with no mask", body.collision_layer == 1 and body.collision_mask == 0)
	_check("only the six large rocks have shapes", body.get_child_count() == LARGE.size())
	for rock_name: String in LARGE:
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
		var owner_name := ""
		if not hit.is_empty() and hit.collider == body:
			owner_name = body.shape_owner_get_owner(body.shape_find_owner(hit.shape)).name
		_check("a ray is blocked by %s" % rock_name, owner_name == rock_name)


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


## Drives the real vessel at half ahead for 15 s, then repeats with that rock's shape disabled.
func _drive(label: String, rock_name: String, start: Vector3, heading: float) -> void:
	var shape_node: CollisionShape3D = _dive.get_node("Trench/RockColliders/" + rock_name)
	var solid := await _run_leg(start, heading)
	shape_node.disabled = true
	var ghost := await _run_leg(start, heading)
	shape_node.disabled = false
	var gap: float = (solid.end as Vector3).distance_to(ghost.end)
	print("DRIVE %s: contacts %d, end %s, free end %s, final second moved %.2f m at reported %.2f m/s, %.1f m apart" % [label, solid.contacts, solid.end, ghost.end, solid.moved, solid.reported, gap])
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
	var reported := _vessel.velocity.length()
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
