extends SceneTree
## Open-world terrain checks:
## godot --headless --path . --script res://tests/world_check.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + what)


func _run() -> void:
	var data := WorldData.new()
	_check(data.is_complete(), "baked grid matches its description")
	_check(data.biome_names.size() == data.colors.size(), "every biome has a ground colour")
	var world: OpenWorld = (load("res://scenes/world/OpenWorld.tscn") as PackedScene).instantiate()
	var started := Time.get_ticks_msec()
	root.add_child(world)
	print("scene ready in %d ms, %d tiles" % [Time.get_ticks_msec() - started, world.terrain.built.size()])
	await physics_frame
	await physics_frame
	var floor_under := data.floor_y(0, 0)
	_check(floor_under < -12.0 and floor_under > -30.0, "start seabed is shallow, was %.1f" % floor_under)
	_check(world.vessel.global_position.y - floor_under > 4.0, "sub starts clear of the seabed")

	# The seabed follows the plan along the cable: a gentle fall to the chasm lip.
	var points: Array = data.cable
	var steepest := 0.0
	var previous := data.floor_y(points[0][0], -points[0][1])
	for index in range(points.size() - 1):
		var from := Vector2(points[index][0], points[index][1])
		var to := Vector2(points[index + 1][0], points[index + 1][1])
		var steps := ceili(from.distance_to(to) / 50.0)
		for step in range(1, steps + 1):
			var at := from.lerp(to, float(step) / steps)
			var here := data.floor_y(at.x, -at.y)
			steepest = maxf(steepest, absf(here - previous) / (from.distance_to(to) / steps))
			previous = here
	print("steepest 50 m stretch along the cable: %.0f%%" % (steepest * 100.0))
	_check(steepest < 0.55, "no sudden wall along the cable")
	_check(previous < -150.0, "the cable ends deep, at the chasm")
	_check(data.floor_y(-150, -1980) < -450.0, "the chasm is deep")
	_check(data.floor_y(-170, -2400) < -215.0 and data.floor_y(-170, -2400) > -250.0, "the overhang bench is level with the lip")
	_check(data.floor_y(-170, -2800) > -150.0, "rock rises behind the overhang bench")

	# No walls: out past every side, the ground stays well under the surface.
	var risen := 0
	for distance in range(1800, 4200, 100):
		for across in range(-1500, 1300, 200):
			for at: Vector2 in [Vector2(-distance - 600, across), Vector2(distance + 300, across), Vector2(across, -distance)]:
				if data.floor_y(at.x, -at.y) > -4.0:
					risen += 1
	_check(risen == 0, "the map is open on the west, east and south (%d raised samples)" % risen)
	world.vessel.set_physics_process(false)
	world.terrain.build_all(Vector3(6000, -30, 0))
	var out_there: Dictionary = world.terrain.built.get(world.terrain.tile_of(6000, 0), {})
	_check(out_there.get("near", false), "ground still exists far past the baked map")
	world.vessel.set_physics_process(true)
	_check(data.floor_y(-150, -1690) > -235.0, "the cable station stands on the near side of the chasm")

	# Collision under each start matches the drawn heights.
	var space := world.get_world_3d().direct_space_state
	for start: Array in OpenWorld.STARTS:
		world.jump_to(start[0])
		await physics_frame
		await physics_frame
		var at: Vector2 = start[1]
		var worst := 0.0
		var misses := 0
		for offset: Vector2 in [Vector2(1, 1), Vector2(37, -21), Vector2(-90, 55), Vector2(140, 130)]:
			var x := at.x + offset.x
			var z := -at.y + offset.y
			var query := PhysicsRayQueryParameters3D.create(Vector3(x, 20, z), Vector3(x, -900, z), 1)
			var skip: Array[RID] = [world.vessel.get_rid()]
			var hit: Dictionary = {}
			# Look past rocks and landmarks to the ground under them.
			for attempt in range(8):
				query.exclude = skip
				hit = space.intersect_ray(query)
				if hit.is_empty() or (hit.collider as Node).name == &"Ground":
					break
				skip.append(hit.rid)
			if hit.is_empty():
				misses += 1
			else:
				worst = maxf(worst, absf(hit.position.y - data.floor_y(x, z)))
		_check(misses == 0, "%s: ground is solid (%d misses)" % [start[0], misses])
		_check(worst < 4.0, "%s: collision follows the terrain (worst %.1f m)" % [start[0], worst])
		_check(world.terrain.built.size() < 80, "%s: tile count stays bounded (%d)" % [start[0], world.terrain.built.size()])

	# Travelling builds ahead one tile at a time and frees what is behind.
	world.jump_to("start")
	world.set_physics_process(false)
	world.vessel.set_physics_process(false)
	var slowest := 0.0
	var deepest_queue := 0
	var uncovered := 0
	var z := 0.0
	while z > -1500.0:
		# 11 m/s, the boost speed, at 60 ticks a second.
		z -= 11.0 / 60.0
		var before := Time.get_ticks_usec()
		world.terrain.update(Vector3(0, -30, z))
		slowest = maxf(slowest, (Time.get_ticks_usec() - before) / 1000.0)
		deepest_queue = maxi(deepest_queue, world.terrain.pending())
		var here: Dictionary = world.terrain.built.get(world.terrain.tile_of(0, z), {})
		if not here.get("near", false):
			uncovered += 1
	print("slowest streaming step %.1f ms, longest queue %d, %d tiles at the end" % [slowest, deepest_queue, world.terrain.built.size()])
	_check(uncovered == 0, "the tile underfoot is always solid at boost speed")
	_check(world.terrain.built.size() < 80, "tiles behind are freed")

	# Every start leaves the sub clear of rocks, landmarks and wrecks.
	for start: Array in OpenWorld.STARTS:
		world.jump_to(start[0])
		await physics_frame
		await physics_frame
		var box := BoxShape3D.new()
		box.size = Vector3(4, 3.5, 7)
		var overlap := PhysicsShapeQueryParameters3D.new()
		overlap.shape = box
		overlap.transform = world.vessel.global_transform
		overlap.collision_mask = 1
		overlap.exclude = [world.vessel.get_rid()]
		_check(space.intersect_shape(overlap, 1).is_empty(), "%s: the sub starts in open water" % start[0])
	_check(world.features.get_node_or_null("GreatWreck") != null, "the great wreck is placed")
	_check(world.features.get_node_or_null("CableLooseEnd") != null, "the cable ends snapped")
	_check(world.features.get_node_or_null("FarCableLooseEnd") != null, "the far half starts snapped")
	var buried := 0
	for point: Array in data.far_cable:
		if data.floor_y(point[0], -point[1]) < -260.0:
			buried += 1
	_check(buried == 0, "the far cable stays on the overhang shelf, out of the chasm")
	var station_end: Array = data.cable[-1]
	var named := false
	for landmark: Array in data.landmarks:
		if landmark[0] == "Broken cable station":
			named = landmark[1] == station_end[0] and landmark[2] == station_end[1]
	_check(named, "the cable runs into its anchor station")
	await physics_frame
	var cave_space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var hull := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.96, 2.78, 5.82)
	hull.shape = box
	hull.collision_mask = 1
	var blocked := PackedStringArray()
	for entry: Array in world.cave.meta.starts:
		hull.transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(entry[4])), Vector3(entry[1], entry[2], -entry[3]))
		if not cave_space.intersect_shape(hull, 1).is_empty():
			blocked.append(entry[0])
	_check(blocked.is_empty(), "the sub is clear at every cavern jump %s" % ", ".join(blocked))
	# The sub's box, carried along the cable a little above it.
	var path: Array = world.cave.meta.cable
	var snags := PackedStringArray()
	for index in range(path.size() - 1):
		var from: Vector3 = world.cave.point(path[index])
		var to: Vector3 = world.cave.point(path[index + 1])
		var along := Vector3(to.x - from.x, 0, to.z - from.z)
		if along.length() < 0.1:
			continue
		var fits := false
		# The higher lifts clear the ledges where a passage drops into a chamber.
		for lift: float in [4.0, 6.0, 8.0, 11.0, 15.0, 19.0]:
			hull.transform = Transform3D(Basis.looking_at(along), from + Vector3.UP * lift)
			if cave_space.intersect_shape(hull, 1).is_empty():
				fits = true
				break
		if not fits:
			snags.append("%d/%d" % [roundi(from.x), roundi(-from.z)])
	_check(snags.is_empty(), "there is room for the sub along the whole cave cable %s" % ", ".join(snags.slice(0, 12)))
	var ruins: Node = world.cave.get_node("Ruins")
	var missing := PackedStringArray()
	for index in range(world.cave.meta.sites.size()):
		var kind: String = world.cave.meta.sites[index][0]
		# Lamps, lights and the ring are made of separately named parts.
		if kind.ends_with("lamp") or kind == "ring":
			continue
		if ruins.get_node_or_null("%s%d" % [kind.to_pascal_case(), index]) == null:
			missing.append(kind)
	_check(missing.is_empty(), "everything left in the cave is placed %s" % ", ".join(missing))
	_check(ruins.get_node_or_null("RingLimb6") != null and ruins.get_node_or_null("ShaftSigns") != null, "the ring and the writing down the shaft are there")
	var join: Array = data.far_cable[-1]
	var outside_end := Vector3(join[0], data.floor_y(join[0], -join[1]) + 0.4, -join[1])
	_check(outside_end.distance_to(world.cave.point(path[0])) < 0.6, "the two halves of the far cable meet at the mouth, %.2f m apart" % outside_end.distance_to(world.cave.point(path[0])))
	var sunk := PackedStringArray()
	for index in range(12, path.size()):
		var at: Vector3 = world.cave.point(path[index])
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at, 1)
		ray.hit_back_faces = true
		var hit := cave_space.intersect_ray(ray)
		var body: String = String((hit.collider as Node).name) if not hit.is_empty() else ""
		if (body.begins_with("Cave") or body.begins_with("Portal")) and hit.position.y - at.y > 0.5:
			sunk.append("%d/%d" % [roundi(at.x), roundi(-at.z)])
	_check(sunk.is_empty(), "the cave cable is not sunk into the rock (%d points) %s" % [sunk.size(), ", ".join(sunk.slice(0, 10))])
	var growth: WorldGrowth = world.cave.growth
	_check(growth.instance_count > 3000 and growth.instance_count < 12000, "the cave growth is plentiful but bounded: %d" % growth.instance_count)
	var bare := PackedStringArray()
	for chamber: Array in world.cave.meta.chambers:
		var found := false
		for at: Vector3 in growth.spots:
			if Vector2((at.x - chamber[1]) / chamber[4], (-at.z - chamber[3]) / chamber[5]).length() < 1.0 and absf(at.y - chamber[2]) < 60.0:
				found = true
				break
		if not found:
			bare.append(chamber[0])
	_check(bare.is_empty(), "every chamber has growth %s" % ", ".join(bare))
	var crowding := 0
	for at: Vector3 in growth.spots:
		for index in range(0, path.size(), 2):
			if at.distance_squared_to(world.cave.point(path[index])) < 4.0:
				crowding += 1
				break
	_check(crowding == 0, "growth leaves the cable clear: %d on it" % crowding)
	var strays := 0
	for hybrid: Array in growth.hybrids:
		var at: Vector3 = hybrid[1]
		if at.y > -345.0 or -at.z < 3140.0:
			strays += 1
	_check(growth.hybrids.size() >= 20 and strays == 0, "the hybrids lie only at the far end: %d, %d elsewhere" % [growth.hybrids.size(), strays])
	var stools := growth.find_children("*", "StaticBody3D", true, false).size()
	_check(stools >= 20, "the giant mushrooms are solid: %d" % stools)
	var base: WorldBase = world.cave.base
	var missing_rooms := PackedStringArray()
	for key: String in WorldBase.ROOMS:
		if base.get_node_or_null("Room_" + key) == null:
			missing_rooms.append(key)
	_check(WorldBase.ROOMS.size() >= 20 and missing_rooms.is_empty(), "all %d rooms of the base are built %s" % [WorldBase.ROOMS.size(), ", ".join(missing_rooms)])
	_check(base.get_node_or_null("Roofs/Glass_garden") != null and base.get_node_or_null("Roofs/Glass_vault") != null,
		"the two glass domes are there")
	_check(absf(world.cave.meta.base[1] + 628.0) < 3.0, "the base stands on levelled ground")
	await physics_frame
	_walk_base(world, base)
	var cable_end: Vector3 = world.cave.point(path[-1])
	_check(cable_end.y < -580.0 and Vector2(cable_end.x - world.cave.meta.base[0], -cable_end.z - world.cave.meta.base[2]).length() < 110.0,
		"the cable ends at the base")
	_check(world.cave.contains(cable_end + Vector3.UP * 6.0, data), "the base chamber counts as indoors")
	var outposts: Node = world.get_node("Outposts")
	var unbuilt := PackedStringArray()
	var surfacing := PackedStringArray()
	for index in range(data.outposts.size()):
		var entry: Array = data.outposts[index]
		var node := outposts.get_node_or_null("Outpost%d" % index)
		if node == null:
			unbuilt.append(entry[0])
			continue
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			var bounds: AABB = (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).mesh.get_aabb()
			if bounds.end.y > -1.0:
				surfacing.append(entry[0])
				break
	_check(data.outposts.size() == 5 and unbuilt.is_empty(), "all five outposts are built %s" % ", ".join(unbuilt))
	_check(surfacing.is_empty(), "no outpost breaks the surface %s" % ", ".join(surfacing))
	var sub_box := BoxShape3D.new()
	sub_box.size = Vector3(2.96, 2.78, 5.82)
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = sub_box
	probe.collision_mask = 1
	var crowded := PackedStringArray()
	for index in range(data.outposts.size()):
		world.jump_to_outpost(index)
		await physics_frame
		await physics_frame
		probe.transform = world.vessel.global_transform
		if not world.get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty():
			crowded.append(data.outposts[index][0])
	_check(crowded.is_empty(), "the sub is clear at every outpost jump %s" % ", ".join(crowded))
	var inside: Vector3 = world.cave.point(path[path.size() / 2])
	_check(world.cave.contains(inside + Vector3.UP * 5.0, data), "the cavern counts as indoors")
	_check(not world.cave.contains(Vector3(0, -15, 0), data), "the start does not")
	var found := 0
	var breaking: Array[String] = []
	for child in world.features.get_children():
		if not child.name.begins_with("Wreck"):
			continue
		found += 1
		var mesh := child.get_child(child.get_child_count() - 1) as MeshInstance3D
		if mesh.mesh.get_aabb().end.y > -0.5:
			breaking.append(child.name)
	_check(found == data.wrecks.size() and found == WorldFeatures.SHIPS.size(), "every wreck site has a ship (%d)" % found)
	_check(breaking.is_empty(), "no wreck sticks out of the water: %s" % ", ".join(breaking))
	_check(world.features.get_child_count() > data.landmarks.size() + data.wrecks.size(), "landmarks and wrecks are placed")

	print("world_check: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## Floods a person-sized shape through the base from the airlock, to prove that every
## room can be walked to and that nothing opens onto the water at floor level.
func _walk_base(world: Node3D, base: WorldBase) -> void:
	var person := CapsuleShape3D.new()
	person.radius = 0.35
	person.height = 1.6
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = person
	probe.collision_mask = 1
	var space := world.get_world_3d().direct_space_state
	var origin := base.centre_of("hub")
	var step := 0.6
	var start := base.centre_of("airlock") - origin
	var first := Vector2i(roundi(start.x / step), roundi(start.z / step))
	var seen: Dictionary = {first: true}
	var queue: Array[Vector2i] = [first]
	var reached: Dictionary = {}
	var leaked := false
	while not queue.is_empty() and not leaked:
		var cell: Vector2i = queue.pop_back()
		var at := origin + Vector3(cell.x * step, 0.95, cell.y * step)
		for key: String in WorldBase.ROOMS:
			var middle := base.centre_of(key)
			if Vector2(at.x - middle.x, at.z - middle.z).length() < base.radius_of(key) * 0.7:
				reached[key] = true
		for next: Vector2i in [cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN]:
			if seen.has(next):
				continue
			seen[next] = true
			if Vector2(next).length() * step > 190.0:
				leaked = true
				break
			probe.transform = Transform3D(Basis.IDENTITY, origin + Vector3(next.x * step, 0.95, next.y * step))
			if space.intersect_shape(probe, 1).is_empty():
				queue.append(next)
	var unreached := PackedStringArray()
	for key: String in WorldBase.ROOMS:
		if not reached.has(key):
			unreached.append(key)
	_check(not leaked, "the base is closed to the water at floor level")
	_check(unreached.is_empty(), "every room can be walked to from the airlock %s" % ", ".join(unreached))

