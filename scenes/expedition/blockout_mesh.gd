class_name BlockoutMesh
extends RefCounted
## Collects flat-shaded triangles, then builds one mesh and one collider from them,
## so the drawn surface, the hull contact and the sonar return are the same triangles.
## Vertex colour is albedo tint; its alpha is the sand ripple strength.

const TERRAIN := preload("res://scenes/expedition/terrain.gdshader")

static var _terrain_material: ShaderMaterial

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


static func terrain_material() -> ShaderMaterial:
	if _terrain_material == null:
		_terrain_material = ShaderMaterial.new()
		_terrain_material.shader = TERRAIN
	return _terrain_material


static func glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy)
	return material


func is_empty() -> bool:
	return _vertices.is_empty()


## Front faces are clockwise. `outward` picks which side that is.
func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 0.000001:
		return
	if normal.dot(outward) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = normal.normalized()
	_vertices.append_array([a, b, c])
	_normals.append_array([normal, normal, normal])
	_colors.append_array([color, color, color])


## A triangle with per-corner normals and colours, already wound clockwise.
func smooth_triangle(points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> void:
	_vertices.append_array(points)
	_normals.append_array(normals)
	_colors.append_array(colors)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward: Vector3) -> void:
	triangle(a, b, c, color, outward)
	triangle(a, c, d, color, outward)


func box(centre: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var half := size * 0.5
	for axis in range(3):
		for side: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var corners: Array[Vector3] = []
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var point := Vector3.ZERO
				point[axis] = side * half[axis]
				point[u] = pair.x * half[u]
				point[v] = pair.y * half[v]
				corners.append(centre + basis * point)
			var outward := Vector3.ZERO
			outward[axis] = side
			quad(corners[0], corners[1], corners[2], corners[3], color, basis * outward)


## A tapered prism from `base` to `top`.
func column(base: Vector3, top: Vector3, base_radius: float, top_radius: float, color: Color, sides := 6) -> void:
	var axis := (top - base).normalized()
	var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	var other := axis.cross(side)
	for index in range(sides):
		var from := TAU * index / sides
		var to := TAU * (index + 1) / sides
		var first := side * cos(from) + other * sin(from)
		var second := side * cos(to) + other * sin(to)
		var outward := first + second
		quad(base + first * base_radius, base + second * base_radius,
			top + second * top_radius, top + first * top_radius, color, outward)
		triangle(top, top + first * top_radius, top + second * top_radius, color, axis)
		triangle(base, base + first * base_radius, base + second * base_radius, color, -axis)


## An uneven boulder with the given half extents. The same seed gives the same rock.
func rock(centre: Vector3, radii: Vector3, color: Color, seed_value: int, jitter := 0.25, yaw := 0.0) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var rings := 5
	var segments := 8
	var grid: Array[PackedVector3Array] = []
	var turn := Basis(Vector3.UP, yaw)
	for ring in range(rings + 1):
		var polar := PI * ring / rings
		var row := PackedVector3Array()
		var pole := 1.0 + random.randf_range(-jitter, jitter)
		for segment in range(segments):
			var around := TAU * segment / segments
			var scale := pole if ring == 0 or ring == rings else 1.0 + random.randf_range(-jitter, jitter)
			var unit := Vector3(sin(polar) * cos(around), cos(polar), sin(polar) * sin(around))
			row.append(centre + turn * (unit * radii * scale))
		grid.append(row)
	for ring in range(rings):
		for segment in range(segments):
			var next := (segment + 1) % segments
			var a := grid[ring][segment]
			var b := grid[ring][next]
			var c := grid[ring + 1][next]
			var d := grid[ring + 1][segment]
			triangle(a, b, c, color, (a + b + c) / 3.0 - centre)
			triangle(a, c, d, color, (a + c + d) / 3.0 - centre)


## Adds the collected triangles under `parent`. Returns null when there is nothing to add.
func commit(parent: Node3D, label: String, collide := true, view_range := 0.0, material: Material = null) -> Node3D:
	if _vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material if material != null else terrain_material())
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if view_range > 0.0:
		# Fog and darkness hide everything well inside this distance.
		instance.visibility_range_end = view_range + mesh.get_aabb().size.length() * 0.5
	var root: Node3D = instance
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(_vertices)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		body.add_child(instance)
		root = body
	root.name = label
	parent.add_child(root)
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	return root
