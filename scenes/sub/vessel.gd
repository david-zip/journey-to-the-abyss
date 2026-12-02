class_name PrototypeVessel
extends CharacterBody3D

signal hull_contact(kind: StringName, speed: float, normal: Vector3)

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
@onready var pilot_camera: Camera3D = %PilotCamera

var longitudinal_detent := 0
var vertical_detent := 0
var turn_input := 0
var yaw_rate := 0.0
var online := true
var boosting := false
var sonar: PrototypeSonar
var headlight: SpotLight3D
var _scope: SonarDisplay
var _crt: SonarDisplay
var _shake := 0.0
var _contact_delay := 0.0
var audio: SubAudio
var battery := DiveBattery.new()
var oxygen := 0.0
var torch: CabinTorch
var actual_velocity := Vector3.ZERO


func _ready() -> void:
	sonar = PrototypeSonar.new()
	sonar.position = Vector3(0, 0.12, -3.03)
	sonar.interval = tuning.sonar_auto_interval_s
	add_child(sonar)
	headlight = SpotLight3D.new()
	headlight.position = sonar.position + Vector3(0, -0.3, -0.05)
	headlight.spot_range = 28
	headlight.spot_angle = 14
	headlight.light_energy = 4.0
	headlight.light_color = Color(0.77, 0.89, 0.84)
	headlight.light_cull_mask = 1
	headlight.shadow_enabled = true
	headlight.visible = false
	add_child(headlight)
	_setup_sonar_displays()
	audio = SubAudio.new()
	add_child(audio)
	hull_contact.connect(audio.contact)
	battery.capacity = tuning.battery_capacity
	battery.charge = battery.capacity
	oxygen = tuning.oxygen_seconds
	torch = CabinTorch.new()
	torch.install(cabin, pilot_camera)


func _setup_sonar_displays() -> void:
	var screen := SubViewport.new()
	screen.size = Vector2i(360, 238)
	screen.disable_3d = true
	add_child(screen)
	_crt = SonarDisplay.new()
	_crt.size = Vector2(screen.size)
	_crt.sonar = sonar
	screen.add_child(_crt)
	var glass: MeshInstance3D = get_node("Cabin/Trim/CRTGlass")
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = screen.get_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.37, 0.234)
	quad.material = material
	var display := MeshInstance3D.new()
	display.mesh = quad
	display.position.z = 0.013
	glass.add_child(display)
	_scope = SonarDisplay.new()
	_scope.sonar = sonar
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Hud.add_child(_scope)
	_scope.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_scope.offset_left = -377
	_scope.offset_right = -17
	_scope.offset_top = 18
	_scope.offset_bottom = 256


func try_spend(cost: float) -> bool:
	return online and battery.spend(cost)


func _physics_process(delta: float) -> void:
	_contact_delay = maxf(0, _contact_delay - delta)
	_shake = maxf(0, _shake - delta)
	cabin.step_controls(delta)
	if online:
		battery.drain(delta, longitudinal_detent, vertical_detent, boosting, headlight.visible, sonar.powered)
		if battery.charge <= 0:
			_lose_power()
	var edges := cabin.sonar_edges
	sonar.step(delta, online and edges[0], online and edges[1], online and edges[2],
		online and edges[3], try_spend)
	if online and battery.charge <= 0:
		_lose_power()
	torch.step(not cabin.seated, cabin.interact_pressed, cabin.torch_pressed)
	var previous_position := global_position
	if online:
		_step_propulsion(delta)
	else:
		_step_sinking(delta)
		oxygen = maxf(0, oxygen - delta)
	actual_velocity = (global_position - previous_position) / delta
	pilot_camera.h_offset = sin(105 * _shake) * _shake * 0.13
	pilot_camera.v_offset = cos(89 * _shake) * _shake * 0.11
	_update_instruments()
	_scope.visible = scope_visible()
	_scope.queue_redraw()
	_crt.vessel_online = online
	_crt.queue_redraw()
	audio.step(shaft_effort(), online, oxygen / tuning.oxygen_seconds)


func scope_visible() -> bool:
	return cabin.seated and online and (sonar.powered or not sonar.echoes.is_empty())


func _lose_power() -> void:
	online = false
	all_stop()
	headlight.hide()
	sonar.blackout()
	$Cabin/ForeLight.hide()
	$Cabin/AftLight.hide()
	_depth_readout.hide()
	for lamp_path in ["Cabin/Trim/AftStrip", "Cabin/Trim/ConsoleStrip", "Cabin/Trim/DepthGlass", "Cabin/Trim/CRTGlass"]:
		get_node(lamp_path).hide()


