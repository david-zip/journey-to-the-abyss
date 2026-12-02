extends SceneTree

const DIVE := preload("res://scenes/dive/Dive.tscn")
const TICKS_PER_SECOND := 60
var _dive: PrototypeDive
var _sub: PrototypeVessel
var _failures := 0
var _capture_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var capture_arg := args.find("--capture-dir")
	if capture_arg >= 0 and capture_arg + 1 < args.size():
		_capture_dir = args[capture_arg + 1]
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	var diagnose := "--diagnose" in args
	if not diagnose:
		await _stopping()
		await _contacts()
		if "--presentation-only" not in args:
			await _sweep_budget()
			await _exploration_budget()
	var quiet := await _encounter(false)
	var sweep := await _encounter(true)
	if not diagnose:
		_check("Quiet run avoids close contact", quiet.nearest > 25.0 and quiet.probes == 0 and quiet.heard == 0)
		_check("Repeated sweeps reach the creature and it closes on the shelf",
			sweep.heard >= 3 and sweep.nearest < 22.0 and sweep.nearest < quiet.nearest)
		_check("The approach yields a close scope cue or hull probe", sweep.close_echoes > 0 or sweep.probes > 0)
	print("MECHANICS failures=%d" % _failures)
	quit(int(_failures > 0))


func _fresh() -> void:
	if is_instance_valid(_dive):
		_dive.queue_free()
		await process_frame
	_dive = DIVE.instantiate()
	root.add_child(_dive)
	current_scene = _dive
	_sub = _dive.vessel
	await _ticks(2)


func _stopping() -> void:
	await _fresh()
	for axis: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.DOWN, Vector3.UP]:
		var measures: Array[Vector2] = []
		for brake in [false, true]:
			_sub.all_stop()
			_sub.global_position = Vector3(-60, -200, 90)
			var start := _sub.global_position
			var starting_speed := 2.0 if absf(axis.y) > 0.5 else 4.0
			_sub.velocity = axis * starting_speed
			if brake:
				_sub.step_detents(int(axis.z * 2.0), int(-axis.y * 2.0))
			var elapsed := 0
			while elapsed < 360 and _sub.velocity.dot(axis) > 0.1:
				await physics_frame
				elapsed += 1
			var measurement := Vector2(elapsed / float(TICKS_PER_SECOND), (_sub.global_position - start).dot(axis))
			measures.append(measurement)
			print("STOP axis=%s start=%.1f brake=%s time=%.3f distance=%.3f" % [axis, starting_speed, brake, measurement.x, measurement.y])
		_check("Opposite thrust stops sooner and shorter along %s" % axis,
			measures[1].x > 0 and measures[1].x < measures[0].x and measures[1].y < measures[0].y)


func _contacts() -> void:
	for axis: Vector3 in [Vector3.DOWN, Vector3.RIGHT]:
		await _fresh()
		var floor_hit := axis == Vector3.DOWN
		_sub.global_position = Vector3(-60, -492, 100) if floor_hit else Vector3(-8, -475, 90)
		if not floor_hit:
			_sub.rotation.y = -PI / 2.0
		var events: Array[Dictionary] = []
		_sub.hull_contact.connect(func(kind: StringName, speed: float, normal: Vector3) -> void:
			events.append({"kind": kind, "speed": speed, "normal": normal})
		)
		var into_surface := Vector2i(0, -2) if floor_hit else Vector2i(2, 0)
		_sub.step_detents(into_surface.x, into_surface.y)
		var peak_up := 0.0
		var peak_back := 0.0
		var camera_rest := _sub.pilot_camera.position
		var captured := false
		for tick in range(480):
			await physics_frame
			peak_up = maxf(peak_up, _sub.pilot_camera.v_offset)
			peak_back = maxf(peak_back, _sub.pilot_camera.position.z - camera_rest.z)
			if not captured and not events.is_empty():
				_capture("floor-kick.png" if floor_hit else "wall-kick.png")
				captured = true
		print("CAMERA axis=%s upward=%.3f back=%.3f" % [axis, peak_up, peak_back])
		_check("Camera kick follows contact normal along %s" % axis,
			peak_up > 0.04 if floor_hit else peak_back > 0.10)
		_check("One initial firm hit and quiet sustained contact along %s" % axis,
			events.size() == 1 and events[0].kind == &"impact" and events[0].normal.dot(-axis) > 0.9
			and absf(_sub.actual_velocity.dot(axis)) < 0.02)
		_sub.step_detents(-2 * into_surface.x, -2 * into_surface.y)
		await _ticks(160)
		_sub.step_detents(2 * into_surface.x, 2 * into_surface.y)
		await _ticks(400)
		print("CONTACT axis=%s events=%s" % [axis, events])
		_check("Clearing and striking again re-arms sound along %s" % axis,
			events.size() == 2 and events[1].kind == &"impact")


