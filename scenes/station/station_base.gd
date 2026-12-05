class_name StationBase
extends WorldBase
## The built station with trial windows cut into it and a power-off look, for the walk
## test only. WorldBase and the open world are untouched: this overrides how a wall is
## built, then adds outside growth and the light it throws through each window.

## Room, compass bearing of the wall to open, window width.
const ROOM_WINDOWS: Array = [
	["airlock", 140.0, 2.0], ["airlock", 220.0, 2.0],
	["hub", 157.0, 3.5], ["hub", 222.0, 3.5],
	["dining", 335.0, 4.5], ["dining", 0.0, 4.5], ["dining", 25.0, 4.5],
	["common", 153.0, 3.5], ["common", 178.0, 3.5], ["common", 203.0, 3.5],
	["quarters1", 225.0, 1.4], ["quarters2", 315.0, 1.4], ["director", 270.0, 1.4],
	["radio", 45.0, 3.0],
]
## Long corridors given a run of ports down one side: from, to, side.
const CORRIDOR_WINDOWS: Array = [["hub", "airlock", 1.0], ["hub", "garden", -1.0], ["medbay", "dead", 1.0]]
const PORT_SHARES: Array = [0.2, 0.5, 0.8]
const PORT_WIDTH := 1.6
## Heights above the deck. A standing diver's eyes are at 1.8 m.
const SILL := 1.0
const LINTEL := 2.7
## Calm growth away from the artifacts: blue, amber, violet.
const GLOWS: Array[Color] = [Color(0.25, 0.65, 1.0), Color(1.0, 0.62, 0.2), Color(0.65, 0.4, 1.0)]
const PLANT_GLOW := Color(0.30, 0.95, 0.65)


## A wall's outer lit panes, leaving out any that would cover an opening.
class OpeningMesh extends BlockoutMesh:
	var openings: Array = []

	func box(centre: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
		for opening: Dictionary in openings:
			var at: Vector3 = opening.at
			if Vector2(centre.x - at.x, centre.z - at.z).length() < float(opening.width) * 0.5 + 0.8:
				return
		super(centre, size, color, basis)


## Each window as {at: deck point on the wall, out: way outside, width, built}.
var openings: Array = []
var powered := true
## Trial multiplier on the light from growth and windows.
var glow_scale := 1.0

var _panes := BlockoutMesh.new()
var _station_lights: Array[OmniLight3D] = []
var _glow_lights: Array[OmniLight3D] = []
var _natural := Node3D.new()


func setup(floor_at: Vector3, cable_end: Vector3) -> void:
	_origin = floor_at
	_plan_openings()
	var lit := OpeningMesh.new()
	lit.openings = openings
	_lit = lit
	super(floor_at, cable_end)
	for child in get_children():
		if child is OmniLight3D:
			_station_lights.append(child as OmniLight3D)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.35, 0.75, 0.85, 0.07)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.1
	_panes.commit(self, "WindowGlass", true, 0.0, glass)
	_natural.name = "NaturalLight"
	add_child(_natural)
	_grow_outside()
	_light_plants()
	for light: Node in _natural.find_children("*", "Light3D", true, false):
		light.set_meta(&"energy", (light as Light3D).light_energy)


## Station lamps, lit panes and screens on or off. Growth keeps glowing either way.
func set_powered(value: bool) -> void:
	powered = value
	for light in _station_lights:
		# The green lights in the vault and breach come from the growth, not the wiring.
		if light.light_color.is_equal_approx(SIGN):
			light.light_energy = light.get_meta(&"energy", light.light_energy) if value else 0.45
		else:
			light.visible = value
	for mesh: Node in find_children("*", "MeshInstance3D", true, false) + find_children("*", "StaticBody3D", true, false):
		var label := String(mesh.name)
		if label.ends_with("Lit") or label.ends_with("Screens"):
			(mesh as Node3D).visible = value


## Brighter or dimmer growth and window light, for judging how dark is right.
func set_glow(value: float) -> void:
	glow_scale = clampf(value, 0.25, 3.0)
	for light: Node in _natural.find_children("*", "Light3D", true, false):
		(light as Light3D).light_energy = float(light.get_meta(&"energy")) * glow_scale


