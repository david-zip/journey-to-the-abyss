class_name WorldOutposts
extends Node3D
## Placeholders for the forward outposts on the way to the research base. Positions
## come from tools/world_map.py. They have no function yet. All shapes are original.

const HULL := Color(0.30, 0.33, 0.34, 0.0)
const DARK := Color(0.07, 0.08, 0.09, 0.0)
const ORANGE := Color(0.62, 0.17, 0.02, 0.0)
const CABLE := Color(0.75, 0.55, 0.05, 0.0)
const WINDOW := Color(1.0, 0.82, 0.5)
const VIEW := 520.0

var _data: WorldData
var _build := BlockoutMesh.new()
var _lit := BlockoutMesh.new()
var _site: Node3D
var _at := Vector3.ZERO
var _blinking: Array[OmniLight3D] = []
var _time := 0.0


func setup(data: WorldData) -> void:
	_data = data
	for index in range(data.outposts.size()):
		var entry: Array = data.outposts[index]
		_site = Node3D.new()
		_site.name = "Outpost%d" % index
		add_child(_site)
		_at = Vector3(entry[1], data.floor_y(entry[1], -entry[2]), -entry[2])
		match String(entry[3]):
			"relay": _relay()
			"station": _station()
			"shelter": _shelter()
			"camp": _camp()
			"listening": _listening()
		_build.commit(_site, "Solid", true, VIEW)
		_lit.commit(_site, "Lit", false, VIEW, BlockoutMesh.glow_material(WINDOW, 0.95))


func _process(delta: float) -> void:
	_time += delta
	var on := fmod(_time, 2.4) < 0.35
	for light in _blinking:
		light.light_energy = 3.0 if on else 0.0


## A point on the seabed this far from the middle of the site.
func _ground(east: float, south: float) -> Vector3:
	var x := _at.x + east
	var z := _at.z + south
	return Vector3(x, _data.floor_y(x, z), z)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_cull_mask = 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 260.0
	light.distance_fade_length = 80.0
	_site.add_child(light)
	return light


## A small pressure dome on a footing, with a hatch tube and ports.
func _dome(at: Vector3, radius: float, powered: bool) -> void:
	_build.column(at + Vector3.DOWN * 3.0, at + Vector3.UP * 0.7, radius + 0.8, radius + 0.5, DARK, 14)
	var rings := 4
	for ring in range(rings):
		var low := ring * PI * 0.5 / rings
		var high := (ring + 1) * PI * 0.5 / rings
		_build.column(at + Vector3.UP * (0.7 + sin(low) * radius * 0.8), at + Vector3.UP * (0.7 + sin(high) * radius * 0.8),
			cos(low) * radius, maxf(cos(high) * radius, 0.3), HULL, 14)
	_build.column(at + Vector3(0, 1.8, radius * 0.7), at + Vector3(0, 1.8, radius + 1.8), 1.3, 1.3, ORANGE, 10)
	for port in range(5):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * port / 5.0 + 0.3)
		var spot := at + out * radius * 0.92 + Vector3.UP * (0.7 + radius * 0.32)
		if powered:
			_lit.column(spot, spot + out * 0.25, 0.42, 0.42, Color.WHITE, 8)
		else:
			_build.column(spot, spot + out * 0.25, 0.42, 0.42, DARK, 8)
	if powered:
		_light(at + Vector3.UP * (radius + 2.5), WINDOW, 1.8, radius * 4.0)


func _flood(at: Vector3, height: float, failing := false) -> void:
	var head := at + Vector3.UP * height
	_build.box(at + Vector3.UP * 0.2, Vector3(1.4, 0.6, 1.4), DARK)
	_build.column(at, head, 0.16, 0.12, ORANGE, 5)
	_build.box(head, Vector3(1.4, 0.6, 0.6), DARK)
	_lit.box(head + Vector3(0, 0, 0.33), Vector3(1.1, 0.4, 0.08), Color.WHITE)
	var light := _light(head + Vector3(0, 0, 1.0), Color(1.0, 0.92, 0.75), 2.0, 22.0)
	if failing:
		_blinking.append(light)


