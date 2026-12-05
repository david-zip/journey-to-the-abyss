class_name OpenWorld
extends Node3D
## The open world: the sub on the new seabed with placeholder growth, rocks,
## landmarks and wrecks, and the cavern across the chasm. The mini-sub cannot be
## driven yet. Layout comes from tools/world_map.py and tools/cave_bake.py.

## Debug start names and positions (east, north), on keys 1 to 8 in debug builds.
## Not the function keys: the editor takes F8 to stop the game.
const STARTS: Array = [
	["start", Vector2(0, 0)],
	["kelp", Vector2(-330, 640)],
	["thicket", Vector2(-2100, 300)],
	["mushroom", Vector2(-1230, -955)],
	["needles", Vector2(1420, -1105)],
	["bluehole", Vector2(1320, 130)],
	["chasm", Vector2(-150, 1560)],
	["overhang", Vector2(-160, 2350)],
]
## A little general light in the cavern, so its shapes can be made out.
const CAVE_FILL := 0.2
const SHALLOW_FOG := 0.007
const DEEP_FOG := 0.012
## Sunlit shallows: brighter water and warmer light, gone by SHALLOWS_END metres.
const SHALLOW_UP := Color(0.20, 0.62, 0.74)
const SHALLOW_LEVEL := Color(0.05, 0.31, 0.43)
const SHALLOW_DOWN := Color(0.02, 0.16, 0.24)
const SUN_COLOR := Color(1.0, 0.96, 0.88)
const DEEP_LIGHT_COLOR := Color(0.52, 0.71, 0.8)
const SHALLOWS_START := 15.0
const SHALLOWS_END := 110.0
const SHALLOW_BOOST := 1.1
const SHIP_FIX := Vector3(0, -11, 0)
const PLAYER_CHART := preload("res://scenes/world/data/trial_chart.png")

@export var start_at := "start"
@export_range(1.0, 500.0, 1.0, "or_greater") var trial_capacity := 400.0
@export_range(0.1, 1.0) var refit_load_scale := 0.8
@export_range(1.0, 2.0) var refit_trim_speed_scale := 1.25

@onready var vessel: PrototypeVessel = %Submarine
@onready var terrain: WorldTerrain = %Terrain
@onready var _environment: Environment = %WaterEnvironment.environment
@onready var _surface: MeshInstance3D = %Surface
@onready var _fill: DirectionalLight3D = %ExteriorFill

var data := WorldData.new()
var props: WorldProps
var features: WorldFeatures
var cave: WorldCave
var _cave_stop := -1
var _outpost_stop := -1
var _place: Label
var _chart: TextureRect
var _map: Control
var _marker: Polygon2D
var _picture: TextureRect


func _ready() -> void:
	process_physics_priority = 20
	vessel.surface_y = 0.0
	vessel.show_heading = true
	# Only this scene represents the installed trial refit.
	vessel.tuning = vessel.tuning.duplicate() as PrototypeTuning
	vessel.tuning.vertical_speeds *= refit_trim_speed_scale
	vessel.battery.propulsion_load_scale = refit_load_scale
	vessel.battery.capacity = trial_capacity
	vessel.battery.charge = vessel.battery.capacity
	terrain.setup(data)
	features = WorldFeatures.new()
	features.name = "Features"
	add_child(features)
	features.setup(data)
	var outposts := WorldOutposts.new()
	outposts.name = "Outposts"
	add_child(outposts)
	outposts.setup(data)
	_setup_ship_fix()
	cave = WorldCave.new()
	cave.name = "Cave"
	add_child(cave)
	cave.setup()
	props = WorldProps.new(data)
	props.clearings = features.clearings()
	for start: Array in STARTS:
		props.clearings.append(Vector3(start[1].x, -start[1].y, 18.0))
	terrain.props = props
	_setup_display()
	var args := OS.get_cmdline_user_args()
	var index := args.find("--start")
	if OS.is_debug_build() and index >= 0 and index + 1 < args.size():
		start_at = args[index + 1]
	jump_to(start_at)


