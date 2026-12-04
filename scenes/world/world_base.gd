class_name WorldBase
extends Node3D
## Placeholder for the research base at the foot of the shaft: 22 rooms joined by
## corridors, with loops, on one level. Rooms are hollow with open doorways, so they
## can be walked once on-foot movement exists outside the sub. Two great glass domes
## hold the garden and the vault. Furniture is blocked in. All shapes are original.

## Key: title, east, south (metres from the hub), radius.
const ROOMS: Dictionary = {
	"hub": ["Hub atrium", 0, 0, 18], "airlock": ["Airlock", 0, 66, 9], "locker": ["Dive locker", 28, 66, 8],
	"stores": ["Stores", -26, 64, 8], "workshop": ["Workshop", 40, 38, 12], "power": ["Generator hall", 76, 56, 12],
	"wetlab": ["Wet lab", 50, -2, 14], "drylab": ["Specimen lab", 84, 24, 11], "radio": ["Records and radio", 82, -34, 11],
	"vault": ["The vault", 126, -2, 21], "medbay": ["Medical bay", 28, -46, 11], "isolation": ["Isolation ward", 58, -64, 9],
	"dead": ["Breached wing", 4, -100, 13], "garden": ["Garden dome", -42, -64, 24], "dining": ["Dining hall", -50, 4, 17],
	"kitchen": ["Kitchen", -50, 42, 11], "pantry": ["Cold store", -80, 50, 8], "common": ["Common room", -92, -4, 13],
	"quarters1": ["Crew quarters A", -124, 24, 12], "quarters2": ["Crew quarters B", -126, -32, 12],
	"washroom": ["Washroom", -88, -42, 9], "director": ["Director's room", -150, -3, 9],
}
const LINKS: Array = [
	["hub", "airlock"], ["airlock", "locker"], ["airlock", "stores"], ["hub", "wetlab"], ["hub", "medbay"],
	["hub", "dining"], ["hub", "garden"], ["hub", "workshop"], ["wetlab", "drylab"], ["wetlab", "radio"],
	["drylab", "vault"], ["radio", "vault"], ["workshop", "power"], ["locker", "workshop"], ["medbay", "isolation"],
	["medbay", "dead"], ["garden", "dead"], ["isolation", "radio"], ["dining", "kitchen"], ["kitchen", "pantry"],
	["stores", "kitchen"], ["dining", "common"], ["common", "quarters1"], ["common", "quarters2"],
	["common", "washroom"], ["quarters1", "director"], ["quarters2", "director"], ["washroom", "garden"],
]
## Floor level above the levelled seabed, and the top of the walls.
const FLOOR := 1.0
const WALL_TOP := 4.6
## Half the corridor width, to the middle of its walls.
const HALF := 2.2

const HULL := Color(0.30, 0.33, 0.34, 0.0)
const PANEL := Color(0.42, 0.44, 0.42, 0.0)
const DECK := Color(0.16, 0.17, 0.17, 0.0)
const DARK := Color(0.07, 0.08, 0.09, 0.0)
const ORANGE := Color(0.62, 0.17, 0.02, 0.0)
const STONE := Color(0.035, 0.045, 0.042, 0.0)
const WOOD := Color(0.28, 0.17, 0.08, 0.0)
const CLOTH := Color(0.10, 0.22, 0.30, 0.0)
const LINEN := Color(0.62, 0.62, 0.55, 0.0)
const STEEL := Color(0.50, 0.54, 0.56, 0.0)
const WINDOW := Color(1.0, 0.82, 0.5)
const SCREEN := Color(0.35, 0.85, 0.95)
const GROWTH := Color(0.30, 0.95, 0.65)
const SIGN := Color(0.30, 1.0, 0.55)
const VIEW := 600.0
const SEGMENTS := 20
const RINGS := 5

## Everything overhead, so a view can lift it off.
var roofs := Node3D.new()
var _build := BlockoutMesh.new()
var _lit := BlockoutMesh.new()
var _screen := BlockoutMesh.new()
var _green := BlockoutMesh.new()
var _failing: Array[OmniLight3D] = []
var _glass := StandardMaterial3D.new()
var _random := RandomNumberGenerator.new()
var _origin := Vector3.ZERO
var _time := 0.0
## Door directions of each room, as angles on the floor.
var _doors: Dictionary = {}


