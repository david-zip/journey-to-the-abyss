class_name WorldGrowth
extends Node3D
## Placeholder bioluminescent life in the cavern. Where it grows, how big and what
## colour come from tools/cave_bake.py; the shapes are made here. It has no collision
## and returns no sonar, except the giant mushrooms. All shapes are original.

const SHADER := preload("res://scenes/world/cave_growth.gdshader")
## Instances are grouped in cells this wide, so far ones can be dropped.
const CELL := 60.0
const VIEW := 230.0
## Half plant, half animal. On these, vertex alpha above a half means it shines.
const HYBRIDS: Array[String] = ["slumped", "ribcage", "grasper"]

var material := ShaderMaterial.new()
var instance_count := 0
## Where each plant stands, for checks.
var spots := PackedVector3Array()
## Each hybrid as [kind, position, size].
var hybrids: Array = []
var _random := RandomNumberGenerator.new()
var _hanging: Array[MultiMeshInstance3D] = []


func setup() -> void:
	material.shader = SHADER
	_random.seed = 4471
	var grown: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WorldData.FOLDER + "cave_growth.json"))
	for kind: String in grown:
		var mesh := _shape(kind)
		var cells: Dictionary = {}
		for entry: Array in grown[kind]:
			var key := Vector3i(floori(entry[0] / CELL), floori(entry[1] / CELL), floori(entry[2] / CELL))
			if not cells.has(key):
				cells[key] = []
			(cells[key] as Array).append(entry)
		for key: Vector3i in cells:
			_plant(kind, mesh, cells[key])


func show_hanging(shown: bool) -> void:
	for node in _hanging:
		node.visible = shown


func _plant(kind: String, mesh: Mesh, entries: Array) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = entries.size()
	for index in range(entries.size()):
		var entry: Array = entries[index]
		var at := Vector3(entry[0], entry[1], entry[2])
		var up := Vector3(entry[3], entry[4], entry[5]).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		var turn := Basis(side, up, side.cross(up)) * Basis(Vector3.UP, entry[11] * TAU)
		if kind == "shelf":
			# Here the baked direction is out from the wall; the caps stay level.
			turn = Basis(up, Vector3.UP, up.cross(Vector3.UP))
		multi.set_instance_transform(index, Transform3D(turn.scaled_local(Vector3.ONE * float(entry[6])), at))
		multi.set_instance_color(index, Color(entry[7], entry[8], entry[9], 1.0))
		var sway := 0.0 if kind in ["shelf", "veins", "crystals"] else 1.0
		var alive := 1.0 if kind in HYBRIDS else 0.0
		multi.set_instance_custom_data(index, Color(entry[10], entry[11], sway * (1.0 - alive), alive))
		spots.append(at)
		if alive > 0.5:
			hybrids.append([kind, at, float(entry[6])])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.visibility_range_end = VIEW
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	if kind in ["strands", "curtain"]:
		_hanging.append(node)
	if kind == "toadstool":
		_solid(entries)
	instance_count += entries.size()


## The giant mushrooms are too big to drive through: a stalk and a cap each.
func _solid(entries: Array) -> void:
	for entry: Array in entries:
		var size := float(entry[6])
		var body := StaticBody3D.new()
		body.name = "Toadstool"
		body.position = Vector3(entry[0], entry[1], entry[2])
		body.collision_layer = 1
		body.collision_mask = 0
		for part: Vector3 in [Vector3(0.09, 0.78, 0.39), Vector3(0.42, 0.16, 0.84)]:
			var shape := CylinderShape3D.new()
			shape.radius = part.x * size
			shape.height = part.y * size
			var collider := CollisionShape3D.new()
			collider.shape = shape
			collider.position = Vector3.UP * part.z * size
			body.add_child(collider)
		add_child(body)


