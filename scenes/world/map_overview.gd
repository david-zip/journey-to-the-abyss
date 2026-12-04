extends Node3D
## A development view of the whole open world: evenly lit, no fog, free camera.
## Run with F6. It builds from the same data and code as the game.

## Number key, name, point looked at (east, height, north), distance, heading, degrees down.
const VIEWS: Array = [
	["Whole map", Vector3(-150, -100, 800), 5900.0, 0.0, 84.0],
	["Coral reef start", Vector3(0, -16, 40), 120.0, 0.0, 28.0],
	["Kelp forest", Vector3(-330, -26, 660), 230.0, 20.0, 30.0],
	["Giant kelp", Vector3(-2050, -20, 300), 330.0, 300.0, 22.0],
	["Mushroom grove", Vector3(-1230, -40, -900), 200.0, 15.0, 20.0],
	["Stone needles", Vector3(1420, -15, -1040), 190.0, 340.0, 20.0],
	["Blue Hole", Vector3(1320, -70, 130), 280.0, 30.0, 38.0],
	["Chasm edge", Vector3(-150, -200, 1800), 700.0, 300.0, 25.0],
	["Wreck and cave mouth", Vector3(-185, -215, 2370), 250.0, 15.0, 17.0],
	["Cavern (roof off)", Vector3(-110, -330, 3000), 1750.0, 0.0, 58.0],
	["Research base (roofs off)", Vector3(-205, -625, 3590), 400.0, 0.0, 64.0],
]
## This view and any closer look from it show only the cave, with its ceilings removed.
const CAVE_VIEW := 9
## Reached with B: the base from above with its roofs lifted.
const BASE_VIEW := 10
## Closer than this, the full growth is built around the point looked at.
const DETAIL_DISTANCE := 450.0
const COARSE_STEP := 5

var data := WorldData.new()
var _focus := Vector3.ZERO
var _distance := 1000.0
var _heading := 0.0
var _down := 20.0
var _camera: Camera3D
var _title: Label
var _far_names: Node3D
var _near_names: Node3D
var _show_names := true
var _base: Dictionary = {}
var _detail := WorldTerrain.new()
var _features: WorldFeatures
var _outposts: WorldOutposts
var _cave: WorldCave
var _cave_names: Node3D
var _room_names: Node3D
var _base_view := false
var _cave_only := false


func _ready() -> void:
	_build_light()
	var features := WorldFeatures.new()
	add_child(features)
	features.setup(data)
	_show_at_any_distance(features)
	_features = features
	_outposts = WorldOutposts.new()
	add_child(_outposts)
	_outposts.setup(data)
	_show_at_any_distance(_outposts)
	_cave = WorldCave.new()
	add_child(_cave)
	_cave.setup()
	_show_at_any_distance(_cave)
	_cave.growth.material.set_shader_parameter(&"clip_to_sub", false)
	var props := WorldProps.new(data)
	props.clearings = features.clearings()
	props.soft.set_shader_parameter(&"clip_to_sub", false)
	_detail.setup(data)
	_detail.props = props
	_detail.near_range = 150.0
	_detail.far_range = 150.0
	add_child(_detail)
	_build_base(props)
	_build_labels()
	_camera = Camera3D.new()
	_camera.far = 30000.0
	_camera.fov = 55.0
	add_child(_camera)
	_camera.make_current()
	_build_help()
	show_view(0)


func show_view(index: int) -> void:
	var view: Array = VIEWS[index]
	_title.text = view[0]
	var at: Vector3 = view[1]
	_focus = Vector3(at.x, at.y, -at.z)
	_distance = view[2]
	_heading = view[3]
	_down = view[4]
	_cave_only = index >= CAVE_VIEW
	_base_view = index == BASE_VIEW
	_cave.base.roofs.visible = not _base_view
	_cave.rock.set_shader_parameter(&"roof_off", _cave_only)
	_features.visible = not _cave_only
	_outposts.visible = not _cave_only
	# The rock face round the mouth would hide the passage behind it.
	for child in _cave.get_children():
		if String(child.name).begins_with("Portal"):
			(child as Node3D).visible = not _cave_only
	# With the ceilings gone, what hangs from them would float.
	_cave.growth.show_hanging(not _cave_only)
	_place_camera()
	if _distance <= DETAIL_DISTANCE and not _cave_only:
		_detail.build_all(_focus)
	_hide_covered()


## The whole world at low detail, with only the tall growth.
func _build_base(props: WorldProps) -> void:
	var side := data.cell * data.tile_cells
	var builder := WorldTerrain.new()
	builder.setup(data)
	var material := ShaderMaterial.new()
	material.shader = WorldTerrain.SURFACE
	for tn in range(data.tiles.y):
		for tx in range(data.tiles.x):
			var key := Vector2i(tx, tn)
			var tile := Node3D.new()
			var ground := MeshInstance3D.new()
			ground.mesh = builder._mesh(key, COARSE_STEP)
			ground.material_override = material
			ground.position = Vector3(data.west + tx * side, 0, -(data.south + tn * side))
			tile.add_child(ground)
			var growth := props.build(key, false)
			_show_at_any_distance(growth)
			tile.add_child(growth)
			add_child(tile)
			_base[key] = tile
	builder.free()


## The game drops things with distance. Here they stay.
func _show_at_any_distance(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).visibility_range_end = 0.0
		_show_at_any_distance(child)


