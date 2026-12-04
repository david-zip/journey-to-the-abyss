extends SceneTree
## Expedition blockout checks: geometry, hull clearance, sightlines, and a scripted
## pilot and walker covering the connected route. The pilot sets heading and detents;
## the vessel physics, collisions, sonar and interactions are the real ones.
##
## godot --headless --path . --fixed-fps 60 --script res://tests/expedition_check.gd
## Add `-- --only shelf|crossing|deep|station` to run one part.

const EXPEDITION := preload("res://scenes/expedition/Expedition.tscn")
const HEADLIGHT_RANGE := 28.0

var _failures := 0
var _world: ExpeditionBlockout
var _vessel: PrototypeVessel
var _contacts: Array[String] = []
var _watch_lamp := Vector3.ZERO
var _lamp_range := -1.0
var _lamp_sighted := INF


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--only")
	var only := args[index + 1] if index >= 0 else ""
	var before := Time.get_ticks_msec()
	_world = EXPEDITION.instantiate()
	root.add_child(_world)
	current_scene = _world
	print("MEASURE scene built in %d ms" % (Time.get_ticks_msec() - before))
	_vessel = _world.vessel
	_vessel.hull_contact.connect(func(kind: StringName, speed: float, _normal: Vector3) -> void:
		_contacts.append("%s %.2f m/s at %s" % [kind, speed, _vessel.global_position.round()]))
	await _ticks(6)
	if only == "":
		_check_contract()
		_check_clearance()
		await _check_starts()
		await _check_streaming()
	if only in ["", "shelf"]:
		await _check_shelf()
	if only in ["", "crossing"]:
		await _check_crossing()
	if only in ["", "deep"]:
		await _check_deep()
	if only in ["", "station"]:
		await _check_station()
	print("Expedition check: %s" % ("PASS" if _failures == 0 else "%d FAILURE(S)" % _failures))
	quit(0 if _failures == 0 else 1)


# --- Static geometry -------------------------------------------------------

func _check_contract() -> void:
	_check("starts at 8 m above the arrival point facing 000", is_equal_approx(_vessel.get_depth(), 8.0) and roundi(_vessel.get_heading()) % 360 == 0)
	_check("old and ruins charts start unrecovered", not _world.has_old_chart and not _world.has_ruins_chart)
	var low := INF
	var high := -INF
	var steepest := 0.0
	for x in range(-500, 501, 10):
		for z in range(60, 961, 10):
			var y := UpperShelf.floor_y(x, z)
			low = minf(low, y)
			high = maxf(high, y)
			steepest = maxf(steepest, absf(UpperShelf.floor_y(x + 4, z) - y) / 4.0)
	print("MEASURE shelf floor depth %.1f to %.1f m, steepest 4 m slope %.0f%%" % [-high, -low, steepest * 100])
	_check("shelf has real relief without cliffs inside it", high - low > 8.0 and steepest < 0.6)
	_check("rim is level where the cliff meets it", is_equal_approx(UpperShelf.floor_y(123, 0), ExpeditionLayout.SHELF_Y))
	var hit := _ray(Vector3(0, -290, 300), Vector3(0, -360, 300))
	_check("terrain collider follows the drawn floor", not hit.is_empty() and absf(hit.position.y - UpperShelf.floor_y(0, 300)) < 2.5)
	# Nothing solid in the reserved water below the crossing.
	var box := BoxShape3D.new()
	box.size = Vector3(600, 2900, 440)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 1
	query.transform.origin = Vector3(-85, -2050, -240)
	var inside := _space().intersect_shape(query, 8)
	for found in inside:
		print("  in reserved water: %s" % found.collider.get_path())
	_check("reserved leviathan water below the crossing is empty (600 x 440 m, 600 to 3500 m)", inside.is_empty())
	_check("heading from the Anvil to the mouth is about 341", absf(ExpeditionLayout.heading_to(ExpeditionLayout.ANVIL, Vector2(ExpeditionLayout.MOUTH_X, ExpeditionLayout.FAR_WALL_Z)) - 341.0) < 1.0)