## One plant, about a metre tall, growing along +Y.
func _shape(kind: String) -> Mesh:
	var build := BlockoutMesh.new()
	match kind:
		"polyps": _polyps(build)
		"anemone": _anemone(build)
		"fungus": _fungus(build)
		"strands": _strands(build)
		"pods": _pods(build)
		"crystals": _crystals(build)
		"coil": _coil(build)
		"veins": _veins(build)
		"shelf": _shelf(build)
		"kelp": _kelp(build)
		"lantern": _lantern(build)
		"slumped": _slumped(build)
		"toadstool": _toadstool(build)
		"curtain": _curtain(build)
		"ribcage": _ribcage(build)
		"grasper": _grasper(build)
	var node := build.commit(self, "Shape", false) as MeshInstance3D
	var mesh := node.mesh
	remove_child(node)
	node.free()
	return mesh


## Vertex colour: white, with the glow in its alpha.
func _lit(glow: float) -> Color:
	return Color(1.0, 1.0, 1.0, glow)


func _around(radius: float) -> Vector3:
	var angle := _random.randf_range(0.0, TAU)
	return Vector3(cos(angle), 0.0, sin(angle)) * _random.randf_range(0.2, 1.0) * radius


func _polyps(build: BlockoutMesh) -> void:
	for stalk in range(6):
		var foot := _around(0.4)
		var head := foot * 1.5 + Vector3.UP * _random.randf_range(0.2, 0.75)
		build.column(foot, head, 0.035, 0.025, _lit(0.1), 3)
		build.column(head, head + Vector3.UP * 0.09, 0.08, 0.03, _lit(1.0), 4)


func _anemone(build: BlockoutMesh) -> void:
	build.column(Vector3.ZERO, Vector3.UP * 0.22, 0.28, 0.2, _lit(0.1), 6)
	for arm in range(11):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * arm / 11.0)
		var elbow := out * 0.35 + Vector3.UP * _random.randf_range(0.4, 0.65)
		var tip := out * _random.randf_range(0.55, 0.85) + Vector3.UP * _random.randf_range(0.5, 0.95)
		build.column(out * 0.15 + Vector3.UP * 0.2, elbow, 0.05, 0.035, _lit(0.25), 3)
		build.column(elbow, tip, 0.035, 0.02, _lit(0.9), 3)


## Shelf caps that glow from underneath.
func _fungus(build: BlockoutMesh) -> void:
	for cap in range(3):
		var foot := _around(0.4)
		var height := _random.randf_range(0.3, 0.9)
		var radius := _random.randf_range(0.2, 0.45)
		var head := foot + Vector3.UP * height
		build.column(foot, head, 0.06, 0.045, _lit(0.2), 4)
		build.column(head, head + Vector3.UP * 0.06, radius * 0.55, radius, _lit(0.95), 7)
		build.column(head + Vector3.UP * 0.06, head + Vector3.UP * 0.2, radius, 0.04, _lit(0.22), 7)


## Threads strung with beads. They are planted upside down on ceilings.
func _strands(build: BlockoutMesh) -> void:
	for thread in range(5):
		var previous := _around(0.5)
		var length := _random.randf_range(1.0, 2.6)
		for step in range(3):
			var next := previous + Vector3(_random.randf_range(-0.06, 0.06), length / 3.0, _random.randf_range(-0.06, 0.06))
			build.column(previous, next, 0.012, 0.012, _lit(0.3), 3)
			build.column(next + Vector3.DOWN * 0.05, next + Vector3.UP * 0.05, 0.05, 0.015, _lit(1.0), 4)
			previous = next


func _pods(build: BlockoutMesh) -> void:
	for pod in range(3):
		var foot := _around(0.45)
		var head := foot * 1.3 + Vector3.UP * _random.randf_range(0.3, 0.7)
		var size := _random.randf_range(0.16, 0.34)
		build.column(foot, head, 0.07, 0.05, _lit(0.1), 4)
		build.rock(head + Vector3.UP * size, Vector3(size, size * 1.35, size), _lit(0.55), pod + 11, 0.15)
		build.column(head + Vector3.UP * size * 2.2, head + Vector3.UP * size * 2.7, size * 0.25, 0.02, _lit(1.0), 4)