## Full-detail tiles replace the coarse ones under them.
func _hide_covered() -> void:
	var close := _distance <= DETAIL_DISTANCE and not _cave_only
	_detail.visible = close
	for key: Vector2i in _base:
		(_base[key] as Node3D).visible = not (_cave_only or close and _detail.built.has(key))


func _process(delta: float) -> void:
	if _distance <= DETAIL_DISTANCE and not _cave_only:
		_detail.update(_focus)
	_hide_covered()
	var move := Vector3(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if move == Vector3.ZERO:
		return
	var speed := maxf(_distance * 0.7, 12.0) * (3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var flat := Basis(Vector3.UP, -deg_to_rad(_heading))
	_focus += (flat * Vector3(move.x, 0, move.z) + Vector3.UP * move.y) * speed * delta
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_0
		if number >= 0 and number <= CAVE_VIEW:
			show_view(number)
		elif event.physical_keycode == KEY_B:
			show_view(BASE_VIEW)
		elif event.physical_keycode == KEY_L:
			_show_names = not _show_names
			_place_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(_distance * 0.85, 8.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(_distance / 0.85, 12000.0)
		_place_camera()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_heading = fposmod(_heading + event.relative.x * 0.25, 360.0)
			_down = clampf(_down + event.relative.y * 0.25, -85.0, 89.0)
			_place_camera()
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			var step := _distance * 0.0012
			_focus += (-_camera.global_basis.x * event.relative.x + _camera.global_basis.y * event.relative.y) * step
			_place_camera()


func _place_camera() -> void:
	var basis := Basis(Vector3.UP, -deg_to_rad(_heading)) * Basis(Vector3.RIGHT, deg_to_rad(-_down))
	_camera.global_transform = Transform3D(basis, _focus + basis.z * _distance)
	_camera.near = clampf(_distance * 0.005, 0.1, 8.0)
	_far_names.visible = _show_names and not _cave_only and _distance > 1500.0
	_near_names.visible = _show_names and not _cave_only and _distance > 250.0 and _distance <= 1500.0
	_cave_names.visible = _show_names and _cave_only and not _base_view
	_room_names.visible = _show_names and _base_view


## Lights from several sides, because the game's materials take no ambient light.
func _build_light() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.10, 0.16)
	world.environment = environment
	add_child(world)
	for setting: Array in [[Vector3(-55, 40, 0), 1.5], [Vector3(-20, -130, 0), 0.7], [Vector3(35, 160, 0), 0.35], [Vector3(22, 8, 0), 0.5]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = setting[0]
		light.light_energy = setting[1]
		add_child(light)


func _build_labels() -> void:
	_far_names = Node3D.new()
	add_child(_far_names)
	_near_names = Node3D.new()
	add_child(_near_names)
	for area: Array in [
		["Coral reef\n(start)", 0, 0], ["Kelp forest", -330, 750], ["Giant kelp", -2150, 300], ["Mushroom grove", -1230, -900],
		["Stone needles", 1420, -1040], ["Blue Hole", 1320, 130], ["Sand flats", 150, -720], ["The chasm", 700, 2000],
		["Great wreck and cave", -215, 2330], ["Cavern (press 9)", -170, 2900],
	]:
		_label(_far_names, area[0], Vector3(area[1], 60, -area[2]))
	for entry: Array in data.outposts:
		_label(_near_names, entry[0], Vector3(entry[1], data.floor_y(entry[1], -entry[2]) + 20.0, -entry[2]))
	for entry: Array in data.landmarks:
		_label(_near_names, entry[0], Vector3(entry[1], data.floor_y(entry[1], -entry[2]) + 45.0, -entry[2]))
	_label(_near_names, "Great wreck", Vector3(-215, -200, -2292))
	_label(_near_names, "Cave mouth", Vector3(-170, -160, -2440))
	_cave_names = Node3D.new()
	add_child(_cave_names)
	for chamber: Array in _cave.meta.chambers:
		var title := String(chamber[0]).replace("_", " ").capitalize()
		_label(_cave_names, "%s
%d m" % [title, roundi(-chamber[2])], Vector3(chamber[1], chamber[2] + chamber[6], -chamber[3]))
	for entry: Array in [["Mouth and mini-sub", -170, -205, 2520], ["Shaft to the base", -640, -500, 3300]]:
		_label(_cave_names, entry[0], Vector3(entry[1], entry[2], -entry[3]))
	_room_names = Node3D.new()
	add_child(_room_names)
	for key: String in WorldBase.ROOMS:
		_label(_room_names, WorldBase.ROOMS[key][0], _cave.base.centre_of(key) + Vector3.UP * 5.0)


func _label(group: Node3D, value: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.no_depth_test = true
	label.pixel_size = 0.0009
	label.font_size = 28
	label.outline_size = 10
	group.add_child(label)


func _build_help() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(14, 10)
	layer.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	box.add_child(_title)
	var keys := PackedStringArray()
	for number in range(CAVE_VIEW + 1):
		keys.append("%d  %s" % [number, VIEWS[number][0]])
	keys.append("B  %s" % VIEWS[BASE_VIEW][0])
	var help := Label.new()
	help.text = "MAP OVERVIEW (not game lighting)\n\n%s\n\nLeft drag  turn\nRight drag  slide\nWheel  zoom\nWASD, Q, E  move  (Shift faster)\nL  names on/off" % "\n".join(keys)
	help.add_theme_color_override("font_shadow_color", Color.BLACK)
	box.add_child(help)