func _sweep_budget() -> void:
	await _fresh()
	_enable_sweeps()
	_sub.step_detents(0, -2)
	await _wait_depth(475.0, true)
	var gate_depth := _sub.get_depth()
	print("SWEEP gate t=%.2f depth=%.2f charge=%.2f pulses=%d" % [
		_sub.sonar.clock, gate_depth, _sub.battery.charge, _sub.sonar.pulse_count])
	_check("Sweep reaches gate with power on a four-minute descent",
		_sub.online and absf(_sub.sonar.clock - 240.0) <= 15.0)
	_sub.step_detents(0, 4)
	while _sub.online and _sub.get_depth() > 8.0 and _sub.sonar.clock < 500.0:
		await physics_frame
	var climb_fraction := (gate_depth - _sub.get_depth()) / (gate_depth - 8.0)
	print("SWEEP end t=%.2f depth=%.2f charge=%.2f pulses=%d climb=%.1f%%" % [
		_sub.sonar.clock, _sub.get_depth(), _sub.battery.charge, _sub.sonar.pulse_count, climb_fraction * 100.0])
	_check("Sweep exhausts battery around halfway through separate climb",
		not _sub.online and climb_fraction >= 0.42 and climb_fraction <= 0.58 and _dive.outcome.is_empty())


func _exploration_budget() -> void:
	await _fresh()
	_sub.step_detents(0, -2)
	await _wait_depth(484.0, true)
	_sub.all_stop()
	await _ticks(180)
	_print_budget("arrive")
	for minute in range(30):
		_sub.step_detents(1 if minute % 2 == 0 else -1, 0)
		_sub.headlight.show()
		var ping := minute % 5 == 0
		if ping:
			_sub.sonar.aim.y = -75.0
			_sub.sonar.step(0, true, false, false, false, _sub.try_spend)
			_sub.sonar.step(0, false, false, false, true, _sub.try_spend)
		await _ticks(6 * TICKS_PER_SECOND)
		_sub.all_stop()
		_sub.headlight.hide()
		if ping:
			_sub.sonar.step(0, true, false, false, false, _sub.try_spend)
		await _ticks(54 * TICKS_PER_SECOND)
		if minute % 5 == 4:
			_print_budget("explore %d min" % (minute + 1))
	_check("Thirty minutes at shelf still leaves power for climb", _sub.online and _sub.sonar.pulse_count == 6)
	_sub.step_detents(0, 2)
	await _wait_depth(8.0, false)
	_sub.all_stop()
	_print_budget("surface")
	_check("The low-draw profile completes the powered climb independently of the survey",
		_sub.online and _sub.get_depth() <= 8.05 and _sub.battery.charge > 10.0 and _dive.outcome.is_empty())


func _print_budget(phase: String) -> void:
	print("LOW DRAW %s t=%.2f depth=%.2f charge=%.2f pulses=%d" % [
		phase, _sub.sonar.clock, _sub.get_depth(), _sub.battery.charge, _sub.sonar.pulse_count])


