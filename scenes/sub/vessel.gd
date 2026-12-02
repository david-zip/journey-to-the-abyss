class_name PrototypeVessel
extends CharacterBody3D

const DEFAULT_TUNING := preload("res://resources/PrototypeTuning.tres")
const DETENT_LABELS: Array[String] = ["NEUTRAL", "SLOW", "HALF", "FULL"]

@export var tuning: PrototypeTuning = DEFAULT_TUNING
@export var surface_y := 0.0

@onready var cabin: SubmarineCabin = %Cabin
@onready var _depth_readout: Label3D = %DepthReadout
@onready var _ahead_lever: Node3D = %AheadLever
@onready var _vertical_lever: Node3D = %VerticalLever
@onready var _depth_hud: Label = %DepthHud
@onready var _ahead_hud: Label = %AheadHud
@onready var _vertical_hud: Label = %VerticalHud
@onready var _controls_hud: Label = %ControlsHud

var longitudinal_detent := 0
var vertical_detent := 0
var turn_input := 0
var yaw_rate := 0.0


func _physics_process(delta: float) -> void:
	cabin.step_controls(delta)
	_step_propulsion(delta)
	_update_instruments()


func step_detents(longitudinal_steps: int, vertical_steps: int) -> void:
	longitudinal_detent = clampi(longitudinal_detent + longitudinal_steps, -3, 3)
	vertical_detent = clampi(vertical_detent + vertical_steps, -3, 3)


func all_stop() -> void:
	longitudinal_detent = 0
	vertical_detent = 0
	hold_heading()


func hold_heading() -> void:
	turn_input = 0
	yaw_rate = 0.0


func get_depth() -> float:
	return surface_y - global_position.y


func get_vessel_snapshot() -> Dictionary:
	return {
		"position": global_position,
		"orientation": global_basis,
		"velocity": velocity,
		"longitudinal_detent": longitudinal_detent,
		"vertical_detent": vertical_detent,
		"depth": get_depth(),
	}


func _step_propulsion(delta: float) -> void:
	if turn_input != 0:
		yaw_rate = float(-turn_input) * deg_to_rad(tuning.yaw_degrees_per_second)
	else:
		yaw_rate *= exp(-delta / tuning.yaw_settle_seconds)
		if absf(yaw_rate) < 0.001:
			yaw_rate = 0.0
	rotation.y += yaw_rate * delta
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if longitudinal_detent == 0:
		horizontal *= exp(-delta / tuning.longitudinal_coast_seconds)
		if horizontal.length_squared() < 0.0001:
			horizontal = Vector3.ZERO
	else:
		var target := -global_basis.z * _speed_for(longitudinal_detent, tuning.longitudinal_speeds)
		horizontal = horizontal.move_toward(target, tuning.longitudinal_acceleration * delta)
	var vertical := velocity.y
	if vertical_detent == 0:
		vertical *= exp(-delta / tuning.vertical_coast_seconds)
		if absf(vertical) <= tuning.hover_deadband:
			vertical = 0.0
	else:
		vertical = move_toward(vertical, _speed_for(vertical_detent, tuning.vertical_speeds), tuning.vertical_acceleration * delta)
	var space_to_surface := maxf(0.0, get_depth() - tuning.surface_clearance)
	var meets_surface := vertical > 0.0 and vertical * delta >= space_to_surface
	if meets_surface:
		vertical = space_to_surface / delta
	velocity = Vector3(horizontal.x, vertical, horizontal.z)
	if not velocity.is_zero_approx():
		move_and_slide()
	if meets_surface:
		velocity.y = 0.0


func _speed_for(detent: int, speeds: Vector3) -> float:
	if detent == 0:
		return 0.0
	return signf(detent) * speeds[absi(detent) - 1]


func _detent_label(detent: int, positive: String, negative: String) -> String:
	if detent == 0:
		return DETENT_LABELS[0]
	return "%s %s" % [DETENT_LABELS[absi(detent)], positive if detent > 0 else negative]


func _update_instruments() -> void:
	_depth_readout.text = "%04.0f m" % get_depth()
	_depth_hud.text = "DEPTH   %06.1f m" % get_depth()
	_ahead_lever.rotation_degrees.x = longitudinal_detent * -14.0
	_vertical_lever.rotation_degrees.x = vertical_detent * -14.0
	_ahead_hud.text = "THRUST   %s" % _detent_label(longitudinal_detent, "AHEAD", "ASTERN")
	_vertical_hud.text = "TRIM   %s" % _detent_label(vertical_detent, "UP", "DOWN")
	if not cabin.controls_captured:
		_controls_hud.text = "Click to capture the mouse"
	elif cabin.seat_exit_blocked:
		_controls_hud.text = "Seat exit obstructed"
	elif cabin.seated:
		_controls_hud.text = "W / S  Thrust    Shift / Ctrl  Trim    A / D  Turn    Alt  Look    Space  All-stop    F  Stand"
		if get_depth() >= tuning.descent_gate_depth:
			_controls_hud.text = "Shelf approach  ·  Space to coast into a hover    |    Alt  Look    F  Stand"
	elif cabin.can_reach_seat():
		_controls_hud.text = "F  Sit at controls    |    WASD  Walk    Mouse  Look"
	else:
		_controls_hud.text = "WASD  Walk    Mouse  Look    |    Approach the seat to pilot"
