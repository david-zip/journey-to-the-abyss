class_name CabinTorch
extends Node3D

var carried := false
var lit := false
var _light: SpotLight3D
var _camera: Camera3D
var _torch_mesh: Node3D


func install(cabin: Node3D, camera: Camera3D) -> void:
	_camera = camera
	cabin.add_child(self)
	position = Vector3(1.09, -0.20, -1.03)
	var clip := StandardMaterial3D.new()
	clip.albedo_color = Color(0.66, 0.36, 0.12)
	clip.emission_enabled = true
	clip.emission = Color(0.37, 0.17, 0.05)
	clip.emission_energy_multiplier = 0.28
	_box(self, Vector3(0.23, 0.20, 0.27), Vector3(0.14, 0, 0), clip)
	_torch_mesh = Node3D.new()
	add_child(_torch_mesh)
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.38, 0.32, 0.16)
	_box(_torch_mesh, Vector3(0.13, 0.15, 0.36), Vector3.ZERO, body)
	_box(_torch_mesh, Vector3(0.15, 0.17, 0.06), Vector3(0, 0, -0.19), clip)
	_light = SpotLight3D.new()
	_light.position = Vector3(0.17, -0.13, -0.13)
	_light.spot_range = 5
	_light.spot_angle = 22
	_light.light_energy = 2.0
	_light.light_cull_mask = 3
	_light.light_color = Color(0.94, 0.86, 0.61)
	_light.shadow_enabled = true
	_light.hide()
	camera.add_child.call_deferred(_light)


func step(can_pick_up: bool, interact: bool, toggle: bool) -> void:
	if can_pick_up and interact and within_reach():
		carried = not carried
		lit = lit and carried
		_torch_mesh.visible = not carried
	if carried and toggle:
		lit = not lit
	_light.visible = lit


func within_reach() -> bool:
	return _camera.global_position.distance_to(global_position) <= 1.35


func _box(parent: Node3D, dimensions: Vector3, offset: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.layers = 2
	part.position = offset
	parent.add_child(part)
