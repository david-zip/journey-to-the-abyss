class_name StationDiver
extends DiverHarness
## The diver harness with running and a lamp that can be switched off, for the station
## walk. Shift is read directly so no shared input mapping changes.

## First guess for a trial, to be judged by playing.
const RUN_SPEED := 3.2

## Set by checks to run without input.
var run_forced := false
var running := false

var _lamps: Array[Light3D] = []


func _ready() -> void:
	super()
	for child in _camera.get_children():
		if child is Light3D:
			_lamps.append(child as Light3D)


func lamp_on() -> bool:
	return _lamps[0].visible


func toggle_lamp() -> void:
	var on := not lamp_on()
	for lamp in _lamps:
		lamp.visible = on


func _input(event: InputEvent) -> void:
	super(event)
	if event.is_action_pressed(&"torch_toggle"):
		toggle_lamp()


## The harness walk with a choice of speed. Replaces the parent's step.
func _physics_process(delta: float) -> void:
	var turn := _motion * deg_to_rad(mouse_degrees_per_pixel)
	_motion = Vector2.ZERO
	_look.x = wrapf(_look.x - turn.x, -PI, PI)
	_look.y = clampf(_look.y - turn.y, deg_to_rad(-85), deg_to_rad(85))
	_apply_look()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var wish := drive
	if wish == Vector3.ZERO and captured:
		var keys := Input.get_vector(&"walk_left", &"walk_right", &"walk_forward", &"walk_back")
		wish = Vector3(keys.x, 0, keys.y).rotated(Vector3.UP, _look.x)
	running = run_forced or captured and Input.is_physical_key_pressed(KEY_SHIFT)
	wish.y = 0.0
	wish = wish.limit_length(1.0) * (RUN_SPEED if running else SPEED)
	velocity = Vector3(wish.x, 0.0 if is_on_floor() else -SINK, wish.z)
	move_and_slide()
