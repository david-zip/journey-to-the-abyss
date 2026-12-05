class_name StationDiver
extends DiverHarness
## The diver harness for the station walk: a lamp that can be switched off, and a slower
## walk through water than on a dry deck. There is no running.

## Metres a second. Submerged places stay a bit slower. To be judged by playing.
const DRY_SPEED := 3.5
const WATER_SPEED := 2.8

var underwater := false
## Trial multiplier on both speeds, for finding the right pace by walking.
var pace := 1.0

var _lamps: Array[Light3D] = []


func _ready() -> void:
	super()
	for child in _camera.get_children():
		if child is Light3D:
			_lamps.append(child as Light3D)


## Metres a second where the diver is now.
func speed() -> float:
	return (WATER_SPEED if underwater else DRY_SPEED) * pace


func set_pace(value: float) -> void:
	pace = clampf(value, 0.5, 1.6)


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


## The harness walk at the speed for what surrounds the diver. Replaces the parent's step.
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
	wish = wish.limit_length(1.0) * speed()
	velocity = Vector3(wish.x, 0.0 if is_on_floor() else -SINK, wish.z)
	move_and_slide()
