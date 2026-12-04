class_name ExpeditionBlockout
extends Node3D
## Composes the expedition blockout: starts, lighting by place, charts, and the
## placeholder interactions between the sub, the suit, the airlock and the station.

const STARTS: Array[String] = ["surface", "shelf", "cliff", "wreck", "passage", "forest", "base"]
const SUB_HALF_HEIGHT := 1.39
const CHART_REACH := 10.0
const CYCLE_SECONDS := 2.0
## The kelp forest's own water: a dim glow that turns far plants into silhouettes.
const KELP_UP := Color(0.10, 0.33, 0.35)
const KELP_LEVEL := Color(0.028, 0.14, 0.15)
const KELP_DOWN := Color(0.006, 0.034, 0.036)
const OPEN_FOG := 0.012
const KELP_FOG := 0.038

## Where a run begins. `-- --start <name>` overrides it; debug builds also take F1-F7.
@export_enum("surface", "shelf", "cliff", "wreck", "passage", "forest", "base") var start_at := "surface"

@onready var vessel: PrototypeVessel = %Submarine
@onready var diver: DiverHarness = %Diver
@onready var station: ResearchStation = %Station
@onready var _environment: Environment = %WaterEnvironment.environment
@onready var _surface: MeshInstance3D = %Surface
@onready var _fill: DirectionalLight3D = %ExteriorFill

var has_old_chart := false
var has_ruins_chart := false
var suited := false
var chart: ChartView
var _prompt: Label
var _note: Label
var _note_left := 0.0
var _cycle_left := 0.0
var _cycle_to := ResearchStation.Door.CLOSED
var _growth: Array[ShaderMaterial] = []
var _kelp: KelpForest
var streamer: AreaStreamer


func _ready() -> void:
	process_physics_priority = 20
	_setup_display()
	vessel.surface_y = 0.0
	vessel.show_heading = true
	# Power budgets for the longer legs are a later pass, so the blockout cannot run flat.
	vessel.battery.capacity = 100000.0
	vessel.battery.charge = vessel.battery.capacity
	diver.mouse_degrees_per_pixel = vessel.tuning.mouse_degrees_per_pixel
	_surface.global_position = Vector3(ExpeditionLayout.ARRIVAL.x, 0, ExpeditionLayout.ARRIVAL.y)
	var args := OS.get_cmdline_user_args()
	var index := args.find("--start")
	if index >= 0 and index + 1 < args.size():
		start_at = args[index + 1]
	if not OS.is_debug_build():
		start_at = "surface"
	_kelp = ($UpperShelf as UpperShelf).kelp
	_growth = _kelp.materials.duplicate()
	_growth.append(($Forest as DeepForest).frond_material)
	for material: ShaderMaterial in _growth:
		material.set_shader_parameter(&"clip_to_sub", true)
	streamer = AreaStreamer.new(self)
	jump_to(start_at)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and streamer != null:
		streamer.release()


## Puts the sub at a named start. Used on launch and by the debug keys.
func jump_to(name_of_start: String) -> void:
	if not name_of_start in STARTS:
		push_warning("Unknown start '%s'; using surface. Choose from %s." % [name_of_start, STARTS])
		name_of_start = "surface"
	if suited:
		_board()
	var arrival := ExpeditionLayout.ARRIVAL
	var position_at := Vector3(arrival.x, -8, arrival.y)
	var heading := 0.0
	match name_of_start:
		"shelf":
			position_at.y = UpperShelf.floor_y(arrival.x, arrival.y) + 5.0
		"cliff":
			position_at = Vector3(ExpeditionLayout.ANVIL.x, -285, ExpeditionLayout.ANVIL.y + 16)
			heading = ExpeditionLayout.heading_to(ExpeditionLayout.ANVIL, Vector2(ExpeditionLayout.MOUTH_X, ExpeditionLayout.FAR_WALL_Z))
		"wreck":
			position_at = Vector3(ExpeditionLayout.MOUTH_X, -492, -510)
		"passage":
			position_at = Vector3(ExpeditionLayout.MOUTH_X, -496, -700)
		"forest":
			position_at = Vector3(-180, -1975, ExpeditionLayout.FOREST_SOUTH_Z - 20)
		"base":
			position_at = Vector3(ExpeditionLayout.CLEARING.x, ExpeditionLayout.FOREST_Y + 6, ExpeditionLayout.CLEARING.y)
	if name_of_start in ["passage", "forest", "base"]:
		has_old_chart = true
	vessel.all_stop()
	vessel.velocity = Vector3.ZERO
	vessel.global_transform = Transform3D(Basis(Vector3.UP, ExpeditionLayout.yaw_for_heading(heading)), position_at)
	vessel.reset_physics_interpolation()
	streamer.update(position_at.z)
	_fill.light_energy = _fill_target(position_at)
	_update_water()


