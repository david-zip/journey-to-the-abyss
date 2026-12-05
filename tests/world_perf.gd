extends SceneTree
## Open-world frame times while moving, with optional stills (needs a window):
## godot --path . --resolution 2560x1440 --disable-vsync --script res://tests/world_perf.gd
## Add `-- --capture-dir <folder>` to also save a picture at each start.
## Add `-- --trial-spots` for a short kelp, chasm and cavern pass with active sonar.

const SECONDS := 6.0
const SPEED := 11.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--capture-dir")
	var folder := args[index + 1] if index >= 0 else ""
	var world: OpenWorld = (load("res://scenes/world/OpenWorld.tscn") as PackedScene).instantiate()
	root.add_child(world)
	await process_frame
	var trial := "--trial-spots" in args
	var starts: Array[String] = ["kelp", "chasm", "cathedral"]
	if not trial:
		starts.clear()
		for entry: Array in OpenWorld.STARTS:
			starts.append(entry[0])
	for start in starts:
		world.jump_to(start)
		var sonar := world.vessel.sonar
		if trial:
			world.vessel.headlight.visible = start == "cathedral"
			sonar.powered = true
			sonar.automatic = true
			sonar.full_sweep = true
			sonar.deadline = sonar.clock + 2.0
		for frame in range(30):
			await process_frame
		if folder != "":
			root.get_texture().get_image().save_png("%s/%s.png" % [folder, start])
		var times := PackedFloat32Array()
		var began := Time.get_ticks_usec()
		var last := began
		var from := world.vessel.global_position
		var direction := -world.vessel.global_basis.z
		# Carry the camera through a local stretch at a repeatable rate.
		var carry := func() -> void:
			var speed := 4.0 if trial else SPEED
			var at := world.vessel.global_position + direction * speed / Engine.physics_ticks_per_second
			if start != "cathedral":
				at.y = maxf(from.y, world.data.floor_y(at.x, at.z) + 6.0)
			world.vessel.velocity = Vector3.ZERO
			world.vessel.global_position = at
		physics_frame.connect(carry)
		while Time.get_ticks_usec() - began < SECONDS * 1000000.0:
			await process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		physics_frame.disconnect(carry)
		times.sort()
		var total := 0.0
		var slow := 0
		for time in times:
			total += time
			if time > 16.7:
				slow += 1
		print("%-9s %4.0f fps mean, p99 %5.1f ms, worst %5.1f ms, %d over 16.7 ms, %d triangles" % [
			start, 1000.0 * times.size() / total, times[int(times.size() * 0.99)], times[times.size() - 1], slow,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
