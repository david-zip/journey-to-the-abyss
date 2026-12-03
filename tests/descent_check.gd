extends SceneTree
## First-descent pacing check. Every run is a fresh Dive.tscn flown with input events at half-down.
## Headless runs check sonar, timing and stopping. Rendered runs also measure what is visible:
##   godot --path . --fixed-fps 60 --disable-render-loop --resolution 1152x648 \
##     --script res://tests/descent_check.gd -- --capture-dir <folder>

const DIVE := preload("res://scenes/dive/Dive.tscn")
const TERRAIN: Array[String] = ["Trench/Shelf", "Trench/TrenchWall", "Trench/CatchFloor", "Trench/StoneScatter", "Wreck"]
## A pixel counts when any channel moves this many 8-bit levels; this many sampled pixels (a quarter of all) make a sighting.
const PIXEL_STEP := 3
const SIGHTING := 40
const REACTION_SECONDS := 3.0

var _failures := 0
var _capture_dir := ""
var _rendered := false
var _dive: Node3D
var _sub: PrototypeVessel
var _pulses: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--capture-dir")
	if index >= 0 and index + 1 < args.size():
		_capture_dir = args[index + 1]
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	_rendered = DisplayServer.get_name() != "headless"
	await _sonar_dive()
	await _quiet_dive()
	await _dark_dive()
	await _unbraked_dive()
	if _rendered:
		await _surface_scan()
	print("DESCENT failures=%d" % _failures)
	quit(int(_failures > 0))


func _fresh() -> void:
	if is_instance_valid(_dive):
		_dive.queue_free()
		await process_frame
	_dive = DIVE.instantiate()
	root.add_child(_dive)
	current_scene = _dive
	_sub = _dive.get_node("Submarine")
	_pulses.clear()
	# A scripted window can lose focus to other work; keep the cabin from releasing its controls.
	root.focus_exited.disconnect(_sub.cabin.release_capture)
	_sub.sonar.transmitted.connect(func(pulse: Dictionary) -> void: _pulses.append(pulse.duplicate()))
	await _ticks(5)
	_sub.cabin.capture_controls()
	await _ticks(1)
	await _tap(KEY_F)
	_mouse(Vector2.ZERO)  # the cabin discards the first motion after capture
	await _ticks(1)


## Selects half-down and returns the simulation time of the command.
func _cruise() -> float:
	var start := _sub.sonar.clock
	await _tap(KEY_CTRL)
	await _tap(KEY_CTRL)
	return start


func _sonar_dive() -> void:
	await _fresh()
	var start := await _cruise()
	await _tap(KEY_P)
	_button(MOUSE_BUTTON_RIGHT, true)
	await _ticks(2)
	_mouse(Vector2(0, 1200))
	await _ticks(2)
	_button(MOUSE_BUTTON_RIGHT, false)
	await _ticks(2)
	_check("downward Manual Directional is selected", _sub.sonar.powered and not _sub.sonar.automatic and not _sub.sonar.full_sweep and _sub.sonar.aim.y <= -84.0)
	var first_return := -1.0
	var empty := 0
	var ranges: Array[float] = []
	for depth: float in [200, 280, 340, 370, 378, 382, 386, 390, 396, 402, 410, 420, 450]:
		await _wait_depth(depth)
		await _tap(KEY_Q)
		var shot: Dictionary = _pulses[-1]
		var emitted_depth := -float(shot.origin.y)
		await _ticks(8)
		_capture("sonar-listening-280.png" if int(depth) == 280 else "")
		await _ticks(52)
		var marks := _sub.sonar.echoes.size()
		var nearest := INF
		var delay := INF
		for echo in _sub.sonar.echoes:
			nearest = minf(nearest, echo.range)
			delay = minf(delay, echo.time - shot.time)
		print("PING emitted at %.1f m: %d marks%s" % [emitted_depth, marks, "" if marks == 0 else ", nearest %.1f m, first echo after %.2f s" % [nearest, delay]])
		if int(depth) in [280, 402, 420]:
			_capture("sonar-%d.png" % depth)
		if marks == 0:
			empty += 1
		else:
			ranges.append(nearest)
			if first_return < 0:
				first_return = emitted_depth
		if depth < 378:
			_check("ping at %d m returns nothing" % depth, marks == 0)
	var closing := ranges.size() >= 3
	for i in range(1, ranges.size()):
		closing = closing and ranges[i] < ranges[i - 1] + 0.01
	_check("first marks appear between 378 and 420 m (%.1f m)" % first_return, first_return >= 378 and first_return <= 420)
	_check("later pings measure a closer bottom", closing)
	check_creak()
	await _wait_depth(475)
	var gate := _sub.sonar.clock - start
	print("GATE sonar dive %.2f s from half-down, depth %.2f m, charge %.2f CU, pulses %d" % [gate, _sub.get_depth(), _sub.battery.charge, _pulses.size()])
	_check("gate time stays near 3:54", absf(gate - 234.0) <= 3.0 and _sub.online)