func _check_clearance() -> void:
	var large := ExpeditionLayout.LARGE_SUB_SIZE
	var mouth_x := ExpeditionLayout.MOUTH_X
	_sweep("crossing from above the Anvil into the cavern", [Vector3(0, -284, 14), Vector3(0, -300, -30), Vector3(mouth_x, -482, -430), Vector3(mouth_x, -483, -468), Vector3(mouth_x - 2, -483, -515)], large)
	# Around the wreck: south of it, up over either end, and along the north side.
	_sweep("loop around the large wreck", [Vector3(mouth_x, -482, -515), Vector3(mouth_x - 60, -482, -530), Vector3(mouth_x - 62, -470, -600),
		Vector3(mouth_x - 55, -475, -668), Vector3(mouth_x + 55, -475, -668), Vector3(mouth_x + 62, -470, -600), Vector3(mouth_x + 60, -482, -530), Vector3(mouth_x, -482, -515)], large)
	var passage: Array[Vector3] = [Vector3(mouth_x, -478, -668)]
	for index in range(ExpeditionLayout.PASSAGE_START, ExpeditionLayout.CAVE.size()):
		passage.append(ExpeditionLayout.CAVE[index][0])
	passage.append(Vector3(-180, -1972, -2550))
	_sweep("deeper passage to the forest", passage, large)
	_sweep("south-west lane into the clearing", _lane(Vector2(-1, 1).normalized()), large)
	_sweep("east lane into the clearing", _lane(Vector2(1, 0)), large)
	var clearing := ExpeditionLayout.CLEARING
	var turn := 12.1
	var cylinder := CylinderShape3D.new()
	cylinder.radius = turn * 0.5 + 2.0
	cylinder.height = large.y
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = cylinder
	query.collision_mask = 1
	var free := true
	for offset: Vector2 in [Vector2.ZERO, Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10)]:
		query.transform.origin = Vector3(clearing.x + offset.x, ExpeditionLayout.FOREST_Y + 3.0, clearing.y + offset.y)
		free = free and _space().intersect_shape(query, 1).is_empty()
	_check("larger sub can turn and park 10 m either side of the clearing centre", free)
	_sweep("larger sub passes the mini-sub", [Vector3(-180, -1967, -2455), Vector3(-188, -1980, -2484), Vector3(-180, -1975, -2530)], large)


func _lane(direction: Vector2) -> Array[Vector3]:
	var far := ExpeditionLayout.CLEARING + direction * 95.0
	return [Vector3(far.x, ExpeditionLayout.FOREST_Y + 6, far.y), Vector3(ExpeditionLayout.CLEARING.x, ExpeditionLayout.FOREST_Y + 6, ExpeditionLayout.CLEARING.y)]


