extends SceneTree
## Rendered frame times while the real walker walks loop 1, or eye-level stills.
## godot --path . --resolution 2560x1440 --disable-vsync --script res://scenes/station/station_perf.gd
## godot --path . --resolution 1280x720 --script res://scenes/station/station_perf.gd -- --captures

const FOLDER := "res://.godot/station/"
## Label, room stood in, doorway or point looked towards, metres back from the middle
## towards that point's opposite side, work lights.
const STILLS: Array = [
	["airlock_north", "airlock", "hub", 3.0, false],
	["hub_from_airlock", "hub", "radio", 6.0, false],
	["dining", "dining", "hub", -11.0, false],
	["lab", "wetlab", "hub", -8.0, false],
	["control", "radio", "hub", -7.0, false],
	["relic", "vault", "wetlab", -9.0, false],
	["storage", "stores", "airlock", -6.0, false],
	["generator", "power", "airlock", -7.0, false],
	["quarters", "quarters1", "dining", -6.0, false],
	["kitchen", "kitchen", "airlock", -11.0, false],
	["lounge", "dining", "common", -8.0, false],
]
## Label, room, compass bearing to look, metres from the middle that way.
const DARK_STILLS: Array = [
	["dark_dining", "dining", 270.0, -6.0], ["dark_hub", "hub", 0.0, -8.0], ["dark_airlock", "airlock", 180.0, -3.0],
	["dark_control", "radio", 0.0, -6.0], ["dark_lab", "wetlab", 90.0, -6.0], ["dark_relic", "vault", 45.0, -9.0],
	["dark_storage", "stores", 225.0, -4.0], ["dark_generator", "power", 135.0, -5.0], ["dark_quarters", "quarters1", 270.0, -3.0],
]
## Views of the new work: label, east, height, south, compass bearing, degrees up.
const VIEWS: Array = [
	["office", 0.0, 1.05, -57.0, 0.0, 0.0], ["dig", 8.0, 0.05, -76.0, 350.0, 8.0],
	["observatory", -26.0, 1.05, -32.0, 315.0, 8.0], ["observatory_up", -30.0, 1.05, -36.0, 300.0, 40.0],
	["outside_south", 0.0, 0.05, 66.0, 345.0, 4.0], ["dining_up", -30.0, 1.05, 0.0, 270.0, 25.0],
]

var _walk: StationWalk


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_walk = (load("res://scenes/station/StationWalk.tscn") as PackedScene).instantiate()
	root.add_child(_walk)
	for frame in range(60):
		await process_frame
	if "--captures" in OS.get_cmdline_user_args():
		await _captures()
	elif "--spots" in OS.get_cmdline_user_args():
		await _spots()
	else:
		await _walk_loop()
	quit()


func _captures() -> void:
	var base := _walk.base
	_walk.set_process_unhandled_input(false)
	await _save("outside")
	_walk._map.visible = true
	_walk._map.turning = false
	_walk.diver.place(_walk.base.centre_of("hub") + Vector3(5, 0.05, 5), 45.0)
	await _save("plan")
	_walk._map.turning = true
	_walk._map.queue_redraw()
	await _save("plan_turned")
	_walk._map.visible = false
	await _save_top_down()
	for still: Array in STILLS:
		var centre := base.centre_of(still[1])
		var way := Vector3.BACK if still[2] == "south" else Vector3.FORWARD
		if still[2] in StationLayout.ROOMS:
			way = (base.centre_of(still[2]) - centre).normalized()
		# Stand `back` metres from the middle: positive is away from what is looked at.
		var back: float = still[3]
		var feet := centre - way * back + Vector3.UP * 0.05
		if back < 0.0:
			# Just inside the doorway named, looking into the room.
			feet = centre + way * -back + Vector3.UP * 0.05
			way = -way
		_walk.diver.place(feet, rad_to_deg(atan2(way.x, -way.z)))
		await _save(still[0])
	_walk._hud.visible = false
	_walk.diver.toggle_lamp()
	for dark: bool in [false, true]:
		base.set_powered(not dark)
		for view: Array in VIEWS:
			_look_from(view)
			await _save(("dark_" if dark else "lit_") + String(view[0]))
	base.set_powered(true)
	_walk.diver.toggle_lamp()
	# Power off and helmet lamp off, then the same views lit for comparison.
	_walk._hud.visible = false
	_walk.diver.toggle_lamp()
	for dark: bool in [true, false]:
		base.set_powered(not dark)
		for still: Array in DARK_STILLS:
			var bearing := deg_to_rad(float(still[2]))
			var way := Vector3(sin(bearing), 0, -cos(bearing))
			var feet := base.centre_of(still[1]) + way * float(still[3]) + Vector3.UP * 0.05
			_walk.diver.place(feet, still[2])
			await _save(still[0] if dark else String(still[0]).replace("dark_", "lit_"))
		# Part way along the ported corridor from the airlock.
		_walk.diver.place(Vector3(0, 1.05, 20), 0.0)
		await _save("dark_corridor" if dark else "lit_corridor")