func _process(_delta: float) -> void:
	_update_water()
	# Keep soft growth out of the cabin, following the sub as it is drawn.
	var to_sub := Projection(vessel.get_global_transform_interpolated().affine_inverse())
	for material: ShaderMaterial in _growth:
		material.set_shader_parameter(&"to_sub", to_sub)


func _physics_process(delta: float) -> void:
	streamer.update(_view_point().z)
	_fill.light_energy = move_toward(_fill.light_energy, _fill_target(_view_point()), delta * 0.2)
	if _cycle_left > 0.0:
		_cycle_left -= delta
		if _cycle_left <= 0.0:
			station.set_door(_cycle_to)
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note.text = ""
	_prompt.text = _prompt_for(available_action())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"chart_toggle"):
		cycle_chart()
	elif event.is_action_pressed(&"survey_interact"):
		interact()
	elif OS.is_debug_build() and event is InputEventKey and event.pressed:
		var key: int = event.physical_keycode - KEY_F1
		if key >= 0 and key < STARTS.size():
			jump_to(STARTS[key])


## What E would do right now, or "" for nothing.
func available_action() -> String:
	if suited:
		var feet := diver.global_position
		var side := station.airlock_side(feet)
		if side != "" and station.next_door(side) != station.door_state and _cycle_left <= 0.0:
			return "airlock"
		if feet.distance_to(ResearchStation.chart_point()) < 2.4 and not has_ruins_chart:
			return "ruins_chart"
		if feet.distance_to(ResearchStation.log_point()) < 2.0:
			return "log"
		if feet.distance_to(ResearchStation.generator_point()) < 2.6:
			return "generator"
		var to_sub := vessel.global_position - feet
		if Vector2(to_sub.x, to_sub.z).length() < 6.0:
			return "board"
		return ""
	if not has_old_chart and vessel.global_position.distance_to(old_chart_point()) < CHART_REACH and vessel.actual_velocity.length() < 0.8:
		return "old_chart"
	if can_park():
		return "suit_up"
	return ""


func interact() -> void:
	match available_action():
		"old_chart":
			has_old_chart = true
			_say("Old survey sheet recovered. Press N to read it.")
		"suit_up":
			_suit_up()
		"board":
			_board()
		"airlock":
			_cycle_to = station.next_door(station.airlock_side(diver.global_position))
			_cycle_left = CYCLE_SECONDS
			station.set_door(ResearchStation.Door.CLOSED)
			_say("Airlock cycling…")
		"ruins_chart":
			has_ruins_chart = true
			station.get_node("RuinsChartSheet").hide()
			_say("Ruins chart taken. Press N to read it.")
		"log":
			_say("Expedition log. Placeholder: entries come later.")
		"generator":
			_say("Main generator, off. Placeholder: starting it comes later.")


static func old_chart_point() -> Vector3:
	return ExpeditionLayout.WRECK_ORIGIN + ExpeditionLayout.OLD_CHART_LOCAL


## Slow, low and inside the clearing: close enough to step out and walk.
func can_park() -> bool:
	var at := vessel.global_position
	return vessel.online and vessel.actual_velocity.length() < 0.5 \
		and Vector2(at.x, at.z).distance_to(ExpeditionLayout.CLEARING) < ExpeditionLayout.CLEARING_RADIUS \
		and at.y - ExpeditionLayout.FOREST_Y < 9.0


## Opens on the newest chart, then steps through the others and puts them away.
func cycle_chart() -> void:
	var pages: Array[ChartView.Page] = []
	if has_ruins_chart:
		pages.append(ChartView.Page.RUINS)
	if has_old_chart:
		pages.append(ChartView.Page.OLD_EXPEDITION)
	pages.append(ChartView.Page.SHELF)
	var next := pages.find(chart.page) + 1 if chart.visible else 0
	if next < pages.size():
		chart.show_page(pages[next])
	else:
		chart.hide()


