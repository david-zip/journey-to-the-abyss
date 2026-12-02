class_name AbyssCreature
extends CharacterBody3D

signal state_changed(state: int)
signal probed(normal: Vector3)

enum State { LISTENING, INVESTIGATING, SHADOWING, PROBING, SEARCHING }

var state := State.LISTENING
@onready var patrol_center := global_position
var clock := 0.0
var confidence := 0.0
var remembered := Vector3.ZERO
var course := Vector3.ZERO
var bumps := 0
var avoiding_light := false
var _memory: Array[Dictionary] = []
var _previous_contact: Dictionary = {}
var _search_started := 0.0
var _last_bump := -30.0
var _last_fresh := -30.0
var _remembered_time := -30.0
var _avoid_until := 0.0
var _avoid_goal := Vector3.ZERO
var _flank := Vector3.RIGHT
var _probe_started := 0.0
var _detour_side := 1.0


func observe(kind: StringName, position_seen: Vector3, time_seen: float, strength: float) -> void:
	if kind != &"ping":
		for index in range(_memory.size() - 1, -1, -1):
			if _memory[index].kind == kind:
				if _memory[index].time >= time_seen:
					return
				_memory.remove_at(index)
	if _memory.size() >= 16:
		_memory.pop_front()
	_memory.append({"kind": kind, "position": position_seen, "time": time_seen, "strength": strength})
	if kind != &"wake" or time_seen >= clock - 4.0:
		_last_fresh = maxf(_last_fresh, time_seen)
		var previous: Dictionary = _previous_contact.get(kind, {})
		if previous.is_empty() or time_seen > previous.time + 0.08:
			if not previous.is_empty() and time_seen - previous.time < 6.0:
				var observed_motion: Vector3 = position_seen - previous.position
				var estimate := (observed_motion / (time_seen - float(previous.time))).limit_length(5)
				course = course.lerp(estimate, 0.5)
			_previous_contact[kind] = {"time": time_seen, "position": position_seen}
		if time_seen >= _remembered_time:
			_remembered_time = time_seen
			remembered = position_seen


func avoid_beam(origin: Vector3, forward: Vector3) -> void:
	var side := forward.cross(Vector3.UP).normalized()
	if (global_position - origin).dot(side) < 0:
		side = -side
	_avoid_goal = global_position + side * 13.0 + Vector3.DOWN * 5.0
	_avoid_until = clock + 0.8


func _physics_process(delta: float) -> void:
	clock += delta
	avoiding_light = clock < _avoid_until
	confidence = 0
	for index in range(_memory.size() - 1, -1, -1):
		var cue := _memory[index]
		var age: float = maxf(0, clock - cue.time)
		if age > 20.0:
			_memory.remove_at(index)
		else:
			confidence += cue.strength * pow(0.5, age / 12.0)
	confidence = minf(confidence, 1)
	var fresh := clock - _last_fresh <= 8 and confidence >= 0.30
	_update_state(fresh)
	var goal := _goal()
	var speed := 2.0 if state == State.LISTENING else 5.0
	if avoiding_light:
		goal = _avoid_goal
	elif state == State.PROBING:
		speed = 1.2
	var direction := _steer(goal)
	var correction := direction * minf(speed, goal.distance_to(global_position) * 1.6)
	velocity = velocity.move_toward(correction, 3.5 * delta)
	if direction.length_squared() > 0.01:
		var body_basis := Basis.looking_at(direction, Vector3.RIGHT if absf(direction.y) > 0.94 else Vector3.UP)
		basis = basis.slerp(body_basis, 1.0 - exp(-delta * 1.3)).orthonormalized()
	var approach := velocity
	move_and_slide()
	if state != State.PROBING or avoiding_light:
		return
	for index in range(get_slide_collision_count()):
		var contact := get_slide_collision(index)
		var sub := contact.get_collider() as PrototypeVessel
		if sub != null and absf((approach - sub.actual_velocity).dot(contact.get_normal())) < 2.5:
			_last_bump = clock
			bumps += 1
			probed.emit(-contact.get_normal())
			_set_state(State.SHADOWING)
			break


func _update_state(fresh: bool) -> void:
	var distance := global_position.distance_to(remembered)
	match state:
		State.LISTENING:
			if confidence >= 0.65 and fresh:
				_set_state(State.INVESTIGATING)
		State.INVESTIGATING:
			if fresh and confidence >= 0.85 and distance < 32:
				_set_state(State.SHADOWING)
			elif not fresh and (distance < 8 or clock - _last_fresh > 17):
				_set_state(State.SEARCHING)
		State.SHADOWING:
			if not fresh:
				_set_state(State.SEARCHING)
			elif not avoiding_light and distance < 17 and clock - _last_bump > 25 and course.length() < 2.0:
				_set_state(State.PROBING)
		State.PROBING:
			if not fresh:
				_set_state(State.SEARCHING)
			elif avoiding_light or clock - _probe_started > 13:
				_last_bump = clock
				_set_state(State.SHADOWING)
		State.SEARCHING:
			if fresh and confidence >= 0.65:
				_set_state(State.INVESTIGATING)
			elif clock - _search_started > 25:
				_memory.clear()
				_previous_contact.clear()
				course = Vector3.ZERO
				_set_state(State.LISTENING)


func _set_state(next: State) -> void:
	if next == State.SEARCHING:
		_search_started = clock
	if next == State.PROBING or next == State.SHADOWING:
		var lateral := Vector3(global_position.x - remembered.x, 0, 0)
		_flank = lateral.normalized() if lateral.length_squared() > 1 else Vector3.RIGHT
	if next == State.PROBING:
		_probe_started = clock
	state = next
	state_changed.emit(state)


func _goal() -> Vector3:
	match state:
		State.LISTENING:
			return patrol_center + Vector3(cos(clock * 0.10) * 15, sin(clock * 0.11) * 4, sin(clock * 0.10) * 16)
		State.PROBING:
			return remembered + _flank * 0.6
		State.SHADOWING:
			return remembered + _flank * 13 + Vector3.DOWN * 1.5
		State.SEARCHING:
			var elapsed := clock - _search_started
			return _projected() + Vector3(cos(elapsed * 0.25) * 11, sin(elapsed * 0.4) * 3, sin(elapsed * 0.25) * 11)
		_:
			var approach := _projected()
			# Listen from the shelf while high contacts are still far overhead.
			approach.y = minf(approach.y, patrol_center.y + 16.0)
			return approach


func _projected() -> Vector3:
	var lead := course * clampf(clock - _last_fresh, 0, 6)
	if lead.is_zero_approx() or _blocked(remembered, remembered + lead):
		return remembered
	return remembered + lead


func _steer(goal: Vector3) -> Vector3:
	var direction := global_position.direction_to(goal)
	if direction.is_zero_approx():
		return direction
	var reach := minf(13, global_position.distance_to(goal))
	if not _blocked(global_position, global_position + direction * reach):
		return direction
	var side := direction.cross(Vector3.UP).normalized() * _detour_side
	for offset: Vector3 in [side, Vector3.UP, -side, Vector3.DOWN]:
		var bypass := (direction * 0.35 + offset).normalized()
		if not _blocked(global_position, global_position + bypass * 15):
			if offset == -side:
				_detour_side *= -1
			return bypass
	return Vector3.ZERO


func _blocked(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
