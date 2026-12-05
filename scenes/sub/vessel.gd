class_name PrototypeVessel
extends CharacterBody3D

signal hull_contact(kind: StringName, speed: float, normal: Vector3)

const DEFAULT_TUNING := preload("res://resources/PrototypeTuning.tres")
## Physics ticks between redraws of each sonar display. 3 gives 20 Hz.
const SCOPE_REDRAW_TICKS := 3
const DETENT_LABELS: Array[String] = ["NEUTRAL", "SLOW", "HALF", "FULL"]

@export var tuning: PrototypeTuning = DEFAULT_TUNING
@export var surface_y := 0.0
## Adds a compass heading to the depth readout, for routes that give bearings.
@export var show_heading := false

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
var _display_tick := 0
var _crt: SonarDisplay
var _kick := Vector3.ZERO
var _kick_age := 1.0
var _terrain_contacts: Array[Dictionary] = []
var _hover_y: float = NAN
var audio: SubAudio
var battery := DiveBattery.new()
var oxygen := 0.0
var torch: CabinTorch
var actual_velocity := Vector3.ZERO


func _ready() -> void:
	sonar = PrototypeSonar.new()
	sonar.position = Vector3(0, 0.12, -3.03)
	sonar.interval = tuning.sonar_auto_interval_s
	sonar.directional_range = tuning.directional_range
	sonar.directional_cost = tuning.directional_pulse_cost
	sonar.full_sweep_cost = tuning.full_sweep_cost
	add_child(sonar)
	headlight = SpotLight3D.new()
	headlight.position = sonar.position + Vector3(0, -0.3, -0.05)
	headlight.spot_range = 28
	headlight.spot_angle = 14
	headlight.light_energy = 6.0
	headlight.spot_attenuation = 0.7
	headlight.light_color = Color(0.77, 0.89, 0.84)
	headlight.light_cull_mask = 1
	headlight.shadow_enabled = true
	headlight.visible = false
	add_child(headlight)
	add_child(MarineSnow.new())
	_setup_sonar_displays()
	audio = SubAudio.new()
	add_child(audio)
	hull_contact.connect(audio.contact)
	sonar.transmitted.connect(audio.ping)
	sonar.returned.connect(audio.echo_return)
	battery.capacity = tuning.battery_capacity
	battery.base_load_per_minute = tuning.base_load_per_minute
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
	_kick_age += delta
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
	var local_kick := pilot_camera.global_basis.inverse() * _kick
	var envelope := exp(-_kick_age * 12.0) * cos(_kick_age * 26.0)
	pilot_camera.h_offset = local_kick.x * envelope
	pilot_camera.v_offset = local_kick.y * envelope
	pilot_camera.position += pilot_camera.basis.z * local_kick.z * envelope
	_update_instruments()
	_scope.visible = scope_visible()
	_crt.vessel_online = online
	# Marks fade over seconds, so a lower rate reads the same. The two displays
	# take different ticks to keep one tick from paying for both.
	_display_tick = (_display_tick + 1) % SCOPE_REDRAW_TICKS
	if _display_tick == 0:
		_scope.queue_redraw()
	elif _display_tick == 1:
		_crt.queue_redraw()
	var drive := 4 if boosting else maxi(absi(longitudinal_detent), absi(vertical_detent))
	audio.step(drive, online, oxygen / tuning.oxygen_seconds)


func scope_visible() -> bool:
	return cabin.seated and online and (sonar.powered or not sonar.echoes.is_empty())


func _lose_power() -> void:
	online = false
	all_stop()
	headlight.hide()
	sonar.blackout()
	_scope.queue_redraw()
	_crt.vessel_online = false
	_crt.queue_redraw()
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
	_move_hull()


func step_detents(longitudinal_steps: int, vertical_steps: int) -> void:
	longitudinal_detent = clampi(longitudinal_detent + longitudinal_steps, -3, 3)
	vertical_detent = clampi(vertical_detent + vertical_steps, -3, 3)


func all_stop() -> void:
	_hover_y = NAN
	longitudinal_detent = 0
	vertical_detent = 0
	boosting = false
	hold_heading()


func hold_heading() -> void:
	turn_input = 0
	yaw_rate = 0.0


func get_depth() -> float:
	return surface_y - global_position.y


## Compass heading in degrees: 000 faces world -Z and 090 faces +X.
func get_heading() -> float:
	return fposmod(-rad_to_deg(global_rotation.y), 360.0)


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
	var ahead := -global_basis.z
	var fore_speed := tuning.boost_speed if boosting else _speed_for(longitudinal_detent, tuning.longitudinal_speeds)
	var fore_thrust := ahead * _drag_force(fore_speed, tuning.linear_drag.x, tuning.quadratic_drag.x)
	var drag := horizontal.normalized() * _drag_force(horizontal.length(), tuning.linear_drag.x, tuning.quadratic_drag.x)
	horizontal += (fore_thrust - drag) * (delta / tuning.effective_mass_kg.x)
	if fore_speed == 0.0 and horizontal.length_squared() < 0.0001:
		horizontal = Vector3.ZERO

	var trim_speed := _speed_for(vertical_detent, tuning.vertical_speeds)
	var vertical := velocity.y
	var trim_thrust := _drag_force(trim_speed, tuning.linear_drag.y, tuning.quadratic_drag.y)
	var vertical_drag := _drag_force(vertical, tuning.linear_drag.y, tuning.quadratic_drag.y)
	vertical += (trim_thrust - vertical_drag) * (delta / tuning.effective_mass_kg.y)
	if vertical_detent != 0:
		_hover_y = NAN
	elif is_nan(_hover_y) and absf(vertical) <= tuning.hover_deadband:
		_hover_y = global_position.y
	if not is_nan(_hover_y):
		var error := _hover_y - global_position.y
		vertical = clampf(error * 2.0, -tuning.hover_deadband, tuning.hover_deadband) if absf(error) > 0.001 else 0.0
	var space_to_surface := maxf(0.0, get_depth() - tuning.surface_clearance)
	var meets_surface := vertical > 0.0 and vertical * delta >= space_to_surface
	if meets_surface:
		vertical = space_to_surface / delta
	velocity = Vector3(horizontal.x, vertical, horizontal.z)
	_move_hull()
	if meets_surface:
		velocity.y = 0.0