func _crystals(build: BlockoutMesh) -> void:
	for spike in range(6):
		var foot := _around(0.3)
		var tip := foot * 2.2 + Vector3.UP * _random.randf_range(0.4, 1.4)
		var middle := foot.lerp(tip, 0.75)
		build.column(foot, middle, 0.13, 0.1, _lit(0.3), 5)
		build.column(middle, tip, 0.1, 0.0, _lit(0.95), 5)


## The twisted growth near the stones: a tall stem whose end curls back on itself,
## dark but for its joints and tip.
func _coil(build: BlockoutMesh) -> void:
	for limb in range(2):
		var out := Vector3.RIGHT.rotated(Vector3.UP, _random.randf_range(0.0, TAU) + limb * PI)
		var top := 1.5 - limb * 0.45
		var previous := out * 0.08
		var wide := 0.13
		for step in range(1, 17):
			var t := step / 16.0
			var next: Vector3
			if t <= 0.5:
				next = out * (0.08 + t * t * 0.9) + Vector3.UP * top * t * 2.0
			else:
				# A tightening curl, like a fern head that never opens.
				var turn := (t - 0.5) * 2.0
				var angle := turn * 8.5
				var curl := 0.42 * (1.0 - turn * 0.75)
				next = out * (0.3 + curl * (1.0 - cos(angle))) + Vector3.UP * (top + curl * sin(angle))
			var radius := lerpf(0.12, 0.025, t)
			var glow := 0.95 if step == 16 else (0.6 if step % 4 == 0 else 0.07)
			build.column(previous, next, wide, radius, _lit(glow), 4)
			previous = next
			wide = radius


## Great mushroom shelves stepping up a wall, lit from their gills. +X is outward.
func _shelf(build: BlockoutMesh) -> void:
	for cap in range(4):
		var radius := _random.randf_range(0.28, 0.55) * (1.0 - cap * 0.12)
		var at := Vector3(radius * 0.55, cap * 0.3 - 0.35, _random.randf_range(-0.35, 0.35))
		build.column(Vector3(-0.2, at.y - 0.12, at.z), at + Vector3.DOWN * 0.05, 0.1, 0.08, _lit(0.1), 5)
		build.column(at + Vector3.DOWN * 0.06, at, radius * 0.45, radius, _lit(0.7), 11)
		build.column(at, at + Vector3.UP * 0.09, radius, radius * 0.5, _lit(0.08), 11)
		# A bright lip, and drips of light hanging from it.
		build.column(at + Vector3.DOWN * 0.005, at + Vector3.UP * 0.015, radius * 1.04, radius * 1.04, _lit(1.0), 11)
		for drip in range(3):
			var from := at + Vector3(radius * _random.randf_range(0.3, 0.95), -0.02, radius * _random.randf_range(-0.5, 0.5))
			var to := from + Vector3.DOWN * _random.randf_range(0.08, 0.22)
			build.column(from, to, 0.008, 0.008, _lit(0.3), 3)
			build.column(to, to + Vector3.DOWN * 0.04, 0.025, 0.005, _lit(1.0), 4)


## Weed that forks and forks again, knotted, with swollen lit tips.
func _kelp(build: BlockoutMesh) -> void:
	_branch(build, Vector3.ZERO, Vector3.UP, 0.42, 0.035, 3)


func _branch(build: BlockoutMesh, from: Vector3, heading: Vector3, length: float, wide: float, forks: int) -> void:
	var middle := from + (heading + _around(0.35)).normalized() * length * 0.5
	var end := middle + (heading + _around(0.45)).normalized() * length * 0.5
	build.column(from, middle, wide, wide * 0.85, _lit(0.06), 5)
	build.column(middle, end, wide * 0.85, wide * 0.65, _lit(0.1), 5)
	# A knot that glows, and a ragged blade trailing from it.
	build.column(middle + Vector3.DOWN * wide, middle + Vector3.UP * wide, wide * 1.7, wide * 0.6, _lit(0.75), 5)
	var blade := middle + _around(0.13) + Vector3.DOWN * length * 0.22
	build.column(middle, blade, wide * 0.45, 0.002, _lit(0.35), 3)
	if forks == 0:
		build.rock(end + Vector3.UP * 0.03, Vector3(0.03, 0.045, 0.03), _lit(1.0), 5, 0.2)
		return
	var side := heading.cross(Vector3.RIGHT if absf(heading.x) < 0.9 else Vector3.FORWARD).normalized()
	side = side.rotated(heading.normalized(), _random.randf_range(0.0, TAU))
	for way: float in [-1.0, 1.0]:
		_branch(build, end, (heading + side * way * 0.75 + Vector3.UP * 0.35).normalized(), length * 0.68, wide * 0.65, forks - 1)


