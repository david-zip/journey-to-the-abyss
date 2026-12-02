extends SceneTree

const DIVE := preload("res://scenes/dive/Dive.tscn")

var _failures := 0
var _capture_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var capture_arg := args.find("--capture-dir")
	if capture_arg >= 0 and capture_arg + 1 < args.size():
		_capture_dir = args[capture_arg + 1]
		if DirAccess.make_dir_recursive_absolute(_capture_dir) != OK:
			_fail("could not create capture directory")
	await _check_controls()
	await _check_cruise()
	print("M1 smoke: %s" % ("PASS" if _failures == 0 else "%d FAILURE(S)" % _failures))
	quit(0 if _failures == 0 else 1)


func _new_dive() -> PrototypeVessel:
	var dive := DIVE.instantiate()
	root.add_child(dive)
	current_scene = dive
	var vessel: PrototypeVessel = dive.get_node("Submarine")
	if not vessel.cabin.controls_captured:
		_fail("initial cabin capture")
	# In a scripted rendered launch the first native focus event may follow _ready().
	await _ticks(4)
	vessel.cabin.capture_controls()
	return vessel


func _check_controls() -> void:
	var vessel := await _new_dive()
	var cabin := vessel.cabin
	var camera: Camera3D = cabin.get_node("PilotCamera")
	var walker: CharacterBody3D = cabin.get_node("WalkProxy/Walker")
	var walk_start := walker.position
	await _ticks(1)
	_check("normal start is walking at 8 m", not cabin.seated and is_equal_approx(vessel.get_depth(), 8.0))
	_key(KEY_S, true)
	await _ticks(12)
	_key(KEY_S, false)
	await _ticks(1)
	_check("WASD moves the cabin walker without stepping a throttle", walker.position.z > walk_start.z + 0.25 and vessel.longitudinal_detent == 0)
	_key(KEY_W, true)
	await _ticks(12)
	_key(KEY_W, false)
	await _tap(KEY_F)
	_check("F seats a walking player in reach", cabin.seated)
	_key(KEY_W, true)
	await _ticks(1)
	_key(KEY_W, true, true)
	await _ticks(4)
	_check("held W and keyboard echo step only once", vessel.longitudinal_detent == 1)
	_key(KEY_W, false)
	await _ticks(1)
	_check("releasing W preserves the ahead detent", vessel.longitudinal_detent == 1)
	await _tap(KEY_CTRL)
	await _tap(KEY_CTRL)
	await _ticks(140)
	_check("released Ctrl preserves half-down and reaches 2 m/s", vessel.vertical_detent == -2 and absf(vessel.velocity.y + 2.0) < 0.04)

	var initial_heading := vessel.rotation.y
	_mouse(Vector2(140, -95))
	_mouse(Vector2(140, -95))
	await _ticks(2)
	var look_rotation := camera.rotation
	await _ticks(24)
	_check("Seated mouse freely looks and holds its view without changing heading",
		look_rotation.length() > 0.15 and camera.rotation.is_equal_approx(look_rotation)
		and is_equal_approx(vessel.rotation.y, initial_heading))
	_key(KEY_A, true)
	_mouse(Vector2(-70, 20))
	await _ticks(12)
	_check("Held A steers while the mouse changes the view",
		vessel.rotation.y > initial_heading + 0.06 and not camera.rotation.is_equal_approx(look_rotation))

	await _tap(KEY_P)
	_button(MOUSE_BUTTON_RIGHT, true)
	await _ticks(2)
	var held_heading := vessel.rotation.y
	var aim_view := camera.rotation
	_mouse(Vector2(85, -110))
	await _ticks(12)
	_check("Directional aim holds the camera and heading while moving sonar aim",
		cabin.aiming and vessel.sonar.aim.length() > 5.0
		and camera.rotation.is_equal_approx(aim_view) and is_equal_approx(vessel.rotation.y, held_heading))
	var stored_aim := vessel.sonar.aim
	_button(MOUSE_BUTTON_RIGHT, false)
	await _ticks(2)
	_check("Releasing sonar aim retains the former view with held steering blocked",
		not cabin.aiming and camera.rotation.is_equal_approx(aim_view) and is_equal_approx(vessel.rotation.y, held_heading))
	_mouse(Vector2(40, 22))
	await _ticks(3)
	_check("Mouse look resumes with the sonar aim held at its last position",
		not camera.rotation.is_equal_approx(aim_view) and is_equal_approx(vessel.rotation.y, held_heading)
		and vessel.sonar.aim.is_equal_approx(stored_aim))
	_key(KEY_A, false)
	_key(KEY_A, true)
	await _ticks(8)
	_check("Fresh turn press restores steering after sonar aim", vessel.rotation.y > held_heading + 0.03)
	_key(KEY_A, false)
	await _tap(KEY_C)
	_button(MOUSE_BUTTON_RIGHT, true)
	aim_view = camera.rotation
	_mouse(Vector2(30, 22))
	await _ticks(3)
	_check("Full Sweep leaves default mouse look available with right mouse held",
		not cabin.aiming and not camera.rotation.is_equal_approx(aim_view))
	_button(MOUSE_BUTTON_RIGHT, false)
	await _tap(KEY_P)
	await _ticks(90)
	var settled_heading := vessel.rotation.y
	await _ticks(12)
	_check("heading settles after releasing turn", is_equal_approx(vessel.rotation.y, settled_heading))
	_key(KEY_A, true)
	_key(KEY_D, true)
	await _ticks(8)
	_check("opposing turn inputs cancel", is_equal_approx(vessel.rotation.y, settled_heading))
	_key(KEY_A, false)
	_key(KEY_D, false)

	var blocker := _block_exit(cabin)
	await _ticks(2)
	await _tap(KEY_F)
	_check("a blocked exit leaves the player seated", cabin.seated and cabin.seat_exit_blocked)
	blocker.queue_free()
	await _ticks(2)
	_key(KEY_W, true)
	await _ticks(1)
	var depth_before_exit := vessel.get_depth()
	await _tap(KEY_F)
	await _ticks(6)
	_check("seat exit keeps detents, forward motion and descent", not cabin.seated and vessel.longitudinal_detent == 2 and vessel.vertical_detent == -2 and vessel.velocity.length() > 2.0 and vessel.get_depth() > depth_before_exit + 0.1)
	_check("moving vessel maps the stationary cabin feet to the camera", camera.global_position.is_equal_approx(vessel.to_global(walker.position + Vector3.UP * SubmarineCabin.EYE_HEIGHT)))
	await _tap(KEY_F)
	_check("reseating with W held does not step the detent", cabin.seated and vessel.longitudinal_detent == 2)
	_key(KEY_W, true, true)
	await _ticks(1)
	_check("a repeat after reseating remains inert", vessel.longitudinal_detent == 2)
	_key(KEY_W, false)

	root.focus_exited.emit()
	var depth_before_focus_loss := vessel.get_depth()
	await _ticks(8)
	_check("focus loss releases capture and preserves latched motion", not cabin.controls_captured and vessel.get_depth() > depth_before_focus_loss + 0.1 and vessel.vertical_detent == -2)
	_key(KEY_S, true)
	_key(KEY_S, false)
	_click()
	await _ticks(1)
	_check("recapture does not consume background keys as commands", cabin.controls_captured and vessel.longitudinal_detent == 2)
	var recaptured_view := camera.rotation
	_mouse(Vector2(120, 80))
	await _ticks(2)
	_check("Recapture discards the first mouse delta", camera.rotation.is_equal_approx(recaptured_view))
	_mouse(Vector2(45, 15))
	await _ticks(2)
	_check("Freelook resumes on the next mouse delta", not camera.rotation.is_equal_approx(recaptured_view))
	await _tap(KEY_ESCAPE)
	_check("Escape releases capture", not cabin.controls_captured)
	_click()
	await _ticks(1)

	_key(KEY_W, true)
	_key(KEY_S, true)
	await _ticks(1)
	_check("opposing throttle presses in one tick cancel", vessel.longitudinal_detent == 2)
	_key(KEY_W, false)
	_key(KEY_S, false)
	var before_stop := vessel.velocity
	var depth_before_stop := vessel.get_depth()
	_key(KEY_W, true)
	await _tap(KEY_SPACE)
	_key(KEY_W, false)
	_check("Space clears both latches before propulsion but preserves a coast", vessel.longitudinal_detent == 0 and vessel.vertical_detent == 0 and vessel.velocity.length() > 0.1 and vessel.velocity.length() < before_stop.length())
	await _ticks(540)
	var settled_depth := vessel.get_depth()
	await _ticks(18)
	_check("powered all-stop descends slightly then holds a hover", vessel.velocity.is_zero_approx() and settled_depth > depth_before_stop and is_equal_approx(vessel.get_depth(), settled_depth))
	print("STOP depth %.2f m -> %.2f m" % [depth_before_stop, settled_depth])
	await _tap(KEY_S)
	await _tap(KEY_SHIFT)
	await _ticks(120)
	_check("S and Shift command reverse and ascent", vessel.longitudinal_detent == -1 and vessel.vertical_detent == 1 and vessel.velocity.dot(vessel.global_basis.z) > 0.8 and vessel.velocity.y > 0.7)
	for step in range(4):
		await _tap(KEY_SHIFT)
	await _ticks(420)
	_check("full ascent clamps its detent and keeps the hull submerged", vessel.vertical_detent == 3 and is_equal_approx(vessel.get_depth(), vessel.tuning.surface_clearance) and is_zero_approx(vessel.velocity.y))
	vessel.battery.charge = 0.0
	await _ticks(2)
	var blackout_view := camera.rotation
	_mouse(Vector2(45, -50))
	_mouse(Vector2(45, -50))
	await _ticks(3)
	_check("Blackout retains seated mouse look", not vessel.online and cabin.seated
		and not camera.rotation.is_equal_approx(blackout_view))
	current_scene.queue_free()
	await process_frame


