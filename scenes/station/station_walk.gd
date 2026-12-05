class_name StationWalk
extends Node3D
## Standalone walk test of a compact research base (StationLayout), built from WorldBase's
## parts by StationBase. Everything else added here (seabed slab,
## hatch, route list, markers, work lights) is test fixture. Run with F6, or:
## godot --path . res://scenes/station/StationWalk.tscn

## Where the two routes meet, standing in for the survey room.
const SURVEY := "radio"
## The seabed is at zero and the station deck one WorldBase.FLOOR above it.
const OUTSIDE_START := Vector3(0, 0.05, 57)
const HATCH_REACH := 3.5
const WALK_SPEED := StationDiver.DRY_SPEED
## A missed refresh at 60 Hz. Vsync jitter alone passes 16.7 ms.
const SLOW_FRAME := 0.025

## Out by one side of the station and back by the other, taking in the main office.
const LOOPS: Dictionary = {
	1: ["airlock", "stores", "dining", "common", "radio", "director", "radio",
		"vault", "wetlab", "power", "airlock"],
	2: ["airlock", "power", "wetlab", "vault", "radio", "director", "radio",
		"common", "dining", "stores", "airlock"],
}
const LOOP_NAMES: Dictionary = {1: "out by the living side, back by the science side", 2: "out by the science side, back by the living side"}
## Proposed places for later story pieces: room, label.
const PLACES: Array = [
	["dining", "FUTURE: expedition log"],
	["power", "FUTURE: main generator"],
	["quarters2", "FUTURE: flooded compartment"],
	["director", "FUTURE: temple chart"],
]

var base: StationBase
var diver: StationDiver

var _hud: Label
var _prompt: Label
var _markers := Node3D.new()
var _work_lights := Node3D.new()
var _barrier: StaticBody3D
var _map := StationMap.new()
var _loop := 1
var _step := 0
var _inside := false
var _room := ""
var _inspect := -1
var _elapsed := 0.0
var _walked := 0.0
var _last_at := Vector3.ZERO
var _survey_time := -1.0
var _finished := false
var _slow_frames := 0
var _worst_frame := 0.0
var _frame_age := 0.0


func _ready() -> void:
	_build_water()
	_build_seabed()
	base = StationBase.new()
	base.name = "Base"
	add_child(base)
	base.setup(Vector3.ZERO, Vector3(0, 0, 66))
	_barrier = _build_barrier()
	_build_markers()
	_build_work_lights()
	_build_hatch_sign()
	diver = StationDiver.new()
	diver.name = "Diver"
	add_child(diver)
	_build_hud()
	restart()


## Back outside the airlock with a fresh clock.
func restart() -> void:
	_inside = false
	_step = 0
	_elapsed = 0.0
	_walked = 0.0
	_survey_time = -1.0
	_finished = false
	_slow_frames = 0
	_worst_frame = 0.0
	_inspect = -1
	_put(OUTSIDE_START, 0.0)
	_room = ""


## The middle of the outer hatch, where the player stands to use it.
func hatch_outside() -> Vector3:
	var airlock := base.centre_of("airlock")
	return Vector3(airlock.x, 0.05, airlock.z + base.radius_of("airlock") + 8.4)


## Where the hatch puts the player: inside, looking north. The built airlock has a
## bench right in front of the outer hatch, so this is on the room side of it.
func hatch_inside() -> Vector3:
	return base.centre_of("airlock") + Vector3(0, 0.05, base.radius_of("airlock") - 3.8)


## Placeholder for the airlock cycle: moves straight between the two sides.
func use_hatch() -> bool:
	if _near(hatch_outside()):
		_inside = true
		_put(hatch_inside(), 0.0)
		print("STATION entered by the airlock")
		return true
	if _near(hatch_inside()):
		_inside = false
		_put(hatch_outside(), 180.0)
		print("STATION left by the airlock at %s" % _clock(_elapsed))
		return true
	return false


## Shuts the straight corridor from the airlock to the hub, as the earlier design did.
func block_direct(shut: bool) -> void:
	_barrier.visible = shut
	(_barrier.get_child(0) as CollisionShape3D).disabled = not shut


