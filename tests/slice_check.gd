extends SceneTree

const DIVE := preload("res://scenes/dive/Dive.tscn")
var _failures := 0
var _capture_dir := ""
var _dive: PrototypeDive
var _sub: PrototypeVessel
var _shots: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--capture-dir")
	if index >= 0:
		_capture_dir = args[index + 1]
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	if "--creature-only" not in args and "--power-only" not in args:
		await _sonar_and_contacts()
		await _survey_route()
	if "--power-only" not in args:
		await _creature_checks()
	if "--creature-only" not in args:
		await _power_checks()
	print("SLICE CHECK failures=%d" % _failures)
	quit(int(_failures > 0))


func _new_dive() -> void:
	if is_instance_valid(_dive):
		_dive.queue_free()
		await process_frame
	_dive = DIVE.instantiate()
	root.add_child(_dive)
	current_scene = _dive
	_sub = _dive.vessel
	_shots.clear()
	_sub.sonar.transmitted.connect(func(pulse: Dictionary) -> void:
		_shots.append(pulse.duplicate())
		print("PULSE %d t=%.3f auto=%s full=%s origin=%s" % [pulse.id, pulse.time, pulse.automatic, pulse.full, pulse.origin])
	)
	await _ticks(5)
	_sub.cabin.capture_controls()
	await _tap(KEY_F)


func _sonar_and_contacts() -> void:
	await _new_dive()
	var sonar := _sub.sonar
	_place(Vector3(-60, -475, 90))
	await _tap(KEY_Q)
	_check("Off rejects manual fire", _shots.is_empty())
	await _tap(KEY_P)
	await _ticks(370)
	_check("Manual idles without scheduled fire", _shots.is_empty())
	sonar.aim.y = -85
	_key(KEY_Q, true)
	await _ticks(70)
	_key(KEY_Q, true, true)
	await _ticks(13)
	_check("Manual held and key echo emit once; downward cone returns shelf",
		_shots.size() == 1 and not sonar.echoes.is_empty() and sonar.echoes[0].depth > 20)
	_capture("sonar-cone.png")
	_key(KEY_Q, false)
	await _tap(KEY_C)
	await _tap(KEY_Q)
	await _ticks(60)
	_check("Manual full sweep emits once with measured echoes", _shots.size() == 2 and _shots[-1].full and not sonar.echoes.is_empty())
	sonar.interval = 0.8
	await _tap(KEY_M)
	var first_deadline := sonar.deadline
	await _tap(KEY_Q)
	await _until_sonar(first_deadline + 0.005)
	_check("Automatic starts on configured deadline, Q adds nothing", _shots.size() == 3 and absf(_shots[-1].time - first_deadline) <= 0.018)
	await _tap(KEY_C)
	var second_deadline := sonar.deadline
	await _until_sonar(second_deadline + 0.005)
	_check("Coverage switch preserves automatic interval", _shots.size() == 4 and not _shots[-1].full and absf(_shots[-1].time - second_deadline) <= 0.018)
	await _until_sonar(sonar.deadline - 1.0 / 60.0 - 0.0001)
	_key(KEY_M, true)
	_key(KEY_Q, true)
	await _ticks(4)
	_key(KEY_M, false)
	await _ticks(70)
	_check("Due-tick Auto→Manual and held Q do not emit", _shots.size() == 4)
	_key(KEY_Q, false)
	await _tap(KEY_Q)
	await _ticks(18)
	var echoes_before_off := sonar.echoes.size()
	await _tap(KEY_P)
	await _tap(KEY_Q)
	await _ticks(60)
	_check("Off retains marks and rejects fire and late arrivals", _shots.size() == 5 and echoes_before_off > 0 and sonar.echoes.size() == echoes_before_off)
	await _ticks(485)
	_check("Old returns fade out", sonar.echoes.is_empty())
	await _tap(KEY_M)
	await _tap(KEY_P)
	await _until_sonar(sonar.deadline - 1.0 / 60.0 - 0.0001)
	await _tap(KEY_P)
	await _ticks(65)
	_check("Off on a due tick cancels the automatic deadline", _shots.size() == 5 and sonar.deadline == 0)
	var contact: Array[StringName] = []
	_sub.hull_contact.connect(func(kind: StringName, speed: float, _normal: Vector3) -> void:
		contact.append(kind)
		print("HULL %s %.2f m/s" % [kind, speed])
	)
	_place(Vector3(-5, -415, 45))
	_sub.rotation.y = -PI / 2
	_sub.step_detents(1, 0)
	await _ticks(240)
	_check("Slow scrape hits the wall once under sustained thrust", contact == [&"scrape"])
	_place(Vector3(-8, -415, 45))
	await _ticks(4)
	_sub.step_detents(2, 0)
	await _ticks(180)
	_check("Hard impact hits the wall and triggers camera feedback", contact.has(&"impact"))
	_sub.longitudinal_detent = 3
	await _ticks(140)
	_check("Holding thrust into a wall does not repeat the initial hard impact", contact == [&"scrape", &"impact"])