func _check_cruise() -> void:
	var vessel := await _new_dive()
	await _tap(KEY_F)
	if not _capture_dir.is_empty():
		_mouse(Vector2(0, -130))
		_mouse(Vector2(0, -130))
		await _ticks(4)
		_capture("surface.png")
		var pitch_pixels := vessel.pilot_camera.rotation_degrees.x / vessel.tuning.mouse_degrees_per_pixel
		_mouse(Vector2(0, pitch_pixels))
		await _ticks(4)
	await _tap(KEY_CTRL)
	_key(KEY_CTRL, true)
	var elapsed_ticks := 0
	var gate := vessel.tuning.descent_gate_depth
	var tick_rate := Engine.physics_ticks_per_second
	while vessel.get_depth() < gate and elapsed_ticks <= 255 * tick_rate:
		await physics_frame
		elapsed_ticks += 1
		if elapsed_ticks == 2:
			_key(KEY_CTRL, false)
		if elapsed_ticks % (60 * tick_rate) == 0:
			print("CRUISE %d s, %.2f m, trim %d, velocity %s" % [elapsed_ticks / tick_rate, vessel.get_depth(), vessel.vertical_detent, vessel.velocity])
		if elapsed_ticks == 120 * tick_rate and not _capture_dir.is_empty():
			_capture("midwater.png")
	var seconds := float(elapsed_ticks) / tick_rate
	print("GATE %.2f s, %.2f m, trim %d, velocity %s" % [seconds, vessel.get_depth(), vessel.vertical_detent, vessel.velocity])
	_check("neutral-ahead half-down cruise reaches 475 m within 240 ± 15 s", vessel.get_depth() >= gate and absf(seconds - 240.0) <= 15.0 and vessel.longitudinal_detent == 0 and vessel.vertical_detent == -2)
	if not _capture_dir.is_empty():
		await _tap(KEY_SPACE)
		_mouse(Vector2(0, 142))
		await _ticks(4)
		_capture("shelf.png")
		_mouse(Vector2(0, -142))
		await _tap(KEY_CTRL)
		await _ticks(420)
		await _tap(KEY_SPACE)
		await _tap(KEY_W)
		await _tap(KEY_W)
		await _ticks(840)
		await _tap(KEY_SPACE)
		await _ticks(420)
		_capture("wreck-approach.png")

	# Check that the shelf is solid below the standard descent column.
	var trench: Node3D = current_scene.get_node("Trench")
	var gate_marker: Marker3D = trench.get_node("DescentGate")
	var down := Vector3.DOWN * 30.0
	var from := vessel.global_transform
	from.origin = gate_marker.global_position
	_check("the vessel hull detects the shelf below the descent gate", vessel.test_move(from, down))


