extends SceneTree
## Drives the regular vessel through the trial using its detents and yaw inputs.
## --miss adds the east-side missed approach. The default includes the high pocket.

const WORLD := preload("res://scenes/world/OpenWorld.tscn")
const MAX_LEG_TICKS := 60 * 240
const STOP_RADIUS := 3.5

var _world: OpenWorld
var _sub: PrototypeVessel
var _ticks := 0
var _contacts := 0
var _impacts := 0
var _pings := 0
var _turn := 0
var _timeout := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_world = WORLD.instantiate()
	root.add_child(_world)
	current_scene = _world
	_sub = _world.vessel
	_sub.hull_contact.connect(func(kind: StringName, _speed: float, _normal: Vector3) -> void:
		_contacts += 1
		_impacts += int(kind == &"impact"))
	_sub.sonar.transmitted.connect(func(_pulse: Dictionary) -> void: _pings += 1)
	for tick in range(4):
		await physics_frame
	_sub.cabin.capture_controls()
	_press(&"seat_interact", true)
	await _tick()
	_press(&"seat_interact", false)
	if not _sub.cabin.seated:
		push_error("Could not take the pilot seat")
		quit(1)
		return
	_stamp("Departure")
	var reef := PackedVector3Array()
	for entry: Array in _world.data.cable:
		reef.append(_at(entry[0], 0, entry[1]))
	reef[-1] = _at(-150, 0, 1678)
	var crossing := PackedVector3Array([
		_at(-150, 180, 1727), _at(-150, 220, 1790), _at(-150, 220, 2225)])
	var missed_approach := "--miss" in OS.get_cmdline_user_args()
	if missed_approach:
		crossing = PackedVector3Array([
			_at(-150, 180, 1727), _at(-141, 220, 1790), _at(-70, 220, 2290)])
	var approach := PackedVector3Array([
		_at(-150, 220, 2285), _at(-170, 225, 2410), _at(-170, 225, 2470)])
	var upper := PackedVector3Array([
		_at(-186, 225, 2540), _at(-162, 224, 2610), _at(-170, 224, 2680),
		_at(-150, 232, 2760), _at(-80, 233, 2790), _at(-20, 228, 2800),
		_at(40, 254, 2860), _at(60, 278, 2885), _at(110, 302, 2920), _at(170, 288, 2950)])
	var side := PackedVector3Array([
		_at(230, 262, 2955), _at(340, 262, 2980), _at(380, 290, 2990), _at(470, 250, 3060),
		_at(520, 200, 3050), _at(590, 166, 3070)])
	var lower := PackedVector3Array([
		_at(150, 295, 2990), _at(120, 316, 3030), _at(70, 339, 3110),
		_at(10, 362, 3130), _at(-60, 377, 3150), _at(-140, 364, 3165),
		_at(-215, 372, 3200), _at(-210, 404, 3250), _at(-205, 419, 3265),
		_at(-193, 484, 3315), _at(-202, 553, 3362), _at(-200, 622, 3405),
		_at(-200, 620, 3440), _at(-200, 619, 3488)])
	await _legs(reef, true)
	_stamp("Chasm outbound")
	await _ping()
	await _legs(crossing)
	if missed_approach:
		_stamp("Missed approach")
		await _ping(true)
		await _legs(PackedVector3Array([_at(-150, 220, 2290)]))
		_stamp("Recovered far cable")
	else:
		_stamp("Far shelf")
		await _ping()
	_sub.headlight.show()
	await _legs(approach)
	await _legs(upper)
	if not "--direct" in OS.get_cmdline_user_args():
		await _legs(side)
		_stamp("High pocket")
		await _ping()
		await _backtrack(side, upper[-1])
	await _legs(lower)
	_stamp("Research base")
	await _ping()
	for tick in range(60 * 60):
		await _tick()
	_stamp("Base departure after 60 s")
	await _backtrack(lower, upper[-1])
	await _backtrack(upper, approach[-1])
	await _backtrack(approach, _at(-150, 220, 2225))
	_sub.headlight.hide()
	# Clear the far shelf crest, then ascend again before crossing the near lip.
	await _legs(PackedVector3Array([
		_at(-150, 205, 2225), _at(-150, 205, 1790), _at(-150, 180, 1735),
		_at(-150, 180, 1690)]))
	_stamp("Chasm inbound")
	await _ping()
	await _backtrack(reef, OpenWorld.SHIP_FIX, true)
	_stamp("Ship return")
	var returned := _sub.global_position.distance_to(OpenWorld.SHIP_FIX) < 8.0
	var passed := returned and _sub.online and not _timeout and _pings >= 4
	print("Trial %s | contacts %d (%d impacts) | manual pings %d" % [
		"PASS" if passed else "FAIL", _contacts, _impacts, _pings])
	quit(0 if passed else 1)