func _survey_route() -> void:
	await _new_dive()
	_check("Fresh dive spawns at 8 m", is_equal_approx(_sub.get_depth(), 8))
	await _tap(KEY_CTRL)
	await _tap(KEY_CTRL)
	var start := _sub.sonar.clock
	await _wait_depth(475, true)
	print("ROUTE gate depth=%.2f elapsed=%.2f" % [_sub.get_depth(), _sub.sonar.clock - start])
	_check("Normal route reaches shelf", _sub.get_depth() >= 475 and absf(_sub.sonar.clock - start - 240) <= 15)
	await _tap(KEY_SPACE)
	await _ticks(190)
	await _travel(Vector3(-60, -477, -119))
	await _tap(KEY_CTRL)
	await _tap(KEY_CTRL)
	await _wait_depth(506, true)
	_check("Drop reachable under power via the water above wreck", _sub.global_position.z < -104 and _sub.get_depth() >= 506)
	_sub.all_stop()
	_sub.step_detents(0, 2)
	await _wait_depth(474, false)
	_sub.all_stop()
	await _ticks(185)
	await _travel(Vector3(-55.0, -472, 19.0))
	_sub.step_detents(0, -1)
	await _wait_depth(484, true)
	_sub.all_stop()
	await _ticks(150)
	await _travel(Vector3(-55.1, -485, 10.3))
	_face(_dive.survey_plate.global_position)
	await _tap(KEY_H)
	await _ticks(5)
	_capture("wreck-inspection.png")
	_key(KEY_E, true)
	await _ticks(185)
	_key(KEY_E, false)
	print("SURVEY position=%s hold=%.2f" % [_sub.global_position, _dive.survey_time])
	_check("Visible wreck plate registers after a stationary E hold", _dive.survey_recorded)
	_sub.step_detents(0, 2)
	await _wait_depth(455, false)
	_sub.all_stop()
	await _ticks(180)
	await _travel(_dive.return_marker.global_position)
	await _ticks(145)
	print("RECOVERY remaining charge=%.2f CU" % _sub.battery.charge)
	_check("Normal route ends with Survey recovered", _dive.outcome == "Survey recovered" and _sub.online)
	_capture("survey-recovered.png")
	await _tap(KEY_ENTER)
	await _ticks(15)
	var restarted := current_scene as PrototypeDive
	_check("Restart after recovery clears a recorded survey", restarted != null
		and restarted != _dive and not restarted.survey_recorded and restarted.outcome.is_empty())
	_dive = restarted
	_sub = restarted.vessel


func _travel(target: Vector3) -> void:
	_face(target)
	var forward := -_sub.global_basis.z
	var distance := forward.dot(target - _sub.global_position)
	for tick in range(3600):
		if distance <= 1.9 or not _dive.outcome.is_empty():
			break
		_sub.longitudinal_detent = 3 if distance > 21 else (2 if distance > 10 else 1)
		await physics_frame
		distance = forward.dot(target - _sub.global_position)
	_sub.all_stop()
	await _ticks(190)


