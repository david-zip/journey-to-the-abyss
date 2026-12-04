extends SceneTree
## Real-time frame timing at every location of the expedition blockout, headlight on
## and Automatic Full Sweep, which is the heaviest ordinary use.
## godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tests/expedition_perf.gd
## Add `-- --only kelp` to run the locations whose name contains a word. Leave the window alone.

const EXPEDITION := preload("res://scenes/expedition/Expedition.tscn")
const SECONDS := 8.0

var _world: ExpeditionBlockout
var _vessel: PrototypeVessel
var _only := ""
var _table: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--only")
	_only = args[index + 1] if index >= 0 else ""
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_world = EXPEDITION.instantiate()
	root.add_child(_world)
	current_scene = _world
	_vessel = _world.vessel
	for frame in range(10):
		await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("PERF %s, window %s, giant kelp %d" % [RenderingServer.get_video_adapter_name(), root.size, (_world.get_node("UpperShelf") as UpperShelf).kelp.plant_count])
	_vessel.cabin.release_capture()
	_vessel.cabin.set_process_input(false)
	_vessel.cabin.seated = true
	_vessel.cabin.call_deferred(&"_update_camera")
	var forest := ExpeditionLayout.FOREST_Y
	var mouth := ExpeditionLayout.MOUTH_X
	var passage := func(z: float) -> Vector3: return ExpeditionLayout.cave_section(z)[0]
	# name, start, point flown toward at half speed
	var places: Array[Array] = [
		["surface", Vector3(0, -8, 470), Vector3(0, -30, 440)],
		["shelf arrival", _over(Vector2(0, 470), 7), _over(Vector2(0, 420), 7)],
		["coral ridge", _over(Vector2(8, 290), 8), _over(Vector2(26, 240), 8)],
		["coral crown", _over(Vector2(-60, 215), 9), _over(Vector2(-100, 205), 9)],
		["kelp south edge", _over(Vector2(-280, 668), 9), _over(Vector2(-280, 600), 9)],
		["kelp middle", _over(Vector2(-300, 470), 9), _over(Vector2(-260, 420), 9)],
		["kelp low in the stalks", _over(Vector2(-220, 420), 4), _over(Vector2(-300, 400), 4)],
		["kelp from above", _over(Vector2(-280, 500), 28), _over(Vector2(-280, 420), 24)],
		["kelp lane", _over(Vector2(-292, 575), 6), _over(Vector2(-318, 490), 6)],
		["kelp lane low", _over(Vector2(-282, 405), 3), _over(Vector2(-250, 322), 3)],
		["rib arch", _over(Vector2(-300, 655), 8), _over(Vector2(-300, 610), 8)],
		["sand flats", _over(Vector2(300, 560), 7), _over(Vector2(300, 500), 7)],
		["chimneys", _over(Vector2(326, 420), 10), _over(Vector2(300, 390), 14)],
		["east boulders", _over(Vector2(505, 600), 9), _over(Vector2(505, 540), 9)],
		["south headwall", _over(Vector2(100, 960), 9), _over(Vector2(40, 975), 9)],
		["west slabs", _over(Vector2(-522, 500), 9), _over(Vector2(-522, 440), 9)],
		["anvil and rim", Vector3(0, -288, 40), Vector3(0, -288, -10)],
		["crossing", Vector3(-60, -400, -160), Vector3(-80, -420, -220)],
		["cavern mouth", Vector3(mouth, -483, -440), Vector3(mouth, -483, -505)],
		["cavern south of wreck", Vector3(mouth, -485, -510), Vector3(mouth - 55, -478, -545)],
		["cavern beside wreck", Vector3(mouth - 62, -475, -580), Vector3(mouth - 55, -475, -660)],
		["bow break", Vector3(mouth + 16.6, -503, -575), Vector3(mouth + 16.6, -505, -590)],
		["passage mouth", Vector3(mouth, -488, -695), passage.call(-760)],
		["passage middle", passage.call(-1300), passage.call(-1380)],
		["passage glow", passage.call(-2150), passage.call(-2230)],
		["mini-sub", Vector3(-184, -1974, -2455), Vector3(-184, -1976, -2500)],
		["forest exit", Vector3(-180, forest + 25, -2540), Vector3(-175, forest + 22, -2620)],
		["forked ridge", Vector3(-192, forest + 18, -2700), Vector3(-170, forest + 22, -2760)],
		["forest west", Vector3(-340, forest + 15, -2800), Vector3(-390, forest + 15, -2860)],
		["station ring", Vector3(-110, forest + 20, -2815), Vector3(-75, forest + 12, -2850)],
		["clearing facing station", Vector3(-40, forest + 7, -2878), Vector3(-40, forest + 7, -2890)],
	]
	for place in places:
		if _only == "" or _only in place[0]:
			await _leg(place[0], place[1], place[2])
	if _only == "" or _only in "station interior":
		await _inside()
	print("PERF SUMMARY")
	for row in _table:
		print("PERF " + row)
	quit(0)


