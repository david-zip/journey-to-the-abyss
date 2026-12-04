extends SceneTree
## Rendered stills of the expedition blockout from the cockpit and the suit.
## godot --path . --audio-driver Dummy --resolution 1152x648 --script res://tests/expedition_captures.gd -- --capture-dir <folder> [--only name,name]

const EXPEDITION := preload("res://scenes/expedition/Expedition.tscn")

var _world: ExpeditionBlockout
var _vessel: PrototypeVessel
var _folder := ""
var _only := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--capture-dir")
	if index < 0:
		printerr("Pass -- --capture-dir <folder>")
		quit(1)
		return
	_folder = args[index + 1]
	index = args.find("--only")
	if index >= 0:
		_only = args[index + 1].split(",")
	DirAccess.make_dir_recursive_absolute(_folder)
	_world = EXPEDITION.instantiate()
	root.add_child(_world)
	current_scene = _world
	_vessel = _world.vessel
	await _frames(5)
	_vessel.cabin.release_capture()
	_vessel.cabin.set_process_input(false)
	_vessel.cabin.seated = true
	_vessel.set_physics_process(false)
	_vessel.get_node("Hud").hide()
	_vessel.headlight.show()
	var arrival := ExpeditionLayout.ARRIVAL
	var anvil := ExpeditionLayout.ANVIL
	var mouth_x := ExpeditionLayout.MOUTH_X
	var depth := ExpeditionLayout.APPROACH_DEPTH
	# name, sub position, heading, pitch of the pilot's look
	await _shot("shelf-ground", _over(arrival, 5.0), 0.0, -14.0)
	await _shot("shelf-sand", _over(Vector2(300, 520), 4.5), 40.0, -14.0)
	await _shot("coral-trail", _over(Vector2(18, 280), 7.0), 345.0, -8.0)
	await _shot("kelp", _over(Vector2(-240, 440), 8.0), 300.0, -4.0)
	await _shot("kelp-middle", _over(Vector2(-300, 470), 9.0), 45.0, -2.0)
	await _shot("kelp-low", _over(Vector2(-220, 420), 4.0), 285.0, 4.0)
	await _shot("kelp-edge", _over(Vector2(-280, 672), 9.0), 0.0, -2.0)
	await _shot("kelp-above", _over(Vector2(-280, 500), 30.0), 0.0, -22.0)
	await _shot("kelp-lane", _over(Vector2(-292, 575), 6.0), 345.0, 6.0)
	await _shot("kelp-lane-low", _over(Vector2(-282, 405), 3.5), 22.0, 8.0)
	await _shot("kelp-floor", _over(Vector2(-292, 575), 5.0), 345.0, -20.0)
	await _shot("kelp-up", _over(Vector2(-318, 490), 8.0), 40.0, 24.0)
	await _shot("kelp-anchor", _over(ExpeditionLayout.ANCHOR + Vector2(0, 22), 7.0), 0.0, -6.0)
	await _shot("rib-arch", _over(ExpeditionLayout.RIB_ARCH + Vector2(0, 34), 7.0), 0.0, 0.0)
	await _shot("chimneys", _over(ExpeditionLayout.CHIMNEYS + Vector2(-4, 34), 10.0), 5.0, 0.0)
	await _shot("whale", _over(ExpeditionLayout.WHALE_FALL + Vector2(0, 36), 8.0), 0.0, -6.0)
	await _shot("anvil", _over(anvil + Vector2(4, 34), 17.0), 355.0, 0.0)
	await _shot("south-headwall", _over(Vector2(100, 984), 8.0), 180.0, 0.0)
	await _shot("crossing-midway", Vector3(-70, -420, -220), 341.0, 0.0)
	await _shot("mouth-26m", Vector3(mouth_x, -depth, -454), 0.0, 0.0)
	await _shot("mouth-14m", Vector3(mouth_x + 5, -depth, -466), 0.0, 0.0)
	await _shot("far-wall-seam", Vector3(mouth_x + 130, -depth + 6, -456), 0.0, -4.0)
	await _shot("wreck", Vector3(mouth_x - 4, -494, -562), 0.0, 0.0)
	await _shot("old-chart-case", Vector3(mouth_x + 16.6, -506, -589), 0.0, -14.0)
	await _shot("passage-mouth", Vector3(mouth_x, -488, -702), 0.0, 0.0)
	await _shot("passage", Vector3(-190, -640, -940), 350.0, -20.0)
	await _shot("mini-sub", Vector3(-184, -1975, -2462), 335.0, -4.0)
	await _shot("mini-sub-close", Vector3(-182, -1976, -2472), 40.0, -6.0)
	await _shot("forest-exit", Vector3(-180, -1976, -2540), 0.0, 0.0)
	await _shot("ridge", Vector3(-192, -1982, -2712), 20.0, 2.0)
	await _shot("forest-canopy", Vector3(-300, -1975, -2800), 60.0, 0.0)
	await _shot("clearing-to-station", Vector3(-40, -1994, -2903), 0.0, -4.0)
	# From the suit.
	_vessel.global_transform = Transform3D(Basis.IDENTITY, Vector3(-40, -1994, -2885))
	_vessel.reset_physics_interpolation()
	await _frames(3)
	_world.suited = true
	var airlock := ResearchStation.cell_position(11.5, 26)
	await _suit("suit-sub", Vector3(-40, -2000, -2901), 180.0)
	await _suit("suit-airlock", airlock + Vector3(1.0, 0, 9.0), 6.0)
	_world.station.set_door(ResearchStation.Door.INNER_OPEN)
	await _suit("station-hub", ResearchStation.cell_position(11.5, 21.0), 0.0)
	await _suit("station-crew", ResearchStation.cell_position(3.5, 17.0), 0.0)
	await _suit("station-generator", ResearchStation.cell_position(17.4, 9.4), 215.0)
	await _suit("station-survey", ResearchStation.cell_position(9.0, 4.6), 40.0)
	_world.suited = false
	_world.diver.set_active(false)
	_vessel.pilot_camera.make_current()
	_world.has_old_chart = true
	_world.has_ruins_chart = true
	for page: Array in [["chart-shelf", ChartView.Page.SHELF], ["chart-old", ChartView.Page.OLD_EXPEDITION], ["chart-ruins", ChartView.Page.RUINS]]:
		_world.chart.show_page(page[1])
		await _save(page[0])
	quit(0)