func _suit_up() -> void:
	var side := vessel.global_basis.x
	side.y = 0
	side = side.normalized()
	var feet := Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = DiverHarness.RADIUS
	shape.height = DiverHarness.TALL
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 2
	for offset: Vector3 in [side * 3.0, -side * 3.0, vessel.global_basis.z * 4.5]:
		var spot := vessel.global_position + offset
		spot.y = DeepForest.floor_y(spot.x, spot.z) + 0.05
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3(0, DiverHarness.TALL * 0.5 + 0.05, 0))
		if space.intersect_shape(query, 1).is_empty():
			feet = spot
			break
	if feet == Vector3.ZERO:
		_say("No room to step out here. Move the sub a little.")
		return
	suited = true
	vessel.all_stop()
	vessel.velocity = Vector3.ZERO
	vessel.cabin.release_capture()
	vessel.cabin.set_process_input(false)
	vessel.set_physics_process(false)
	vessel.audio.set_muted(true)
	vessel.get_node("Hud").hide()
	chart.hide()
	diver.place(feet, ExpeditionLayout.heading_to(Vector2(feet.x, feet.z), Vector2(ExpeditionLayout.AIRLOCK.x, ExpeditionLayout.AIRLOCK.z)))
	_say("Suited. The airlock lamp is the only light left on.")


func _board() -> void:
	suited = false
	diver.set_active(false)
	vessel.pilot_camera.make_current()
	vessel.set_physics_process(true)
	vessel.cabin.set_process_input(true)
	vessel.cabin.capture_controls()
	vessel.audio.set_muted(false)
	vessel.get_node("Hud").show()
	station.set_door(ResearchStation.Door.CLOSED)
	_cycle_left = 0.0


func _prompt_for(action: String) -> String:
	match action:
		"old_chart":
			return "Document case in the break   ·   E to recover the old chart"
		"suit_up":
			return "Parked in the clearing   ·   E to suit up and step out"
		"board":
			return "E to return to the sub"
		"airlock":
			return "E to cycle the airlock"
		"ruins_chart":
			return "E to take the chart"
		"log":
			return "E to look at the log"
		"generator":
			return "E to look at the generator"
	return ""


func _say(text: String) -> void:
	_note.text = text
	_note_left = 5.0


func _view_point() -> Vector3:
	return diver.camera_position() if suited else vessel.global_position


## The dim natural fill on each floor. It is off over open water, so only the
## headlight finds the cliff and the cavern during the crossing.
func _fill_target(at: Vector3) -> float:
	var depth := -at.y
	if ResearchStation.is_inside(at):
		return 0.0
	var tuning := vessel.tuning
	if depth < 200.0:
		return PrototypeDive.SUNLIT_FILL * (1.0 - smoothstep(8.0, tuning.surface_fade_depth, depth))
	if at.z > -20.0:
		return 0.22 * smoothstep(265.0, 300.0, depth) * (1.0 - smoothstep(345.0, 380.0, depth))
	if at.z > ExpeditionLayout.FAR_WALL_Z:
		return 0.0
	if at.z > -724.0 and depth < 560.0:
		return 0.28
	if at.z > ExpeditionLayout.FOREST_SOUTH_Z:
		return 0.08
	return 0.14


func _update_water() -> void:
	var depth := -_view_point().y
	PrototypeDive.apply_water(_environment, _surface.material_override, depth, vessel.tuning)
	_environment.ambient_light_energy = 0.24
	var forest := KelpForest.presence(_view_point())
	_kelp.set_presence(forest)
	_environment.fog_density = lerpf(OPEN_FOG, KELP_FOG, forest)
	if forest > 0.0:
		var sky := _environment.sky.sky_material as ShaderMaterial
		for pair: Array in [[&"up_color", KELP_UP], [&"level_color", KELP_LEVEL], [&"down_color", KELP_DOWN]]:
			sky.set_shader_parameter(pair[0], (sky.get_shader_parameter(pair[0]) as Color).lerp(pair[1], forest))
		_environment.fog_light_color = _environment.fog_light_color.lerp(KELP_LEVEL, forest)
	_surface.visible = depth < 260.0


func _setup_display() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var title := Label.new()
	title.text = "EXPEDITION BLOCKOUT   ·   N chart   ·   E interact"
	title.add_theme_font_size_override("font_size", 13)
	title.modulate = Color(0.75, 0.8, 0.7, 0.75)
	layer.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	title.position = Vector2(14, 10)
	_prompt = _banner(layer, 36)
	_note = _banner(layer, 62)
	chart = ChartView.new()
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(chart)
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chart.offset_bottom = -104
	chart.offset_top = 8
	chart.hide()


func _banner(layer: CanvasLayer, top: float) -> Label:
	var label := Label.new()
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_left = 16
	label.offset_right = -392
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