## `floor_at` is the levelled floor under the hub; `cable_end` is where the cable arrives.
func setup(floor_at: Vector3, cable_end: Vector3) -> void:
	_origin = floor_at
	_random.seed = 88
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color = Color(0.35, 0.75, 0.85, 0.10)
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass.roughness = 0.1
	_glass.disable_ambient_light = true
	roofs.name = "Roofs"
	add_child(roofs)
	for key: String in ROOMS:
		_doors[key] = []
	for link: Array in LINKS:
		var way := centre_of(link[1]) - centre_of(link[0])
		_doors[link[0]].append(atan2(way.z, way.x))
		_doors[link[1]].append(atan2(-way.z, -way.x))
	for key: String in ROOMS:
		_room(key)
	for index in range(LINKS.size()):
		_corridor(index, LINKS[index][0], LINKS[index][1])
	_dock()
	_yard()
	_junction(cable_end)


## The middle of a room, at floor level.
func centre_of(key: String) -> Vector3:
	var room: Array = ROOMS[key]
	return _origin + Vector3(room[1], FLOOR, room[2])


func radius_of(key: String) -> float:
	return ROOMS[key][3]


func _process(delta: float) -> void:
	_time += delta
	for index in range(_failing.size()):
		var wave := sin(_time * 11.0 + index * 3.0) + sin(_time * 4.1 + index)
		_failing[index].light_energy = 0.25 if wave > 1.0 else 2.6


# --- Helpers ---

func _commit(label: String, parent: Node3D = null) -> void:
	var into: Node3D = self if parent == null else parent
	_build.commit(into, label, true, VIEW)
	_lit.commit(into, label + "Lit", false, VIEW, BlockoutMesh.glow_material(WINDOW, 0.9))
	_screen.commit(into, label + "Screens", false, VIEW, BlockoutMesh.glow_material(SCREEN, 0.55))
	_green.commit(into, label + "Green", false, VIEW, BlockoutMesh.glow_material(GROWTH, 0.7))


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_cull_mask = 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 300.0
	light.distance_fade_length = 80.0
	add_child(light)
	return light


## Half the angle a doorway takes out of a room's wall.
func _door_half(radius: float) -> float:
	return asin(HALF / radius)


func _around(centre: Vector3, radius: float, angle: float) -> Vector3:
	return centre + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


## A wall panel between two floor points.
func _wall(from: Vector3, to: Vector3, color: Color) -> Basis:
	var along := (to - from).normalized()
	var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var height := WALL_TOP - FLOOR
	_build.box((from + to) * 0.5 + Vector3.UP * height * 0.5, Vector3(from.distance_to(to) + 0.1, height, 0.4), color, turn)
	return turn


## Places round a room where something `width` wide stands clear of every doorway,
## `share` of the way out from the middle. Each faces inward: x along the wall, z in.
func _bays(key: String, share: float, width: float, most := 99) -> Array[Transform3D]:
	var ring := radius_of(key) * share
	var margin := asin(minf((HALF + width * 0.5) / ring, 1.0))
	var spacing := 2.0 * asin(minf((width + 0.8) * 0.5 / ring, 1.0))
	var found: Array[Transform3D] = []
	var taken: Array[float] = []
	var angle := 0.15
	while angle < TAU and found.size() < most:
		var clear := true
		for door: float in _doors[key]:
			clear = clear and absf(angle_difference(angle, door)) > margin
		for other in taken:
			clear = clear and absf(angle_difference(angle, other)) > spacing
		if clear:
			var out := Vector3(cos(angle), 0, sin(angle))
			found.append(Transform3D(Basis(out.cross(Vector3.UP), Vector3.UP, -out), centre_of(key) + out * ring))
			taken.append(angle)
		angle += 0.08
	return found


## A box given in a bay's own space.
func _put(builder: BlockoutMesh, at: Transform3D, offset: Vector3, size: Vector3, color: Color) -> void:
	builder.box(at * offset, size, color, at.basis)


func _post(builder: BlockoutMesh, at: Vector3, height: float, radius: float, color: Color, sides := 8) -> void:
	builder.column(at, at + Vector3.UP * height, radius, radius, color, sides)


# --- Structure ---

