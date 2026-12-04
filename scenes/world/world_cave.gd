class_name WorldCave
extends Node3D
## The cavern behind the far wall and the rock face round its mouth, baked by
## tools/cave_bake.py. Also the cable's run through the cave, its glows and lamps,
## the parked mini-sub placeholder, the glowing growth (WorldGrowth) and what was left
## inside (WorldRuins).

const SHADER := preload("res://scenes/world/cave.gdshader")
const VIEW := 620.0
const TINTS: Array[Color] = [Color(0.25, 0.85, 0.80), Color(0.95, 0.60, 0.22), Color(0.55, 0.40, 0.95)]
## Parked just off the cable inside the mouth tunnel.
const MINI_SUB_N := 2545.0

var meta: Dictionary
## Material of the cavern rock alone, so a view can lift its roof.
var rock := ShaderMaterial.new()
var triangle_count := 0
var growth: WorldGrowth
var base: WorldBase
var _portal := ShaderMaterial.new()


func setup() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string(WorldData.FOLDER + "cave.json"))
	rock.shader = SHADER
	_portal.shader = SHADER
	var bytes := FileAccess.get_file_as_bytes(WorldData.FOLDER + "cave.bin")
	for index in range(meta.chunks.size()):
		_add_chunk(bytes, meta.chunks[index], index)
	_cable()
	growth = WorldGrowth.new()
	growth.name = "Growth"
	add_child(growth)
	growth.setup()
	_lamps()
	_mini_sub()
	var ruins := WorldRuins.new()
	ruins.name = "Ruins"
	add_child(ruins)
	ruins.setup(meta, growth.material)
	base = WorldBase.new()
	base.name = "ResearchBase"
	add_child(base)
	base.setup(point(meta.base), point(meta.cable[-1]))


## True inside the cavern or its mouth, where no daylight reaches.
func contains(at: Vector3, data: WorldData) -> bool:
	var n := -at.z
	if n < meta.mouth[2] or n > 3845.0 or at.x < -1000.0 or at.x > 800.0 or at.y > -108.0 or at.y < -690.0:
		return false
	var in_mouth: bool = n < meta.mouth[3] + 4.0 and at.x > meta.mouth[0] and at.x < meta.mouth[1] and at.y < meta.mouth_ceiling
	return in_mouth or at.y < data.floor_y(at.x, at.z) - 1.0


## The nearest chamber's name, for the on-screen label.
func place_name(at: Vector3) -> String:
	var best := "passage"
	var nearest := 1.15
	for chamber: Array in meta.chambers:
		var reach := Vector2((at.x - chamber[1]) / chamber[4], (-at.z - chamber[3]) / chamber[5]).length()
		if reach < nearest:
			nearest = reach
			best = String(chamber[0]).replace("_", " ")
	return best


func _add_chunk(bytes: PackedByteArray, chunk: Dictionary, index: int) -> void:
	var vertex_count := int(chunk.vertices)
	var index_count := int(chunk.indices)
	var at := int(chunk.offset)
	var positions := bytes.slice(at, at + vertex_count * 12).to_vector3_array()
	at += vertex_count * 12
	var normals := bytes.slice(at, at + vertex_count * 12).to_vector3_array()
	at += vertex_count * 12
	var colors := PackedColorArray()
	colors.resize(vertex_count)
	for vertex in range(vertex_count):
		colors[vertex] = Color(bytes[at] / 255.0, bytes[at + 1] / 255.0, bytes[at + 2] / 255.0, bytes[at + 3] / 255.0)
		at += 4
	var indices := bytes.slice(at, at + index_count * 4).to_int32_array()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _portal if chunk.part == "portal" else rock
	instance.visibility_range_end = VIEW
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var faces := PackedVector3Array()
	faces.resize(index_count)
	for corner in range(index_count):
		faces[corner] = positions[indices[corner]]
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "%s%d" % [String(chunk.part).capitalize(), index]
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(collider)
	body.add_child(instance)
	add_child(body)
	triangle_count += index_count / 3


## Godot position of a point baked as [east, height, north].
func point(entry: Array) -> Vector3:
	return Vector3(entry[0], entry[1], -entry[2])


func _cable() -> void:
	var yellow := Color(0.75, 0.55, 0.05, 0.0)
	var builder := BlockoutMesh.new()
	var path: Array = meta.cable
	var piece := 0
	for index in range(path.size() - 1):
		builder.column(point(path[index]), point(path[index + 1]), 0.22, 0.22, yellow, 4)
		if index % 100 == 99 or index == path.size() - 2:
			builder.commit(self, "CaveCable%d" % piece, false, 400.0)
			piece += 1
	# Working beacons along the cavern run, small and dim.
	var lamp := BlockoutMesh.glow_material(Color(1.0, 0.75, 0.2), 0.8)
	for index in range(15, path.size(), 55):
		var glow := BlockoutMesh.new()
		glow.rock(point(path[index]) + Vector3.UP * 0.9, Vector3.ONE * 0.3, Color.WHITE, index, 0.0)
		glow.commit(self, "CaveBeacon%d" % index, false, 300.0, lamp)


func _lamps() -> void:
	for entry: Array in meta.lamps:
		var light := OmniLight3D.new()
		light.position = point(entry)
		light.light_color = TINTS[int(entry[3])]
		light.light_energy = 1.6
		light.omni_range = 70.0
		light.light_cull_mask = 1
		light.distance_fade_enabled = true
		light.distance_fade_begin = 260.0
		light.distance_fade_length = 80.0
		add_child(light)


## A placeholder for the two-person sub. Driving it comes later.
func _mini_sub() -> void:
	var path: Array = meta.cable
	var beside := point(path[0])
	for entry: Array in path:
		if entry[2] >= MINI_SUB_N:
			beside = point(entry)
			break
	var centre := beside + Vector3(-6.0, 1.6, 0)
	var yellow := Color(0.65, 0.45, 0.02, 0.0)
	var builder := BlockoutMesh.new()
	builder.rock(centre, Vector3(1.3, 1.2, 2.4), yellow, 5, 0.04)
	builder.rock(centre + Vector3(0, 0.1, -2.0), Vector3(0.8, 0.8, 0.7), Color(0.05, 0.12, 0.16, 0.0), 6, 0.0)
	builder.box(centre + Vector3(0, 1.4, 0.2), Vector3(0.8, 0.6, 1.0), yellow)
	for side: float in [-1.0, 1.0]:
		builder.box(centre + Vector3(side * 1.3, -1.1, 0), Vector3(0.2, 0.2, 3.4), Color(0.1, 0.1, 0.1, 0.0))
		builder.box(centre + Vector3(side * 1.5, 0.1, 1.2), Vector3(0.6, 0.6, 0.9), Color(0.2, 0.2, 0.2, 0.0))
	builder.commit(self, "MiniSub", true, 400.0)
	var light := OmniLight3D.new()
	light.position = centre + Vector3(0, 3.0, 0)
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.0
	light.omni_range = 16.0
	light.light_cull_mask = 1
	add_child(light)