func _canister(at: Vector3, yaw: float, length: float, radius: float) -> void:
	var half := Vector3.RIGHT.rotated(Vector3.UP, yaw) * length * 0.5
	_build.column(at - half, at + half, radius, radius, HULL, 10)
	for end: float in [-1.0, 1.0]:
		_build.column(at + half * end * 0.82, at + half * end, radius * 1.15, radius * 1.15, ORANGE, 10)


func _case(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_build.box(at + Vector3.UP * 0.5, Vector3(1.7, 1.0, 1.1), DARK, turn)
	for x: float in [-0.55, 0.55]:
		_build.box(at + Vector3.UP * 0.5 + turn * Vector3(x, 0, 0), Vector3(0.14, 1.08, 1.18), ORANGE, turn)


## The first one met: a mast with a relay buoy, a one-room shelter and spare power.
func _relay() -> void:
	_dome(_ground(0, 0), 3.4, true)
	var foot := _ground(7, -2)
	var head := foot + Vector3.UP * clampf(-foot.y - 4.0, 2.0, 8.0)
	for leg in range(3):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * leg / 3.0)
		_build.column(foot + out * 2.0 + Vector3.DOWN, head, 0.16, 0.1, ORANGE, 5)
	_build.rock(head + Vector3.UP * 0.8, Vector3(0.9, 1.1, 0.9), ORANGE, 3, 0.05)
	_build.column(head + Vector3.UP * 1.8, head + Vector3.UP * 2.6, 0.07, 0.04, DARK, 4)
	_blinking.append(_light(head + Vector3.UP * 2.8, Color(1.0, 0.25, 0.1), 3.0, 16.0))
	for item in range(3):
		_canister(_ground(-6.5, -2.0 + item * 1.2) + Vector3.UP * 0.5, 0.0, 2.6, 0.45)
	_case(_ground(3.5, 5.0), 0.4)
	_case(_ground(5.4, 5.4), -0.2)
	_flood(_ground(-4, 6), 3.5)


## At the edge of the jungle: living quarters and a cradle where the sub can charge.
func _station() -> void:
	_dome(_ground(-9, -6), 6.5, true)
	_dome(_ground(2, -11), 4.0, true)
	_build.column(_ground(-6, -7) + Vector3.UP * 2.0, _ground(1, -10) + Vector3.UP * 2.0, 1.2, 1.2, HULL, 10)
	# The charging cradle: two rails, a frame over them and a hanging lead.
	var cradle := _ground(10, 4)
	for side: float in [-2.8, 2.8]:
		_build.box(cradle + Vector3(side, 0.4, 0), Vector3(0.5, 1.2, 9.0), DARK)
		for end: float in [-4.0, 4.0]:
			_build.column(cradle + Vector3(side, 0, end), cradle + Vector3(side, 6.5, end), 0.22, 0.22, ORANGE, 6)
		_build.box(cradle + Vector3(side, 6.5, 0), Vector3(0.3, 0.3, 8.4), ORANGE)
	for end: float in [-4.0, 4.0]:
		_build.box(cradle + Vector3(0, 6.5, end), Vector3(5.9, 0.3, 0.3), ORANGE)
	_build.column(cradle + Vector3(0, 6.4, -4.0), cradle + Vector3(0.4, 3.6, -3.2), 0.16, 0.16, CABLE, 5)
	_lit.rock(cradle + Vector3(0.4, 3.4, -3.2), Vector3.ONE * 0.35, Color.WHITE, 2, 0.0)
	_build.column(cradle + Vector3(-2.8, 1.0, -4.0), _ground(-5, -4) + Vector3.UP * 1.0, 0.2, 0.2, CABLE, 5)
	_light(cradle + Vector3.UP * 8.0, Color(0.5, 0.9, 1.0), 2.0, 22.0)
	for row in range(3):
		_canister(_ground(-13.0, 5.0 + row * 1.3) + Vector3.UP * 0.55, 0.0, 3.4, 0.55)
	_flood(_ground(2, 8), 5.0)
	_flood(_ground(16, -6), 5.0, true)
	for item in range(3):
		_case(_ground(-4.0 + item * 2.0, 6.0), item * 0.4)