## Sweeps a hull-sized box along a path, aligned with each leg.
func _sweep(label: String, points: Array[Vector3], size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	for leg in range(points.size() - 1):
		var from := points[leg]
		var to := points[leg + 1]
		var flat := Vector3(to.x - from.x, 0, to.z - from.z)
		var facing := Basis.IDENTITY if flat.is_zero_approx() else Basis.looking_at(flat)
		var steps := ceili(from.distance_to(to) / 1.0)
		for step in range(steps + 1):
			query.transform = Transform3D(facing, from.lerp(to, float(step) / steps))
			var hits := _space().intersect_shape(query, 1)
			if not hits.is_empty():
				print("  blocked at %s by %s" % [query.transform.origin, hits[0].collider.get_path()])
				_check("hull %s fits: %s" % [size, label], false)
				return
	_check("hull %s fits: %s" % [size, label], true)


func _check_starts() -> void:
	var shape := BoxShape3D.new()
	shape.size = ExpeditionLayout.SUB_SIZE
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	for start: String in ExpeditionBlockout.STARTS:
		_world.jump_to(start)
		await _ticks(30)
		query.transform = _vessel.global_transform
		var clear := _space().intersect_shape(query, 1).is_empty()
		_check("start '%s' is clear of geometry at %.0f m and holds position" % [start, _vessel.get_depth()], clear and _vessel.actual_velocity.length() < 0.05)
	_world.has_old_chart = false
	_world.jump_to("surface")
	await _ticks(4)


## Walks the sub's position up and down the route without flying it.
func _check_streaming() -> void:
	var expected := {
		470.0: ["UpperShelf", "Crossing"],
		-220.0: ["UpperShelf", "Crossing", "Cavern"],
		-400.0: ["Crossing", "Cavern"],
		-1200.0: ["Cavern"],
		-1700.0: ["Cavern", "Forest", "Station"],
		-3000.0: ["Forest", "Station"],
	}
	var stops: Array = expected.keys()
	var back := stops.duplicate()
	back.reverse()
	var worst := 0
	var wrong: Array[String] = []
	_vessel.set_physics_process(false)
	for z: float in stops + back:
		var before := Time.get_ticks_usec()
		_world.streamer.update(z)
		worst = maxi(worst, Time.get_ticks_usec() - before)
		for area: String in AreaStreamer.RANGES:
			# Hysteresis may keep an extra area; a needed one must never be missing.
			if area in expected[z] and not _world.streamer.is_attached(area):
				wrong.append("%s missing at %.0f" % [area, z])
	_vessel.set_physics_process(true)
	print("MEASURE slowest area swap %.1f ms" % (worst / 1000.0))
	_check("each needed area is attached along the route and back %s" % [wrong], wrong.is_empty())
	_world.jump_to("surface")
	await _ticks(4)
	_check("far areas are detached at the surface", not _world.streamer.is_attached("Forest") and not _world.streamer.is_attached("Cavern"))


# --- Flights ---------------------------------------------------------------

func _check_shelf() -> void:
	var arrival := ExpeditionLayout.ARRIVAL
	_world.jump_to("shelf")
	await _ticks(10)
	_contacts.clear()
	var direct := await _fly_shelf([arrival, Vector2(8, 330), Vector2(8, 130), ExpeditionLayout.ANVIL + Vector2(0, 26)])
	print("MEASURE direct route arrival to Anvil: %.0f s, %.0f m, %d hull contacts" % [direct.seconds, direct.metres, _contacts.size()])
	_check("direct route reaches the Anvil at half speed", direct.arrived)
	_world.jump_to("shelf")
	await _ticks(10)
	_contacts.clear()
	var loop := await _fly_shelf([arrival, Vector2(-120, 560), ExpeditionLayout.RIB_ARCH + Vector2(40, 0), Vector2(-300, 470),
		ExpeditionLayout.ANCHOR + Vector2(24, 0), Vector2(-92, 235), Vector2(30, 300), ExpeditionLayout.CHIMNEYS + Vector2(-30, 0),
		ExpeditionLayout.WHALE_FALL + Vector2(-26, 0), Vector2(60, 100), ExpeditionLayout.ANVIL + Vector2(0, 26)])
	print("MEASURE detour through arch, kelp, coral crown, chimneys and whale: %.0f s, %.0f m, %d contacts" % [loop.seconds, loop.metres, _contacts.size()])
	_check("optional detour completes and takes at least four minutes", loop.arrived and loop.seconds >= 240.0)
	# Off course: three minutes on a heading away from everything.
	for heading: float in [135.0, 225.0, 100.0]:
		_world.jump_to("shelf")
		await _ticks(10)
		var drift := arrival + Vector2.from_angle(deg_to_rad(heading - 90.0)) * 720.0
		var end := await _fly_shelf([arrival, drift], 180.0)
		var at := Vector2(_vessel.global_position.x, _vessel.global_position.z)
		print("MEASURE off course %03.0f for %.0f s: at (%.0f, %.0f), %.0f m from the arrival point, edge distances W %.0f E %.0f S %.0f, nearest landmark %s" % [
			heading, end.seconds, at.x, at.y, at.distance_to(arrival), at.x - ExpeditionLayout.SHELF_MIN_X, ExpeditionLayout.SHELF_MAX_X - at.x,
			ExpeditionLayout.SHELF_SOUTH_Z - at.y, _nearest_landmark(at)])


func _nearest_landmark(at: Vector2) -> String:
	var marks := {"Anvil": ExpeditionLayout.ANVIL, "rib arch": ExpeditionLayout.RIB_ARCH, "anchor": ExpeditionLayout.ANCHOR,
		"chimneys": ExpeditionLayout.CHIMNEYS, "whale bones": ExpeditionLayout.WHALE_FALL, "standing stone": ExpeditionLayout.STANDING_STONE}
	var best := ""
	var distance := INF
	for key: String in marks:
		if at.distance_to(marks[key]) < distance:
			distance = at.distance_to(marks[key])
			best = key
	return "%s %.0f m at %03.0f" % [best, distance, ExpeditionLayout.heading_to(at, marks[best])]


## Half speed along waypoints, holding about 9 m above the floor.
func _fly_shelf(points: Array, limit := 900.0) -> Dictionary:
	var ticks := 0
	var metres := 0.0
	var next := 1
	var stuck := 0
	var climb := 0
	var last := _vessel.global_position
	while next < points.size() and ticks < limit * 60:
		var at := _vessel.global_position
		var target: Vector2 = points[next]
		var flat := Vector2(at.x, at.z)
		if flat.distance_to(target) < 8.0:
			next += 1
			continue
		_vessel.rotation.y = ExpeditionLayout.yaw_for_heading(ExpeditionLayout.heading_to(flat, target))
		var ahead := flat + (target - flat).normalized() * 20.0
		var want := maxf(UpperShelf.floor_y(flat.x, flat.y), UpperShelf.floor_y(ahead.x, clampf(ahead.y, 0, 1000))) + 9.0
		var rise := 0
		if at.y < want - 1.5 or climb > 0:
			rise = 2
		elif at.y > want + 1.5:
			rise = -2
		_vessel.longitudinal_detent = 2
		_vessel.vertical_detent = rise
		await physics_frame
		ticks += 1
		climb -= 1
		var step := Vector2(_vessel.global_position.x - last.x, _vessel.global_position.z - last.z).length()
		metres += step
		last = _vessel.global_position
		stuck = stuck + 1 if step < 0.02 and ticks > 300 else 0
		if stuck > 90:
			climb = 300
			stuck = 0
	_vessel.all_stop()
	return {"seconds": ticks / 60.0, "metres": metres, "arrived": next >= points.size()}


func _check_crossing() -> void:
	_world.jump_to("cliff")
	await _ticks(10)
	_contacts.clear()
	_vessel.sonar.powered = true
	_vessel.sonar.automatic = true
	_vessel.sonar.full_sweep = true
	_vessel.sonar.deadline = _vessel.sonar.clock + 0.5
	var mouth := Vector3(ExpeditionLayout.MOUTH_X, -ExpeditionLayout.APPROACH_DEPTH, ExpeditionLayout.FAR_WALL_Z)
	_check_mouth_visibility()
	var heading := ExpeditionLayout.heading_to(ExpeditionLayout.ANVIL, Vector2(mouth.x, mouth.z))
	_vessel.rotation.y = ExpeditionLayout.yaw_for_heading(heading)
	var ticks := 0
	var cliff_lamp_lost := -1.0
	var cavern_lamp := -1.0
	var cliff_sonar_last := -1.0
	var far_sonar_first := -1.0
	var pulse := -1
	_vessel.longitudinal_detent = 2
	while _vessel.global_position.z > ExpeditionLayout.FAR_WALL_Z + 10.0 and ticks < 60 * 300:
		# Hold level until clear of the rim, then come down to the charted depth.
		_vessel.vertical_detent = -2 if _vessel.global_position.z < -5.0 and _vessel.get_depth() < ExpeditionLayout.APPROACH_DEPTH - 1.2 else 0
		await physics_frame
		ticks += 1
		var seconds := ticks / 60.0
		var at := _vessel.global_position
		# Distance back to the cliff face and shelf rim: could a turned headlight still reach them?
		var cliff_distance := Vector3(0, at.y - minf(at.y, ExpeditionLayout.SHELF_Y), at.z).length() if at.z < 0 else 0.0
		if cliff_lamp_lost < 0 and cliff_distance > HEADLIGHT_RANGE:
			cliff_lamp_lost = seconds
		if cavern_lamp < 0 and ticks % 15 == 0 and _headlight_hits():
			cavern_lamp = seconds
		if _vessel.sonar.frame.get("id", -1) != pulse and _vessel.sonar.clock - _vessel.sonar.frame.get("time", INF) > 1.0:
			pulse = _vessel.sonar.frame.id
			var cliff := false
			var far := false
			for echo in _vessel.sonar.echoes:
				cliff = cliff or echo.position.z > -12.0
				far = far or echo.position.z < ExpeditionLayout.FAR_WALL_Z + 20.0
			if cliff:
				cliff_sonar_last = seconds
			if far and far_sonar_first < 0:
				far_sonar_first = seconds
	var end := _vessel.global_position
	print("MEASURE crossing at half speed on %03.0f: %.0f s to the mouth, ended at %s, depth %.0f m" % [heading, ticks / 60.0, end.round(), -end.y])
	print("MEASURE headlight: cliff out of reach at %.0f s, cavern face first lit at %.0f s, %.0f s with neither" % [cliff_lamp_lost, cavern_lamp, cavern_lamp - cliff_lamp_lost])
	print("MEASURE full sweep every 6 s: last cliff return at %.0f s, first far wall return at %.0f s, gap %.0f s" % [cliff_sonar_last, far_sonar_first, far_sonar_first - cliff_sonar_last])
	_check("the cliff leaves headlight reach well before the cavern appears", cliff_lamp_lost >= 0 and cavern_lamp - cliff_lamp_lost > 60.0)
	_check("compass heading and approach depth bring the sub to the mouth", absf(end.x - ExpeditionLayout.MOUTH_X) < 10.0 and _contacts.is_empty())
	if not _contacts.is_empty():
		print("  crossing contacts: %s" % [_contacts])
	_vessel.sonar.powered = false
	_vessel.all_stop()
	# Missing the mouth: the wall is solid, sonar sees it, and the seam is there to follow.
	for offset: float in [140.0, -140.0]:
		_vessel.global_transform = Transform3D(Basis.IDENTITY, Vector3(mouth.x + offset, mouth.y + offset * 0.0 + 7.0, ExpeditionLayout.FAR_WALL_Z + 40.0))
		_vessel.velocity = Vector3.ZERO
		_vessel.reset_physics_interpolation()
		_contacts.clear()
		_vessel.step_detents(2, 0)
		await _ticks(900)
		_check("missed entrance %+.0f m: the far wall stops the hull" % offset, _vessel.global_position.z > ExpeditionLayout.FAR_WALL_Z and not _contacts.is_empty())
		_vessel.all_stop()
		var seam := _ray(_vessel.global_position, _vessel.global_position + Vector3(0, 0, -60))
		var down := _ray(Vector3(mouth.x + offset, -ExpeditionLayout.APPROACH_DEPTH + (absf(offset) - 46.0) * 0.085, ExpeditionLayout.FAR_WALL_Z + 30), Vector3(mouth.x + offset, -ExpeditionLayout.APPROACH_DEPTH + (absf(offset) - 46.0) * 0.085, ExpeditionLayout.FAR_WALL_Z - 5))
		_check("missed entrance %+.0f m: a seam stands proud of the wall at its depth" % offset, not seam.is_empty() and not down.is_empty() and "Seam" in str(down.collider.get_path()))


## A level headlight flying the charted depth must find rock at the mouth from
## any lateral error that would still pass through or just beside the opening.
func _check_mouth_visibility() -> void:
	var blind: Array[float] = []
	for offset in range(-34, 35, 2):
		var found := false
		for ahead: float in [27.0, 20.0, 14.0, 9.0]:
			_vessel.global_transform = Transform3D(Basis.IDENTITY, Vector3(ExpeditionLayout.MOUTH_X + offset, -ExpeditionLayout.APPROACH_DEPTH, ExpeditionLayout.FAR_WALL_Z + ahead + 3.1))
			_vessel.headlight.force_update_transform()
			found = found or _headlight_hits()
		if not found:
			blind.append(float(offset))
	print("MEASURE lateral offsets (m) where the headlight finds nothing at the mouth: %s" % [blind])
	_check("the mouth shows itself to a headlight across its width", blind.size() <= 4)
	_world.jump_to("cliff")


func _headlight_hits() -> bool:
	var origin := _vessel.headlight.global_position
	var forward := -_vessel.global_basis.z
	for ring in range(0, 4):
		for index in range(maxi(1, ring * 8)):
			var angle := TAU * index / maxi(1, ring * 8)
			var tilt := tan(deg_to_rad(14.0 * ring / 3.0))
			var direction := _vessel.global_basis * Vector3(cos(angle) * tilt, sin(angle) * tilt, -1).normalized()
			var hit := _ray(origin, origin + direction * HEADLIGHT_RANGE)
			if not hit.is_empty() and hit.position.z < ExpeditionLayout.FAR_WALL_Z + 20.0 and forward.z < 0:
				return true
	return false


func _check_deep() -> void:
	var mouth_x := ExpeditionLayout.MOUTH_X
	_world.jump_to("wreck")
	await _ticks(10)
	_contacts.clear()
	_check("old chart is not offered from the cavern entrance", _world.available_action() == "")
	# The bow break is a narrow pass; the case is within reach from just outside it.
	var chart := ExpeditionBlockout.old_chart_point()
	await _fly([Vector3(chart.x, -490, -545), Vector3(chart.x, chart.y + 1.0, chart.z + 3.0)])
	await _ticks(300)
	_check("old chart is offered beside the bow break", _world.available_action() == "old_chart")
	_world.interact()
	_check("E recovers the old chart once", _world.has_old_chart and _world.available_action() == "")
	var points: Array[Vector3] = [Vector3(chart.x, -478, -545), Vector3(mouth_x + 45, -476, -668), Vector3(mouth_x, -482, -700)]
	for index in range(ExpeditionLayout.PASSAGE_START, ExpeditionLayout.CAVE.size()):
		points.append(ExpeditionLayout.CAVE[index][0])
	points.append(Vector3(-180, -1975, -2560))
	var before := _contacts.size()
	var lamp: Vector3 = (_world.get_node("Cavern").find_child("MiniSubLamp", true, false) as MeshInstance3D).get_aabb().get_center()
	_lamp_sighted = INF
	_watch_lamp = lamp
	var passage := await _fly(points, 3)
	var mini := _vessel.global_position
	_watch_lamp = Vector3.ZERO
	print("MEASURE mini-sub lamp first in front of the window in clear view at %.0f m" % _lamp_range)
	_check("the pilot passes in clear sight of the mini-sub lamp inside 60 m", _lamp_range > 0.0 and _lamp_range < 60.0 and _lamp_sighted < 30.0)
	print("MEASURE wreck to forest at half ahead and full trim: %.0f s, %.0f m depth, %d hull contacts" % [passage.seconds, -mini.y, _contacts.size() - before])
	_check("scripted pilot gets from the wreck through the passage to the forest", passage.arrived)
	var seen := _ray(ExpeditionLayout.CAVE[ExpeditionLayout.CAVE.size() - 2][0], ExpeditionLayout.MINI_SUB + Vector3(0, 1.2, 0))
	_check("mini-sub is in open view from the passage centre line", not seen.is_empty() and "MiniSub" in str(seen.collider.get_path()))
	# Two ways to the base: up the ridge to the south-west lane, or round to the east lane.
	var y := ExpeditionLayout.FOREST_Y
	var clearing := Vector3(ExpeditionLayout.CLEARING.x, y + 6, ExpeditionLayout.CLEARING.y)
	var south_west := clearing + Vector3(-1, 0, 1).normalized() * 80.0
	_contacts.clear()
	var ridge := await _fly([Vector3(-180, y + 45, -2570), Vector3(-165, y + 45, -2740), Vector3(-112, y + 45, -2825), Vector3(south_west.x, y + 45, south_west.z), south_west, clearing])
	print("MEASURE forest exit to clearing along the ridge: %.0f s, %d contacts" % [ridge.seconds, _contacts.size()])
	_check("ridge approach reaches the clearing", ridge.arrived)
	_vessel.global_position = Vector3(-180, y + 25, -2545)
	_vessel.reset_physics_interpolation()
	await _ticks(5)
	_contacts.clear()
	var east := clearing + Vector3(85, 0, 0)
	var round_east := await _fly([Vector3(-60, y + 45, -2640), Vector3(east.x, y + 45, -2800), Vector3(east.x, y + 6, east.z), clearing])
	print("MEASURE forest exit to clearing by the east lane: %.0f s, %d contacts" % [round_east.seconds, _contacts.size()])
	_check("east approach reaches the clearing", round_east.arrived)
	var airlock := ResearchStation.cell_position(11.5, 26) + Vector3(0, 2.5, 0)
	var from_exit := _ray(Vector3(-180, y + 8, -2545), airlock)
	_check("station is screened from the forest entrance", not from_exit.is_empty())
	var screened := 0
	for index in range(16):
		var direction := Vector2.from_angle(TAU * index / 16.0)
		var at := Vector2(airlock.x, airlock.z) + direction * 110.0
		if not _ray(Vector3(at.x, y + 8, at.y), airlock).is_empty():
			screened += 1
	print("MEASURE airlock hidden from %d of 16 directions at 110 m, 8 m up" % screened)


## Flies straight legs with the real vessel, choosing trim for each leg's slope.
func _fly(points: Array, fast_trim := 2, limit := 1500.0) -> Dictionary:
	var ticks := 0
	var next := 0
	var stuck := 0
	var last := _vessel.global_position
	while next < points.size() and ticks < limit * 60:
		var at := _vessel.global_position
		var target: Vector3 = points[next]
		var flat := Vector2(at.x, at.z)
		var gap := Vector2(target.x, target.z) - flat
		var rise := target.y - at.y
		if gap.length() < 5.0 and absf(rise) < 4.0:
			next += 1
			continue
		if gap.length() >= 2.0:
			_vessel.rotation.y = ExpeditionLayout.yaw_for_heading(ExpeditionLayout.heading_to(flat, Vector2(target.x, target.z)))
		var trim := 0
		if absf(rise) > 0.8:
			trim = int(signf(rise)) * (fast_trim if absf(rise) > 4.0 else 1)
		# Slow down when the leg is steeper than half ahead can follow.
		var speed := 0
		if gap.length() >= 4.0:
			speed = 1 if absf(rise) > gap.length() * 1.3 else 2
		_vessel.longitudinal_detent = speed
		_vessel.vertical_detent = trim
		await physics_frame
		ticks += 1
		_look_for_lamp()
		stuck = stuck + 1 if _vessel.global_position.distance_to(last) < 0.004 else 0
		last = _vessel.global_position
		if stuck > 600:
			print("  stuck at %s heading for %s" % [at.round(), target.round()])
			break
	_vessel.all_stop()
	return {"seconds": ticks / 60.0, "arrived": next >= points.size()}


## Records when a lamp is inside the front window's view with nothing in the way.
func _look_for_lamp() -> void:
	if _watch_lamp == Vector3.ZERO:
		return
	var eye := _vessel.global_transform * Vector3(-0.55, 0.28, -3.0)
	var offset := _watch_lamp - eye
	if offset.length() > 60.0 or (-_vessel.global_basis.z).dot(offset.normalized()) < cos(deg_to_rad(40)):
		return
	var hit := _ray(eye, _watch_lamp)
	if hit.is_empty() or hit.position.distance_to(_watch_lamp) < 0.6:
		if _lamp_range < 0:
			_lamp_range = offset.length()
		_lamp_sighted = minf(_lamp_sighted, offset.length())


func _check_station() -> void:
	_world.jump_to("base")
	await _ticks(30)
	_vessel.step_detents(0, -1)
	await _ticks(180)
	_vessel.all_stop()
	await _ticks(240)
	_check("a slow sub low in the clearing is offered the suit", _world.available_action() == "suit_up")
	_world.interact()
	await _ticks(60)
	var diver := _world.diver
	var station := _world.station
	_check("suiting up puts the walker on the floor beside the sub", _world.suited and diver.is_on_floor() and absf(diver.global_position.y - ExpeditionLayout.FOREST_Y) < 0.5)
	var parked := _vessel.global_position
	var outer := ResearchStation.cell_position(11.5, 26)
	var walk := await _walk([Vector3(outer.x, 0, ExpeditionLayout.CLEARING.y - 24), outer + Vector3(0, 0, 2.2)])
	print("MEASURE walk from the parked sub to the airlock: %.0f s, %.0f m" % [walk.seconds, walk.metres])
	_check("diver walks from the sub to the airlock", walk.arrived)
	_check("closed outer door stops the diver", not (await _walk([ResearchStation.cell_position(11.5, 24)], 8.0)).arrived)
	await _walk([outer + Vector3(0, 0, 2.2)])
	await _cycle()
	_check("airlock opens the outer door only", station.door_state == ResearchStation.Door.OUTER_OPEN)
	_check("diver enters the chamber", (await _walk([ResearchStation.cell_position(11.5, 24)])).arrived)
	_check("inner door is still shut", not (await _walk([ResearchStation.cell_position(11.5, 20)], 6.0)).arrived)
	await _walk([ResearchStation.cell_position(11.5, 24)])
	await _cycle()
	_check("cycling from the chamber swaps the doors", station.door_state == ResearchStation.Door.INNER_OPEN)
	_check("diver reaches the hub", (await _walk([ResearchStation.cell_position(11.5, 20)])).arrived)
	var blocked := await _walk([ResearchStation.cell_position(11.5, 8)], 12.0)
	_check("flooded compartment blocks the direct corridor", not blocked.arrived and diver.global_position.z > ResearchStation.cell_position(0, 13).z)
	await _walk([ResearchStation.cell_position(11.5, 20)])
	var hub := ResearchStation.cell_position(11.5, 19.5)
	var table := ResearchStation.chart_point()
	var crew := await _walk([ResearchStation.cell_position(3.5, 19.5), ResearchStation.cell_position(3.5, 10.5),
		ResearchStation.cell_position(6.0, 10.5), ResearchStation.cell_position(3.5, 10.5), ResearchStation.cell_position(3.5, 2.5),
		table + Vector3(-2.0, 0, 0)])
	print("MEASURE hub to survey room by the crew corridor: %.0f s, %.0f m" % [crew.seconds, crew.metres])
	_check("crew corridor reaches the survey room with the power off", crew.arrived)
	_check("ruins chart is offered at the table", _world.available_action() == "ruins_chart")
	_world.interact()
	_check("ruins chart is taken", _world.has_ruins_chart)
	var service := await _walk([ResearchStation.cell_position(9.5, 4.5), ResearchStation.cell_position(15.0, 4.5),
		ResearchStation.cell_position(16.5, 2.5), ResearchStation.cell_position(19.5, 2.5),
		ResearchStation.cell_position(19.5, 10.5), ResearchStation.cell_position(17.8, 10.5), ResearchStation.cell_position(19.5, 10.5),
		ResearchStation.cell_position(19.5, 19.5), hub])
	print("MEASURE survey room to hub by the service wing: %.0f s, %.0f m" % [service.seconds, service.metres])
	_check("service wing leads back from the survey room", service.arrived)
	# The inner door was left open, so only the chamber needs a cycle.
	_check("diver is back in the chamber", (await _walk([ResearchStation.cell_position(11.5, 21), ResearchStation.cell_position(11.5, 24)])).arrived)
	await _cycle()
	_check("diver leaves by the same airlock", (await _walk([outer + Vector3(0, 0, 2.2)])).arrived)
	var back := await _walk([Vector3(outer.x, 0, ExpeditionLayout.CLEARING.y - 24), Vector3(parked.x + 3.2, 0, parked.z)])
	print("MEASURE walk back to the sub: %.0f s" % back.seconds)
	_check("E is offered to return to the sub", _world.available_action() == "board")
	_world.interact()
	await _ticks(10)
	_check("boarding returns the pilot view and the sub has not moved", not _world.suited and _vessel.pilot_camera.current and _vessel.global_position.distance_to(parked) < 0.05)
	_world.cycle_chart()
	var pages: Array = []
	while _world.chart.visible and pages.size() < 6:
		pages.append(_world.chart.page)
		_world.cycle_chart()
	_check("N steps through all three charts and puts them away", pages.size() == 3 and not _world.chart.visible)


func _cycle() -> void:
	if _world.available_action() != "airlock":
		_check("airlock offered at %s (saw '%s')" % [_world.diver.global_position, _world.available_action()], false)
		return
	_world.interact()
	await _ticks(int(ExpeditionBlockout.CYCLE_SECONDS * 60) + 10)


func _walk(points: Array, limit := 150.0) -> Dictionary:
	var diver := _world.diver
	var ticks := 0
	var next := 0
	var metres := 0.0
	var last := diver.global_position
	while next < points.size() and ticks < limit * 60:
		var gap: Vector3 = points[next] - diver.global_position
		gap.y = 0
		if gap.length() < 0.35:
			next += 1
			continue
		diver.drive = gap.normalized()
		await physics_frame
		ticks += 1
		metres += diver.global_position.distance_to(last)
		last = diver.global_position
	diver.drive = Vector3.ZERO
	await _ticks(2)
	return {"seconds": ticks / 60.0, "metres": metres, "arrived": next >= points.size()}


# --- Helpers ---------------------------------------------------------------

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _space().intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _space() -> PhysicsDirectSpaceState3D:
	return _world.get_world_3d().direct_space_state


func _ticks(count: int) -> void:
	for tick in range(count):
		await physics_frame


func _check(label: String, passed: bool) -> void:
	if passed:
		print("PASS %s" % label)
	else:
		_failures += 1
		printerr("FAIL %s" % label)