func _encounter(sweep: bool) -> Dictionary:
	await _fresh()
	var track := {"heard": 0, "clear": 0, "in_range": 0, "nearest": INF, "probes": 0, "close_echoes": 0}
	var sonar := _sub.sonar
	var creature := _dive.creature
	sonar.transmitted.connect(func(pulse: Dictionary) -> void:
		var distance: float = creature.global_position.distance_to(pulse.origin)
		var clear := sonar.ray(pulse.origin, creature.global_position, PrototypeSonar.EXTERIOR).is_empty()
		track.in_range += int(distance <= pulse.range)
		track.clear += int(clear and distance <= pulse.range)
		print("ENCOUNTER emitted id=%d t=%.2f depth=%.1f range_to_creature=%.1f clear=%s" % [
			pulse.id, pulse.time, _sub.get_depth(), distance, clear])
	)
	sonar.heard.connect(func(pulse: Dictionary) -> void:
		track.heard += 1
		print("ENCOUNTER heard id=%d t=%.2f creature=%s player=%s confidence=%.2f" % [
			pulse.id, sonar.clock, creature.global_position, _sub.global_position, creature.confidence])
	)
	creature.state_changed.connect(func(next: int) -> void:
		print("ENCOUNTER t=%.2f state=%s separation=%.2f" % [sonar.clock,
			AbyssCreature.State.keys()[next], creature.global_position.distance_to(_sub.global_position)])
	)
	creature.probed.connect(func(_normal: Vector3) -> void:
		track.probes += 1
		print("ENCOUNTER probe t=%.2f sub=%s" % [sonar.clock, _sub.global_position])
	)
	# Use the seated scope in rendered captures. Motion uses the same detents.
	_sub.cabin._change_seat()
	if sweep:
		_enable_sweeps()
	_sub.step_detents(0, -2)
	var close_returns := {}
	var departure := INF
	for tick in range(310 * TICKS_PER_SECOND):
		if departure == INF and _sub.get_depth() >= 475.0:
			_sub.all_stop()
			departure = sonar.clock + 4.0
		if absf(sonar.clock - departure) < 0.008:
			_sub.step_detents(1, 0)
		if _sub.longitudinal_detent != 0 and _sub.global_position.z <= 37.0:
			_sub.all_stop()
		track.nearest = minf(track.nearest, creature.global_position.distance_to(_sub.global_position))
		for mark in sonar.echoes:
			if mark.get("contact", false) and mark.range < 45.0 and not close_returns.has(mark.id):
				close_returns[mark.id] = true
				track.close_echoes += 1
				if track.close_echoes == 1:
					_capture("normal-dive-contact.png")
				print("ENCOUNTER scope id=%d t=%.2f range=%.2f" % [mark.id, sonar.clock, mark.range])
		await physics_frame
	print("ENCOUNTER sweep=%s pulses=%d in_range=%d unblocked=%d heard=%d closest=%.2f close_scope=%d probes=%d charge=%.2f" % [
		sweep, sonar.pulse_count, track.in_range, track.clear, track.heard, track.nearest, track.close_echoes,
		track.probes, _sub.battery.charge])
	return track


func _enable_sweeps() -> void:
	_sub.sonar.step(0.0, true, true, true, false, _sub.try_spend)


func _wait_depth(depth: float, down: bool) -> void:
	for tick in range(260 * TICKS_PER_SECOND):
		if (_sub.get_depth() >= depth if down else _sub.get_depth() <= depth):
			return
		await physics_frame


func _ticks(count: int) -> void:
	for tick in range(count):
		await physics_frame


func _capture(name: String) -> void:
	if _capture_dir.is_empty():
		return
	RenderingServer.force_draw()
	RenderingServer.force_sync()
	var image := root.get_texture().get_image()
	_check("Render " + name, image != null and image.save_png(_capture_dir.path_join(name)) == OK)


func _check(message: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	_failures += int(not ok)
