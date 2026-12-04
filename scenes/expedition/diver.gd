class_name DiverHarness
extends CharacterBody3D
## Blockout stand-in for the metal diving suit: a human-scale walker with a helmet
## lamp, used to test the walk to the station and the rooms inside it.

const RADIUS := 0.42
const TALL := 2.1
const EYE := 1.8
const SPEED := 1.4
const SINK := 3.0
const DIVER_LAYER := 1 << 4

var active := false
## Set by checks to walk without input. Zero means read the keys.
var drive := Vector3.ZERO
var mouse_degrees_per_pixel := 0.115
var _camera: Camera3D
var _look := Vector2.ZERO
var _motion := Vector2.ZERO


func _ready() -> void:
	collision_layer = DIVER_LAYER
	# Exterior geometry and the parked sub.
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.3
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = TALL
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = TALL * 0.5
	add_child(collider)
	_camera = Camera3D.new()
	_camera.position.y = EYE
	_camera.fov = 75.0
	_camera.near = 0.05
	_camera.far = 400.0
	add_child(_camera)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0.18, 0.16, -0.1)
	lamp.spot_range = 18.0
	lamp.spot_angle = 34.0
	lamp.light_energy = 1.7
	lamp.spot_attenuation = 1.0
	lamp.light_color = Color(0.93, 0.89, 0.75)
	lamp.light_cull_mask = 1
	lamp.shadow_enabled = true
	_camera.add_child(lamp)
	var spill := OmniLight3D.new()
	spill.omni_range = 4.0
	spill.light_energy = 0.18
	spill.light_color = Color(0.93, 0.89, 0.75)
	spill.light_cull_mask = 1
	_camera.add_child(spill)
	set_active(false)


func set_active(value: bool) -> void:
	active = value
	visible = value
	velocity = Vector3.ZERO
	drive = Vector3.ZERO
	_motion = Vector2.ZERO
	process_mode = Node.PROCESS_MODE_INHERIT if value else Node.PROCESS_MODE_DISABLED
	get_child(0).set_deferred(&"disabled", not value)


## Stands the diver at `feet`, facing `heading` degrees, and takes over the view.
func place(feet: Vector3, heading: float) -> void:
	set_active(true)
	global_position = feet
	_look = Vector2(ExpeditionLayout.yaw_for_heading(heading), 0.0)
	_apply_look()
	reset_physics_interpolation()
	_camera.reset_physics_interpolation()
	_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func camera_position() -> Vector3:
	return _camera.global_position


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"release_capture"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_motion += event.screen_relative


func _physics_process(delta: float) -> void:
	var turn := _motion * deg_to_rad(mouse_degrees_per_pixel)
	_motion = Vector2.ZERO
	_look.x = wrapf(_look.x - turn.x, -PI, PI)
	_look.y = clampf(_look.y - turn.y, deg_to_rad(-85), deg_to_rad(85))
	_apply_look()
	var wish := drive
	if wish == Vector3.ZERO and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var keys := Input.get_vector(&"walk_left", &"walk_right", &"walk_forward", &"walk_back")
		wish = Vector3(keys.x, 0, keys.y).rotated(Vector3.UP, _look.x)
	wish.y = 0.0
	wish = wish.limit_length(1.0) * SPEED
	velocity = Vector3(wish.x, 0.0 if is_on_floor() else -SINK, wish.z)
	move_and_slide()


func _apply_look() -> void:
	rotation.y = _look.x
	_camera.rotation = Vector3(_look.y, 0, 0)