func check_creak() -> void:
	_check("one hull creak played in the midwater stretch", _dive.get("creaks") == 1)


## Sonar off, headlight on from 200 m. Records first visibility, then eases off after a reaction delay.
func _quiet_dive() -> void:
	await _fresh()
	var start := await _cruise()
	await _wait_depth(200)
	await _tap(KEY_H)
	if _rendered:
		await _wait_depth(300)
		print("SNOW sampled pixels at 300 m: %d" % _difference(["Submarine/MarineSnow"]).count)
		_capture("headlight-300.png")
	var first := -1.0
	if _rendered:
		var next := 300.0
		while first < 0 and _sub.get_depth() < 497.0:
			await _wait_depth(next)
			first = _look_for_terrain(first)
			next += 20.0 if next < 440.0 else 1.0
		print("VISIBLE headlight on, default seated view: first terrain at %.1f m" % first)
		_capture("first-sliver.png")
		_check("first sliver of rock shows between 465 and 482 m", first >= 465 and first <= 482)
	else:
		await _wait_depth(475)
		print("GATE quiet dive %.2f s" % (_sub.sonar.clock - start))
	# Half-down covers 2 m each second, so the reaction delay is this much further down.
	var react_from: float = first if first > 0 else 475.0
	await _wait_depth(react_from + REACTION_SECONDS * 2.0)
	var pressed_at := _sub.get_depth()
	await _tap(KEY_SPACE)
	await _ticks(360)
	var rest := _sub.get_depth()
	print("STOP reacted %.1f s after %s: Space at %.2f m, hover at %.2f m, travel %.2f m, shelf floor clearance %.2f m" % [REACTION_SECONDS, "first sighting" if first > 0 else "475 m", pressed_at, rest, rest - pressed_at, _floor_clearance()])
	_check("the sub holds a hover with room under the hull", _sub.actual_velocity.length() < 0.01 and _floor_clearance() > 8.0)
	if _rendered:
		_capture("hover-after-stop.png")
		# Carry on down to the plate depth and confirm the shelf and wreck open up.
		await _tap(KEY_CTRL)
		for depth: float in [485, 490, 495]:
			await _wait_depth(depth)
			print("REVEAL at %.1f m: %d sampled terrain pixels" % [_sub.get_depth(), _difference(TERRAIN).count])
			_capture("reveal-%d.png" % depth)


## Headlight and sonar both off.
func _dark_dive() -> void:
	if not _rendered:
		return
	await _fresh()
	await _cruise()
	var first := -1.0
	var next := 300.0
	while first < 0 and _sub.get_depth() < 497.0:
		await _wait_depth(next)
		first = _look_for_terrain(first)
		next += 20.0 if next < 440.0 else 1.0
	print("VISIBLE headlight off, default seated view: first terrain at %.1f m" % first)
	_check("with every ship system quiet the shelf still shows before impact", first > 0 and first <= 492)


## A player who never eases off still strikes the shelf.
func _unbraked_dive() -> void:
	await _fresh()
	var hits: Array[float] = []
	_sub.hull_contact.connect(func(kind: StringName, _speed: float, _normal: Vector3) -> void:
		if kind == &"impact":
			hits.append(_sub.get_depth())
	)
	var start := await _cruise()
	await _wait_depth(475)
	print("GATE unbraked dive %.2f s" % (_sub.sonar.clock - start))
	for tick in range(1200):
		if not hits.is_empty():
			break
		await physics_frame
	var contact := hits[0] if not hits.is_empty() else -1.0
	print("FLOOR impact at %.2f m" % contact)
	_check("holding half-down strikes the shelf", contact > 495.0 and contact < 500.0)