func _wall(from: Vector3, to: Vector3, color: Color) -> Basis:
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var cuts: Array = []
	for opening: Dictionary in openings:
		if opening.built:
			continue
		var at: Vector3 = opening.at
		var reach := (at - from).dot(along)
		if reach < 0.0 or reach > length or at.distance_to(from + along * reach) > 0.35:
			continue
		var width := minf(opening.width, length - 0.4)
		# A curved wall comes in short pieces: centre the window on its piece.
		var middle := length * 0.5 if length < 8.0 else clampf(reach, width * 0.5 + 0.2, length - width * 0.5 - 0.2)
		opening.built = true
		opening.at = from + along * middle
		opening.width = width
		cuts.append([middle, width])
	if cuts.is_empty():
		return super(from, to, color)
	cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var cursor := 0.0
	for cut: Array in cuts:
		var left: float = cut[0] - cut[1] * 0.5
		var right: float = cut[0] + cut[1] * 0.5
		super(from + along * cursor, from + along * left, color)
		var centre := from + along * float(cut[0])
		var width: float = cut[1]
		var top := WALL_TOP - FLOOR
		_build.box(centre + Vector3.UP * SILL * 0.5, Vector3(width, SILL, 0.4), color, turn)
		_build.box(centre + Vector3.UP * (LINTEL + top) * 0.5, Vector3(width, top - LINTEL, 0.4), color, turn)
		for edge: float in [SILL, LINTEL]:
			_build.box(centre + Vector3.UP * edge, Vector3(width + 0.1, 0.12, 0.55), ORANGE, turn)
		for end: float in [-0.5, 0.5]:
			_build.box(centre + along * width * end + Vector3.UP * (SILL + LINTEL) * 0.5, Vector3(0.12, LINTEL - SILL, 0.55), ORANGE, turn)
		_panes.box(centre + Vector3.UP * (SILL + LINTEL) * 0.5, Vector3(width, LINTEL - SILL, 0.05), Color.WHITE, turn)
		cursor = right
	super(from + along * cursor, to, color)
	return turn


func _plan_openings() -> void:
	openings.clear()
	for window: Array in ROOM_WINDOWS:
		var bearing := deg_to_rad(float(window[1]))
		var out := Vector3(sin(bearing), 0, -cos(bearing))
		_add_opening(centre_of(window[0]) + out * radius_of(window[0]), out, window[2])
	for run: Array in CORRIDOR_WINDOWS:
		var a := centre_of(run[0])
		var b := centre_of(run[1])
		var way := (b - a).normalized()
		var side := way.cross(Vector3.UP) * float(run[2])
		var start := a + way * radius_of(run[0])
		var end := b - way * radius_of(run[1])
		for share: float in PORT_SHARES:
			_add_opening(start.lerp(end, share) + side * HALF, side, PORT_WIDTH)


func _add_opening(at: Vector3, out: Vector3, width: float) -> void:
	openings.append({"at": at, "out": out, "width": width, "built": false})


## Glowing growth on the seabed beyond each window, and the light it throws inside.
func _grow_outside() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 31
	var stems: Array[BlockoutMesh] = [BlockoutMesh.new(), BlockoutMesh.new(), BlockoutMesh.new()]
	for index in range(openings.size()):
		var opening: Dictionary = openings[index]
		var at: Vector3 = opening.at
		var out: Vector3 = opening.out
		var across := out.cross(Vector3.UP)
		var hue := index % GLOWS.size()
		var bed := at + out * 4.5 + Vector3.DOWN * FLOOR
		for stalk in range(6):
			var foot := bed + across * random.randf_range(-1.8, 1.8) + out * random.randf_range(-0.8, 2.0)
			var tip := foot + Vector3(random.randf_range(-0.5, 0.5), random.randf_range(1.8, 4.2), random.randf_range(-0.5, 0.5))
			stems[hue].column(foot, tip, 0.09, 0.03, Color.WHITE, 4)
			stems[hue].rock(tip, Vector3.ONE * random.randf_range(0.15, 0.34), Color.WHITE, stalk, 0.3)
		# A shadowed beam, so the wall and window frame shape what gets in.
		var beam := SpotLight3D.new()
		var from := at + out * 2.6 + Vector3.UP * 3.1
		beam.transform = Transform3D(Basis.looking_at(at - out * 3.0 + Vector3.UP * 0.4 - from), from)
		beam.light_color = GLOWS[hue]
		beam.light_energy = 2.4
		beam.spot_range = 15.0
		beam.spot_angle = 38.0
		beam.shadow_enabled = true
		beam.light_cull_mask = 1
		beam.distance_fade_enabled = true
		beam.distance_fade_begin = 70.0
		beam.distance_fade_shadow = 45.0
		beam.distance_fade_length = 15.0
		_natural.add_child(beam)
		_glow(bed + Vector3.UP * 2.4, GLOWS[hue], 0.9, 4.5)
	for hue in range(GLOWS.size()):
		stems[hue].commit(_natural, "OutsideGrowth%d" % hue, false, 0.0, BlockoutMesh.glow_material(GLOWS[hue], 0.7))


## The plants already built indoors get a faint light of their own.
func _light_plants() -> void:
	for bay in _bays("garden", 0.66, 5.5):
		_glow(bay.origin + Vector3.UP * 3.0, PLANT_GLOW, 0.55, 8.0)
	_glow(centre_of("garden") + Vector3.UP * 6.0, PLANT_GLOW, 0.8, 16.0)
	var tanks := _bays("wetlab", 0.74, 2.8)
	for index in range(0, tanks.size(), 2):
		_glow(tanks[index].origin + Vector3.UP * 1.8, PLANT_GLOW, 0.5, 5.5)
	for bay in _bays("drylab", 0.68, 3.0):
		_glow(bay.origin + Vector3.UP * 1.4, PLANT_GLOW, 0.35, 4.0)
	for light in _station_lights:
		light.set_meta(&"energy", light.light_energy)


func _glow(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_cull_mask = 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 70.0
	light.distance_fade_length = 20.0
	_natural.add_child(light)
	_glow_lights.append(light)