func _room(key: String) -> void:
	var centre := centre_of(key)
	var radius := radius_of(key)
	var powered := key != "dead"
	# Footing down into the seabed, then the deck and its rim.
	_build.column(centre + Vector3.DOWN * 8.0, centre + Vector3.DOWN * 0.1, radius + 1.2, radius + 0.7, DARK, SEGMENTS)
	_build.column(centre + Vector3.DOWN * 0.1, centre, radius, radius, DECK, SEGMENTS)
	_build.column(centre + Vector3.DOWN * 0.7, centre + Vector3.DOWN * 0.3, radius + 1.0, radius + 1.0, ORANGE, SEGMENTS)
	# Walls: arcs between the doorways.
	var half := _door_half(radius)
	var doors: Array = (_doors[key] as Array).duplicate()
	doors.sort()
	for index in range(doors.size()):
		var from: float = doors[index] + half
		var to: float = doors[(index + 1) % doors.size()] - half
		var span := TAU - 2.0 * half if doors.size() == 1 else fposmod(to - from, TAU)
		var pieces := maxi(ceili(span / 0.3), 1)
		for piece in range(pieces):
			var a := _around(centre, radius, from + span * piece / pieces)
			var b := _around(centre, radius, from + span * (piece + 1) / pieces)
			var turn := _wall(a, b, PANEL if powered else HULL)
			if piece % 2 == 0 and powered:
				var mid := (a + b) * 0.5
				var out := (mid - centre).normalized()
				_lit.box(mid + out * 0.24 + Vector3.UP * 2.2, Vector3(1.3, 0.8, 0.06), Color.WHITE, turn)
	for door: float in doors:
		var across := Vector3(-sin(door), 0, cos(door))
		for side: float in [-1.0, 1.0]:
			_post(_build, _around(centre, radius * cos(half), door) + across * side * (HALF - 0.1), WALL_TOP - FLOOR, 0.2, ORANGE, 6)
		# A lintel closes the sliver between the corridor roof and the dome.
		var head := _around(centre, radius * cos(half), door) + Vector3.UP * (WALL_TOP - FLOOR + 0.35)
		_build.box(head, Vector3(0.7, 0.7, HALF * 2.0 + 0.5), ORANGE, Basis(Vector3.UP, -door))
	_furnish(key, centre, radius)
	_commit("Room_" + key)
	_roof(key, centre, radius)
	if not powered:
		_light(centre + Vector3(0, 6, -4), SIGN, 1.8, 32.0)
	else:
		var cool := key in ["garden", "vault", "wetlab", "drylab", "medbay", "isolation"]
		var light := _light(centre + Vector3.UP * (WALL_TOP - FLOOR + radius * 0.22), Color(0.82, 0.92, 1.0) if cool else WINDOW, 2.6, radius * 1.7)
		if key in ["isolation", "vault", "stores"]:
			_failing.append(light)


## A point on a dome: `up` from 0 at the wall top to 1 at the crown.
func _on_dome(centre: Vector3, radius: float, height: float, around: float, up: float) -> Vector3:
	var rise := up * PI * 0.5
	return centre + Vector3(cos(around) * cos(rise) * radius, sin(rise) * height, sin(around) * cos(rise) * radius)


## The shell as quads, seen from outside and from within. `gaps` lists panels left out.
func _shell(builder: BlockoutMesh, centre: Vector3, radius: float, height: float, color: Color, gaps: Array[Vector2i], inside: bool) -> void:
	for ring in range(RINGS):
		for segment in range(SEGMENTS):
			if Vector2i(segment, ring) in gaps:
				continue
			var from := TAU * segment / SEGMENTS
			var to := TAU * (segment + 1) / SEGMENTS
			var a := _on_dome(centre, radius, height, from, float(ring) / RINGS)
			var b := _on_dome(centre, radius, height, to, float(ring) / RINGS)
			var c := _on_dome(centre, radius, height, to, float(ring + 1) / RINGS)
			var d := _on_dome(centre, radius, height, from, float(ring + 1) / RINGS)
			var out := (a + c) * 0.5 - centre
			builder.quad(a, b, c, d, color, out)
			if inside:
				builder.quad(a, b, c, d, DARK, -out)


func _roof(key: String, centre: Vector3, radius: float) -> void:
	var base := centre + Vector3.UP * (WALL_TOP - FLOOR)
	var glazed := key in ["garden", "vault"]
	var height := radius * (0.85 if glazed else 0.45)
	var gaps: Array[Vector2i] = []
	if key == "vault":
		gaps = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(4, 1), Vector2i(2, 3)]
	elif key == "dead":
		gaps = [Vector2i(14, 0), Vector2i(15, 0), Vector2i(15, 1), Vector2i(16, 0), Vector2i(16, 1), Vector2i(14, 2)]
	if glazed:
		var panes := BlockoutMesh.new()
		_shell(panes, base, radius, height, Color.WHITE, gaps, false)
		panes.commit(roofs, "Glass_" + key, true, VIEW, _glass)
		for segment in range(0, SEGMENTS, 2):
			var around := TAU * segment / SEGMENTS
			for ring in range(RINGS):
				_build.column(_on_dome(base, radius, height, around, float(ring) / RINGS),
					_on_dome(base, radius, height, around, float(ring + 1) / RINGS), 0.35, 0.35, DARK, 4)
		for ring: int in [0, 2, 4]:
			for segment in range(SEGMENTS):
				_build.column(_on_dome(base, radius, height, TAU * segment / SEGMENTS, float(ring) / RINGS),
					_on_dome(base, radius, height, TAU * (segment + 1) / SEGMENTS, float(ring) / RINGS), 0.3, 0.3, DARK, 4)
		_build.rock(base + Vector3.UP * height, Vector3(2.4, 1.2, 2.4), ORANGE, 5, 0.0)
	else:
		_shell(_build, base, radius, height, HULL, gaps, true)
		for rib in range(8):
			var around := TAU * rib / 8.0
			for step in range(RINGS):
				_build.column(_on_dome(base, radius + 0.15, height + 0.15, around, float(step) / RINGS),
					_on_dome(base, radius + 0.15, height + 0.15, around, float(step + 1) / RINGS), 0.3, 0.3, DARK, 4)
		_post(_build, base + Vector3.UP * (height - 0.4), 1.6, radius * 0.14, ORANGE, 10)
	_commit("Roof_" + key, roofs)