func _drag_force(speed: float, linear: float, quadratic: float) -> float:
	return speed * (linear + quadratic * absf(speed))


func _move_hull() -> void:
	var approach := velocity
	var contacts: Array[Dictionary] = []
	if not velocity.is_zero_approx():
		move_and_slide()
		for index in range(get_slide_collision_count()):
			var collision := get_slide_collision(index)
			var normal := collision.get_normal()
			var collider := collision.get_collider_rid()
			var shape := collision.get_collider_shape_index()
			if velocity.dot(normal) < 0:
				velocity = velocity.slide(normal)
			var speed := -approach.dot(normal)
			if _has_surface(contacts, collider, shape):
				continue
			contacts.append({"collider": collider, "shape": shape, "normal": normal})
			if speed >= 0.25 and not _has_surface(_terrain_contacts, collider, shape):
				var hard := speed >= (1.35 if absf(normal.y) >= 0.6 else 2.5)
				if hard:
					_camera_kick(normal, clampf(speed * 0.036, 0.045, 0.15))
				hull_contact.emit(&"impact" if hard else &"scrape", speed, normal)

	# A resting slide may report no collision for a frame. Retain the latch
	# while the hull is still within the separation margin of the same face.
	for contact in _terrain_contacts:
		if _has_surface(contacts, contact.collider, contact.shape):
			continue
		var nearby := KinematicCollision3D.new()
		if test_move(global_transform, -contact.normal * 0.04, nearby, safe_margin, true):
			for index in range(nearby.get_collision_count()):
				if nearby.get_collider_rid(index) == contact.collider and nearby.get_collider_shape_index(index) == contact.shape:
					contacts.append(contact)
					break
	_terrain_contacts = contacts


func _has_surface(contacts: Array[Dictionary], collider: RID, shape: int) -> bool:
	for contact in contacts:
		if contact.collider == collider and contact.shape == shape:
			return true
	return false


func _camera_kick(normal: Vector3, magnitude: float) -> void:
	var residual := _kick * exp(-_kick_age * 12.0)
	_kick = (residual + normal * magnitude).limit_length(0.15)
	_kick_age = 0.0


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
	_hover_y = NAN
	_camera_kick(normal, 0.04)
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
	if show_heading:
		_depth_hud.text += "   HDG %03d°" % (roundi(get_heading()) % 360)
	_ahead_lever.rotation_degrees.x = longitudinal_detent * -14.0
	_vertical_lever.rotation_degrees.x = vertical_detent * -14.0
	_ahead_hud.text = "THRUST   %s" % _detent_label(longitudinal_detent, "AHEAD", "ASTERN")
	_vertical_hud.text = "TRIM   %s" % _detent_label(vertical_detent, "UP", "DOWN")
	if not online:
		_depth_hud.text = "POWER OFFLINE"
		_ahead_hud.text = ""
		_vertical_hud.text = "TORCH   %s" % ("ON" if torch.lit else "OFF")
		_controls_hud.text = "F  Stand and find the torch beside the seat" if cabin.seated else "E  Pick up torch at clip    T  Torch    F  Sit"
		if torch.carried:
			_controls_hud.text = "T  Torch    F  Sit / stand"
		if not cabin.controls_captured:
			_controls_hud.text = "Click to capture the mouse"
		return
	var charge_percent := 100.0 * battery.charge / battery.capacity
	var battery_text := "  LOW" if charge_percent <= 20.0 else ""
	_depth_hud.text += "   BAT %02.0f%%%s" % [charge_percent, battery_text]
	_depth_hud.modulate = Color(1, 0.63, 0.31) if charge_percent <= 20.0 else Color.WHITE
	if not cabin.controls_captured:
		_controls_hud.text = "Click to capture the mouse"
	elif cabin.seat_exit_blocked:
		_controls_hud.text = "Seat exit obstructed"
	elif cabin.seated:
		_controls_hud.text = "W/S  Thrust   Shift/Ctrl  Trim   A/D  Turn   Mouse  Look   Space  Stop   F  Stand"
		if get_depth() >= 350:
			_controls_hud.text = "Mouse  Look   H  Light   P  Sonar   M  Mode   C  Coverage   RMB  Aim   Q  Ping   R  Boost   Space  Stop"
	elif cabin.can_reach_seat():
		_controls_hud.text = "F  Sit at controls    |    WASD  Walk    Mouse  Look"
	else:
		_controls_hud.text = "WASD  Walk    Mouse  Look    |    Approach the seat to pilot"