func direct_blocked() -> bool:
	return _barrier.visible


## The room holding a point, or "" in a corridor or outside.
func room_at(at: Vector3) -> String:
	for key: String in StationLayout.ROOMS:
		var middle := base.centre_of(key)
		if Vector2(at.x - middle.x, at.z - middle.z).length() < base.radius_of(key):
			return key
	return ""


func _near(spot: Vector3) -> bool:
	var at := diver.global_position
	return Vector2(at.x - spot.x, at.z - spot.z).length() < HATCH_REACH and absf(at.y - spot.y) < 2.0


func _put(feet: Vector3, heading: float) -> void:
	diver.place(feet, heading)
	_last_at = feet


func _physics_process(delta: float) -> void:
	# Anywhere submerged is slower. Only outside is, until flooding exists.
	diver.underwater = not _inside
	var at := diver.global_position
	if _inside and not _finished:
		_elapsed += delta
		_walked += Vector2(at.x - _last_at.x, at.z - _last_at.z).length()
	_last_at = at
	var room := room_at(at) if _inside else ""
	if room != _room:
		_room = room
		if room != "":
			_arrive(room)


## Logs each room as it is entered, so a human run leaves its own timings.
func _arrive(room: String) -> void:
	print("STATION %s  %4.0f m  %s" % [_clock(_elapsed), _walked, StationLayout.ROOMS[room][0]])
	var route: Array = LOOPS.get(_loop, [])
	if _step + 1 < route.size() and route[_step + 1] == room:
		_step += 1
	if room == SURVEY and _survey_time < 0.0:
		_survey_time = _elapsed
		print("STATION control room reached in %s after %.0f m" % [_clock(_elapsed), _walked])
	elif room == "airlock" and _survey_time >= 0.0 and not _finished:
		_finished = true
		print("STATION back at the airlock in %s after %.0f m; %d frames over 25 ms, worst %.1f ms"
			% [_clock(_elapsed), _walked, _slow_frames, _worst_frame * 1000.0])


func _process(delta: float) -> void:
	# The first frames after a start or a jump are loading, not walking.
	_frame_age += delta
	if _frame_age > 1.0 and delta > SLOW_FRAME:
		_slow_frames += 1
		_worst_frame = maxf(_worst_frame, delta)
		print("STATION slow frame %.1f ms at %s in %s" % [delta * 1000.0, _clock(_elapsed), _where()])
	var lines := PackedStringArray(["%s   %s   %.0f m" % [_where(), _clock(_elapsed), _walked]])
	if _survey_time >= 0.0:
		lines.append("Control room reached at %s" % _clock(_survey_time))
	if _finished:
		lines.append("Loop finished. R starts again.")
	elif _loop != 0:
		var route: Array = LOOPS[_loop]
		var next: String = route[mini(_step + 1, route.size() - 1)]
		lines.append("Route %d, %s. Next: %s" % [_loop, LOOP_NAMES[_loop], StationLayout.ROOMS[next][0]])
	lines.append("Station power %s   Growth light x%.2f" % ["on" if base.powered else "OFF", base.glow_scale])
	lines.append("Walking %.1f m/s dry, %.1f m/s submerged" % [StationDiver.DRY_SPEED * diver.pace, StationDiver.WATER_SPEED * diver.pace])
	lines.append("Slow frames %d, worst %.1f ms" % [_slow_frames, _worst_frame * 1000.0])
	lines.append("P station power  [ ] growth light  - = walking speed  T helmet lamp  N plan  F hatch  Esc free mouse\n1/2 route  0 free walk  R restart  J jump to next room  B block direct corridor\nM future places  L work lights  I hide text")
	_hud.text = "\n".join(lines)
	_prompt.visible = _near(hatch_outside()) or _near(hatch_inside())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"seat_interact"):
		use_hatch()
		return
	if event.is_action_pressed(&"chart_toggle"):
		_map.visible = not _map.visible
		_map.queue_redraw()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_0, KEY_1, KEY_2:
			_loop = key.physical_keycode - KEY_0
			restart()
		KEY_R:
			restart()
		KEY_J:
			_jump(-1 if key.shift_pressed else 1)
		KEY_P:
			base.set_powered(not base.powered)
		KEY_MINUS:
			diver.set_pace(diver.pace - 0.1)
		KEY_EQUAL:
			diver.set_pace(diver.pace + 0.1)
		KEY_BRACKETLEFT:
			base.set_glow(base.glow_scale - 0.25)
		KEY_BRACKETRIGHT:
			base.set_glow(base.glow_scale + 0.25)
		KEY_B:
			block_direct(not _barrier.visible)
		KEY_M:
			_markers.visible = not _markers.visible
		KEY_L:
			_work_lights.visible = not _work_lights.visible
		KEY_I:
			_hud.visible = not _hud.visible