func _corridor(index: int, from_key: String, to_key: String) -> void:
	var a := centre_of(from_key)
	var b := centre_of(to_key)
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP)
	var start := a + way * radius_of(from_key) * cos(_door_half(radius_of(from_key)))
	var end := b - way * radius_of(to_key) * cos(_door_half(radius_of(to_key)))
	var length := start.distance_to(end)
	var middle := (start + end) * 0.5
	var turn := Basis(way, Vector3.UP, side)
	_build.box(middle + Vector3.DOWN * 0.22, Vector3(length + 0.2, 0.4, HALF * 2.0 + 0.4), DECK, turn)
	for flank: float in [-1.0, 1.0]:
		_wall(start + side * flank * HALF, end + side * flank * HALF, PANEL)
		for port in range(int(length / 5.0)):
			_lit.box(start + way * (3.0 + port * 5.0) + side * flank * (HALF + 0.24) + Vector3.UP * 2.2, Vector3(0.9, 0.7, 0.06), Color.WHITE, turn)
	for brace in range(int(length / 6.0) + 1):
		var at := start + way * minf(brace * 6.0 + 1.0, length - 0.5)
		_build.box(at + Vector3.DOWN * 2.4, Vector3(0.8, 3.8, HALF * 2.0), DARK, turn)
	_commit("Corridor%d" % index)
	_build.box(middle + Vector3.UP * (WALL_TOP - FLOOR + 0.2), Vector3(length, 0.4, HALF * 2.0 + 0.4), HULL, turn)
	_commit("CorridorRoof%d" % index, roofs)
	_light(middle + Vector3.UP * 3.0, Color(1.0, 0.7, 0.4), 1.2, clampf(length * 0.7, 8.0, 18.0))


# --- Rooms ---

func _table(at: Transform3D, length: float, benches: bool) -> void:
	_put(_build, at, Vector3(0, 0.78, 0), Vector3(length, 0.1, 1.1), WOOD)
	for end: float in [-1.0, 1.0]:
		_put(_build, at, Vector3(end * (length * 0.5 - 0.3), 0.37, 0), Vector3(0.15, 0.74, 0.8), DARK)
	if benches:
		for side: float in [-1.0, 1.0]:
			_put(_build, at, Vector3(0, 0.45, side * 1.0), Vector3(length - 0.4, 0.12, 0.42), STEEL)
			_put(_build, at, Vector3(0, 0.2, side * 1.0), Vector3(length - 0.9, 0.4, 0.12), DARK)


func _bunk(at: Transform3D) -> void:
	for level: float in [0.45, 1.75]:
		_put(_build, at, Vector3(0, level, 0), Vector3(2.2, 0.18, 1.0), STEEL)
		_put(_build, at, Vector3(0, level + 0.18, 0), Vector3(2.1, 0.18, 0.92), CLOTH)
		_put(_build, at, Vector3(-0.78, level + 0.34, 0), Vector3(0.45, 0.16, 0.65), LINEN)
	for corner: Vector2 in [Vector2(-1.1, -0.5), Vector2(1.1, -0.5), Vector2(1.1, 0.5), Vector2(-1.1, 0.5)]:
		_put(_build, at, Vector3(corner.x, 1.15, corner.y), Vector3(0.1, 2.3, 0.1), DARK)


func _shelves(at: Transform3D, width: float) -> void:
	for level: float in [0.3, 1.1, 1.9, 2.7]:
		_put(_build, at, Vector3(0, level, 0), Vector3(width, 0.08, 0.7), STEEL)
		if level > 2.5:
			continue
		var along := -width * 0.5 + 0.35
		while along < width * 0.5 - 0.2:
			var tall := _random.randf_range(0.25, 0.62)
			var color: Color = [ORANGE, DARK, LINEN, CLOTH][_random.randi() % 4]
			_put(_build, at, Vector3(along, level + tall * 0.5, 0), Vector3(0.42, tall, 0.5), color)
			along += 0.55
	for end: float in [-1.0, 1.0]:
		_put(_build, at, Vector3(end * width * 0.5, 1.4, 0), Vector3(0.1, 2.8, 0.7), DARK)