func _creature_checks() -> void:
	await _new_dive()
	var creature := _dive.creature
	var heard: Array[Dictionary] = []
	var remembered_at_reception: Array[Vector3] = []
	_sub.sonar.heard.connect(func(pulse: Dictionary) -> void:
		heard.append(pulse.duplicate())
		remembered_at_reception.append(creature.remembered)
		print("HEARD id=%d origin=%s auto=%s full=%s" % [pulse.id, pulse.origin, pulse.automatic, pulse.full])
	)
	creature.set_physics_process(false)
	_place(Vector3(-85, -485, 80))
	creature.global_position = Vector3(-85, -485, 56)
	await _ticks(8)
	await _tap(KEY_P)
	_sub.sonar.aim.y = -85
	await _tap(KEY_Q)
	await _ticks(35)
	_check("Directional miss yields no creature cue", heard.is_empty())
	_sub.sonar.aim = Vector2.ZERO
	creature.set_physics_process(true)
	await _tap(KEY_Q)
	await _ticks(10)
	await _tap(KEY_Q)
	await _ticks(15)
	_check("Repeated directional hits raise investigation confidence", heard.size() == 2 and creature.confidence >= 0.65)
	creature.set_physics_process(false)
	await _tap(KEY_C)
	await _tap(KEY_Q)
	var source: Vector3 = _shots[-1].origin
	_sub.longitudinal_detent = -3
	await _ticks(80)
	_check("Heard full sweep keeps the source at transmission position",
		heard.size() == 3 and heard[-1].full and remembered_at_reception[-1].is_equal_approx(source)
		and _sub.sonar.global_position.distance_to(source) > 0.5)
	_sub.sonar.interval = 0.5
	await _tap(KEY_M)
	await _ticks(35)
	_check("Automatic full sweep is also heard", heard.size() == 4 and heard[-1].automatic and heard[-1].full)
	await _tap(KEY_C)
	_sub.sonar.aim = Vector2.ZERO
	await _ticks(31)
	_check("Automatic Directional uses the same hearing cone", heard.size() == 5 and heard[-1].automatic and not heard[-1].full)

	await _new_dive()
	creature = _dive.creature
	creature.set_physics_process(false)
	_place(Vector3(-80, -410, 80))
	_sub.step_detents(1, 0)
	await _ticks(75)
	var slow_hum := _dive.perception.hum_range
	var slow_wake := _dive.perception.wake_strength
	_key(KEY_R, true)
	await _ticks(115)
	_check("Sprint raises both hum range and wake strength", _dive.perception.hum_range > slow_hum and _dive.perception.wake_strength > slow_wake)
	_key(KEY_R, false)
	await _ticks(4)
	_check("Releasing sprint restores the latched detent", not _sub.boosting and _sub.longitudinal_detent == 1)
	_key(KEY_R, true)
	await _tap(KEY_SPACE)
	await _ticks(4)
	_check("All-stop inhibits sprint until release", not _sub.boosting and _sub.longitudinal_detent == 0)
	_key(KEY_R, false)
	_place(Vector3(-85, -485, 80))
	creature.global_position = Vector3(-85, -485, 58)
	creature.set_physics_process(true)
	await _tap(KEY_H)
	var lit_x := creature.global_position.x
	await _ticks(100)
	_check("Direct headlight makes the creature peel sideways or down",
		absf(creature.global_position.x - lit_x) > 1.0 or creature.global_position.y < -486)
	_capture("headlight-encounter.png")

	creature.set_physics_process(false)
	creature.global_position = Vector3(-81, -490, 15)
	_sub.headlight.hide()
	_place(Vector3(-106, -490, 43))
	await _ticks(4)
	var visible_before := _sub.sonar.ray(creature.global_position, _sub.global_position, 1).is_empty()
	_key(KEY_R, true)
	for tick in range(420):
		if _sub.global_position.z <= 24:
			break
		await physics_frame
	await _tap(KEY_SPACE)
	_key(KEY_R, false)
	await _ticks(420)
	var hidden_after := not _sub.sonar.ray(creature.global_position, _sub.global_position, 1).is_empty()
	_check("A physical sprint and coast crosses behind a wreck cover stack", visible_before and hidden_after)
	print("COVER sprint endpoint=%s" % _sub.global_position)

	await _new_dive()
	creature = _dive.creature
	_place(Vector3(-85, -483, 69))
	creature.global_position = Vector3(-73, -483, 69)
	creature.patrol_center = creature.global_position
	creature.reset_physics_interpolation()
	await _tap(KEY_P)
	await _tap(KEY_C)
	for shot in range(13):
		await _tap(KEY_Q)
		await _ticks(62)
		if creature.bumps > 0:
			break
	_check("Dark flank approaches yield a physical hull probe", creature.bumps == 1)
	print("PROBE count=%d state=%s from=%s" % [creature.bumps, creature.state, creature.global_position])
	await _tap(KEY_P)
	var last_known := creature.remembered
	# Place the unpowered transmitter behind real wreck geometry for a repeatable cue-loss check.
	_place(Vector3(-55.5, -490, 10))
	creature.global_position = Vector3(-55.5, -490, -12)
	await _ticks(4)
	var blocked := not _sub.sonar.ray(creature.global_position, _sub.global_position, 1).is_empty()
	await _ticks(550)
	_check("Wreck cover blocks line of sight and stale contact enters search",
		blocked and creature.state == AbyssCreature.State.SEARCHING
		and creature.remembered.distance_to(last_known) < 6.0)
	print("SEARCH remembered=%s hidden_vessel=%s" % [creature.remembered, _sub.global_position])


