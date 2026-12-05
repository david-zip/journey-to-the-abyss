class_name StationBase
extends WorldBase
## The built station with trial windows, a glass observatory and a power-off look, for the
## walk test only. WorldBase and the open world are untouched: this overrides how walls,
## one roof and one room's furniture are built, then adds the grounds outside and the
## light they throw through each window.

## The room that is glass from the deck to the crown of its dome.
const OBSERVATORY := "common"
## The main office, and the bearings of its bank of windows over the excavation.
const OFFICE := "director"
const OFFICE_BEARINGS: Array[float] = [250.0, 270.0, 290.0]
## Compass bearings, per room, kept solid: the hatch, and screens or counters on the wall.
const SOLID: Dictionary = {"airlock": [[155.0, 205.0]]}
## Metres of corridor per port. Ports alternate sides.
const PORT_SPACING := 10.0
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
	## [centre, radius] of a room whose wall carries no lit panes at all.
	var glazed: Array = []

	func box(centre: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
		var middle: Vector3 = glazed[0]
		if absf(Vector2(centre.x - middle.x, centre.z - middle.z).length() - float(glazed[1])) < 1.0:
			return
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
var grounds := StationGrounds.new()

var _panes := BlockoutMesh.new()
var _station_lights: Array[OmniLight3D] = []
var _glow_lights: Array[OmniLight3D] = []
var _natural := Node3D.new()


func setup(floor_at: Vector3, cable_end: Vector3) -> void:
	_origin = floor_at
	_plan_openings()
	var lit := OpeningMesh.new()
	lit.openings = openings
	lit.glazed = [centre_of(OBSERVATORY), radius_of(OBSERVATORY)]
	_lit = lit
	super(floor_at, cable_end)
	openings = openings.filter(func(opening: Dictionary) -> bool: return opening.built)
	for child in get_children():
		if child is OmniLight3D:
			_station_lights.append(child as OmniLight3D)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.35, 0.75, 0.85, 0.07)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 1.0
	glass.metallic_specular = 0.0
	_panes.commit(self, "WindowGlass", true, 0.0, glass)
	_natural.name = "NaturalLight"
	add_child(_natural)
	grounds.name = "Grounds"
	_natural.add_child(grounds)
	grounds.setup(_origin, _from_station)
	_grow_outside()
	_light_observatory()
	grounds.finish()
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
	var glazed := centre_of(OBSERVATORY)
	var radius := radius_of(OBSERVATORY)
	if absf(from.distance_to(glazed) - radius) < 0.05 and absf(to.distance_to(glazed) - radius) < 0.05:
		return _glass_wall(from, to)
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var cuts: Array = []
	for opening: Dictionary in openings:
		if opening.built or length < 8.0 and not cuts.is_empty():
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


## Several windows round every room and down every corridor, wherever the wall has open
## seabed beyond it.
func _plan_openings() -> void:
	openings.clear()
	for key: String in ROOMS:
		var radius := radius_of(key)
		if key == OBSERVATORY:
			continue
		if key == OFFICE:
			for degrees in OFFICE_BEARINGS:
				var out := Vector3(sin(deg_to_rad(degrees)), 0, -cos(deg_to_rad(degrees)))
				_add_opening(centre_of(key) + out * radius, out, 2.4)
			continue
		var width := 4.0 if radius >= 17.0 else (3.0 if radius >= 12.0 else 2.0)
		var wanted := 4 if radius >= 17.0 else (3 if radius >= 12.0 else 2)
		var door := asin(HALF / radius)
		var half := asin(width * 0.5 / radius)
		var fits: Array[float] = []
		for step in range(72):
			var bearing := TAU * step / 72.0
			var out := Vector3(sin(bearing), 0, -cos(bearing))
			var clear := _open_water(centre_of(key) + out * (radius + 3.0), key)
			for link: Array in LINKS:
				if key in link:
					var way := centre_of(link[1] if link[0] == key else link[0]) - centre_of(key)
					clear = clear and absf(angle_difference(bearing, atan2(way.x, -way.z))) > door + half + 0.1
			for span: Array in SOLID.get(key, []):
				clear = clear and (rad_to_deg(bearing) < span[0] or rad_to_deg(bearing) > span[1])
			if clear:
				fits.append(bearing)
		# Spread them evenly over the stretches of wall that can take one.
		var chosen: Array[float] = []
		for index in range(wanted):
			if fits.is_empty():
				break
			var bearing := fits[int((index + 0.5) * fits.size() / wanted)]
			var apart := true
			for other in chosen:
				# Wider apart than one wall piece, so no two share it.
				apart = apart and absf(angle_difference(bearing, other)) > maxf(half * 2.0, 0.32)
			if apart:
				chosen.append(bearing)
				var out := Vector3(sin(bearing), 0, -cos(bearing))
				_add_opening(centre_of(key) + out * radius, out, width)
	for link: Array in LINKS:
		var a := centre_of(link[0])
		var b := centre_of(link[1])
		var way := (b - a).normalized()
		var start := a + way * radius_of(link[0])
		var end := b - way * radius_of(link[1])
		var count := maxi(int(start.distance_to(end) / PORT_SPACING), 1)
		for index in range(count):
			var along := start.lerp(end, (index + 0.5) / count)
			for flank: float in ([1.0, -1.0] if index % 2 == 0 else [-1.0, 1.0]):
				var out := way.cross(Vector3.UP) * flank
				if _open_water(along + out * (HALF + 3.0), "", link):
					_add_opening(along + out * HALF, out, PORT_WIDTH)
					break