func _console(at: Transform3D) -> void:
	_put(_build, at, Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.8), HULL)
	_put(_build, at, Vector3(0, 1.4, -0.3), Vector3(1.5, 0.9, 0.2), DARK)
	_put(_screen, at, Vector3(0, 1.42, -0.18), Vector3(1.3, 0.7, 0.04), Color.WHITE)
	_put(_build, at, Vector3(0, 0.45, 1.0), Vector3(0.55, 0.1, 0.55), ORANGE)
	_post(_build, at * Vector3(0, 0, 1.0), 0.45, 0.08, DARK)


func _furnish(key: String, centre: Vector3, radius: float) -> void:
	var middle := Transform3D(Basis.IDENTITY, centre)
	match key:
		"hub":
			# The map table, with benches round the walls.
			_post(_build, centre, 1.0, 3.2, DARK, 16)
			_post(_screen, centre + Vector3.UP * 1.0, 0.06, 2.9, Color.WHITE, 16)
			_post(_build, centre + Vector3.UP * 6.0, 5.0, 0.35, ORANGE)
			for bay in _bays(key, 0.86, 4.0):
				_put(_build, bay, Vector3(0, 0.45, 0), Vector3(3.6, 0.15, 0.8), WOOD)
				_put(_build, bay, Vector3(0, 0.2, 0), Vector3(3.2, 0.4, 0.2), DARK)
		"dining":
			for bay in _bays(key, 0.55, 5.0):
				_table(bay, 4.6, true)
				for plate in range(4):
					_post(_build, bay * Vector3(-1.6 + plate * 1.05, 0.83, 0.2 if plate % 2 == 0 else -0.2), 0.05, 0.2, LINEN)
			for bay in _bays(key, 0.88, 3.0, 2):
				# Serving counter with an urn.
				_put(_build, bay, Vector3(0, 0.5, 0), Vector3(2.8, 1.0, 0.8), STEEL)
				_post(_build, bay * Vector3(0.8, 1.0, 0), 0.7, 0.25, ORANGE)
		"kitchen":
			var bays := _bays(key, 0.82, 2.6)
			for index in range(bays.size()):
				var bay := bays[index]
				_put(_build, bay, Vector3(0, 0.45, 0), Vector3(2.5, 0.9, 0.9), STEEL)
				match index % 3:
					0:
						for ring: float in [-0.6, 0.6]:
							_post(_lit, bay * Vector3(ring, 0.9, 0), 0.04, 0.3, Color.WHITE, 10)
						_post(_build, bay * Vector3(0.6, 0.94, 0), 0.45, 0.28, DARK, 10)
						_put(_build, bay, Vector3(0, 2.6, -0.1), Vector3(2.2, 0.5, 0.9), DARK)
					1:
						_put(_build, bay, Vector3(0, 0.92, 0), Vector3(1.2, 0.06, 0.6), DARK)
						_post(_build, bay * Vector3(0, 0.9, -0.35), 0.5, 0.05, STEEL, 6)
					2:
						_put(_build, bay, Vector3(0, 2.3, -0.25), Vector3(2.4, 0.9, 0.45), WOOD)
			_put(_build, middle, Vector3(0, 0.5, 0), Vector3(3.4, 1.0, 1.4), WOOD)
		"pantry", "stores":
			for bay in _bays(key, 0.78, 2.4):
				_shelves(bay, 2.3)
			if key == "stores":
				_put(_build, middle, Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.6), ORANGE)
		"common":
			for bay in _bays(key, 0.66, 3.4, 5):
				_put(_build, bay, Vector3(0, 0.35, 0), Vector3(3.0, 0.5, 1.0), CLOTH)
				_put(_build, bay, Vector3(0, 0.9, -0.45), Vector3(3.0, 0.9, 0.25), CLOTH)
				_put(_build, bay, Vector3(0, 0.3, 1.8), Vector3(1.4, 0.1, 0.8), WOOD)
			for bay in _bays(key, 0.9, 2.0, 2):
				_put(_build, bay, Vector3(0, 2.0, 0), Vector3(1.8, 1.1, 0.12), DARK)
				_put(_screen, bay, Vector3(0, 2.0, 0.08), Vector3(1.6, 0.9, 0.03), Color.WHITE)
			_post(_build, centre, 0.8, 1.1, WOOD, 10)
		"quarters1", "quarters2":
			var bays := _bays(key, 0.78, 2.5)
			for index in range(bays.size()):
				if index % 3 == 2:
					for door in range(3):
						_put(_build, bays[index], Vector3(-0.8 + door * 0.8, 1.05, -0.2), Vector3(0.74, 2.1, 0.6), HULL if door != 1 else ORANGE)
				else:
					_bunk(bays[index])
			_table(middle, 2.2, false)
		"director":
			var bays := _bays(key, 0.72, 2.4)
			for index in range(bays.size()):
				var bay := bays[index]
				match index:
					0:
						_put(_build, bay, Vector3(0, 0.4, 0), Vector3(2.2, 0.4, 1.4), WOOD)
						_put(_build, bay, Vector3(0, 0.7, 0), Vector3(2.1, 0.2, 1.3), CLOTH)
					1:
						_console(bay)
					_:
						_shelves(bay, 2.0)
		"washroom":
			var bays := _bays(key, 0.78, 1.8)
			for index in range(bays.size()):
				var bay := bays[index]
				if index % 2 == 0:
					for side: float in [-0.85, 0.85]:
						_put(_build, bay, Vector3(side, 1.2, 0), Vector3(0.1, 2.4, 1.2), LINEN)
					_post(_build, bay * Vector3(0, 2.3, -0.3), 0.15, 0.2, STEEL)
				else:
					_put(_build, bay, Vector3(0, 0.85, -0.2), Vector3(1.0, 0.2, 0.55), LINEN)
					_put(_screen, bay, Vector3(0, 1.7, -0.45), Vector3(0.8, 0.7, 0.04), Color.WHITE)
		"airlock":
			# The shut outer hatch on the dock side, and benches for suiting up.
			var hatch := centre + Vector3(0, 1.7, radius - 0.45)
			_build.column(hatch, hatch + Vector3.FORWARD * 0.3, 1.6, 1.6, ORANGE, 16)
			_lit.column(hatch + Vector3.FORWARD * 0.3, hatch + Vector3.FORWARD * 0.36, 0.5, 0.5, Color.WHITE, 10)
			for bay in _bays(key, 0.75, 2.2):
				_put(_build, bay, Vector3(0, 0.45, 0), Vector3(2.0, 0.12, 0.6), STEEL)
				_put(_build, bay, Vector3(0, 0.2, 0), Vector3(1.8, 0.4, 0.1), DARK)
		"locker":
			for bay in _bays(key, 0.78, 1.4):
				_post(_build, bay.origin, 1.5, 0.34, ORANGE)
				_build.rock(bay * Vector3(0, 1.8, 0), Vector3.ONE * 0.34, STEEL, 2, 0.0)
				_put(_screen, bay, Vector3(0, 1.8, 0.32), Vector3(0.3, 0.18, 0.04), Color.WHITE)
				_put(_build, bay, Vector3(0, 2.4, -0.35), Vector3(1.2, 0.12, 0.3), DARK)
		"workshop":
			for bay in _bays(key, 0.8, 3.0):
				_table(bay, 2.8, false)
				for part in range(4):
					_put(_build, bay, Vector3(-1.0 + part * 0.65, 0.98, 0), Vector3(0.3, _random.randf_range(0.15, 0.45), 0.35), ORANGE if part == 1 else STEEL)
			_post(_build, centre, 3.0, 0.3, ORANGE)
			_build.column(centre + Vector3.UP * 3.0, centre + Vector3(3.0, 3.4, 1.0), 0.2, 0.15, ORANGE, 6)
		"power":
			for bay in _bays(key, 0.62, 3.6):
				_build.column(bay * Vector3(-1.5, 1.3, 0), bay * Vector3(1.5, 1.3, 0), 1.1, 1.1, HULL, 12)
				for end: float in [-1.2, 1.2]:
					_build.column(bay * Vector3(end - 0.15, 1.3, 0), bay * Vector3(end + 0.15, 1.3, 0), 1.22, 1.22, ORANGE, 12)
				_put(_screen, bay, Vector3(0, 2.45, 0), Vector3(0.6, 0.08, 0.3), Color.WHITE)
				_put(_build, bay, Vector3(0, 0.15, 0), Vector3(3.2, 0.3, 1.6), DARK)
		"wetlab":
			var bays := _bays(key, 0.74, 2.8)
			for index in range(bays.size()):
				var at := bays[index].origin
				if index % 2 == 0:
					_post(_build, at, 0.6, 1.1, DARK, 12)
					for strut in range(4):
						_post(_build, at + Vector3.RIGHT.rotated(Vector3.UP, strut * PI * 0.5) + Vector3.UP * 0.6, 2.2, 0.08, STEEL, 4)
					_post(_build, at + Vector3.UP * 2.8, 0.25, 1.15, DARK, 12)
					_green.rock(at + Vector3.UP * 1.7, Vector3(0.45, 0.75, 0.45), Color.WHITE, index, 0.35)
				else:
					_table(bays[index], 2.6, false)
			_post(_build, centre, 0.9, 2.0, STEEL, 12)
		"drylab":
			for bay in _bays(key, 0.68, 3.0):
				_table(bay, 2.8, false)
				for jar in range(4):
					var at := bay * Vector3(-1.0 + jar * 0.66, 0.83, 0)
					_post(_green, at, _random.randf_range(0.25, 0.6), 0.16, Color.WHITE)
					_post(_build, at + Vector3.UP * 0.62, 0.08, 0.19, DARK)
		"radio":
			var bays := _bays(key, 0.78, 2.2)
			for index in range(bays.size()):
				if index % 2 == 0:
					_console(bays[index])
				else:
					_shelves(bays[index], 2.1)
			_table(middle, 2.6, false)
		"medbay", "isolation":
			for bay in _bays(key, 0.68, 2.6, 5 if key == "medbay" else 1):
				_put(_build, bay, Vector3(0, 0.6, 0), Vector3(1.0, 0.2, 2.2), LINEN)
				_put(_build, bay, Vector3(0, 0.25, 0), Vector3(0.7, 0.5, 1.8), STEEL)
				_put(_build, bay, Vector3(0.95, 1.2, -0.8), Vector3(0.5, 0.45, 0.15), DARK)
				_put(_screen, bay, Vector3(0.95, 1.2, -0.7), Vector3(0.4, 0.34, 0.03), Color.WHITE)
				if key == "isolation":
					for corner: Vector2 in [Vector2(-1.3, -1.6), Vector2(1.3, -1.6), Vector2(1.3, 1.6), Vector2(-1.3, 1.6)]:
						_put(_build, bay, Vector3(corner.x, 1.4, corner.y), Vector3(0.14, 2.8, 0.14), ORANGE)
					for side: float in [-1.3, 1.3]:
						_put(_build, bay, Vector3(side, 2.8, 0), Vector3(0.1, 0.1, 3.2), ORANGE)
		"dead":
			_breach(centre, radius)
		"garden":
			_garden(centre, radius)
		"vault":
			_vault(centre, radius)


