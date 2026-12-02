class_name PrototypeTuning
extends Resource

@export_group("Piloting")
@export var longitudinal_speeds := Vector3(1.5, 4.0, 7.0)
@export var vertical_speeds := Vector3(0.8, 2.0, 3.5)
@export_range(0.1, 10.0, 0.1, "or_greater") var longitudinal_acceleration := 1.5
@export_range(0.1, 10.0, 0.1, "or_greater") var vertical_acceleration := 1.0
@export_range(0.1, 5.0, 0.1, "or_greater") var longitudinal_coast_seconds := 1.5
@export_range(0.1, 5.0, 0.1, "or_greater") var vertical_coast_seconds := 1.0
@export_range(0.01, 0.5, 0.01) var hover_deadband := 0.1
@export var yaw_degrees_per_second := 24.0
@export_range(0.01, 1.0, 0.01) var yaw_settle_seconds := 0.2

@export_group("Cabin")
@export var walk_speed := 1.8
@export var seat_reach := 1.3
@export var mouse_degrees_per_pixel := 0.115
@export_range(0.01, 1.0, 0.01) var look_return_seconds := 0.25

@export_group("Route")
@export var surface_clearance := 1.65
@export var descent_gate_depth := 475.0
@export var surface_fade_depth := 180.0