## Puts the sub above the seabed at a named place, facing north.
func jump_to(name_of_start: String) -> void:
	for index in range(cave.meta.starts.size()):
		if cave.meta.starts[index][0] == name_of_start:
			jump_to_cave(index)
			return
	var at: Vector2 = STARTS[0][1]
	var known := false
	for start: Array in STARTS:
		if start[0] == name_of_start:
			at = start[1]
			known = true
	if not known:
		push_warning("Unknown start '%s'; using start." % name_of_start)
	var y := SHIP_FIX.y
	if at != STARTS[0][1]:
		y = minf(data.floor_y(at.x, -at.y) + 9.0, -6.0)
	vessel.all_stop()
	vessel.velocity = Vector3.ZERO
	vessel.global_transform = Transform3D(Basis.IDENTITY, Vector3(at.x, y, -at.y))
	vessel.reset_physics_interpolation()
	terrain.build_all(vessel.global_position)
	_fill.light_energy = _fill_target(-y)
	_update_water()


## Puts the sub south of one of the outposts, facing it.
func jump_to_outpost(index: int) -> void:
	var entry: Array = data.outposts[index]
	_outpost_stop = index
	var n: float = entry[2] - 32.0
	var at := Vector3(entry[1], data.floor_y(entry[1], -n) + 7.0, -n)
	vessel.all_stop()
	vessel.velocity = Vector3.ZERO
	vessel.global_transform = Transform3D(Basis.IDENTITY, at)
	vessel.reset_physics_interpolation()
	terrain.build_all(at)
	_fill.light_energy = _fill_target(-at.y)
	_update_water()


## Puts the sub at one of the places inside the cavern.
func jump_to_cave(index: int) -> void:
	var entry: Array = cave.meta.starts[index]
	_cave_stop = index
	var at := Vector3(entry[1], entry[2], -entry[3])
	vessel.all_stop()
	vessel.velocity = Vector3.ZERO
	vessel.global_transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(entry[4])), at)
	vessel.reset_physics_interpolation()
	terrain.build_all(at)
	_fill.light_energy = _fill_target(-at.y)
	_update_water()


func _process(_delta: float) -> void:
	_update_water()
	# Keep soft growth out of the cabin, following the sub as it is drawn.
	var to_sub := Projection(vessel.get_global_transform_interpolated().affine_inverse())
	props.soft.set_shader_parameter(&"to_sub", to_sub)
	cave.growth.material.set_shader_parameter(&"to_sub", to_sub)
	if _map.visible:
		_place_marker()


func _physics_process(delta: float) -> void:
	var at := vessel.global_position
	terrain.update(at)
	_fill.light_energy = move_toward(_fill.light_energy, _fill_target(-at.y), delta * 0.3)
	if not _map.visible:
		return
	if cave.contains(at, data):
		_place.text = "Cavern: %s" % cave.place_name(at)
	else:
		_place.text = "%s   ·   seabed %d m" % [data.biome_name(at.x, at.z), roundi(-data.floor_y(at.x, at.z))]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"chart_toggle"):
		_chart.visible = not _chart.visible
		_map.hide()
	elif OS.is_debug_build() and event is InputEventKey and event.pressed:
		var key: int = event.physical_keycode - KEY_1
		if event.physical_keycode == KEY_B:
			_map.visible = not _map.visible
			_chart.hide()
		elif event.physical_keycode == KEY_0:
			# 0 steps through the outposts.
			jump_to_outpost((_outpost_stop + 1) % data.outposts.size())
		elif key >= 0 and key < STARTS.size():
			jump_to(STARTS[key][0])
		elif key == STARTS.size():
			# 9 steps through the cavern, one chamber a press.
			jump_to_cave((_cave_stop + 1) % (cave.meta.starts.size() as int))


## Daylight fades with depth; a little glow remains along the lower shelf and none in the chasm.
func _fill_target(depth: float) -> float:
	if vessel != null and cave.contains(vessel.global_position, data):
		return CAVE_FILL
	var sunlight := PrototypeDive.SUNLIT_FILL * (1.0 - smoothstep(8.0, vessel.tuning.surface_fade_depth, depth))
	sunlight *= 1.0 + SHALLOW_BOOST * _brightness(depth)
	return maxf(sunlight, 0.22 * smoothstep(60.0, 140.0, depth) * (1.0 - smoothstep(250.0, 320.0, depth)))


