class_name PrototypeSonar
extends Node3D

signal transmitted(pulse: Dictionary)
signal heard(pulse: Dictionary)
## The first mark of the displayed pulse has come back.
signal returned(echo: Dictionary)

const EXTERIOR := 1
const WAVE_SPEED := 400.0
const PERSISTENCE := 8.0
const CONE_DEGREES := 14.0

var powered := false
var automatic := false
var full_sweep := false
var aim := Vector2.ZERO
var clock := 0.0
var deadline := 0.0
var interval := 6.0
var directional_range := 100.0
var directional_cost := 0.65
var full_sweep_cost := 1.10
var pulse_count := 0
var frame: Dictionary = {}
var frame_returns := 0
var echoes: Array[Dictionary] = []
var listener: Node3D
var _pending: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _listener_previous := Vector3.ZERO
var _listener_valid := false


func step(delta: float, power_edge: bool, mode_edge: bool, coverage_edge: bool, fire_edge: bool, spend: Callable) -> void:
	clock += delta
	if power_edge:
		powered = not powered
		if not powered:
			_pending.clear()
	if mode_edge:
		automatic = not automatic
	if coverage_edge:
		full_sweep = not full_sweep
	if power_edge or mode_edge:
		deadline = clock + interval if powered and automatic else 0.0
	elif powered and automatic and clock + 0.000001 >= deadline:
		deadline += interval
		if deadline <= clock:
			deadline = clock + interval
		_try_transmit(spend)
	elif powered and not automatic and fire_edge:
		_try_transmit(spend)
	_arrivals()
	_listen()


func blackout() -> void:
	powered = false
	deadline = 0.0
	_pending.clear()
	echoes.clear()
	frame = {}


func aim_direction() -> Vector3:
	var pitch := deg_to_rad(aim.y)
	var yaw := deg_to_rad(aim.x)
	return global_basis * Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func _try_transmit(spend: Callable) -> void:
	if not spend.call(full_sweep_cost if full_sweep else directional_cost):
		return
	pulse_count += 1
	var pulse := {
		"id": pulse_count, "automatic": automatic, "full": full_sweep,
		"time": clock, "origin": global_position, "basis": global_basis,
		"aim": aim_direction(), "range": 160.0 if full_sweep else directional_range,
		"cone_dot": cos(deg_to_rad(CONE_DEGREES)), "depth": -global_position.y,
	}
	frame = pulse
	frame_returns = 0
	echoes.clear()
	_pending.clear()
	_waves.append(pulse)
	var limit: float = pulse.range
	var directions := _directions(full_sweep, pulse.aim)
	for direction in directions:
		var hit := ray(global_position, global_position + direction * limit, EXTERIOR)
		if not hit.is_empty():
			_queue_echo(pulse, hit.position, false)
	transmitted.emit(pulse)


func _queue_echo(pulse: Dictionary, position_seen: Vector3, contact: bool) -> void:
	var offset: Vector3 = position_seen - pulse.origin
	var local: Vector3 = pulse.basis.inverse() * offset
	_pending.append({
		"id": pulse.id, "range": offset.length(), "bearing": atan2(local.x, -local.z),
		"depth": -offset.y, "time": pulse.time + 2.0 * offset.length() / WAVE_SPEED,
		"position": position_seen, "contact": contact,
	})


func _directions(full: bool, forward: Vector3) -> Array[Vector3]:
	var directions: Array[Vector3] = []
	if full:
		directions.assign([Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT])
		for index in range(186):
			var y := 1.0 - 2.0 * (index + 0.5) / 186.0
			var radius := sqrt(1.0 - y * y)
			var angle := index * 2.399963
			directions.append(Vector3(cos(angle) * radius, y, sin(angle) * radius))
		return directions
	var up := Vector3.RIGHT if absf(forward.y) > 0.95 else Vector3.UP
	var cone_basis := Basis.looking_at(forward, up)
	directions.append(forward)
	for ring in range(1, 4):
		var tilt := tan(deg_to_rad(CONE_DEGREES * ring / 3.0))
		for index in range(8 * ring):
			var angle := TAU * index / (8 * ring)
			directions.append(cone_basis * Vector3(cos(angle) * tilt, sin(angle) * tilt, -1).normalized())
	return directions


func _arrivals() -> void:
	for index in range(_pending.size() - 1, -1, -1):
		if _pending[index].time <= clock:
			echoes.append(_pending[index])
			frame_returns += 1
			if frame_returns == 1:
				returned.emit(_pending[index])
			_pending.remove_at(index)
	for index in range(echoes.size() - 1, -1, -1):
		if clock - echoes[index].time >= PERSISTENCE:
			echoes.remove_at(index)


func _listen() -> void:
	var valid := is_instance_valid(listener)
	var current := listener.global_position if valid else Vector3.ZERO
	for index in range(_waves.size() - 1, -1, -1):
		var pulse := _waves[index]
		var radius: float = (clock - pulse.time) * WAVE_SPEED
		if valid:
			var origin: Vector3 = pulse.origin
			var distance := current.distance_to(origin)
			var previous := _listener_previous.distance_to(origin) if _listener_valid else distance
			var previous_radius: float = pulse.get("previous_radius", -0.001)
			if previous_radius < previous and radius >= distance:
				_waves.remove_at(index)
				var fraction := clampf((previous - previous_radius) / maxf(0.001, radius - previous_radius + previous - distance), 0, 1)
				var contact := _listener_previous.lerp(current, fraction) if _listener_valid else current
				var offset := contact - origin
				var in_coverage: bool = pulse.full or offset.normalized().dot(pulse.aim) >= pulse.cone_dot
				if offset.length() <= pulse.range and in_coverage and ray(origin, contact, EXTERIOR).is_empty():
					heard.emit(pulse)
					# Use the actual wave crossing for this moving reflector.
					# A sparse terrain ray grid can miss it between samples.
					if powered and frame.get("id", 0) == pulse.id:
						_queue_echo(pulse, contact, true)
				continue
		if radius > pulse.range + 2.0:
			_waves.remove_at(index)
		else:
			pulse.previous_radius = radius
	_listener_previous = current
	_listener_valid = valid


func ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))
