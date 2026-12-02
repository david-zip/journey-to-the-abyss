class_name PrototypeTuning
extends Resource

@export_group("Piloting")
@export var longitudinal_speeds := Vector3(1.5, 4.0, 7.0)
@export var vertical_speeds := Vector3(0.8, 2.0, 3.5)
# Effective mass includes the water accelerated by the hull. Drag coefficients
# are force per m/s and per (m/s)^2, with X/Y denoting horizontal/vertical.
@export var effective_mass_kg := Vector2(10000.0, 14000.0)
@export var linear_drag := Vector2(12500.0, 18900.0)
@export var quadratic_drag := Vector2(1000.0, 3150.0)
@export_range(0.01, 0.5, 0.01) var hover_deadband := 0.1
@export var yaw_degrees_per_second := 24.0
@export var boost_speed := 11.0
@export_range(0.01, 1.0, 0.01) var yaw_settle_seconds := 0.2

@export_group("Cabin")
@export var walk_speed := 1.8
@export var seat_reach := 1.3
@export var mouse_degrees_per_pixel := 0.115

@export_group("Route")
@export var surface_clearance := 1.65
@export var descent_gate_depth := 475.0
@export var surface_fade_depth := 180.0
## Depth where the last natural light in the water is gone.
@export var water_dark_depth := 200.0
@export var hull_creak_depth := 285.0
## A very dim exterior fill that opens up the shelf after the first headlit rock.
@export var shelf_light_start_depth := 482.0
@export var shelf_light_full_depth := 494.0
@export_range(0.0, 1.0, 0.01) var shelf_light_energy := 0.3
@export_range(0.25, 60.0) var sonar_auto_interval_s := 6.0
## Reach of the downward and aimed cone. Full Sweep keeps its own 160 m.
@export var directional_range := 100.0

@export_group("Battery")
@export_range(1.0, 200.0) var battery_capacity := 100.0
@export var base_load_per_minute := 0.9
@export var directional_pulse_cost := 0.65
@export var full_sweep_cost := 1.10

@export_group("Blackout")
@export var blackout_clear_seconds := 18.0
@export var blackout_full_dark_seconds := 3.0
@export_range(1.0, 120.0) var oxygen_seconds := 50.0
@export var powerless_acceleration := 0.55
@export var powerless_terminal_sink := 1.5
@export_range(0.1, 12.0) var powerless_drag_seconds := 3.0
