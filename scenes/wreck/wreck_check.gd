extends SceneTree
## Standalone checks for Wreck.tscn. Wreck-local space; the shelf floor is at y = -4.
## Append `-- --capture-dir <folder>` in a rendered run to save headlight views.

const WRECK := preload("res://scenes/wreck/Wreck.tscn")
const SUB_SIZE := Vector3(2.96, 2.78, 5.82)
const PLATE := Vector3(4.5, 11.0, 1.68)

var _failures := 0
var _wreck: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_wreck = WRECK.instantiate()
	root.add_child(_wreck)
	for tick in range(3):
		await physics_frame
	_check_contract()
	_check_space()
	var args := OS.get_cmdline_user_args()
	var index := args.find("--capture-dir")
	if index >= 0 and index + 1 < args.size():
		await _capture_views(args[index + 1])
	print("Wreck check: %s" % ("PASS" if _failures == 0 else "%d FAILURE(S)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_contract() -> void:
	var marker := _wreck.get_node_or_null("SurveyPlate") as Marker3D
	_check("SurveyPlate is a root Marker3D at the plate with +Z outward", marker != null and marker.position.is_equal_approx(PLATE) and marker.basis.z.is_equal_approx(Vector3.BACK))
	var layers_ok := true
	var shapes := 0
	for body: StaticBody3D in _wreck.find_children("*", "StaticBody3D", true, false):
		layers_ok = layers_ok and body.collision_layer == 1 and body.collision_mask == 0
		shapes += body.find_children("*", "CollisionShape3D", false, false).size()
	_check("all bodies are static on layer 1 with no mask (%d shapes)" % shapes, layers_ok and shapes > 0)

	var bounds := AABB()
	var first := true
	for part: String in ["Hull", "SternSection", "BowSection"]:
		for mesh: MeshInstance3D in _wreck.get_node(part).find_children("*", "MeshInstance3D", false, false):
			var box := mesh.transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
	print("BOUNDS hull pieces %s to %s, size %s" % [bounds.position, bounds.end, bounds.size])
	_check("hull is roughly 55 m along X", bounds.size.x >= 52.0 and bounds.size.x <= 60.0)
	var all := bounds
	for mesh: MeshInstance3D in _wreck.find_children("*", "MeshInstance3D", true, false):
		all = all.merge(mesh.transform * mesh.get_aabb())
	print("BOUNDS with cover %s to %s" % [all.position, all.end])
	# Shelf is local x -60..60 (trench wall from x = 48 in world terms is x = 60 here), lip at z = -100.
	_check("footprint stays on the shelf and well short of the lip", all.position.x > -55.0 and all.end.x < 55.0 and all.position.z > -40.0 and all.end.z < 40.0)


func _check_space() -> void:
	var hit := _ray(PLATE + Vector3(0, 0, 12), PLATE)
	_check("nothing blocks the 12 m view onto the marker", hit.is_empty())
	hit = _ray(PLATE, PLATE + Vector3(0, 0, -1))
	_check("a collider sits just behind the marker", not hit.is_empty() and PLATE.z - (hit.position as Vector3).z < 0.1)
	for angle: float in [-20.0, 20.0]:
		var from := PLATE + Vector3(0, 0, 12).rotated(Vector3.UP, deg_to_rad(angle))
		_check("marker is visible from %d degrees off its normal" % int(angle), _ray(from, PLATE).is_empty())
	# Level sub heading -Z, from the approach to 5 m off the marker.
	_check("sub hull has a clear run from the approach to the plate", _sweep(Vector3(4.5, 10.7, 60), Vector3(4.5, 10.7, PLATE.z + 5.0)))
	_check("sub hull can pass through the bow break", _sweep(Vector3(16.3, 0.0, 14), Vector3(16.3, 0.0, -14)))
	# Cover: a sheltered point must be hidden from a point on the far side of the occluder.
	var cover := [
		["behind midsection", Vector3(-6, -1, 11), Vector3(-6, -1, -45)],
		["behind sail", Vector3(4.5, 10, 8), Vector3(4.5, 10, -45)],
		["behind west stack", Vector3(-34, 4, 25), Vector3(-34, 4, -20)],
		["behind drop stack", Vector3(-21, 4, -12), Vector3(-21, 4, -50)],
		["behind east stack", Vector3(32, 4, 26), Vector3(32, 4, -20)],
	]
	for entry: Array in cover:
		_check("line of sight is broken %s" % entry[0], not _ray(entry[2], entry[1]).is_empty())
		_check("sub fits %s" % entry[0], _sweep(entry[1], entry[1] + Vector3(0.01, 0, 0)))


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return _wreck.get_world_3d().direct_space_state.intersect_ray(query)


func _sweep(from: Vector3, to: Vector3) -> bool:
	var shape := BoxShape3D.new()
	shape.size = SUB_SIZE
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var space := _wreck.get_world_3d().direct_space_state
	var steps := maxi(1, ceili(from.distance_to(to) / 0.25))
	for step in range(steps + 1):
		query.transform = Transform3D(Basis.IDENTITY, from.lerp(to, float(step) / steps))
		var hits := space.intersect_shape(query, 1)
		if not hits.is_empty():
			print("  blocked at %s by %s" % [query.transform.origin, hits[0].collider.name])
			return false
	return true


func _capture_views(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.022, 0.046, 0.064)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.53, 0.63, 0.66)
	environment.ambient_light_energy = 0.24
	environment.fog_enabled = true
	environment.fog_light_color = environment.background_color
	environment.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)

	var floor_mesh := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(120, 1, 140)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.29, 0.34, 0.33)
	sand.roughness = 0.98
	slab.material = sand
	floor_mesh.mesh = slab
	floor_mesh.position = Vector3(0, -4.5, 20)
	root.add_child(floor_mesh)

	var camera := Camera3D.new()
	camera.fov = 78.0
	root.add_child(camera)
	camera.make_current()
	# Planned headlight: 28 m reach, 14 degree half-angle. Not yet part of the sub.
	var lamp := SpotLight3D.new()
	lamp.spot_range = 28.0
	lamp.spot_angle = 14.0
	lamp.spot_attenuation = 0.6
	lamp.light_energy = 6.0
	lamp.shadow_enabled = true
	camera.add_child(lamp)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-51, -32, 0)
	fill.light_color = Color(0.52, 0.71, 0.80)
	root.add_child(fill)

	# name, camera position, look target, exterior fill energy (0 = headlight only)
	var views := [
		["overview-plusz", Vector3(0, 26, 62), Vector3(0, 0, 0), 0.92],
		["overview-above", Vector3(1, 85, 6), Vector3(1, 0, -2), 0.92],
		["overview-drop-side", Vector3(-30, 20, -55), Vector3(0, 2, 0), 0.92],
		["approach-fill", Vector3(0, 21, 45), Vector3(2, 6, 0), 0.92],
		["beam-24m-sail", Vector3(4.5, 14, 25), Vector3(4.5, 10, 0), 0.0],
		["beam-12m-plate", Vector3(4.5, 11.3, 13.68), PLATE, 0.0],
		["beam-6m-plate", Vector3(4.5, 11.3, 7.68), PLATE, 0.0],
		["beam-break", Vector3(14, 4, 20), Vector3(15, -1, 0), 0.0],
		["beam-stern", Vector3(-27, 5, 20), Vector3(-23, 0, 0), 0.0],
	]
	for view: Array in views:
		camera.position = view[1]
		var up := Vector3.FORWARD if String(view[0]) == "overview-above" else Vector3.UP
		camera.look_at(view[2], up)
		fill.light_energy = view[3]
		lamp.visible = view[3] == 0.0
		environment.fog_enabled = not String(view[0]).begins_with("overview")
		for frame in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		var path := folder.path_join("%s.png" % view[0])
		if root.get_texture().get_image().save_png(path) != OK:
			_check("saved %s" % path, false)
		else:
			print("CAPTURE %s" % path)


func _check(label: String, passed: bool) -> void:
	if passed:
		print("PASS %s" % label)
	else:
		_failures += 1
		printerr("FAIL %s" % label)