## 1 in the sunlit shallows, 0 below them.
static func _brightness(depth: float) -> float:
	return 1.0 - smoothstep(SHALLOWS_START, SHALLOWS_END, depth)


func _update_water() -> void:
	var at := vessel.global_position
	var depth := -at.y
	PrototypeDive.apply_water(_environment, _surface.material_override, depth, vessel.tuning)
	_environment.ambient_light_energy = 0.24
	_environment.fog_density = lerpf(SHALLOW_FOG, DEEP_FOG, smoothstep(20.0, 120.0, depth))
	var bright := _brightness(depth)
	_fill.light_color = DEEP_LIGHT_COLOR.lerp(SUN_COLOR, bright)
	var sky := _environment.sky.sky_material as ShaderMaterial
	for pair: Array in [[&"up_color", SHALLOW_UP], [&"level_color", SHALLOW_LEVEL], [&"down_color", SHALLOW_DOWN]]:
		sky.set_shader_parameter(pair[0], (sky.get_shader_parameter(pair[0]) as Color).lerp(pair[1], bright))
	_environment.fog_light_color = _environment.fog_light_color.lerp(SHALLOW_LEVEL, bright)
	# The underside of the surface fades into the same water.
	var above := _surface.material_override as ShaderMaterial
	for pair: Array in [[&"up_color", SHALLOW_UP], [&"level_color", SHALLOW_LEVEL]]:
		above.set_shader_parameter(pair[0], (above.get_shader_parameter(pair[0]) as Color).lerp(pair[1], bright))
	_surface.global_position = Vector3(at.x, 0, at.z)
	_surface.visible = depth < 260.0 and not cave.contains(at, data)


func _setup_display() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var title := Label.new()
	title.text = "N  Survey chart"
	title.add_theme_font_size_override("font_size", 13)
	title.modulate = Color(0.85, 0.9, 0.8, 0.85)
	layer.add_child(title)
	title.position = Vector2(14, 10)
	_place = Label.new()
	_place.hide()
	_place.position = Vector2(14, 32)
	_place.add_theme_font_size_override("font_size", 18)
	_place.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(_place)

	_chart = TextureRect.new()
	_chart.texture = PLAYER_CHART
	_chart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_chart)
	_chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chart.offset_top = 32
	_chart.offset_bottom = -12
	_chart.hide()

	_map = Control.new()
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.hide()
	_map.visibility_changed.connect(func() -> void: _place.visible = _map.visible)
	_picture = TextureRect.new()
	_picture.texture = load(WorldData.FOLDER + "map.png")
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.offset_top = 56
	_picture.offset_bottom = -12
	_marker = Polygon2D.new()
	_marker.polygon = PackedVector2Array([Vector2(0, -13), Vector2(8, 9), Vector2(0, 4), Vector2(-8, 9)])
	_marker.color = Color(0.1, 1.0, 0.3)
	_map.add_child(_marker)


func _setup_ship_fix() -> void:
	# Visible reef reference for a simulated departure and return.
	var beacon := BlockoutMesh.new()
	var at := SHIP_FIX + Vector3(-9, 0, 0)
	beacon.column(at - Vector3.UP * 5.0, at, 0.12, 0.12, Color(0.75, 0.55, 0.15), 6)
	beacon.rock(at, Vector3(1.0, 0.6, 1.0), Color.WHITE, 42, 0.0)
	beacon.commit(self, "ResearchShipFix", false, 220.0,
		BlockoutMesh.glow_material(Color(0.95, 0.63, 0.2), 1.0))


## The "you are here" arrow, matched to however the map is scaled on screen.
func _place_marker() -> void:
	var picture := _picture.texture.get_size()
	var scale_by := minf(_picture.size.x / picture.x, _picture.size.y / picture.y)
	var corner := _picture.position + (_picture.size - picture * scale_by) * 0.5
	var at := vessel.global_position
	var pixel := Vector2(at.x - data.map_frame.x0, data.map_frame.n1 + at.z) * float(data.map_frame.scale)
	_marker.position = corner + pixel * scale_by
	_marker.rotation = -vessel.global_rotation.y