## Debug jump round every room, for inspection. It ends any timed run.
func _jump(step: int) -> void:
	var keys: Array = StationLayout.ROOMS.keys()
	_inspect = posmod(_inspect + step, keys.size())
	var key: String = keys[_inspect]
	_loop = 0
	_finished = true
	_inside = true
	_frame_age = 0.0
	# Just inside the first doorway, facing the middle of the room.
	for link: Array in StationLayout.LINKS:
		if key in link:
			var other: String = link[1] if link[0] == key else link[0]
			var out := (base.centre_of(other) - base.centre_of(key)).normalized()
			var feet := base.centre_of(key) + out * (base.radius_of(key) - 1.5) + Vector3.UP * 0.05
			_put(feet, rad_to_deg(atan2(-out.x, out.z)))
			return


func _where() -> String:
	if not _inside:
		return "Outside the station"
	return "Corridor" if _room == "" else String(StationLayout.ROOMS[_room][0])


func _clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


# --- Fixture ---

func _build_water() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.004, 0.016, 0.022)
	environment.fog_enabled = true
	environment.fog_light_color = environment.background_color
	environment.fog_density = 0.008
	world.environment = environment
	add_child(world)


func _build_seabed() -> void:
	var slab := BlockoutMesh.new()
	slab.box(Vector3(-10, -0.5, -10), Vector3(460, 1.0, 340), Color(0.10, 0.11, 0.10, 0.7))
	slab.commit(self, "Seabed")


func _build_barrier() -> StaticBody3D:
	var size := Vector3(WorldBase.HALF * 2.0, WorldBase.WALL_TOP - WorldBase.FLOOR, 0.4)
	var body := StaticBody3D.new()
	body.name = "DirectCorridorBarrier"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = BlockoutMesh.glow_material(Color(0.7, 0.2, 0.02), 0.6)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	body.position = (base.centre_of("airlock") + base.centre_of("hub")) * 0.5 + Vector3.UP * size.y * 0.5
	body.visible = false
	collider.disabled = true
	add_child(body)
	return body


func _build_markers() -> void:
	_markers.name = "FuturePlaces"
	_markers.visible = false
	add_child(_markers)
	for place: Array in PLACES:
		_markers.add_child(_label(place[1], base.centre_of(place[0]) + Vector3.UP * 2.9))


func _build_hatch_sign() -> void:
	add_child(_label("AIRLOCK", hatch_outside() + Vector3(0, 4.4, -1.0)))


func _label(value: String, at: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.pixel_size = 0.006
	label.font_size = 48
	label.outline_size = 12
	return label


func _build_work_lights() -> void:
	_work_lights.name = "WorkLights"
	_work_lights.visible = false
	add_child(_work_lights)
	for angle: Vector3 in [Vector3(-60, 30, 0), Vector3(-25, -140, 0), Vector3(20, 100, 0)]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = angle
		light.light_energy = 0.7
		_work_lights.add_child(light)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(14, 10)
	_hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(_hud)
	_prompt = Label.new()
	_prompt.text = "F  use the airlock hatch (placeholder)"
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y -= 70.0
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(_prompt)
	# Last, so the open plan covers the text.
	_map.walk = self
	_map.name = "Plan"
	layer.add_child(_map)