## Looking up near the surface, with and without the surface plane.
func _surface_scan() -> void:
	await _fresh()
	await _tap(KEY_CTRL)
	await _tap(KEY_CTRL)
	_mouse(Vector2(0, -300))
	await _ticks(3)
	var last_seen := 0.0
	for depth: float in [10, 50, 100, 130, 150, 160, 170, 180, 200]:
		await _wait_depth(depth)
		var seen := _difference(["Trench/Surface"])
		print("SURFACE at %.1f m: %d sampled pixels, largest change %d levels" % [_sub.get_depth(), seen.count, seen.largest])
		_capture("up-%d.png" % depth)
		if seen.count >= SIGHTING:
			last_seen = depth
		if depth == 10:
			var up := _window_luminance()
			_mouse(Vector2(0, 520))
			await _ticks(3)
			var down := _window_luminance()
			_capture("down-10.png")
			print("WINDOW mean luminance at 10 m: up %.4f, down %.4f" % [up, down])
			_check("looking down is much darker than looking up", down < up * 0.5)
			_mouse(Vector2(0, -520))
			await _ticks(3)
	_check("the surface fades out by 180 m (last seen %.0f m)" % last_seen, last_seen >= 100 and last_seen <= 180)


func _look_for_terrain(previous: float) -> float:
	if not _rendered or previous > 0:
		return previous
	var seen := _difference(TERRAIN)
	return _sub.get_depth() if seen.count >= SIGHTING else -1.0


func _difference(paths: Array) -> Dictionary:
	if not paths.is_empty() and _dive.get_node_or_null(NodePath(paths[0])) == null:
		return {"count": 0, "largest": 0}
	var snow := _dive.get_node_or_null("Submarine/MarineSnow") as Node3D
	var creature := _dive.get_node("Creature") as Node3D
	var measuring_snow := paths == ["Submarine/MarineSnow"]
	if snow != null and not measuring_snow:
		snow.hide()
	creature.hide()
	var shown := _grab()
	for path: String in paths:
		(_dive.get_node(path) as Node3D).hide()
	var hidden := _grab()
	for path: String in paths:
		(_dive.get_node(path) as Node3D).show()
	if snow != null:
		snow.show()
	creature.show()
	var a := shown.get_data()
	var b := hidden.get_data()
	var count := 0
	var largest := 0
	# Skip the HUD rows at the bottom, which never differ.
	for y in range(0, shown.get_height() * 4 / 5, 2):
		for x in range(0, shown.get_width(), 2):
			var offset := (y * shown.get_width() + x) * 3
			var change := maxi(maxi(absi(a[offset] - b[offset]), absi(a[offset + 1] - b[offset + 1])), absi(a[offset + 2] - b[offset + 2]))
			largest = maxi(largest, change)
			if change >= PIXEL_STEP:
				count += 1
	return {"count": count, "largest": largest}


## Mean brightness of the middle of the front window.
func _window_luminance() -> float:
	var image := _grab()
	var total := 0.0
	var samples := 0
	for y in range(image.get_height() / 5, image.get_height() * 2 / 5, 4):
		for x in range(image.get_width() * 2 / 5, image.get_width() * 3 / 5, 4):
			total += image.get_pixel(x, y).get_luminance()
			samples += 1
	return total / samples


func _grab() -> Image:
	RenderingServer.force_draw()
	RenderingServer.force_sync()
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func _floor_clearance() -> float:
	var from := _sub.global_position
	var hit := _sub.sonar.ray(from, from + Vector3.DOWN * 200.0, 1)
	return from.y - float(hit.position.y) - 1.39 if not hit.is_empty() else INF


func _capture(file_name: String) -> void:
	if not _rendered or _capture_dir.is_empty() or file_name.is_empty():
		return
	_grab().save_png(_capture_dir.path_join(file_name))


func _wait_depth(depth: float) -> void:
	for tick in range(18000):
		if _sub.get_depth() >= depth:
			return
		await physics_frame


func _ticks(count: int) -> void:
	for tick in range(count):
		await physics_frame


func _tap(code: Key) -> void:
	_key(code, true)
	await _ticks(1)
	_key(code, false)
	await _ticks(1)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _mouse(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	event.screen_relative = relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(label: String, passed: bool) -> void:
	print(("PASS " if passed else "FAIL ") + label)
	_failures += int(not passed)