## A bent stalk holding out one heavy bulb, with threads trailing beneath.
func _lantern(build: BlockoutMesh) -> void:
	var previous := Vector3.ZERO
	var points: Array[Vector3] = [Vector3(0.05, 0.4, 0), Vector3(0.16, 0.72, 0.03), Vector3(0.34, 0.9, 0), Vector3(0.52, 0.86, -0.02), Vector3(0.6, 0.72, 0)]
	for index in range(points.size()):
		build.column(previous, points[index], 0.05 - index * 0.007, 0.043 - index * 0.007, _lit(0.1), 5)
		previous = points[index]
	var bulb := previous + Vector3.DOWN * 0.11
	build.rock(bulb, Vector3(0.12, 0.15, 0.12), _lit(0.9), 23, 0.18)
	# Ribs clasping the bulb, like fingers.
	for rib in range(5):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * rib / 5.0)
		var elbow := bulb + out * 0.17
		build.column(previous, elbow, 0.014, 0.01, _lit(0.05), 3)
		build.column(elbow, bulb + out * 0.07 + Vector3.DOWN * 0.2, 0.01, 0.002, _lit(0.05), 3)
	for thread in range(4):
		var from := bulb + _around(0.08) + Vector3.DOWN * 0.1
		var to := from + _around(0.06) + Vector3.DOWN * _random.randf_range(0.15, 0.4)
		build.column(from, to, 0.006, 0.004, _lit(0.35), 3)
		build.column(to, to + Vector3.DOWN * 0.025, 0.016, 0.003, _lit(1.0), 4)


## Roots gripping the rock, common to all the hybrids.
func _roots(build: BlockoutMesh, count: int) -> void:
	for root in range(count):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * root / count + _random.randf_range(-0.4, 0.4))
		var elbow := out * _random.randf_range(0.2, 0.34) + Vector3.UP * 0.07
		build.column(Vector3.UP * 0.12, elbow, 0.07, 0.04, _lit(0.0), 4)
		build.column(elbow, elbow + out * _random.randf_range(0.12, 0.3) + Vector3.DOWN * 0.1, 0.04, 0.005, _lit(0.0), 4)


## An eye: a pale ball with a dark slit. Not all of them are open.
func _eye(build: BlockoutMesh, at: Vector3, size: float, facing: Vector3, open: bool) -> void:
	build.rock(at, Vector3.ONE * size, _lit(1.0 if open else 0.25), 3, 0.08)
	build.column(at + facing * size * 0.85 + Vector3.UP * size * 0.65, at + facing * size * 1.05 + Vector3.DOWN * size * 0.65,
		size * 0.14, size * 0.14, Color(0.02, 0.0, 0.0, 0.0), 3)