## Planting beds round a tall specimen, still lit and still growing.
func _garden(centre: Vector3, radius: float) -> void:
	for bay in _bays("garden", 0.66, 5.5):
		var spot := bay.origin
		_build.column(spot, spot + Vector3.UP * 1.0, 2.5, 2.7, ORANGE, 8)
		for plant in range(7):
			var foot := spot + Vector3(_random.randf_range(-1.6, 1.6), 1.0, _random.randf_range(-1.6, 1.6))
			var tip := foot + Vector3(_random.randf_range(-0.8, 0.8), _random.randf_range(1.5, 5.0), _random.randf_range(-0.8, 0.8))
			_green.column(foot, tip, 0.16, 0.04, Color.WHITE, 4)
			_green.rock(tip, Vector3.ONE * 0.32, Color.WHITE, plant, 0.3)
	# The specimen in the middle, grown far past its tank.
	_build.column(centre, centre + Vector3.UP * 1.6, 4.5, 4.5, DARK, 12)
	var previous := centre + Vector3.UP * 1.6
	for step in range(7):
		var next := previous + Vector3(sin(step * 1.7) * 1.8, 2.6, cos(step * 1.3) * 1.8)
		_green.column(previous, next, 1.1 - step * 0.12, 1.0 - step * 0.12, Color.WHITE, 6)
		for arm in range(2):
			var out := Vector3.RIGHT.rotated(Vector3.UP, step * 2.1 + arm * PI)
			_green.column(next, next + out * (radius * 0.2 - step * 0.35) + Vector3.UP * 1.5, 0.3, 0.05, Color.WHITE, 4)
		previous = next