## A stretch of the observatory's wall: a low kerb, then glass to the foot of the dome.
func _glass_wall(from: Vector3, to: Vector3) -> Basis:
	var along := (to - from).normalized()
	var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var middle := (from + to) * 0.5
	var width := from.distance_to(to) + 0.1
	var top := WALL_TOP - FLOOR
	_build.box(middle + Vector3.UP * 0.15, Vector3(width, 0.3, 0.4), DARK, turn)
	_build.box(middle + Vector3.UP * top, Vector3(width, 0.16, 0.5), ORANGE, turn)
	_build.box(from + Vector3.UP * top * 0.5, Vector3(0.14, top, 0.3), DARK, turn)
	_panes.box(middle + Vector3.UP * (top + 0.3) * 0.5, Vector3(width, top - 0.3, 0.05), Color.WHITE, turn)
	return turn


## The observatory's dome is glazed like the garden's.
func _roof(key: String, centre: Vector3, radius: float) -> void:
	if key != OBSERVATORY:
		super(key, centre, radius)
		return
	var base := centre + Vector3.UP * (WALL_TOP - FLOOR)
	var height := radius * 0.85
	var panes := BlockoutMesh.new()
	_shell(panes, base, radius, height, Color.WHITE, [] as Array[Vector2i], false)
	# Matt, or every lamp in the station leaves a hot spot on the dome.
	var clear := _glass.duplicate() as StandardMaterial3D
	clear.roughness = 1.0
	clear.metallic_specular = 0.0
	panes.commit(roofs, "Glass_" + key, true, VIEW, clear)
	for segment in range(0, SEGMENTS, 2):
		for ring in range(RINGS):
			_build.column(_on_dome(base, radius, height, TAU * segment / SEGMENTS, float(ring) / RINGS),
				_on_dome(base, radius, height, TAU * segment / SEGMENTS, float(ring + 1) / RINGS), 0.16, 0.16, DARK, 4)
	for ring: int in [2, 4]:
		for segment in range(SEGMENTS):
			_build.column(_on_dome(base, radius, height, TAU * segment / SEGMENTS, float(ring) / RINGS),
				_on_dome(base, radius, height, TAU * (segment + 1) / SEGMENTS, float(ring) / RINGS), 0.14, 0.14, DARK, 4)
	_commit("Roof_" + key, roofs)


## The observatory gets seats facing out through the glass in place of the screens on the
## wall. The office keeps its things off the west wall, with the desk under the windows.
func _furnish(key: String, centre: Vector3, radius: float) -> void:
	if key == OFFICE:
		var desk := Transform3D(Basis.IDENTITY, centre + Vector3(-3.0, 0, 0))
		_put(_build, desk, Vector3(0, 0.78, 0), Vector3(1.1, 0.1, 2.8), WOOD)
		for end: float in [-1.2, 1.2]:
			_put(_build, desk, Vector3(0, 0.37, end), Vector3(0.8, 0.74, 0.15), DARK)
		_put(_build, desk, Vector3(1.3, 0.45, 0), Vector3(0.6, 0.1, 0.6), ORANGE)
		_put(_screen, desk, Vector3(-0.2, 0.95, 0.9), Vector3(0.05, 0.25, 0.4), Color.WHITE)
		var bed := Transform3D(Basis.IDENTITY, centre + Vector3(1.5, 0, 5.8))
		_put(_build, bed, Vector3(0, 0.4, 0), Vector3(2.2, 0.4, 1.4), WOOD)
		_put(_build, bed, Vector3(0, 0.7, 0), Vector3(2.1, 0.2, 1.3), CLOTH)
		_shelves(Transform3D(Basis.IDENTITY, centre + Vector3(1.5, 0, -6.6)), 2.0)
		_shelves(Transform3D(Basis(Vector3.UP, -PI / 2.0), centre + Vector3(6.8, 0, 0)), 2.0)
		return
	if key != OBSERVATORY:
		super(key, centre, radius)
		return
	for bay in _bays(key, 0.62, 3.4, 5):
		_put(_build, bay, Vector3(0, 0.35, 0), Vector3(3.0, 0.5, 1.0), CLOTH)
		_put(_build, bay, Vector3(0, 0.9, 0.45), Vector3(3.0, 0.9, 0.25), CLOTH)
	_post(_build, centre, 0.8, 1.1, WOOD, 10)