func _face(target: Vector3) -> void:
	var direction := target - _sub.global_position
	_sub.rotation.y = atan2(-direction.x, -direction.z)
	_sub.reset_physics_interpolation()


func _power_checks() -> void:
	var budget := DiveBattery.new()
	_check("Exact charge permits one final pulse", budget.spend(100) and budget.charge == 0 and not budget.spend(1))
	await _new_dive()
	_place(Vector3(-85, -485, 80))
	_dive.creature.global_position = Vector3(-85, -485, 56)
	_dive.creature.set_physics_process(false)
	await _ticks(2)
	var last_ping: Array[int] = []
	_sub.sonar.heard.connect(func(pulse: Dictionary) -> void: last_ping.append(pulse.id))
	_sub.battery.charge = _sub.sonar.full_sweep_cost
	_sub.sonar.step(0, true, false, true, false, _sub.try_spend)
	_sub.sonar.step(0, false, false, false, true, _sub.try_spend)
	await _ticks(30)
	_check("Last paid pulse reaches the creature after blackout while CRT stays empty",
		not _sub.online and last_ping == [1] and _sub.sonar.echoes.is_empty() and _sub.sonar.frame.is_empty())
	await _new_dive()
	_sub.battery.charge = 0.6
	await _tap(KEY_P)
	await _tap(KEY_Q)
	_check("Insufficient charge rejects manual transmission without pulse debit", _shots.is_empty() and _sub.battery.charge > 0.59)
	_sub.sonar.interval = 0.25
	await _tap(KEY_M)
	await _ticks(22)
	_check("Insufficient charge also rejects automatic transmission", _shots.is_empty() and _sub.battery.charge > 0.57)

	await _new_dive()
	_sub.step_detents(0, -2)
	await _ticks(150)
	await _tap(KEY_SPACE)
	await _ticks(260)
	var hover := _sub.get_depth()
	await _ticks(20)
	_check("Powered all-stop holds depth after coast", is_equal_approx(_sub.get_depth(), hover) and _sub.online)
	await _tap(KEY_CTRL)
	await _tap(KEY_CTRL)
	await _tap(KEY_P)
	await _tap(KEY_C)
	await _tap(KEY_M)
	for tick in range(60 * 500):
		if not _sub.online:
			break
		await physics_frame
	print("LIVE DEPLETION t=%.2f depth=%.2f pulses=%d" % [_sub.sonar.clock, _sub.get_depth(), _shots.size()])
	_check("Fresh dive can exhaust its battery using actual loads and automatic pulses", not _sub.online and _shots.size() > 15)
	await _blackout_actions()
	await _wait_outcome()
	_check("Fresh-launched failure reaches the oxygen ending", _dive.outcome == "Dive ended")
	await _ticks(48)
	_capture("dive-ended.png")
	await _tap(KEY_ENTER)
	await _ticks(15)
	var restarted := current_scene as PrototypeDive
	_check("Restart clears outcome, survey, pulse, charge, wake, and torch state", restarted != null
		and restarted != _dive and restarted.outcome.is_empty() and not restarted.survey_recorded
		and is_equal_approx(restarted.vessel.get_depth(), 8.0)
		and restarted.vessel.battery.charge > 99.9 and restarted.vessel.sonar.pulse_count == 0
		and restarted.perception.wake.is_empty() and not restarted.vessel.torch.carried
		and restarted.creature.state == AbyssCreature.State.LISTENING and restarted.creature.bumps == 0)
	_dive = restarted
	_sub = restarted.vessel

	for scenario in ["blackout_shelf", "blackout_drop"]:
		await _new_dive()
		_dive._setup_failure_fixture(scenario)
		var start_depth := _sub.get_depth()
		await _ticks(170)
		var blackout_depth := _sub.get_depth()
		_check(scenario + " loses power through continuous load and starts sinking",
			not _sub.online and _sub.oxygen < _sub.tuning.oxygen_seconds and blackout_depth > start_depth)
		await _blackout_actions()
		_check(scenario + " early torch view is clear of fade and oxygen readout",
			_dive._vision_fade.color.a == 0.0 and _sub.get_node("%AheadHud").text.is_empty())
		_capture(scenario + "-torch-clear.png")
		await _ticks(1500)
		_check(scenario + " vision dims while torch remains on",
			_dive._vision_fade.color.a > 0.0 and _dive._vision_fade.color.a < 1.0 and _sub.torch.lit)
		if scenario == "blackout_shelf":
			_check("Shelf blackout settles on solid terrain", _sub.get_depth() > 498 and _sub.get_depth() < 499 and absf(_sub.actual_velocity.y) < 0.1)
			_capture("blackout-shelf-torch.png")
		else:
			_check("Drop blackout keeps sinking in open water", _sub.get_depth() > blackout_depth + 23 and _sub.actual_velocity.y < -1.4)
			_capture("blackout-drop-torch.png")
		while _sub.oxygen > 2.0 and _dive.outcome.is_empty():
			await physics_frame
		_check(scenario + " reaches full black before outcome with torch on",
			_dive._vision_fade.color.a == 1.0 and _sub.torch.lit and _dive.outcome.is_empty())
		_capture(scenario + "-full-dark.png")
		await _wait_outcome()
		print("BLACKOUT %s final=%.2f oxygen=%.1f" % [scenario, _sub.get_depth(), _sub.oxygen])
		_check(scenario + " reaches oxygen ending", _dive.outcome == "Dive ended" and is_zero_approx(_sub.oxygen))
		await _tap(KEY_ENTER)
		await _ticks(15)
		_check(scenario + " restarts to fresh lights and clear vision",
			current_scene != _dive and current_scene is PrototypeDive
			and current_scene.vessel.online and current_scene._vision_fade.color.a == 0.0)
		_dive = current_scene as PrototypeDive