## A piece of the black stone on a plinth, ringed by instruments.
func _vault(centre: Vector3, radius: float) -> void:
	_build.column(centre, centre + Vector3.UP * 1.8, 4.6, 3.8, ORANGE, 10)
	var head := centre + Vector3(1.0, 13.5, -0.5)
	_build.column(centre + Vector3.UP * 1.8, head, 2.4, 0.7, STONE, 5)
	for row in range(7):
		var t := 0.15 + row * 0.11
		var at := (centre + Vector3.UP * 1.8).lerp(head, t)
		for face in range(4):
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * face / 4.0 + row)
			var from := at + out * lerpf(2.5, 0.9, t)
			_green.column(from, from + Vector3(0, 0.8, 0) + out.cross(Vector3.UP) * _random.randf_range(-0.6, 0.6), 0.09, 0.03, Color.WHITE, 3)
	for bay in _bays("vault", 0.55, 2.4, 6):
		_console(bay)
		_build.column(bay * Vector3(0, 1.9, -0.3), centre + (bay.origin - centre) * 0.35 + Vector3.UP * 4.5, 0.2, 0.1, ORANGE, 4)
	_light(centre + Vector3.UP * 6.0, SIGN, 1.2, radius * 1.4)


## The black limbs have come in through the roof; the furniture is where it fell.
func _breach(centre: Vector3, radius: float) -> void:
	var outside := centre + Vector3(-radius * 0.2, 9.0, -radius - 6.0)
	for limb in range(6):
		var knee := centre + Vector3(-6.0 + limb * 2.4, 5.0 + limb % 3, -radius * 0.55)
		var tip := centre + Vector3(-7.0 + limb * 2.9, 0.1, -8.0 + (limb % 2) * 3.0)
		_build.column(outside, knee, 1.7, 0.8, STONE, 5)
		_build.column(knee, tip, 0.8, 0.08, STONE, 5)
		_green.column(knee, knee.lerp(tip, 0.4), 0.1, 0.03, Color.WHITE, 3)
	for item in range(7):
		var spot := centre + Vector3(_random.randf_range(-7.0, 7.0), 0.4, _random.randf_range(1.0, 7.0))
		var color: Color = [HULL, STEEL, ORANGE][item % 3]
		_build.box(spot, Vector3(_random.randf_range(0.8, 2.2), 0.6, 0.8), color, Basis(Vector3(0.3, 1, 0.2).normalized(), _random.randf() * TAU))


