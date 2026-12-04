class_name PrototypeDive
extends Node3D

@onready var vessel: PrototypeVessel = %Submarine
@onready var _environment: Environment = %WaterEnvironment.environment
@onready var _surface: MeshInstance3D = %Trench.get_node("Surface")
@onready var _exterior_fill: DirectionalLight3D = %ExteriorFill
@onready var survey_plate: Marker3D = $Wreck/SurveyPlate
@onready var return_marker: Marker3D = %Trench.get_node("ReturnMarker")

# Open water just under the surface, by view direction, and the dark it all fades into.
const WATER_UP := Color(0.045, 0.095, 0.132)
const WATER_LEVEL := Color(0.024, 0.054, 0.078)
const WATER_DOWN := Color(0.007, 0.017, 0.026)
const WATER_DEEP := Color(0.0025, 0.0055, 0.0085)
const SUNLIT_FILL := 0.92
var creaks := 0
var _last_depth := 0.0
var survey_time := 0.0
var return_time := 0.0
var survey_recorded := false
var outcome := ""
var _route: Label
var _vision_fade: ColorRect
var _ending: ColorRect
var _ending_text: Label
var _restart: Button
var _beacon_lens: StandardMaterial3D
@onready var creature: AbyssCreature = $Creature
var perception := AbyssPerception.new()


func _ready() -> void:
	process_physics_priority = 20
	var start: Marker3D = %Trench.get_node("DiveStart")
	vessel.global_transform = start.global_transform
	vessel.surface_y = _surface.global_position.y
	vessel.reset_physics_interpolation()
	perception.bind(vessel, creature)
	creature.probed.connect(vessel.creature_bump)
	if OS.is_debug_build() and _scenario() == "encounter":
		vessel.global_position = Vector3(-85, -485, 80)
		creature.global_position = Vector3(-85, -485, 56)
		creature.patrol_center = Vector3(-100, -485, 56)
		vessel.reset_physics_interpolation()
		creature.reset_physics_interpolation()
	if OS.is_debug_build():
		_setup_failure_fixture(_scenario())
	_setup_route_display()
	_last_depth = vessel.get_depth()
	_update_water()


func _process(_delta: float) -> void:
	_update_water()
	var with_scope := vessel.scope_visible()
	_route.offset_right = -392 if with_scope else -16
	_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if with_scope else HORIZONTAL_ALIGNMENT_CENTER
	_beacon_lens.emission_energy_multiplier = 0.25 + 0.85 * pow(sin(vessel.sonar.clock * 1.7), 4)


func _physics_process(delta: float) -> void:
	if not outcome.is_empty():
		return
	perception.step()
	_step_creak()
	if not vessel.online:
		_route.text = ""
		var tuning := vessel.tuning
		var duration := tuning.oxygen_seconds
		var fade_start := clampf(tuning.blackout_clear_seconds, 0, duration * 0.5)
		var fade_end := clampf(duration - tuning.blackout_full_dark_seconds, duration * 0.75, duration)
		_vision_fade.color.a = smoothstep(fade_start, fade_end, duration - vessel.oxygen)
		if vessel.oxygen <= 0:
			finish("Dive ended")
		return
	var eligible := _can_survey()
	if not survey_recorded:
		survey_time = survey_time + delta if eligible and vessel.cabin.survey_held else 0.0
		if survey_time >= 2.999:
			survey_recorded = true
	if survey_recorded:
		var inside := vessel.global_position.distance_to(return_marker.global_position) <= 15
		return_time = return_time + delta if inside and vessel.actual_velocity.length() <= 0.4 else 0.0
		if return_time >= 1.999:
			finish("Survey recovered")
			return
	_route.text = _route_prompt(eligible)


func _can_survey() -> bool:
	if not vessel.cabin.seated or vessel.actual_velocity.length() > 0.8 or survey_recorded:
		return false
	var camera := vessel.pilot_camera
	var outward := survey_plate.global_basis.z
	var plate := survey_plate.global_position + outward * 0.08
	var offset := plate - camera.global_position
	if offset.length() > 12 or outward.dot(offset) >= 0:
		return false
	if -camera.global_basis.z.dot(offset.normalized()) < cos(deg_to_rad(20)):
		return false
	return vessel.sonar.ray(camera.global_position, plate, 1).is_empty()


func _route_prompt(eligible: bool) -> String:
	if eligible:
		return "K-07 survey plate   ·   Hold E to record   %.1f / 3.0 s" % survey_time
	if survey_recorded:
		if return_time > 0:
			return "Return marker   ·   Hold position   %.1f / 2.0 s" % return_time
		return "Survey recorded   ·   " + _navigation("Return marker", return_marker.global_position)
	if vessel.get_depth() < 450:
		return "Descend to shelf approach   ·   475 m"
	if vessel.get_depth() < 475:
		return "Shelf approaching   ·   Space to coast into a hover"
	return _navigation("K-07 plate", survey_plate.global_position) + "   ·   Stop and hold E in view"


func _navigation(label: String, target: Vector3) -> String:
	var local := vessel.to_local(target)
	var angle := rad_to_deg(atan2(local.x, -local.z))
	var turn := "ahead" if absf(angle) < 8 else "%s %.0f°" % ["right" if angle > 0 else "left", absf(angle)]
	return "%s   %.0f m depth   %.0f m %s" % [label, vessel.surface_y - target.y, Vector2(local.x, local.z).length(), turn]