func _block_exit(cabin: SubmarineCabin) -> StaticBody3D:
	var marker: Marker3D = cabin.get_node("SeatExit")
	var proxy: Node3D = cabin.get_node("WalkProxy")
	var blocker := StaticBody3D.new()
	blocker.collision_layer = SubmarineCabin.CABIN_LAYER
	blocker.collision_mask = 0
	blocker.position = marker.position + Vector3.UP * 0.8
	var obstacle := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.40, 0.70, 0.40)
	obstacle.shape = box
	blocker.add_child(obstacle)
	proxy.add_child(blocker)
	return blocker


func _capture(file_name: String) -> void:
	RenderingServer.force_draw()
	RenderingServer.force_sync()
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(_capture_dir.path_join(file_name)) != OK:
		_fail("could not save %s" % file_name)
	else:
		print("CAPTURE %s" % _capture_dir.path_join(file_name))


func _ticks(count: int) -> void:
	for tick in range(count):
		await physics_frame


func _tap(code: Key) -> void:
	_key(code, true)
	await _ticks(1)
	_key(code, false)
	await _ticks(1)


func _key(code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _mouse(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	event.screen_relative = relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click() -> void:
	_button(MOUSE_BUTTON_LEFT, true)
	_button(MOUSE_BUTTON_LEFT, false)


func _button(button_index: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(label: String, passed: bool) -> void:
	if passed:
		print("PASS %s" % label)
	else:
		_fail(label)


func _fail(label: String) -> void:
	_failures += 1
	printerr("FAIL %s" % label)
