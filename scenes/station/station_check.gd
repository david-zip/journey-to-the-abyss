extends SceneTree
## Station walk checks: the real walker, the real station collision.
## godot --headless --path . --fixed-fps 60 --script res://scenes/station/station_check.gd

## Name, rooms in order. All start at the airlock and end in the survey room.
const ROUTES: Array = [
	["direct", ["airlock", "hub", "radio"]],
	["living side", ["airlock", "kitchen", "dining", "common", "radio"]],
	["science side", ["airlock", "stores", "power", "wetlab", "vault", "radio"]],
	["to the main office", ["airlock", "hub", "radio", "director"]],
	["to quarters A", ["airlock", "kitchen", "dining", "quarters1"]],
]

var _passed := 0
var _failed := 0
var _walk: StationWalk
var _nav := StationNav.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + what)


func _run() -> void:
	_walk = (load("res://scenes/station/StationWalk.tscn") as PackedScene).instantiate()
	root.add_child(_walk)
	for tick in range(3):
		await physics_frame
	var base := _walk.base
	var space := _walk.get_world_3d().direct_space_state

	_check_links(base)
	await _check_entry()
	_check_clearances(base, space)

	_nav.build(base, space, DiverHarness.RADIUS + 0.02)
	var unreached: Array[String] = []
	var start := _walk.hatch_inside()
	for key: String in StationLayout.ROOMS:
		var goal := base.centre_of(key)
		if _nav.path([start, goal]).is_empty():
			unreached.append(key)
	_check(unreached.is_empty(), "every room has a person-sized path from the airlock; missing %s" % ", ".join(unreached))

	# Walks keep a little further off the walls, as a person would.
	_nav.build(base, space, 0.6)
	print("\nROUTES from the airlock to the survey room at %.1f m/s" % StationWalk.WALK_SPEED)
	for route: Array in ROUTES:
		await _walk_route(route[0], route[1], start, base.centre_of(route[1].back()))

	# The two suggested loops, walked end to end.
	for number: int in StationWalk.LOOPS:
		var loop: Array = StationWalk.LOOPS[number]
		_press([KEY_0, KEY_1, KEY_2][number])
		_walk.diver.place(_walk.hatch_outside(), 0.0)
		_walk.use_hatch()
		await _walk_route("loop %d" % number, loop, start, start)
		await physics_frame
		_check(_walk._survey_time > 0.0 and _walk._finished and _walk._elapsed > _walk._survey_time,
			"loop %d: the clock records the survey room and the return" % number)
		_check(_walk._step == loop.size() - 1, "loop %d: the route prompt follows to the end, at step %d" % [number, _walk._step])
	await _check_keys(base)
	await _check_aids()
	await _check_windows(space)

	# With the straight corridor shut, the side routes still work.
	_walk.block_direct(true)
	await physics_frame
	await physics_frame
	_nav.build(base, space, 0.6)
	var middle := (base.centre_of("airlock") + base.centre_of("hub")) * 0.5
	var south := middle + Vector3(0, 0, 2.0)
	var north := middle - Vector3(0, 0, 2.0)
	var around := _nav.path([south, north])
	_check(StationNav.length_of(around) > 30.0, "the barrier closes the direct corridor and leaves a way round")
	await _walk_route("living side, direct corridor shut", ROUTES[1][1], start, base.centre_of(StationWalk.SURVEY))
	await _walk_route("science side, direct corridor shut", ROUTES[2][1], start, base.centre_of(StationWalk.SURVEY))

	print("\n%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check_links(base: WorldBase) -> void:
	var rooms: Array = []
	for route: Array in ROUTES:
		rooms.append(route[1])
	rooms.append_array(StationWalk.LOOPS.values())
	var bad: Array[String] = []
	for list: Array in rooms:
		for index in range(list.size() - 1):
			var pair := [list[index], list[index + 1]]
			if pair not in StationLayout.LINKS and [pair[1], pair[0]] not in StationLayout.LINKS:
				bad.append("%s-%s" % pair)
	_check(bad.is_empty(), "routes only use corridors that exist: %s" % ", ".join(bad))

	print("ROOMS (across, doors)")
	for key: String in StationLayout.ROOMS:
		var doors := 0
		for link: Array in StationLayout.LINKS:
			doors += 1 if key in link else 0
		print("  %-20s %3.0f m  %d" % [StationLayout.ROOMS[key][0], base.radius_of(key) * 2.0, doors])
	print("CORRIDORS (clear run between rooms)")
	var total := 0.0
	for link: Array in StationLayout.LINKS:
		var run := base.centre_of(link[0]).distance_to(base.centre_of(link[1])) - base.radius_of(link[0]) - base.radius_of(link[1])
		total += run
		print("  %-10s %-10s %5.1f m" % [link[0], link[1], run])
	print("  total %.0f m" % total)
	print("HUB DOORS (compass bearing)")
	for link: Array in StationLayout.LINKS:
		if "hub" in link:
			var other: String = link[1] if link[0] == "hub" else link[0]
			var way := base.centre_of(other) - base.centre_of("hub")
			print("  %-10s %03.0f" % [other, fposmod(rad_to_deg(atan2(way.x, -way.z)), 360.0)])


## Starts outside, uses the hatch both ways, and walks up to it on foot.
func _check_entry() -> void:
	var diver := _walk.diver
	_check(diver.global_position.distance_to(StationWalk.OUTSIDE_START) < 0.5, "starts outside the airlock")
	_check(not _walk.use_hatch(), "the hatch is out of reach from the start")
	var target := _walk.hatch_outside()
	var arrived := await _follow(PackedVector3Array([target]), 900)
	_check(arrived and diver.is_on_floor(), "walks across the seabed to the hatch, at %s" % diver.global_position)
	_check(_walk.use_hatch(), "the hatch lets the player in")
	for tick in range(30):
		await physics_frame
	_check(diver.is_on_floor() and _walk.room_at(diver.global_position) == "airlock",
		"stands on the airlock deck, at %s" % diver.global_position)
	_check(_walk.use_hatch(), "the hatch lets the player out")
	await physics_frame
	_check(_walk.room_at(diver.global_position) == "", "is outside again")
	_walk.use_hatch()


func _press(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	_walk._unhandled_input(event)


## The toggles, and a jump into every room that leaves the walker free to move.
func _check_keys(base: WorldBase) -> void:
	for pair: Array in [[KEY_B, _walk._barrier], [KEY_M, _walk._markers], [KEY_L, _walk._work_lights], [KEY_I, _walk._hud]]:
		var shown: bool = pair[1].visible
		_press(pair[0])
		var flipped: bool = pair[1].visible != shown
		_press(pair[0])
		_check(flipped and pair[1].visible == shown, "%s toggles and toggles back" % OS.get_keycode_string(pair[0]))
	var stuck: Array[String] = []
	for index in range(StationLayout.ROOMS.size()):
		_press(KEY_J)
		var key: String = StationLayout.ROOMS.keys()[index]
		for tick in range(20):
			await physics_frame
		var from := _walk.diver.global_position
		var inward := base.centre_of(key) - from
		inward.y = 0.0
		_walk.diver.drive = inward.normalized()
		for tick in range(60):
			await physics_frame
		_walk.diver.drive = Vector3.ZERO
		if _walk.room_at(from) != key or not _walk.diver.is_on_floor() or _flat(from, _walk.diver.global_position) < 0.5:
			stuck.append(key)
	_check(stuck.is_empty(), "J lands in every room with space to walk; not %s" % ", ".join(stuck))
	_press(KEY_R)
	_check(_walk._elapsed == 0.0 and _walk.room_at(_walk.diver.global_position) == "", "R starts again outside")


## The two walking speeds, the helmet lamp and the floor plan.
func _check_aids() -> void:
	var diver := _walk.diver
	_walk.restart()
	var outside := await _speed()
	_walk.diver.place(_walk.hatch_outside(), 0.0)
	_walk.use_hatch()
	var inside := await _speed()
	print("SPEED outside %.2f m/s, inside %.2f m/s" % [outside, inside])
	_check(absf(outside - StationDiver.WATER_SPEED) < 0.05, "walks slower through water")
	_check(absf(inside - StationWalk.WALK_SPEED) < 0.05, "walks at the dry pace inside")
	_press(KEY_EQUAL)
	_check(diver.speed() > inside + 0.2, "= speeds the walk up")
	_press(KEY_MINUS)
	_check(is_equal_approx(diver.speed(), StationDiver.DRY_SPEED), "- brings it back")
	var was_on := diver.lamp_on()
	_send(diver, &"torch_toggle")
	_check(was_on and not diver.lamp_on(), "T switches the helmet lamp off")
	_send(diver, &"torch_toggle")
	_check(diver.lamp_on(), "T switches it on again")
	_send(_walk, &"chart_toggle")
	await process_frame
	await process_frame
	_check(_walk._map.visible and _walk._map.turning, "N opens the plan, turned the way faced")
	_send(_walk, &"chart_toggle")
	_check(_walk._map.visible and not _walk._map.turning, "N again fixes north up")
	_send(_walk, &"chart_toggle")
	_check(not _walk._map.visible, "N again closes the plan")


## Every planned window is cut, glazed and solid, and power off leaves growth glowing.
func _check_windows(space: PhysicsDirectSpaceState3D) -> void:
	var base := _walk.base
	var open: Array[String] = []
	for opening: Dictionary in base.openings:
		var out: Vector3 = opening.out
		var at: Vector3 = opening.at
		var from := at - out * 1.0 + Vector3.UP * 1.8
		var query := PhysicsRayQueryParameters3D.create(from, from + out * 3.0, 1)
		query.hit_back_faces = true
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.collider.name != "WindowGlass":
			open.append("%s -> %s" % [at, "nothing" if hit.is_empty() else String(hit.collider.name)])
	var without: Array[String] = []
	var counts := PackedStringArray()
	for key: String in StationLayout.ROOMS:
		if key == StationBase.OBSERVATORY:
			continue
		var middle := base.centre_of(key)
		var here := base.openings.filter(func(opening: Dictionary) -> bool:
			return absf(Vector2(opening.at.x - middle.x, opening.at.z - middle.z).length() - base.radius_of(key)) < 1.0).size()
		counts.append("%s %d" % [key, here])
		if here == 0:
			without.append(key)
	print("WINDOWS %d cut: %s" % [base.openings.size(), ", ".join(counts)])
	_check(without.is_empty(), "every room has a window; not %s" % ", ".join(without))
	_check(open.is_empty(), "every window shows glass at eye height: %s" % ", ".join(open))
	_check_grounds(space)
	var lamps := base._station_lights.filter(func(light: OmniLight3D) -> bool: return light.visible).size()
	_press(KEY_P)
	var left := base._station_lights.filter(func(light: OmniLight3D) -> bool: return light.visible).size()
	var glowing := base._glow_lights.filter(func(light: OmniLight3D) -> bool: return light.visible).size()
	print("POWER station lights %d on, %d with power off; %d growth lights" % [lamps, left, glowing])
	_check(not base.powered and left == 1 and glowing == base._glow_lights.size() and glowing > 0,
		"P cuts the station lamps and keeps the growth lights")
	_press(KEY_P)
	_check(base.powered and base._station_lights.filter(func(light: OmniLight3D) -> bool: return light.visible).size() == lamps,
		"P restores the power")
	var beam := base._natural.find_children("*", "SpotLight3D", true, false)[0] as SpotLight3D
	var usual := beam.light_energy
	_press(KEY_BRACKETRIGHT)
	_check(beam.light_energy > usual, "] brightens the growth and window light")
	_press(KEY_BRACKETLEFT)
	_check(is_equal_approx(beam.light_energy, usual), "[ dims it back")


## The observatory is glass all round and overhead, the office looks out on the
## excavation, and the grounds hold flora and gear.
func _check_grounds(space: PhysicsDirectSpaceState3D) -> void:
	var base := _walk.base
	var centre := base.centre_of(StationBase.OBSERVATORY)
	var solid: Array[String] = []
	var ways: Array[Vector3] = [Vector3.UP]
	for bearing: float in [0.0, 40.0, 150.0, 230.0, 290.0, 330.0]:
		ways.append(Vector3(sin(deg_to_rad(bearing)), 0, -cos(deg_to_rad(bearing))))
	for way in ways:
		# Upward from beside the crown, where the ribs meet.
		var from := centre + Vector3.UP * 2.0 + (Vector3(2.0, 0, 1.0) if way == Vector3.UP else way * (base.radius_of(StationBase.OBSERVATORY) - 1.0))
		var query := PhysicsRayQueryParameters3D.create(from, from + way * 20.0, 1)
		query.hit_back_faces = true
		var hit := space.intersect_ray(query)
		var name := "nothing" if hit.is_empty() else String(hit.collider.name)
		if name != "WindowGlass" and not name.begins_with("Glass_"):
			solid.append("%s -> %s" % [way, name])
	_check(solid.is_empty(), "the observatory is glass all round and overhead: %s" % ", ".join(solid))
	var office := base.centre_of(StationBase.OFFICE)
	var eye := office + Vector3(0, 1.8, -base.radius_of(StationBase.OFFICE) - 0.6)
	var dig := base._origin + Vector3(StationGrounds.DIG.x, 6.0, StationGrounds.DIG.y - 8.0)
	var sight := PhysicsRayQueryParameters3D.create(eye, dig, 1)
	var blocking := space.intersect_ray(sight)
	var clear := blocking.is_empty() or eye.distance_to(blocking.position) > 20.0
	_check(clear, "the office windows have a view of the excavation, blocked by %s" % blocking.get("collider"))
	var grounds := base.grounds
	print("GROUNDS plants %s; gear %d of %d" % [grounds.planted, grounds.gear_built, StationGrounds.GEAR.size()])
	_check(grounds.planted.size() == StationGrounds.FLORA.size(), "every kind of flora is planted")
	_check(grounds.gear_built == StationGrounds.GEAR.size(), "all the gear found open seabed")


## Metres a second over two seconds of walking north from where the diver stands.
func _speed() -> float:
	var diver := _walk.diver
	for tick in range(20):
		await physics_frame
	diver.drive = Vector3.FORWARD
	await physics_frame
	var from := diver.global_position
	for tick in range(120):
		await physics_frame
	var covered := _flat(from, diver.global_position)
	diver.drive = Vector3.ZERO
	return covered / 2.0


func _send(to: Node, action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate()
	event.pressed = true
	if to == _walk:
		_walk._unhandled_input(event)
	else:
		_walk.diver._input(event)


## Width and headroom at every doorway and corridor middle.
func _check_clearances(base: WorldBase, space: PhysicsDirectSpaceState3D) -> void:
	var narrowest := INF
	var lowest := INF
	var lowest_at := ""
	var steps: Array[float] = []
	var gaps := 0
	for link: Array in StationLayout.LINKS:
		var a := base.centre_of(link[0])
		var b := base.centre_of(link[1])
		var way := (b - a).normalized()
		var side := way.cross(Vector3.UP)
		var door_a := a + way * base.radius_of(link[0]) * cos(asin(WorldBase.HALF / base.radius_of(link[0])))
		var door_b := b - way * base.radius_of(link[1]) * cos(asin(WorldBase.HALF / base.radius_of(link[1])))
		for spot: Vector3 in [door_a, (door_a + door_b) * 0.5, door_b]:
			for height: float in [0.35, 1.1, 2.0]:
				var from := spot + Vector3.UP * height
				var width := _reach(space, from, side, 8.0) + _reach(space, from, -side, 8.0)
				narrowest = minf(narrowest, width)
			var head := _reach(space, spot + Vector3.UP * 0.2, Vector3.UP, 30.0) + 0.2
			if head < lowest:
				lowest = head
				lowest_at = "%s to %s at %s" % [link[0], link[1], spot]
		# The deck, sampled every 10 cm through both doorways.
		for door: Vector3 in [door_a, door_b]:
			var previous := INF
			for sample in range(-30, 31):
				var from := door + way * sample * 0.1 + side * 0.3 + Vector3.UP
				var level := from.y - _reach(space, from, Vector3.DOWN, 6.0) - base.centre_of("hub").y
				if level < -0.05:
					gaps += 1
				if previous != INF and absf(level - previous) > 0.005:
					steps.append(absf(level - previous))
				previous = level
	print("LOWEST " + lowest_at)
	var biggest := 0.0
	for step in steps:
		biggest = maxf(biggest, step)
	print("CLEARANCE narrowest %.2f m, lowest %.2f m; largest deck step at a doorway %.3f m; %d samples more than 5 cm low"
		% [narrowest, lowest, biggest, gaps])
	_check(narrowest > DiverHarness.RADIUS * 2.0 + 0.5, "every doorway and corridor is wide enough")
	_check(lowest > DiverHarness.TALL + 0.3, "every doorway and corridor has headroom")
	_check(biggest < 0.2, "no doorway has a step the walker cannot take")


func _reach(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, most: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * most, 1)
	query.hit_back_faces = true
	var hit := space.intersect_ray(query)
	return most if hit.is_empty() else from.distance_to(hit.position)


## Drives the real walker along the points. False if it snags or runs out of ticks.
func _follow(points: PackedVector3Array, limit: int, seen: Array = [], stats: Dictionary = {}) -> bool:
	var diver := _walk.diver
	var index := 0
	var still := 0
	var previous := diver.global_position
	for tick in range(limit):
		var at := diver.global_position
		while index < points.size() - 1 and _flat(at, points[index]) < 0.5:
			index += 1
		if index == points.size() - 1 and _flat(at, points[index]) < 0.5:
			diver.drive = Vector3.ZERO
			return true
		var way := points[index] - at
		way.y = 0.0
		diver.drive = way.normalized()
		await physics_frame
		var moved := _flat(diver.global_position, previous)
		previous = diver.global_position
		still = still + 1 if moved < 0.005 else 0
		var room := _walk.room_at(previous)
		if room != "" and (seen.is_empty() or seen.back() != room):
			seen.append(room)
		stats.ticks = int(stats.get("ticks", 0)) + 1
		stats.walked = float(stats.get("walked", 0.0)) + moved
		stats.low = minf(stats.get("low", INF), previous.y)
		stats.high = maxf(stats.get("high", -INF), previous.y)
		stats.airborne = int(stats.get("airborne", 0)) + (0 if diver.is_on_floor() else 1)
		if still > 90:
			printerr("snagged at %s heading for %s" % [previous, points[index]])
			break
	diver.drive = Vector3.ZERO
	return false


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _walk_route(label: String, rooms: Array, from: Vector3, to: Vector3) -> void:
	var base := _walk.base
	var points := _nav.path(StationNav.stops_for(base, from, rooms, to))
	_check(not points.is_empty(), "%s: a path exists" % label)
	if points.is_empty():
		return
	_walk.diver.place(from, 0.0)
	for tick in range(10):
		await physics_frame
	var seen: Array = []
	var stats: Dictionary = {}
	var ticks := ceili(StationNav.length_of(points) / StationWalk.WALK_SPEED * 60.0 * 1.5) + 600
	var arrived := await _follow(points, ticks, seen, stats)
	var seconds := int(stats.get("ticks", 0)) / 60.0
	print("  %-30s %4.0f m  %d:%04.1f   feet %.2f to %.2f, %d ticks off the floor" % [label, stats.walked,
		int(seconds) / 60, fmod(seconds, 60.0), stats.low, stats.high, stats.airborne])
	_check(arrived, "%s: the walker gets there without snagging" % label)
	var expected: Array = []
	for room: String in rooms:
		if expected.is_empty() or expected.back() != room:
			expected.append(room)
	_check(seen == expected, "%s: passes through the intended rooms, saw %s" % [label, ", ".join(seen)])
	_check(stats.low > base.centre_of("hub").y - 0.15 and stats.high < base.centre_of("hub").y + 0.3,
		"%s: stays on the deck" % label)
