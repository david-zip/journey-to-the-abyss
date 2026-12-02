class_name AbyssPerception
extends RefCounted

var vessel: PrototypeVessel
var creature: AbyssCreature
var wake: Array[Dictionary] = []
var hum_range := 0.0
var wake_strength := 0.0
var _next_sample := 0.0
var _next_wake := 0.0


func bind(sub: PrototypeVessel, listener: AbyssCreature) -> void:
	vessel = sub
	creature = listener
	sub.sonar.listener = listener
	sub.sonar.heard.connect(_hear)


func step() -> void:
	var time := vessel.sonar.clock
	var speed := vessel.actual_velocity.length()
	var effort := vessel.shaft_effort()
	hum_range = 130.0 * effort
	wake_strength = clampf((speed / 11.0) * 0.7 + effort * 0.3, 0, 1)
	if time >= _next_wake:
		_next_wake = time + 0.25
		if speed > 0.4:
			wake.append({"position": vessel.global_position, "time": time, "strength": wake_strength})
		while wake.size() > 80 or (not wake.is_empty() and time - wake[0].time > 18):
			wake.pop_front()
	if time < _next_sample:
		return
	_next_sample = time + 0.2
	var position := vessel.global_position
	var receiver := creature.global_position
	if receiver.distance_to(position) < hum_range and _clear(position, receiver):
		creature.observe(&"hum", position, time, 0.35 * _falloff(receiver.distance_to(position), hum_range))
	if vessel.headlight.visible:
		var beam := vessel.headlight
		var offset := receiver - beam.global_position
		if offset.length() < beam.spot_range and -beam.global_basis.z.dot(offset.normalized()) > cos(deg_to_rad(beam.spot_angle)):
			if _clear(beam.global_position, receiver):
				creature.observe(&"light", position, time, 0.55)
				creature.avoid_beam(beam.global_position, -beam.global_basis.z)
	var strongest := 0.0
	var best: Dictionary = {}
	for sample in wake:
		var separation: float = receiver.distance_to(sample.position)
		if separation >= 18:
			continue
		var strength: float = 0.30 * sample.strength * (1 - (time - sample.time) / 18) * (1 - separation / 18)
		if strength > strongest and _clear(sample.position, receiver):
			strongest = strength
			best = sample
	if not best.is_empty():
		creature.observe(&"wake", best.position, best.time, strongest)


func _hear(pulse: Dictionary) -> void:
	var distance := creature.global_position.distance_to(pulse.origin)
	var strength := 0.75 if pulse.full else 0.42
	creature.observe(&"ping", pulse.origin, pulse.time, strength * _falloff(distance, pulse.range))


func _falloff(distance: float, limit: float) -> float:
	return clampf((1.0 - distance / limit) / 0.75, 0, 1)


func _clear(from: Vector3, to: Vector3) -> bool:
	return vessel.sonar.ray(from, to, 1).is_empty()
