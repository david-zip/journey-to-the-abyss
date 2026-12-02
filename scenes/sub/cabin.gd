class_name SubmarineCabin
extends Node3D

const WALK_KEYS: Array[StringName] = [&"walk_forward", &"walk_back", &"walk_left", &"walk_right"]
const SEAT_KEYS: Array[StringName] = [
	&"seat_interact", &"throttle_ahead", &"throttle_astern", &"throttle_up", &"throttle_down",
	&"turn_left", &"turn_right", &"seat_freelook", &"all_stop",
	&"headlight", &"sonar_power", &"sonar_mode", &"sonar_coverage", &"sonar_fire",
	&"sonar_aim", &"survey_interact", &"boost", &"torch_toggle",
]
const TURN_KEYS: Array[StringName] = [&"turn_left", &"turn_right"]
const CABIN_LAYER := 1 << 2
const EYE_HEIGHT := 1.58
const WALK_PROXY_ORIGIN := Vector3(0.0, 2048.0, 0.0)

@onready var _vessel: PrototypeVessel = get_parent()
@onready var _proxy: Node3D = %WalkProxy
@onready var _walker: CharacterBody3D = %Walker
@onready var _capsule: CollisionShape3D = %WalkCapsule
@onready var _camera: Camera3D = %PilotCamera
@onready var _seat_view: Marker3D = %SeatView
@onready var _seat_exit: Marker3D = %SeatExit
@onready var _walk_spawn: Marker3D = %WalkSpawn

var seated := false
var controls_captured := false
var seat_exit_blocked := false
var freelook := false
var aiming := false
var survey_held := false
var interact_pressed := false
var sonar_edges: Array[bool] = [false, false, false, false]
var torch_pressed := false
var _boost_blocked := false
var _held: Dictionary[StringName, bool] = {}
var _pressed: Dictionary[StringName, int] = {}
var _turn_blocked: Dictionary[StringName, bool] = {}
var _mouse_motion := Vector2.ZERO
var _discard_mouse_motion := false
var _walk_look := Vector2.ZERO
var _seat_look := Vector2.ZERO
var _look_return_from := Vector2.ZERO
var _look_return_elapsed := 0.0


func _ready() -> void:
	_proxy.global_position = WALK_PROXY_ORIGIN
	var shell := StaticBody3D.new()
	shell.collision_layer = CABIN_LAYER
	shell.collision_mask = 0
	_proxy.add_child(shell)
	# Use the visible boxes as the source of the stationary cabin collision geometry.
	for part: MeshInstance3D in %CabinShell.get_children():
		var box := part.mesh as BoxMesh
		var shape := BoxShape3D.new()
		shape.size = box.size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = part.transform
		shell.add_child(collider)
	_walker.position = _walk_spawn.position
	_walker.reset_physics_interpolation()
	get_window().focus_exited.connect(release_capture)
	capture_controls()
	_update_camera()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"release_capture"):
		release_capture()
		get_viewport().set_input_as_handled()
		return
	if not controls_captured:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			capture_controls()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if _discard_mouse_motion:
			_discard_mouse_motion = false
		elif not seated or _is_held(&"seat_freelook") or _is_held(&"sonar_aim"):
			_mouse_motion += event.screen_relative
		return
	if event.is_echo():
		return
	for action in WALK_KEYS:
		_track_action(event, action)
	for action in SEAT_KEYS:
		_track_action(event, action)


func _track_action(event: InputEvent, action: StringName) -> void:
	if event.is_action_released(action):
		_held.erase(action)
		_turn_blocked.erase(action)
	elif event.is_action_pressed(action) and not _is_held(action):
		_held[action] = true
		_pressed[action] = _pressed.get(action, 0) + 1


func capture_controls() -> void:
	controls_captured = true
	_discard_mouse_motion = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release_capture() -> void:
	controls_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_held.clear()
	_pressed.clear()
	_turn_blocked.clear()
	_mouse_motion = Vector2.ZERO
	_vessel.hold_heading()
	_vessel.boosting = false


func can_reach_seat() -> bool:
	var seat_feet := _seat_view.position - Vector3.UP * EYE_HEIGHT
	return _walker.position.distance_to(seat_feet) <= _vessel.tuning.seat_reach


func _change_seat() -> bool:
	if seated:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = _capsule.shape
		query.collision_mask = CABIN_LAYER
		query.transform.origin = _proxy.global_position + _seat_exit.position + _capsule.position
		if not _walker.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			seat_exit_blocked = true
			return false
		_walker.position = _seat_exit.position
		_walker.velocity = Vector3.ZERO
		_walker.reset_physics_interpolation()
		_walk_look = _seat_look
	elif not can_reach_seat():
		return false
	seated = not seated
	seat_exit_blocked = false
	_seat_look = Vector2.ZERO
	_look_return_from = Vector2.ZERO
	_look_return_elapsed = 0.0
	_mouse_motion = Vector2.ZERO
	_block_held_turns()
	_vessel.hold_heading()
	_update_camera()
	_camera.reset_physics_interpolation()
	return true


