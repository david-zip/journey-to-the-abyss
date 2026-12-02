extends Node3D

@onready var vessel: PrototypeVessel = %Submarine
@onready var _environment: Environment = %WaterEnvironment.environment
@onready var _surface: MeshInstance3D = %Trench.get_node("Surface")

const SURFACE_WATER := Color(0.038, 0.081, 0.114)
const DEEP_WATER := Color(0.022, 0.046, 0.064)


func _ready() -> void:
	var start: Marker3D = %Trench.get_node("DiveStart")
	vessel.global_transform = start.global_transform
	vessel.surface_y = _surface.global_position.y
	vessel.reset_physics_interpolation()
	_update_water()


func _process(_delta: float) -> void:
	_update_water()


func _update_water() -> void:
	var fade_depth := vessel.tuning.surface_fade_depth
	var water := SURFACE_WATER.lerp(DEEP_WATER, smoothstep(8.0, fade_depth, vessel.get_depth()))
	_environment.background_color = water
	_environment.fog_light_color = water
	var surface_material := _surface.material_override as ShaderMaterial
	surface_material.set_shader_parameter(&"fade_depth", fade_depth)
	surface_material.set_shader_parameter(&"water_color", water)