func _over(at: Vector2, height: float) -> Vector3:
	return Vector3(at.x, UpperShelf.floor_y(at.x, at.y) + height, at.y)


func _leg(label: String, from: Vector3, to: Vector3) -> void:
	_vessel.all_stop()
	_vessel.velocity = Vector3.ZERO
	var heading := ExpeditionLayout.heading_to(Vector2(from.x, from.z), Vector2(to.x, to.z))
	_vessel.global_transform = Transform3D(Basis(Vector3.UP, ExpeditionLayout.yaw_for_heading(heading)), from)
	_vessel.reset_physics_interpolation()
	_world.streamer.update(from.z)
	_vessel.headlight.show()
	_vessel.sonar.powered = true
	_vessel.sonar.automatic = true
	_vessel.sonar.full_sweep = true
	_vessel.sonar.deadline = _vessel.sonar.clock + 0.2
	_world.get_node("ExteriorFill").light_energy = _world._fill_target(from)
	_vessel.longitudinal_detent = 2
	_vessel.vertical_detent = clampi(roundi(to.y - from.y), -2, 2)
	await _measure(label)


func _inside() -> void:
	_vessel.global_position = Vector3(-40, ExpeditionLayout.FOREST_Y + 6, -2885)
	_vessel.reset_physics_interpolation()
	_world.suited = true
	_vessel.set_physics_process(false)
	_vessel.get_node("Hud").hide()
	_world.station.set_door(ResearchStation.Door.INNER_OPEN)
	_world.diver.place(ResearchStation.cell_position(11.5, 20.5), 270.0)
	_world.diver.drive = Vector3.LEFT
	await _measure("station interior")


## Settles for a second, so shaders and culling are warm, then times real frames.
func _measure(label: String) -> void:
	var started := Time.get_ticks_usec()
	while Time.get_ticks_usec() - started < 1000000:
		await process_frame
	var frames: Array[float] = []
	var gpu := 0.0
	var physics := 0.0
	var calls := 0
	var primitives := 0
	started = Time.get_ticks_usec()
	var last := started
	while Time.get_ticks_usec() - started < SECONDS * 1000000.0:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu = maxf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		physics = maxf(physics, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		primitives = maxi(primitives, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var total := 0.0
	for value in frames:
		total += value
	frames.sort()
	var p99 := frames[int(frames.size() * 0.99)]
	var spikes := frames.filter(func(value: float) -> bool: return value > 16.7).size()
	var row := "%-24s fps %5.0f  p99 %6.2f ms  worst %6.2f  >16.7ms %3d  physics %5.2f  GPU %5.2f  calls %4d  tris %7d" % [
		label, 1000.0 * frames.size() / total, p99, frames[-1], spikes, physics, gpu, calls, primitives]
	_table.append(row)
	print("PERF " + row)