## A stalk bent double under a head too heavy for it, with a jaw that never formed.
func _slumped(build: BlockoutMesh) -> void:
	_roots(build, 6)
	var neck := Vector3(0.06, 0.45, 0.02)
	var nape := Vector3(0.28, 0.68, -0.05)
	var head := Vector3(0.52, 0.52, 0.0)
	build.column(Vector3.ZERO, neck, 0.13, 0.09, _lit(0.0), 6)
	build.column(neck, nape, 0.09, 0.07, _lit(0.1), 6)
	build.column(nape, head, 0.07, 0.11, _lit(0.0), 6)
	build.rock(head, Vector3(0.23, 0.19, 0.17), _lit(0.05), 41, 0.34)
	build.rock(head + Vector3(-0.06, 0.13, 0.08), Vector3(0.11, 0.09, 0.1), _lit(0.2), 42, 0.4)
	_eye(build, head + Vector3(0.18, 0.04, 0.09), 0.055, Vector3.RIGHT, true)
	_eye(build, head + Vector3(0.2, -0.01, -0.06), 0.032, Vector3.RIGHT, true)
	_eye(build, head + Vector3(0.05, 0.1, 0.15), 0.024, Vector3.BACK, false)
	# Teeth round half a mouth.
	for tooth in range(7):
		var at := head + Vector3(0.15 - tooth * 0.012, -0.13, -0.1 + tooth * 0.033)
		build.column(at, at + Vector3(0.02, -0.04 - (tooth % 3) * 0.025, 0), 0.011, 0.001, _lit(0.3), 3)
	# One stunted fin, one withered arm.
	build.column(neck, neck + Vector3(-0.1, 0.16, -0.3), 0.05, 0.004, _lit(0.15), 3)
	build.column(neck, neck + Vector3(0.1, -0.12, 0.26), 0.03, 0.02, _lit(0.0), 4)
	build.column(neck + Vector3(0.1, -0.12, 0.26), neck + Vector3(0.24, -0.34, 0.3), 0.02, 0.003, _lit(0.0), 4)


## A ribcage that never closed, holding a sac that is still trying to beat.
func _ribcage(build: BlockoutMesh) -> void:
	_roots(build, 5)
	var spine: Array[Vector3] = [Vector3(0, 0.1, -0.2), Vector3(0.03, 0.42, -0.26), Vector3(-0.02, 0.72, -0.18), Vector3(0.05, 0.9, 0.02)]
	var from := Vector3.ZERO
	for index in range(spine.size()):
		build.column(from, spine[index], 0.075 - index * 0.012, 0.065 - index * 0.012, _lit(0.05), 5)
		build.rock(spine[index], Vector3.ONE * (0.07 - index * 0.01), _lit(0.1), index, 0.25)
		from = spine[index]
	for pair in range(3):
		var root := spine[pair]
		for side: float in [-1.0, 1.0]:
			# Some ribs stop short, some cross where they should meet.
			if pair == 2 and side > 0.0:
				continue
			var elbow := root + Vector3(side * (0.32 - pair * 0.04), 0.02, 0.16)
			var tip := root + Vector3(side * (-0.06 if pair == 1 else 0.14), -0.05 - pair * 0.03, 0.38 - pair * 0.05)
			build.column(root, elbow, 0.03, 0.022, _lit(0.0), 4)
			build.column(elbow, tip, 0.022, 0.003, _lit(0.0), 4)
	var sac := Vector3(0.02, 0.38, 0.02)
	build.rock(sac, Vector3(0.14, 0.17, 0.13), _lit(0.85), 57, 0.3)
	build.column(sac, spine[1], 0.025, 0.02, _lit(0.6), 4)
	build.column(sac, Vector3(0.05, 0.03, 0.06), 0.03, 0.012, _lit(0.55), 4)
	_eye(build, spine[3] + Vector3(0.0, 0.04, 0.07), 0.05, Vector3.BACK, false)


## A mound reaching with too many limbs, none of them the same.
func _grasper(build: BlockoutMesh) -> void:
	_roots(build, 4)
	var body := Vector3(0, 0.2, 0)
	build.rock(body, Vector3(0.27, 0.22, 0.24), _lit(0.05), 71, 0.4)
	build.rock(body + Vector3(0.14, 0.12, -0.1), Vector3(0.13, 0.14, 0.12), _lit(0.2), 72, 0.45)
	var reaches: Array[Vector3] = [Vector3(0.5, 0.78, 0.14), Vector3(-0.42, 0.55, 0.3), Vector3(-0.16, 0.95, -0.3), Vector3(0.55, 0.06, 0.35), Vector3(-0.58, 0.04, -0.2)]
	for index in range(reaches.size()):
		var tip := reaches[index]
		var elbow := body.lerp(tip, 0.55) + Vector3(0, 0.2 if tip.y > 0.2 else 0.12, 0) + _around(0.1)
		build.column(body, elbow, 0.065, 0.035, _lit(0.0), 5)
		build.rock(elbow, Vector3.ONE * 0.048, _lit(0.15), index + 5, 0.3)
		build.column(elbow, tip, 0.035, 0.018, _lit(0.0), 5)
		if index == 2:
			_eye(build, tip, 0.065, Vector3.BACK, true)
			continue
		for finger in range(2 + index % 3):
			var end := tip + _around(0.13) + Vector3.UP * _random.randf_range(-0.12, 0.06)
			build.column(tip, end, 0.014, 0.002, _lit(0.45 if finger == 0 else 0.0), 3)
	_eye(build, body + Vector3(0.08, 0.1, 0.22), 0.042, Vector3.BACK, true)