func _at(east: float, depth: float, north: float) -> Vector3:
	return Vector3(east, -depth, -north)


func _legs(points: PackedVector3Array, follow_floor := false) -> void:
	for target in points:
		if _timeout:
			break
		await _drive(target, follow_floor)


func _backtrack(points: PackedVector3Array, end: Vector3, follow_floor := false) -> void:
	var reverse := points.slice(0, points.size() - 1)
	reverse.reverse()
	reverse.append(end)
	await _legs(reverse, follow_floor)


func _drive(target: Vector3, follow_floor: bool) -> void:
	if follow_floor:
		target.y = minf(-9.0, _world.data.floor_y(target.x, target.z) + 12.0)
	for tick in range(MAX_LEG_TICKS):
		var at := _sub.global_position
		var offset := target - at
		var horizontal := Vector2(offset.x, offset.z)
		var distance := horizontal.length()
		if distance < STOP_RADIUS and absf(offset.y) < 2.0:
			return
		if not _sub.online:
			break
		var bearing := rad_to_deg(atan2(offset.x, -offset.z))
		var turn := wrapf(bearing - _sub.get_heading(), -180.0, 180.0)
		_set_turn(signi(roundi(turn)) if absf(turn + rad_to_deg(_sub.yaw_rate) * 0.2) > 5.0 and distance >= STOP_RADIUS else 0)
		var ahead := 0
		if absf(turn) < 26.0 and distance >= STOP_RADIUS:
			ahead = 2 if distance > 13.0 else 1
		var vertical_offset := offset.y
		if follow_floor and distance > 13.0:
			var lookahead := at + Vector3(horizontal.x, 0, horizontal.y).normalized() * 14.0
			var floor := maxf(_world.data.floor_y(at.x, at.z), _world.data.floor_y(lookahead.x, lookahead.z))
			vertical_offset = minf(-9.0, floor + 12.0) - at.y
		if absf(offset.y) > distance * 0.75 and not follow_floor:
			ahead = mini(ahead, 1)
		var trim := 0
		if absf(vertical_offset) > 1.2:
			trim = (2 if absf(vertical_offset) > 6.0 else 1) * signi(roundi(vertical_offset))
		_sub.step_detents(ahead - _sub.longitudinal_detent, trim - _sub.vertical_detent)
		await _tick()
	_timeout = true
	push_error("Leg failed at %s heading %.1f (target %s, contacts %d)" % [
		_sub.global_position, _sub.get_heading(), target, _contacts])
	_set_turn(0)
	_sub.all_stop()
	quit(1)


func _set_turn(turn: int) -> void:
	if turn == _turn:
		return
	if _turn != 0:
		_press(&"turn_right" if _turn > 0 else &"turn_left", false)
	_turn = turn
	if _turn != 0:
		_press(&"turn_right" if _turn > 0 else &"turn_left", true)


func _press(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tick() -> void:
	await physics_frame
	_ticks += 1


func _ping(full_sweep := false) -> void:
	if _timeout:
		return
	_set_turn(0)
	_sub.all_stop()
	_press(&"sonar_power", true)
	if full_sweep:
		_press(&"sonar_coverage", true)
	await _tick()
	_press(&"sonar_power", false)
	if full_sweep:
		_press(&"sonar_coverage", false)
	_press(&"sonar_fire", true)
	await _tick()
	_press(&"sonar_fire", false)
	for tick in range(90):
		await _tick()
	_press(&"sonar_power", true)
	if full_sweep:
		_press(&"sonar_coverage", true)
	await _tick()
	_press(&"sonar_power", false)
	if full_sweep:
		_press(&"sonar_coverage", false)


func _stamp(label: String) -> void:
	var charge := _sub.battery.charge
	print("%s | %.1f s | %.1f CU (%.1f%%) | at %s | contacts %d" % [
		label, float(_ticks) / 60.0, charge, charge / _sub.battery.capacity * 100.0,
		_sub.global_position, _contacts])