# --- Outside ---

## The docking collar south of the airlock, facing the way in.
func _dock() -> void:
	var axis := centre_of("airlock") + Vector3(0, 1.8, radius_of("airlock"))
	_build.column(axis, axis + Vector3.BACK * 5.0, 2.4, 2.4, HULL, 12)
	_build.column(axis + Vector3.BACK * 5.0, axis + Vector3.BACK * 7.0, 3.2, 3.2, ORANGE, 16)
	_lit.column(axis + Vector3.BACK * 7.0, axis + Vector3.BACK * 7.15, 2.0, 2.0, Color.WHITE, 16)
	for side: float in [-1.0, 1.0]:
		var root := axis + Vector3(side * 3.2, 0, 5.0)
		_build.column(root, root + Vector3(side * 2.5, 0, 5.0), 0.3, 0.2, ORANGE, 5)
		_lit.rock(root + Vector3(side * 2.5, 0, 5.2), Vector3.ONE * 0.45, Color.WHITE, 3, 0.0)
	_commit("Dock")
	_light(axis + Vector3.BACK * 14.0, WINDOW, 2.2, 36.0)


## Flood masts round the base, and high work lights so it reads from the approach.
func _yard() -> void:
	var spots: Array[Vector3] = [Vector3(-22, 0, 94), Vector3(22, 0, 94), Vector3(-166, 0, 40), Vector3(148, 0, 42), Vector3(70, 0, -102), Vector3(-92, 0, -98)]
	for index in range(spots.size()):
		var foot := _origin + spots[index]
		var head := foot + Vector3.UP * 22.0
		_build.column(foot + Vector3.DOWN * 5.0, head, 0.55, 0.35, DARK, 6)
		_build.box(head, Vector3(3.6, 1.0, 1.0), ORANGE)
		for lamp: float in [-1.2, 0.0, 1.2]:
			_lit.rock(head + Vector3(lamp, -0.6, 0), Vector3(0.45, 0.28, 0.45), Color.WHITE, 4, 0.0)
		var light := _light(head + Vector3.DOWN * 1.5, Color(0.9, 0.95, 1.0), 5.0, 75.0)
		if index >= 4:
			_failing.append(light)
	_commit("Masts")
	for spot: Vector3 in [Vector3(-95, 55, -5), Vector3(75, 55, -15), Vector3(-5, 55, 45)]:
		_light(_origin + spot, Color(0.6, 0.78, 0.92), 3.0, 150.0).omni_attenuation = 0.6


## Where the cable comes in, and its last run to the airlock.
func _junction(cable_end: Vector3) -> void:
	_build.box(cable_end + Vector3.UP * 0.8, Vector3(2.6, 1.8, 2.0), ORANGE)
	var yellow := Color(0.75, 0.55, 0.05, 0.0)
	var airlock := centre_of("airlock")
	_build.column(cable_end + Vector3.UP * 0.6, airlock + Vector3(3.5, -0.4, radius_of("airlock")), 0.22, 0.22, yellow, 4)
	_commit("CableJunction")