func step_controls(delta: float) -> void:
	var changed_seat := _pressed.has(&"seat_interact") and _change_seat()
	var commands := seated and not changed_seat and _vessel.online
	var wants_aim := commands and _is_held(&"sonar_aim") and _vessel.sonar.powered and not _vessel.sonar.full_sweep
	if wants_aim != aiming:
		_block_held_turns()
		_vessel.hold_heading()
	aiming = wants_aim
	var wants_freelook := seated and _is_held(&"seat_freelook")
	if wants_freelook != freelook:
		_block_held_turns()
		_vessel.hold_heading()
		if not wants_freelook:
			_look_return_from = _seat_look
			_look_return_elapsed = 0.0
	freelook = wants_freelook
	var stop := _pressed.has(&"all_stop") and (seated or can_reach_seat())
	if not _is_held(&"boost"):
		_boost_blocked = false
	elif stop or changed_seat:
		_boost_blocked = true
	_vessel.boosting = commands and _is_held(&"boost") and not _boost_blocked
	if stop:
		_vessel.all_stop()
	elif commands:
		var longitudinal_step := _press_axis(&"throttle_ahead", &"throttle_astern")
		var vertical_step := _press_axis(&"throttle_up", &"throttle_down")
		_vessel.step_detents(longitudinal_step, vertical_step)
	if commands and controls_captured and not freelook and not aiming and not stop:
		_vessel.turn_input = int(_can_turn(&"turn_right")) - int(_can_turn(&"turn_left"))
	else:
		_vessel.turn_input = 0
	var motion_degrees := _mouse_motion * _vessel.tuning.mouse_degrees_per_pixel
	if aiming:
		var aim := _vessel.sonar.aim + Vector2(motion_degrees.x, -motion_degrees.y)
		_vessel.sonar.aim = aim.clamp(Vector2(-160, -85), Vector2(160, 85))
	if commands and _pressed.has(&"headlight"):
		_vessel.headlight.visible = not _vessel.headlight.visible
	sonar_edges.assign([commands and _pressed.has(&"sonar_power"),
		commands and _pressed.has(&"sonar_mode"), commands and _pressed.has(&"sonar_coverage"),
		commands and _pressed.has(&"sonar_fire")])
	survey_held = commands and _is_held(&"survey_interact")
	interact_pressed = _pressed.has(&"survey_interact")
	torch_pressed = _pressed.has(&"torch_toggle")
	if seated:
		if aiming:
			pass
		elif freelook:
			_seat_look -= motion_degrees
			_seat_look.x = clampf(_seat_look.x, -100.0, 100.0)
			_seat_look.y = clampf(_seat_look.y, -75.0, 75.0)
		else:
			_look_return_elapsed += delta
			var ratio := clampf(_look_return_elapsed / _vessel.tuning.look_return_seconds, 0.0, 1.0)
			_seat_look = _look_return_from.lerp(Vector2.ZERO, smoothstep(0.0, 1.0, ratio))
	else:
		_walk_look -= motion_degrees
		_walk_look.x = wrapf(_walk_look.x, -180.0, 180.0)
		_walk_look.y = clampf(_walk_look.y, -85.0, 85.0)
		var walk_direction := Vector3(
			float(_is_held(&"walk_right")) - float(_is_held(&"walk_left")), 0.0,
			float(_is_held(&"walk_back")) - float(_is_held(&"walk_forward"))
		)
		var oriented_walk := walk_direction.normalized().rotated(Vector3.UP, deg_to_rad(_walk_look.x))
		_walker.velocity = oriented_walk * _vessel.tuning.walk_speed
		_walker.move_and_slide()
	_mouse_motion = Vector2.ZERO
	_pressed.clear()
	_update_camera()


func _is_held(action: StringName) -> bool:
	return _held.has(action)


func _can_turn(action: StringName) -> bool:
	return _is_held(action) and not _turn_blocked.has(action)


func _block_held_turns() -> void:
	for action in TURN_KEYS:
		if _is_held(action):
			_turn_blocked[action] = true


func _press_axis(positive: StringName, negative: StringName) -> int:
	return _pressed.get(positive, 0) - _pressed.get(negative, 0)


func _update_camera() -> void:
	if seated:
		_camera.position = _seat_view.position
		_camera.rotation_degrees = Vector3(_seat_look.y, _seat_look.x, 0.0)
	else:
		_camera.position = _walker.position + Vector3.UP * EYE_HEIGHT
		_camera.rotation_degrees = Vector3(_walk_look.y, _walk_look.x, 0.0)