func _step_sinking(delta: float) -> void:
	var factor := exp(-delta / tuning.powerless_drag_seconds)
	velocity.x *= factor
	velocity.z *= factor
	velocity.y = move_toward(velocity.y, -tuning.powerless_terminal_sink, tuning.powerless_acceleration * delta)
	var approach := velocity
	move_and_slide()
	_report_collision(approach)


func step_detents(longitudinal_steps: int, vertical_steps: int) -> void:
	longitudinal_detent = clampi(longitudinal_detent + longitudinal_steps, -3, 3)
	vertical_detent = clampi(vertical_detent + vertical_steps, -3, 3)


func all_stop() -> void:
	longitudinal_detent = 0
	vertical_detent = 0
	boosting = false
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
		"velocity": actual_velocity,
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
	if longitudinal_detent == 0 and not boosting:
		horizontal *= exp(-delta / tuning.longitudinal_coast_seconds)
		if horizontal.length_squared() < 0.0001:
			horizontal = Vector3.ZERO
	else:
		var speed := tuning.boost_speed if boosting else _speed_for(longitudinal_detent, tuning.longitudinal_speeds)
		var target := -global_basis.z * speed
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
		var approach := velocity
		move_and_slide()
		_report_collision(approach)
	if meets_surface:
		velocity.y = 0.0


func _report_collision(approach: Vector3) -> void:
	for index in range(get_slide_collision_count()):
		var normal := get_slide_collision(index).get_normal()
		if velocity.dot(normal) < 0:
			velocity = velocity.slide(normal)
		var speed := -approach.dot(normal)
		if speed < 0.35 or _contact_delay > 0:
			continue
		_contact_delay = 0.65
		if speed >= 2.5:
			_shake = 0.48
			hull_contact.emit(&"impact", speed, normal)
		else:
			hull_contact.emit(&"scrape", speed, normal)


func shaft_effort() -> float:
	if not online:
		return 0.0
	if boosting:
		return 1.0
	var detent := maxi(absi(longitudinal_detent), absi(vertical_detent))
	var effort := 0.0
	match detent:
		1: effort = 0.10
		2: effort = 30.0 / 130.0
		3: effort = 80.0 / 130.0
	return maxf(effort, clampf(velocity.length() / tuning.boost_speed, 0, 1) * 0.35)


func creature_bump(normal: Vector3) -> void:
	velocity += normal * 0.6
	_shake = 0.34
	hull_contact.emit(&"probe", 0.6, normal)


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
	if not online:
		_depth_hud.text = "POWER OFFLINE"
		_ahead_hud.text = "OXYGEN   %02.0f s" % ceilf(oxygen)
		_vertical_hud.text = "TORCH   %s" % ("ON" if torch.lit else "OFF")
		_controls_hud.text = "F  Stand and find the torch beside the seat" if cabin.seated else "E  Pick up torch at clip    T  Torch    F  Sit"
		if torch.carried:
			_controls_hud.text = "T  Torch    F  Sit / stand"
		if not cabin.controls_captured:
			_controls_hud.text = "Click to capture the mouse"
		return
	var battery_text := "  LOW" if battery.charge <= 20.0 else ""
	_depth_hud.text += "   BAT %02.0f%%%s" % [100.0 * battery.charge / battery.capacity, battery_text]
	_depth_hud.modulate = Color(1, 0.63, 0.31) if battery.charge <= 20.0 else Color.WHITE
	if not cabin.controls_captured:
		_controls_hud.text = "Click to capture the mouse"
	elif cabin.seat_exit_blocked:
		_controls_hud.text = "Seat exit obstructed"
	elif cabin.seated:
		_controls_hud.text = "W/S  Thrust   Shift/Ctrl  Trim   A/D  Turn   Alt  Look   Space  Stop   F  Stand"
		if get_depth() >= 350:
			_controls_hud.text = "H  Light   P  Sonar   M  Mode   C  Coverage   RMB  Aim   Q  Ping   R  Boost   Space  Stop"
	elif cabin.can_reach_seat():
		_controls_hud.text = "F  Sit at controls    |    WASD  Walk    Mouse  Look"
	else:
		_controls_hud.text = "WASD  Walk    Mouse  Look    |    Approach the seat to pilot"