func _blackout_actions() -> void:
	var pulse_count := _sub.sonar.pulse_count
	await _tap(KEY_W)
	await _tap(KEY_SHIFT)
	await _tap(KEY_H)
	await _tap(KEY_P)
	await _tap(KEY_Q)
	await _tap(KEY_SPACE)
	_check("Blackout ignores powered controls and sonar; all-stop does not restore power",
		not _sub.online and not _sub.headlight.visible and not _sub.sonar.powered
		and _sub.sonar.pulse_count == pulse_count and _sub.longitudinal_detent == 0
		and _sub.vertical_detent == 0 and _sub.sonar.echoes.is_empty())
	await _tap(KEY_F)
	await _tap(KEY_E)
	await _tap(KEY_T)
	_check("Walking, pickup, and independent torch remain usable without battery",
		not _sub.cabin.seated and _sub.torch.carried and _sub.torch.lit and not _sub.online)


func _wait_outcome() -> void:
	for tick in range(3150):
		if not _dive.outcome.is_empty():
			return
		await physics_frame


func _place(point: Vector3) -> void:
	_sub.all_stop()
	_sub.global_position = point
	_sub.velocity = Vector3.ZERO
	_sub.reset_physics_interpolation()


func _wait_depth(depth: float, down: bool) -> void:
	for tick in range(16000):
		if (_sub.get_depth() >= depth if down else _sub.get_depth() <= depth):
			return
		await physics_frame


func _until_sonar(at: float) -> void:
	while _sub.sonar.clock + 0.000001 < at:
		await physics_frame


func _capture(name: String) -> void:
	if _capture_dir.is_empty():
		return
	RenderingServer.force_draw()
	RenderingServer.force_sync()
	var image := root.get_texture().get_image()
	_check("render " + name, image != null and image.save_png(_capture_dir.path_join(name)) == OK)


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


func _check(label: String, passed: bool) -> void:
	print(("PASS " if passed else "FAIL ") + label)
	_failures += int(not passed)