func _over(at: Vector2, height: float) -> Vector3:
	return Vector3(at.x, UpperShelf.floor_y(at.x, at.y) + height, at.y)


func _wanted(name_of_shot: String) -> bool:
	return _only.is_empty() or name_of_shot in _only


func _shot(name_of_shot: String, at: Vector3, heading: float, pitch: float) -> void:
	if not _wanted(name_of_shot):
		return
	_vessel.global_transform = Transform3D(Basis(Vector3.UP, ExpeditionLayout.yaw_for_heading(heading)), at)
	var camera := _vessel.pilot_camera
	camera.position = _vessel.cabin.get_node("SeatView").position
	camera.rotation_degrees = Vector3(pitch, 0, 0)
	camera.make_current()
	_vessel.reset_physics_interpolation()
	camera.reset_physics_interpolation()
	_world.get_node("ExteriorFill").light_energy = _world._fill_target(at)
	await _save(name_of_shot)


func _suit(name_of_shot: String, feet: Vector3, heading: float) -> void:
	if not _wanted(name_of_shot):
		return
	_world.diver.place(feet, heading)
	_world.get_node("ExteriorFill").light_energy = _world._fill_target(_world.diver.camera_position())
	await _save(name_of_shot)


func _save(name_of_shot: String) -> void:
	if not _wanted(name_of_shot):
		return
	await _frames(40)
	await RenderingServer.frame_post_draw
	var path := _folder.path_join("%s.png" % name_of_shot)
	root.get_texture().get_image().save_png(path)
	print("CAPTURE %s" % path)


func _frames(count: int) -> void:
	for tick in range(count):
		await process_frame