## Beside the broken cable station: a cramped emergency shelter, mostly dead.
func _shelter() -> void:
	_dome(_ground(0, 0), 4.0, false)
	for item in range(4):
		_case(_ground(5.0 + item % 2 * 1.9, -1.0 + item * 0.9), item * 0.7)
	_canister(_ground(-6, 2) + Vector3.UP * 0.5, 0.7, 3.0, 0.5)
	_flood(_ground(-5, -4), 4.0, true)
	_light(_at + Vector3(0, 6, 0), Color(1.0, 0.2, 0.1), 1.0, 14.0)


## The last staging point by the great wreck: shelters, lift bags, a sled and a guide line.
func _camp() -> void:
	_dome(_ground(0, 0), 4.6, true)
	_dome(_ground(11, -3), 3.2, false)
	for side: float in [-1.4, 1.4]:
		_build.box(_ground(-9, side) + Vector3.UP * 0.3, Vector3(7.0, 0.35, 0.3), DARK)
	_build.box(_ground(-9, 0) + Vector3.UP * 0.75, Vector3(6.2, 0.25, 3.0), ORANGE)
	for pipe in range(3):
		_canister(_ground(-9, -0.9 + pipe * 0.9) + Vector3.UP * 1.2, 0.0, 5.0, 0.36)
	for spot: Vector2 in [Vector2(4, 9), Vector2(-4, -10)]:
		var foot := _ground(spot.x, spot.y)
		_case(foot, 0.3)
		_build.column(foot + Vector3.UP, foot + Vector3.UP * 7.0, 0.05, 0.05, DARK, 4)
		_build.rock(foot + Vector3.UP * 8.2, Vector3(1.3, 1.5, 1.3), ORANGE, 9, 0.06)
	_flood(_ground(-3, 8), 5.0)
	_flood(_ground(8, 6), 4.0, true)
	# A line of marker posts out toward the wreck, to the west.
	var previous := _ground(-12, 2) + Vector3.UP * 1.6
	for post in range(1, 9):
		var foot := _ground(-12.0 - post * 7.0, 2.0 + post * 2.0)
		_build.column(foot + Vector3.DOWN, foot + Vector3.UP * 1.6, 0.1, 0.1, ORANGE, 4)
		_build.column(previous, foot + Vector3.UP * 1.6, 0.04, 0.04, CABLE, 3)
		previous = foot + Vector3.UP * 1.6


## An optional find: a ring of hydrophones round a dark hut, with one light blinking.
func _listening() -> void:
	_dome(_ground(0, 0), 3.6, false)
	for pole in range(8):
		var angle := TAU * pole / 8.0
		var foot := _ground(cos(angle) * 16.0, sin(angle) * 16.0)
		var head := foot + Vector3.UP * clampf(-foot.y - 4.0, 2.0, 9.0)
		if pole % 4 == 1:
			# Two have fallen.
			head = foot + Vector3(cos(angle) * 5.0, 1.0, sin(angle) * 5.0)
		_build.column(foot + Vector3.DOWN, head, 0.18, 0.12, DARK, 5)
		_build.rock(head, Vector3.ONE * 0.7, ORANGE, pole, 0.05)
		_build.column(foot + Vector3.UP * 0.3, _at + Vector3.UP * 0.8, 0.07, 0.07, CABLE, 3)
	_blinking.append(_light(_at + Vector3.UP * 5.0, Color(1.0, 0.2, 0.1), 3.0, 18.0))
	_lit.rock(_at + Vector3.UP * 4.0, Vector3.ONE * 0.3, Color.WHITE, 1, 0.0)