func _setup_route_display() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_route = Label.new()
	layer.add_child(_route)
	_route.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_route.offset_top = 16
	_route.offset_left = 16
	_route.offset_right = -16
	_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route.add_theme_color_override("font_shadow_color", Color.BLACK)
	_route.add_theme_constant_override("shadow_offset_y", 2)
	_route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vision_fade = ColorRect.new()
	layer.add_child(_vision_fade)
	_vision_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vision_fade.color = Color(0, 0, 0, 0)
	_vision_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending = ColorRect.new()
	layer.add_child(_ending)
	_ending.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending.color = Color(0.009, 0.019, 0.022, 0.97)
	var center := CenterContainer.new()
	_ending.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	_ending_text = Label.new()
	_ending_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_text.add_theme_font_size_override("font_size", 40)
	column.add_child(_ending_text)
	_restart = Button.new()
	_restart.text = "Restart dive"
	_restart.pressed.connect(_restart_dive)
	column.add_child(_restart)
	_ending.hide()
	var beacon := MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 0.45
	globe.height = 0.9
	_beacon_lens = StandardMaterial3D.new()
	_beacon_lens.albedo_color = Color(0.15, 0.42, 0.36)
	_beacon_lens.emission_enabled = true
	_beacon_lens.emission = Color(0.20, 0.65, 0.49)
	globe.material = _beacon_lens
	beacon.mesh = globe
	return_marker.add_child(beacon)


func finish(result: String) -> void:
	outcome = result
	vessel.all_stop()
	vessel.cabin.release_capture()
	vessel.cabin.set_process_input(false)
	vessel.set_physics_process(false)
	vessel.audio.silence()
	vessel.get_node("Hud").hide()
	_route.hide()
	_ending_text.text = result
	_ending.show()
	_ending.modulate.a = 0
	create_tween().tween_property(_ending, "modulate:a", 1.0, 0.65)
	_restart.grab_focus()


func _input(event: InputEvent) -> void:
	if not outcome.is_empty() and event.is_action_pressed(&"dive_restart"):
		_restart_dive()


func _restart_dive() -> void:
	_restart.disabled = true
	get_tree().reload_current_scene()


func _scenario() -> String:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--scenario")
	return args[index + 1] if index >= 0 and index + 1 < args.size() else ""


func _setup_failure_fixture(scenario: String) -> void:
	if scenario != "blackout_shelf" and scenario != "blackout_drop":
		return
	vessel.all_stop()
	vessel.global_position = Vector3(-60, -490.61, 90) if scenario == "blackout_shelf" else Vector3(-60, -505, -128)
	vessel.velocity = Vector3.FORWARD * 2.0
	vessel.battery.charge = 0.2
	vessel.headlight.show()
	vessel.sonar.powered = true
	vessel.reset_physics_interpolation()


func _update_water() -> void:
	var tuning := vessel.tuning
	var depth := vessel.get_depth()
	var sunlight := apply_water(_environment, _surface.material_override, depth, tuning)
	_environment.ambient_light_energy = 0.24 if vessel.online else 0.075
	# Exterior materials ignore ambient light, so this fill is all the natural light they get.
	var shelf := tuning.shelf_light_energy * smoothstep(tuning.shelf_light_start_depth, tuning.shelf_light_full_depth, depth)
	_exterior_fill.light_energy = sunlight + shelf


## Colours the water and the surface for a depth, shared with the expedition blockout.
## Returns the exterior fill energy that daylight alone gives there.
static func apply_water(environment: Environment, surface_material: ShaderMaterial, depth: float, tuning: PrototypeTuning) -> float:
	var daylight := pow(1.0 - clampf((depth - 8.0) / (tuning.water_dark_depth - 8.0), 0.0, 1.0), 1.5)
	var up := WATER_DEEP.lerp(WATER_UP, daylight)
	var level := WATER_DEEP.lerp(WATER_LEVEL, daylight)
	var down := WATER_DEEP.lerp(WATER_DOWN, daylight)
	var sky_material := environment.sky.sky_material as ShaderMaterial
	sky_material.set_shader_parameter(&"up_color", up)
	sky_material.set_shader_parameter(&"level_color", level)
	sky_material.set_shader_parameter(&"down_color", down)
	# Distant terrain is only ever seen below the horizon, so it fogs to the downward colour.
	environment.fog_light_color = down
	surface_material.set_shader_parameter(&"fade_depth", tuning.surface_fade_depth)
	surface_material.set_shader_parameter(&"up_color", up)
	surface_material.set_shader_parameter(&"level_color", level)
	return SUNLIT_FILL * (1.0 - smoothstep(8.0, tuning.surface_fade_depth, depth))


## One unprompted hull creak in the long empty stretch, on the way down.
func _step_creak() -> void:
	var depth := vessel.get_depth()
	var mark := vessel.tuning.hull_creak_depth
	if creaks == 0 and _last_depth < mark and depth >= mark and depth - _last_depth < 1.0:
		creaks += 1
		vessel.audio.creak()
	_last_depth = depth