## With no wall to shade it, the growth round the observatory lights it directly.
func _light_observatory() -> void:
	var centre := centre_of(OBSERVATORY)
	var radius := radius_of(OBSERVATORY)
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var index := 0
	for step in range(24):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * step / 24.0)
		var foot := centre + out * (radius + random.randf_range(4.0, 7.0)) + Vector3.DOWN * FLOOR
		if _from_station(foot) < 3.0:
			continue
		var color := GLOWS[index % GLOWS.size()]
		grounds.plant_any(foot, color, 11.0, ["kelp", "lantern", "toadstool"])
		if index % 2 == 0:
			_glow(foot + Vector3.UP * 4.0, color, 0.9, 11.0)
		index += 1


## How far a point is from the edge of the nearest room or corridor.
func _from_station(at: Vector3) -> float:
	var flat := Vector2(at.x, at.z)
	var nearest := INF
	for key: String in ROOMS:
		var middle := centre_of(key)
		nearest = minf(nearest, flat.distance_to(Vector2(middle.x, middle.z)) - radius_of(key))
	for link: Array in LINKS:
		var a := centre_of(link[0])
		var b := centre_of(link[1])
		var closest := Geometry2D.get_closest_point_to_segment(flat, Vector2(a.x, a.z), Vector2(b.x, b.z))
		nearest = minf(nearest, flat.distance_to(closest) - HALF)
	return nearest


## True away from every room and corridor, apart from the one named as its own.
func _open_water(at: Vector3, own_room := "", own_link: Array = [], margin := 1.0) -> bool:
	var flat := Vector2(at.x, at.z)
	for key: String in ROOMS:
		var middle := centre_of(key)
		if key != own_room and flat.distance_to(Vector2(middle.x, middle.z)) < radius_of(key) + margin:
			return false
	for link: Array in LINKS:
		if link == own_link or own_room in link:
			continue
		var a := centre_of(link[0])
		var b := centre_of(link[1])
		var closest := Geometry2D.get_closest_point_to_segment(flat, Vector2(a.x, a.z), Vector2(b.x, b.z))
		if flat.distance_to(closest) < HALF + margin:
			return false
	return true


func _add_opening(at: Vector3, out: Vector3, width: float) -> void:
	openings.append({"at": at, "out": out, "width": width, "built": false})


## Growth beyond each window, and the light it throws inside.
func _grow_outside() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 31
	for index in range(openings.size()):
		var opening: Dictionary = openings[index]
		var at: Vector3 = opening.at
		var out: Vector3 = opening.out
		var across := out.cross(Vector3.UP)
		var bed := at + out * 4.5 + Vector3.DOWN * FLOOR
		var color := GLOWS[index % GLOWS.size()]
		var office := absf(at.distance_to(centre_of(OFFICE)) - radius_of(OFFICE)) < 1.0
		if office:
			# Nothing in front of the view; the light is the excavation's green.
			color = StationGrounds.WRONG
		else:
			for clump in range(4):
				var foot := bed + across * random.randf_range(-2.2, 2.2) + out * random.randf_range(-0.8, 2.0)
				if _from_station(foot) > 1.8:
					grounds.plant_any(foot, color, 4.0, ["polyps", "anemone", "fungus", "pods", "kelp", "lantern", "crystals"])
		# A shadowed beam, so the wall and window frame shape what gets in.
		var beam := SpotLight3D.new()
		var from := at + out * 2.6 + Vector3.UP * 3.1
		beam.transform = Transform3D(Basis.looking_at(at - out * 3.0 + Vector3.UP * 0.4 - from), from)
		beam.light_color = color
		beam.light_energy = 2.4
		beam.spot_range = 15.0
		beam.spot_angle = 38.0
		beam.shadow_enabled = true
		beam.light_cull_mask = 1
		beam.distance_fade_enabled = true
		beam.distance_fade_begin = 40.0
		beam.distance_fade_shadow = 55.0
		beam.distance_fade_length = 12.0
		_natural.add_child(beam)
		_glow(bed + Vector3.UP * 2.4, color, 0.9, 4.5)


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