func _look_from(view: Array) -> void:
	_walk.diver.place(Vector3(view[1], view[2], view[3]), view[4])
	_walk.diver._look.y = deg_to_rad(view[5])
	_walk.diver._apply_look()


## A few seconds at each heavy viewpoint, power on: far quicker than the whole walk.
func _spots() -> void:
	_walk._hud.visible = false
	for view: Array in VIEWS:
		_look_from(view)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for frame in range(120):
			await process_frame
		var times := PackedFloat32Array()
		var began := Time.get_ticks_usec()
		var last := began
		while Time.get_ticks_usec() - began < 4_000_000:
			await process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		print("SPOT %-16s mean %.2f ms, 99th %.2f ms, worst %.2f ms" % [view[0], 4000.0 / times.size(),
			times[int(times.size() * 0.99)], times[-1]])


func _save(label: String) -> void:
	for frame in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(FOLDER + label + ".png")
	print("saved " + label)


func _walk_loop() -> void:
	var base := _walk.base
	if "--dark" in OS.get_cmdline_user_args():
		base.set_powered(false)
		_walk.diver.toggle_lamp()
	var nav := StationNav.new()
	await physics_frame
	nav.build(base, _walk.get_world_3d().direct_space_state, 0.6)
	_walk.diver.place(_walk.hatch_outside(), 0.0)
	_walk.use_hatch()
	# Leave the pointer free: this run needs no input.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var start := _walk.hatch_inside()
	var points := nav.path(StationNav.stops_for(base, start, StationWalk.LOOPS[1], start))
	for frame in range(120):
		await process_frame
	var times := PackedFloat32Array()
	var slow: Array[String] = []
	var index := 0
	var last := Time.get_ticks_usec()
	var began := last
	while index < points.size() - 1 or Vector2(points[index].x - _walk.diver.position.x, points[index].z - _walk.diver.position.z).length() > 0.5:
		var at := _walk.diver.global_position
		while index < points.size() - 1 and Vector2(points[index].x - at.x, points[index].z - at.z).length() < 0.5:
			index += 1
		var way := points[index] - at
		way.y = 0.0
		_walk.diver.drive = way.normalized()
		# Face the way being walked, turning no faster than a person looks.
		var ahead := points[mini(index + 8, points.size() - 1)] - at
		var now := Time.get_ticks_usec()
		var frame_ms := (now - last) / 1000.0
		last = now
		times.append(frame_ms)
		if frame_ms > 16.7:
			slow.append("%.1f ms at %.1f s near %s" % [frame_ms, (now - began) / 1000000.0, at])
		if Vector2(ahead.x, ahead.z).length() > 0.5:
			var yaw := atan2(-ahead.x, -ahead.z)
			_walk.diver._look.x = lerp_angle(_walk.diver._look.x, yaw, minf(frame_ms * 0.003, 1.0))
		if (now - began) > 480_000_000:
			printerr("walk did not finish")
			break
		await process_frame
	times.sort()
	var total := 0.0
	for value in times:
		total += value
	print("FRAMES %d over %.0f s: mean %.2f ms (%.0f fps), 99th %.2f ms, worst %.2f ms, over 16.7 ms: %d" % [times.size(),
		total / 1000.0, total / times.size(), 1000.0 * times.size() / total, times[int(times.size() * 0.99)], times[-1], slow.size()])
	for line in slow.slice(0, 30):
		print("  " + line)
	print("window %s, %s, %s" % [root.size, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()])


## The built station from straight above, roofs off, to compare with the plan.
func _save_top_down() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = StationMap.PLAN.size.y
	var middle := StationMap.PLAN.get_center()
	camera.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(middle.x, 150.0, middle.y))
	_walk.add_child(camera)
	var previous := root.get_camera_3d()
	camera.make_current()
	_walk.base.roofs.visible = false
	_walk._work_lights.visible = true
	_walk._hud.visible = false
	var environment: Environment = null
	for child in _walk.get_children():
		if child is WorldEnvironment:
			environment = (child as WorldEnvironment).environment
	environment.fog_enabled = false
	await _save("top_down")
	environment.fog_enabled = true
	_walk.base.roofs.visible = true
	_walk._work_lights.visible = false
	_walk._hud.visible = true
	previous.make_current()
	camera.queue_free()