## A giant mushroom: dim stalk, a broad cap lit from its gills, glowing spots on top.
func _toadstool(build: BlockoutMesh) -> void:
	var neck := Vector3(0.03, 0.4, 0.01)
	var head := Vector3(0.0, 0.76, 0.0)
	build.column(Vector3.ZERO, neck, 0.11, 0.065, _lit(0.1), 8)
	build.column(neck, head, 0.065, 0.075, _lit(0.14), 8)
	build.column(neck + Vector3.UP * 0.2, neck + Vector3.UP * 0.22, 0.12, 0.07, _lit(0.7), 10)
	build.column(head, head + Vector3.UP * 0.06, 0.1, 0.43, _lit(0.55), 14)
	build.column(head + Vector3.UP * 0.055, head + Vector3.UP * 0.08, 0.44, 0.44, _lit(0.95), 14)
	build.column(head + Vector3.UP * 0.08, head + Vector3.UP * 0.18, 0.43, 0.27, _lit(0.12), 14)
	build.column(head + Vector3.UP * 0.18, head + Vector3.UP * 0.23, 0.27, 0.05, _lit(0.14), 14)
	for gill in range(14):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * gill / 14.0)
		build.column(head + out * 0.09 + Vector3.UP * 0.005, head + out * 0.41 + Vector3.UP * 0.05, 0.006, 0.01, _lit(1.0), 3)
	for spot in range(11):
		var out := _around(0.34)
		var lift := 0.185 + 0.05 * (1.0 - out.length() / 0.27) if out.length() < 0.27 else 0.08 + (0.43 - out.length()) * 0.62
		build.rock(head + out + Vector3.UP * lift, Vector3(0.028, 0.012, 0.028), _lit(0.9), spot, 0.2)
	# Young ones at the foot.
	for young in range(3):
		var foot := _around(0.24)
		var top := foot + Vector3.UP * _random.randf_range(0.08, 0.2)
		build.column(foot, top, 0.016, 0.012, _lit(0.15), 4)
		build.column(top, top + Vector3.UP * 0.04, 0.07, 0.008, _lit(0.75), 8)


## Long drooping ropes strung with bulbs. Planted upside down, so +Y hangs.
func _curtain(build: BlockoutMesh) -> void:
	for rope in range(7):
		var previous := _around(0.14)
		var length := _random.randf_range(0.45, 1.0)
		var steps := 5
		for step in range(steps):
			var next := previous + Vector3(_random.randf_range(-0.035, 0.035), length / steps, _random.randf_range(-0.035, 0.035))
			build.column(previous, next, 0.007, 0.006, _lit(0.22), 3)
			build.column(next + Vector3.DOWN * 0.018, next + Vector3.UP * 0.012, 0.017, 0.006, _lit(0.85), 4)
			previous = next
		build.rock(previous + Vector3.UP * 0.03, Vector3(0.028, 0.045, 0.028), _lit(1.0), rope, 0.15)


## Lines of light creeping over the rock.
func _veins(build: BlockoutMesh) -> void:
	for vein in range(4):
		var previous := Vector3(0, 0.06, 0)
		var heading := TAU * vein / 4.0 + _random.randf_range(-0.5, 0.5)
		for step in range(5):
			heading += _random.randf_range(-0.8, 0.8)
			var next := previous + Vector3(cos(heading), _random.randf_range(-0.03, 0.05), sin(heading)) * 0.32
			build.column(previous, next, 0.045 - step * 0.007, 0.038 - step * 0.007, _lit(0.6), 3)
			previous = next
