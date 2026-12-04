class_name WorldFeatures
extends Node3D
## One-off placeholders from the plan: landmarks, wrecks, the great wreck under the
## overhang and the survey cable. Everything solid also returns sonar.

const VIEW := 700.0
const ROCK := Color(0.30, 0.28, 0.26, 0.0)
const PALE := Color(0.72, 0.68, 0.56, 0.0)
const IRON := Color(0.16, 0.10, 0.07, 0.0)
const GREAT_WRECK := Vector2(-215, 2292)
## Wreck colours by age: old and overgrown, decades old, recent.
const HULLS: Array[Color] = [Color(0.10, 0.14, 0.08, 0.0), Color(0.20, 0.11, 0.06, 0.0), Color(0.18, 0.19, 0.20, 0.0)]
## What lies at each wreck site, in the plan's order. Small craft sit in the
## shallows; the big ships are further north, where there is water over them.
const SHIPS: Array[String] = [
	"trawler", "launch", "trawler", "cargo", "submarine", "research", "tanker", "trawler", "cruiser", "tanker",
	"cargo", "trawler", "launch", "research", "cruiser", "cargo", "tanker", "research", "cruiser",
]
## Length, beam, hull height and height of the tallest fitting, in metres.
const SIZES: Dictionary = {
	"trawler": [22.0, 7.0, 4.0, 8.0], "launch": [18.0, 5.5, 3.0, 6.0], "research": [58.0, 12.0, 7.0, 15.0],
	"cargo": [78.0, 14.0, 8.0, 13.0], "tanker": [120.0, 20.0, 10.0, 16.0], "cruiser": [96.0, 12.0, 8.0, 18.0],
	"submarine": [28.0, 5.0, 5.0, 8.0],
}
const WHITE_PAINT := Color(0.42, 0.44, 0.42, 0.0)
const BOX_PAINT: Array[Color] = [Color(0.30, 0.07, 0.04, 0.0), Color(0.04, 0.14, 0.24, 0.0), Color(0.28, 0.18, 0.03, 0.0), Color(0.07, 0.17, 0.09, 0.0)]

var data: WorldData
var _build := BlockoutMesh.new()


func setup(world: WorldData) -> void:
	data = world
	_landmarks()
	for index in range(data.wrecks.size()):
		var entry: Array = data.wrecks[index]
		_wreck(Vector2(entry[0], entry[1]), int(entry[2]), index)
	_great_wreck()
	_cable()


## Circles to keep clear of scattered rocks: Vector3(x, z, radius).
func clearings() -> Array[Vector3]:
	var circles: Array[Vector3] = []
	for entry: Array in data.landmarks:
		circles.append(Vector3(entry[1], -entry[2], 24.0))
	for index in range(data.wrecks.size()):
		var entry: Array = data.wrecks[index]
		circles.append(Vector3(entry[0], -entry[1], SIZES[ship_at(index)][0] * 0.6 + 5.0))
	circles.append(Vector3(GREAT_WRECK.x, -GREAT_WRECK.y, 55.0))
	for entry: Array in data.outposts:
		circles.append(Vector3(entry[1], -entry[2], 26.0))
	# The cave mouth behind it.
	circles.append(Vector3(-170.0, -2436.0, 60.0))
	for index in range(data.far_cable.size() - 1):
		var from := Vector2(data.far_cable[index][0], data.far_cable[index][1])
		var to := Vector2(data.far_cable[index + 1][0], data.far_cable[index + 1][1])
		for step in range(ceili(from.distance_to(to) / 8.0)):
			var at := from.move_toward(to, step * 8.0)
			circles.append(Vector3(at.x, -at.y, 6.0))
	return circles


func _ground(x: float, n: float) -> Vector3:
	return Vector3(x, data.floor_y(x, -n), -n)


func _commit(label: String, view := VIEW) -> void:
	_build.commit(self, label, true, view)


func _glow(at: Vector3, color: Color, radius: float, label: String) -> void:
	var glow := BlockoutMesh.new()
	glow.rock(at, Vector3.ONE * radius, Color.WHITE, 1, 0.0)
	glow.commit(self, label, false, VIEW, BlockoutMesh.glow_material(color, 1.0))


## An arch standing across `along`, as a run of overlapping blocks.
func _arch(base: Vector3, along: Vector3, span: float, height: float, thick: float, color: Color) -> void:
	var previous := base - along * span * 0.5 + Vector3.DOWN * 1.5
	for step in range(1, 13):
		var angle := PI * step / 12.0
		var point := base - along * cos(angle) * span * 0.5 + Vector3.UP * (sin(angle) * height - (1.5 if step == 12 else 0.0))
		_build.column(previous, point, thick, thick * (0.75 + 0.25 * absf(cos(angle))), color, 6)
		previous = point


func _landmarks() -> void:
	for entry: Array in data.landmarks:
		var name_of: String = entry[0]
		var base := _ground(entry[1], entry[2])
		var up := Vector3.UP
		# Never reaching the surface.
		var room := -base.y - 2.0
		match name_of:
			"Standing stone":
				_build.column(base + Vector3.DOWN, base + up * minf(9.0, room), 1.7, 0.8, ROCK, 5)
			"Tall sea stack":
				_build.column(base + Vector3.DOWN * 2, base + Vector3(1, room, 0), 7.0, 2.5, ROCK, 8)
				_build.rock(base, Vector3(10, 4, 9), ROCK, 31, 0.3)
			"Great rib arch":
				_arch(base, Vector3.RIGHT, 18.0, minf(11.0, room), 1.1, PALE)
				_arch(base + Vector3(0, 0, -7), Vector3.RIGHT, 14.0, minf(8.0, room), 0.8, PALE)
			"Old anchor and chain":
				_build.column(base, base + up * 8.0, 0.6, 0.5, IRON, 6)
				_arch(base + up * 2.6, Vector3.RIGHT, 7.0, -2.2, 0.45, IRON)
				_build.column(base + Vector3(-2.4, 6.6, 0), base + Vector3(2.4, 6.6, 0), 0.35, 0.35, IRON, 5)
				for link in range(14):
					_build.box(_ground(entry[1] + 3.0 + link * 1.6, entry[2] + sin(link * 0.6) * 2.0) + up * 0.3, Vector3(1.3, 0.35, 0.6), IRON)
			"Twin rock arches":
				_arch(base, Vector3.RIGHT, 26.0, minf(15.0, room), 3.0, ROCK)
				_arch(base + Vector3(9, 0, -22), Vector3.BACK, 20.0, minf(11.0, room), 2.4, ROCK)
			"The Blue Hole":
				for stone in range(18):
					var rim := Vector2.from_angle(TAU * stone / 18.0) * 42.0
					_build.rock(_ground(entry[1] + rim.x, entry[2] + rim.y), Vector3(6, 4 + stone % 3 * 2, 6), ROCK, 40 + stone, 0.35)
			"Cliff window":
				var tall := minf(room, 20.0)
				_build.box(base + Vector3(-11, tall * 0.5, 0), Vector3(9, tall, 6), ROCK)
				_build.box(base + Vector3(11, tall * 0.5, 0), Vector3(9, tall, 6), ROCK)
				_arch(base + up * tall * 0.55, Vector3.RIGHT, 15.0, tall * 0.4, 2.6, ROCK)
			"Whale bones":
				_build.column(base + Vector3(0, 0.5, -13), base + Vector3(0, 0.9, 11), 0.35, 0.6, PALE, 6)
				for rib in range(8):
					_arch(base + Vector3(0, 0.3, -8 + rib * 2.4), Vector3.RIGHT, 7.0 - absf(rib - 3.5) * 0.5, 4.2 - absf(rib - 3.5) * 0.3, 0.2, PALE)
				_build.rock(base + Vector3(0, 1.0, 14), Vector3(1.6, 1.1, 3.0), PALE, 51, 0.15)
			"Smoking chimneys":
				for stack in range(6):
					var out := Vector2.from_angle(stack * 2.4) * (3.0 + stack * 2.0)
					var foot := _ground(entry[1] + out.x, entry[2] + out.y)
					var tall := 16.0 - stack * 1.8
					_build.column(foot + Vector3.DOWN, foot + up * tall, 2.0, 0.7, Color(0.25, 0.15, 0.10, 0.0), 7)
					_glow(foot + up * (tall + 0.4), Color(1.0, 0.45, 0.12), 0.5, "Vent%d" % stack)
			"Collapsed sinkhole":
				for stone in range(11):
					var rim := Vector2.from_angle(TAU * stone / 12.0) * 24.0
					_build.rock(_ground(entry[1] + rim.x, entry[2] + rim.y), Vector3(5, 3 + stone % 4, 5), ROCK, 60 + stone, 0.4)
			"Broken cable station":
				_cable_station(base)
			"Leaning pinnacle":
				_build.column(base + Vector3.DOWN * 2, base + Vector3(14, minf(34.0, room), -4), 6.0, 1.0, ROCK, 7)
			"The great mushroom":
				var tall := minf(34.0, room)
				_build.column(base + Vector3.DOWN, base + up * tall * 0.85, 3.2, 2.0, Color(0.55, 0.52, 0.5, 0.0), 9)
				_build.rock(base + up * tall * 0.86, Vector3(15, 4.5, 15), Color(0.35, 0.12, 0.45, 0.0), 71, 0.1)
				_build.rock(base + up * tall * 0.93, Vector3(9, 3.5, 9), Color(0.50, 0.18, 0.55, 0.0), 72, 0.1)
				for spot in range(8):
					var rim := Vector2.from_angle(TAU * spot / 8.0) * 12.0
					_glow(base + Vector3(rim.x, tall * 0.80, rim.y), Color(0.35, 0.9, 0.85), 0.45, "Cap%d" % spot)
			"Stone needles":
				for needle in range(9):
					var out := Vector2.from_angle(needle * 2.4) * (needle * 3.4)
					var foot := _ground(entry[1] + out.x, entry[2] + out.y)
					var share: float = [0.95, 0.4, 0.75, 0.2, 0.85, 0.55, 0.3, 0.65, 0.15][needle]
					var tall := maxf(-foot.y - 2.0, 3.0) * share
					_build.column(foot + Vector3.DOWN, foot + Vector3(0, tall, 0), 0.9 + tall * 0.08, 0.2, ROCK, 5)
		_commit("Landmark " + name_of)


static func ship_at(index: int) -> String:
	return SHIPS[index % SHIPS.size()]


## One wreck. Older ones are broken in two; recent ones lie nearly whole.
func _wreck(at: Vector2, age: int, number: int) -> void:
	var kind := ship_at(number)
	var random := RandomNumberGenerator.new()
	random.seed = 900 + number
	var size: Array = SIZES[kind]
	var base := _ground(at.x, at.y)
	# Shrink to fit under the water where the site is shallow.
	var fit := minf(1.0, maxf(-base.y - 3.0, 3.0) / (size[3] + 2.0))
	var length: float = size[0] * fit
	var beam: float = size[1] * fit
	var hull: float = size[2] * fit
	var yaw := number * 2.1
	var along := Vector3(cos(yaw), 0, -sin(yaw))
	var broken := age < 2 or number % 3 == 0
	var cut := random.randf_range(0.42, 0.62) if broken else 1.0
	var pieces: Array = [[0.0, cut]]
	if broken:
		pieces.append([cut, 1.0])
	for piece in range(pieces.size()):
		var from: float = pieces[piece][0]
		var to: float = pieces[piece][1]
		var middle := (from + to) * 0.5
		var away := along * (middle - 0.5) * length
		var turn := yaw
		if piece == 1:
			# The bow section has come to rest apart and askew.
			away += along * beam * 0.55 + along.cross(Vector3.UP) * beam * random.randf_range(-0.7, 0.7)
			turn += random.randf_range(-0.4, 0.4)
		var heading := Vector3(cos(turn), 0, -sin(turn))
		var centre := base + away
		var half := heading * (to - from) * length * 0.5
		var rear := data.floor_y(centre.x - half.x, centre.z - half.z)
		var front := data.floor_y(centre.x + half.x, centre.z + half.z)
		centre.y = (rear + front) * 0.5 - hull * 0.18
		var pitch := clampf(atan2(front - rear, (to - from) * length), -0.3, 0.3)
		var roll := random.randf_range(0.08, 0.28) * (1.0 if random.randf() < 0.5 else -1.0)
		var frame := Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, pitch) * Basis(Vector3.RIGHT, roll), centre)
		if kind == "submarine":
			_sub_piece(frame, length * (to - from), hull * 0.5, HULLS[age])
		else:
			_hull(frame, from, to, middle, length, beam, hull, HULLS[age], random)
			_fittings(kind, frame, from, to, middle, length, beam, hull, fit, HULLS[age], random)
	_commit("Wreck%d_%s" % [number, kind], VIEW + length)
	# Wreckage strewn around the break.
	for scrap in range(int(length / 5.0) if broken else 3):
		var spot := at + Vector2(random.randf_range(-0.5, 0.5) * length, random.randf_range(-0.9, 0.9) * (beam + 6.0))
		_build.box(_ground(spot.x, spot.y) + Vector3.UP * 0.3,
			Vector3(random.randf_range(0.6, 3.0), random.randf_range(0.3, 1.1), random.randf_range(0.4, 1.6)) * fit,
			HULLS[age], Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.BACK, random.randf_range(-0.4, 0.4)))
	_build.commit(self, "Debris%d" % number, false, VIEW)
	if age == 2:
		_glow(base + Vector3.UP * (hull + 2.0 * fit), Color(1.0, 0.35, 0.15), 0.4, "Lamp%d" % number)


func _sub_piece(frame: Transform3D, length: float, radius: float, color: Color) -> void:
	var at := func(x: float, y: float) -> Vector3: return frame * Vector3(x * length, y * radius + radius, 0)
	_build.column(at.call(-0.5, 0), at.call(-0.25, 0), radius * 0.3, radius, color, 8)
	_build.column(at.call(-0.25, 0), at.call(0.3, 0), radius, radius, color, 8)
	_build.column(at.call(0.3, 0), at.call(0.5, 0), radius, radius * 0.25, color, 8)
	_build.box(at.call(-0.05, 1.4), Vector3(length * 0.2, radius * 1.1, radius), color, frame.basis)
	_build.column(at.call(-0.05, 1.9), at.call(-0.09, 3.0), radius * 0.1, radius * 0.07, color, 5)


## Half the deck width at a fraction of the way from stern (0) to bow (1).
func _half_beam(s: float, beam: float) -> float:
	return beam * 0.5 * lerpf(0.75, 1.0, minf(s / 0.15, 1.0)) * pow(clampf((1.0 - s) / 0.28, 0.02, 1.0), 0.7)


## The part of a ship's hull between two fractions of its length.
func _hull(frame: Transform3D, from: float, to: float, middle: float, length: float, beam: float, hull: float,
		color: Color, random: RandomNumberGenerator) -> void:
	var steps := maxi(ceili((to - from) * 12.0), 2)
	var rings: Array[PackedVector3Array] = []
	for step in range(steps + 1):
		var t := lerpf(from, to, float(step) / steps)
		var wide := _half_beam(t, beam)
		var x := (t - middle) * length
		var ring := PackedVector3Array()
		for corner: Vector2 in [Vector2(-1, 1), Vector2(-0.82, 0.3), Vector2(0, 0), Vector2(0.82, 0.3), Vector2(1, 1)]:
			var point := Vector3(x, corner.y * hull, corner.x * wide)
			# Torn plating where the hull parted.
			if (step == 0 and from > 0.0) or (step == steps and to < 1.0):
				point += Vector3(random.randf_range(-0.04, 0.04) * length, random.randf_range(-0.15, 0.1) * hull, 0)
			ring.append(point)
		rings.append(ring)
	var core := Vector3(0, hull * 0.55, 0)
	var keel := color.darkened(0.35)
	for step in range(steps):
		for side in range(5):
			var next := (side + 1) % 5
			var a := rings[step][side]
			var b := rings[step][next]
			var c := rings[step + 1][next]
			var d := rings[step + 1][side]
			var outward := (a + b + c + d) / 4.0 - Vector3((a.x + c.x) * 0.5, core.y, 0)
			var paint := color.lightened(0.08) if side == 4 else (keel if side == 1 or side == 2 else color)
			_build.quad(frame * a, frame * b, frame * c, frame * d, paint, frame.basis * outward)
	for end: int in [0, steps]:
		var ring := rings[end]
		var facing := frame.basis * (Vector3.LEFT if end == 0 else Vector3.RIGHT)
		var torn := (end == 0 and from > 0.0) or (end == steps and to < 1.0)
		for side in range(1, 4):
			_build.triangle(frame * ring[0], frame * ring[side], frame * ring[side + 1], Color(0.015, 0.012, 0.01, 0.0) if torn else color, facing)
		if torn:
			for rib in range(5):
				_build.column(frame * ring[rib], frame * (ring[rib] + Vector3((-1.0 if end == 0 else 1.0) * length * 0.05, 0.5, 0)),
					beam * 0.02, beam * 0.01, color, 4)


## Superstructure and gear. Each item belongs to whichever piece holds its spot.
func _fittings(kind: String, frame: Transform3D, from: float, to: float, middle: float, length: float, beam: float,
		hull: float, fit: float, color: Color, random: RandomNumberGenerator) -> void:
	var here := func(s: float) -> bool: return s >= from and s < to
	# A point at a fraction along the ship, height above the deck, and distance to the side.
	var at := func(s: float, up: float, side: float) -> Vector3:
		return frame * Vector3((s - middle) * length, hull + up * fit, side * fit)
	var block := func(s: float, up: float, side: float, size: Vector3, paint: Color) -> void:
		if here.call(s):
			_build.box(at.call(s, up, side), size * fit, paint, frame.basis)
	var pole := func(s: float, bottom: float, top: float, side: float, radius: float, paint: Color, lean := 0.0) -> void:
		if here.call(s):
			_build.column(at.call(s, bottom, side), at.call(s + lean / length, top, side), radius * fit, radius * 0.8 * fit, paint, 7)
	match kind:
		"tanker":
			block.call(0.12, 3.5, 0.0, Vector3(16, 7, 16), WHITE_PAINT)
			block.call(0.12, 8.0, 0.0, Vector3(9, 2.5, 18), WHITE_PAINT)
			pole.call(0.06, 6.0, 15.0, 0.0, 2.2, HULLS[1])
			for tank in range(6):
				var s := 0.28 + tank * 0.1
				pole.call(s, 0.0, 1.6, -4.5, 2.4, color.lightened(0.1))
				pole.call(s, 0.0, 1.6, 4.5, 2.4, color.lightened(0.1))
				block.call(s + 0.05, 1.0, 0.0, Vector3(length * 0.1 / fit, 0.8, 0.8), color.lightened(0.18))
			pole.call(0.6, 0.0, 12.0, 0.0, 0.5, color)
		"cargo":
			block.call(0.1, 3.5, 0.0, Vector3(10, 7, 11), WHITE_PAINT)
			pole.call(0.07, 7.0, 12.0, 0.0, 1.4, HULLS[1])
			for bay in range(7):
				var s := 0.24 + bay * 0.095
				for column in range(3):
					for level in range(random.randi_range(0, 3)):
						block.call(s, 1.3 + level * 2.6, (column - 1) * 4.0, Vector3(6.5, 2.5, 3.6), BOX_PAINT[random.randi() % BOX_PAINT.size()])
		"cruiser":
			block.call(0.45, 2.5, 0.0, Vector3(22, 5, 7), color.lightened(0.15))
			block.call(0.5, 7.0, 0.0, Vector3(9, 4, 5.5), color.lightened(0.15))
			pole.call(0.38, 5.0, 12.0, 0.0, 1.6, color)
			pole.call(0.3, 0.0, 9.0, 0.0, 1.4, color)
			pole.call(0.55, 9.0, 18.0, 0.0, 0.35, color)
			block.call(0.55, 14.0, 0.0, Vector3(0.5, 0.5, 8), color)
			for turret: float in [0.72, 0.82, 0.14]:
				var facing := 1.0 if turret > 0.5 else -1.0
				pole.call(turret, 0.0, 2.2, 0.0, 2.8, color.lightened(0.1))
				if here.call(turret):
					for barrel: float in [-0.8, 0.8]:
						_build.column(at.call(turret, 1.6, barrel), at.call(turret + facing * 9.0 / length, 2.2, barrel), 0.3 * fit, 0.24 * fit, color, 5)
		"research":
			block.call(0.62, 2.5, 0.0, Vector3(18, 5, 9), WHITE_PAINT)
			block.call(0.66, 6.5, 0.0, Vector3(9, 3, 8), WHITE_PAINT)
			if here.call(0.58):
				_build.rock(at.call(0.58, 9.8, 0.0), Vector3.ONE * 2.2 * fit, WHITE_PAINT, 77, 0.04)
			pole.call(0.7, 8.0, 15.0, 0.0, 0.3, WHITE_PAINT)
			# The A-frame over the stern and a deck crane.
			pole.call(0.05, 0.0, 9.0, -4.0, 0.45, BOX_PAINT[2], 3.0)
			pole.call(0.05, 0.0, 9.0, 4.0, 0.45, BOX_PAINT[2], 3.0)
			block.call(0.05 + 3.0 / length, 9.0, 0.0, Vector3(0.8, 0.8, 9), BOX_PAINT[2])
			pole.call(0.3, 0.0, 7.0, 3.5, 0.6, BOX_PAINT[2])
			pole.call(0.3, 7.0, 10.0, 3.5, 0.3, BOX_PAINT[2], 8.0)
			block.call(0.2, 1.2, -2.5, Vector3(5, 2.4, 3), BOX_PAINT[1])
		"trawler":
			block.call(0.62, 1.8, 0.0, Vector3(5, 3.6, 4), WHITE_PAINT)
			pole.call(0.58, 3.6, 5.5, 0.0, 0.5, HULLS[1])
			pole.call(0.45, 0.0, 8.0, 0.0, 0.22, color)
			pole.call(0.45, 5.0, 3.0, 0.0, 0.15, color, -7.0)
			pole.call(0.08, 0.0, 4.0, -2.4, 0.25, color)
			pole.call(0.08, 0.0, 4.0, 2.4, 0.25, color)
			block.call(0.08, 4.0, 0.0, Vector3(0.4, 0.4, 5.2), color)
			block.call(0.28, 0.7, 0.0, Vector3(3.5, 1.4, 3), color.darkened(0.3))
		"launch":
			block.call(0.55, 1.2, 0.0, Vector3(6, 2.4, 3.2), WHITE_PAINT)
			pole.call(0.55, 2.4, 6.0, 0.0, 0.14, WHITE_PAINT)
			block.call(0.55, 4.8, 0.0, Vector3(0.3, 0.3, 2.6), WHITE_PAINT)
			pole.call(0.1, 0.0, 3.5, -1.8, 0.2, BOX_PAINT[2], 2.0)
			pole.call(0.1, 0.0, 3.5, 1.8, 0.2, BOX_PAINT[2], 2.0)
			block.call(0.28, 0.6, 0.0, Vector3(2.2, 1.2, 2.2), BOX_PAINT[0])


## A large 1980s submarine lying east to west on the bare shelf. Walking inside it
## comes with the overhang itself.
func _great_wreck() -> void:
	var base := _ground(GREAT_WRECK.x, GREAT_WRECK.y)
	var color := Color(0.07, 0.08, 0.09, 0.0)
	var centre := base + Vector3.UP * 4.5
	var at := func(x: float, y: float) -> Vector3: return centre + Vector3(x, y, 0)
	_build.column(at.call(-48, 0), at.call(-34, 0), 1.2, 5.6, color, 12)
	_build.column(at.call(-34, 0), at.call(28, 0), 5.6, 5.6, color, 12)
	_build.column(at.call(28, 0), at.call(40, 0), 5.6, 4.2, color, 12)
	_build.rock(at.call(40, 0), Vector3(5, 4.2, 4.2), color, 81, 0.04)
	_build.box(at.call(2, 8.0), Vector3(15, 6, 4), color)
	_build.box(at.call(1, 10.2), Vector3(4, 0.5, 13), color)
	for mast in range(3):
		_build.column(at.call(-1 + mast * 3.0, 11), at.call(-1 + mast * 3.0, 15 - mast), 0.3, 0.25, color, 6)
	_build.box(at.call(-46, 2.5), Vector3(5, 6, 0.6), color)
	_build.box(at.call(-46, 0), Vector3(4, 0.5, 14), color)
	_build.box(at.call(15, 5.7), Vector3(34, 0.4, 4), Color(0.10, 0.11, 0.12, 0.0))
	_commit("GreatWreck", 900.0)
	_glow(at.call(3, 11.4), Color(1.0, 0.18, 0.1), 0.5, "GreatWreckLamp")
	var light := OmniLight3D.new()
	light.position = at.call(0, 16)
	light.light_color = Color(1.0, 0.4, 0.25)
	light.light_energy = 3.0
	light.omni_range = 45.0
	light.light_cull_mask = 1
	add_child(light)


## Where the cable was anchored before it crossed the chasm: a torn-up winch house.
func _cable_station(base: Vector3) -> void:
	var steel := Color(0.12, 0.13, 0.14, 0.0)
	var paint := Color(0.50, 0.30, 0.03, 0.0)
	var up := Vector3.UP
	_build.box(base + up * 0.4, Vector3(14, 1.6, 11), steel)
	# The winch drum between its two cheeks.
	for side: float in [-1.0, 1.0]:
		_build.box(base + Vector3(side * 3.4, 3.0, 0), Vector3(0.7, 4.4, 3.6), paint)
	_build.column(base + Vector3(-3.4, 3.4, 0), base + Vector3(3.4, 3.4, 0), 1.7, 1.7, steel, 10)
	# A mast with one leg torn out, leaning toward the drop.
	var head := base + Vector3(2.5, 12.0, -5.0)
	for foot: Vector3 in [Vector3(-5, 1, -3), Vector3(5, 1, -3), Vector3(-5, 1, 3)]:
		_build.column(base + foot, head, 0.4, 0.25, paint, 5)
	_build.column(base + Vector3(5, 1, 3), base + Vector3(7.5, 5.5, 5.0), 0.4, 0.35, paint, 5)
	_build.box(base + Vector3(-9, 0.8, 4), Vector3(6, 2.8, 4), steel, Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.35))
	_build.box(base + Vector3(8, 0.5, 6), Vector3(5, 0.5, 2.5), paint, Basis(Vector3.UP, -0.8) * Basis(Vector3.RIGHT, 0.2))
	_glow(head + up * 0.6, Color(1.0, 0.2, 0.08), 0.45, "StationLamp")


## A snapped end: along the floor to the lip, then hanging over the drop.
## `heading` is 1 when the drop lies north and -1 when it lies south.
func _loose_end(from: Vector2, heading: float, lift: float, label: String) -> void:
	var yellow := Color(0.75, 0.55, 0.05, 0.0)
	var previous := _ground(from.x, from.y) + Vector3.UP * lift
	var level := data.floor_y(from.x, -from.y)
	var north := from.y
	while absf(north - from.y) < 200.0:
		north += 6.0 * heading
		var next := _ground(from.x, north) + Vector3.UP * 0.35
		if next.y < level - 30.0:
			break
		_build.column(previous, next, 0.22, 0.22, yellow, 4)
		previous = next
	for drop: Vector3 in [Vector3(0.4, -3, -5), Vector3(1.0, -11, -2.5), Vector3(0.6, -13, -0.6), Vector3(1.8, -9, -0.2)]:
		var swung := Vector3(drop.x, drop.y, drop.z * heading)
		_build.column(previous, previous + swung, 0.22, 0.2, yellow, 4)
		previous += swung
	# Strands splayed where it parted.
	for strand in range(5):
		var out := Vector2.from_angle(strand * 1.26)
		_build.column(previous, previous + Vector3(out.x * 0.9, -1.4, out.y * 0.9), 0.07, 0.03, yellow, 3)
	_build.commit(self, label, false, VIEW)


## The half that leads on to the research base, as far as the cave mouth.
## WorldCave carries it on from there.
func _far_cable() -> void:
	var yellow := Color(0.75, 0.55, 0.05, 0.0)
	var first := Vector2(data.far_cable[0][0], data.far_cable[0][1])
	_loose_end(first, -1.0, 0.35, "FarCableLooseEnd")
	var previous := _ground(first.x, first.y) + Vector3.UP * 0.35
	for index in range(data.far_cable.size() - 1):
		var from := Vector2(data.far_cable[index][0], data.far_cable[index][1])
		var to := Vector2(data.far_cable[index + 1][0], data.far_cable[index + 1][1])
		var steps := ceili(from.distance_to(to) / 4.0)
		for step in range(1, steps + 1):
			var at := from.lerp(to, float(step) / steps)
			var next := _ground(at.x, at.y) + Vector3.UP * 0.4
			_build.column(previous, next, 0.22, 0.22, yellow, 4)
			previous = next
	_build.commit(self, "FarCable", false, VIEW)


## The survey cable on the seabed and its beacons. The far ones have failed.
func _cable() -> void:
	var black := Color(0.75, 0.55, 0.05, 0.0)
	var pieces := 0
	for index in range(data.cable.size() - 1):
		var from := Vector2(data.cable[index][0], data.cable[index][1])
		var to := Vector2(data.cable[index + 1][0], data.cable[index + 1][1])
		var steps := ceili(from.distance_to(to) / 6.0)
		var previous := _ground(from.x, from.y) + Vector3.UP * 0.35
		for step in range(1, steps + 1):
			var at := from.lerp(to, float(step) / steps)
			var next := _ground(at.x, at.y) + Vector3.UP * 0.35
			_build.column(previous, next, 0.22, 0.22, black, 4)
			previous = next
		_build.commit(self, "Cable%d" % pieces, false, 400.0)
		pieces += 1
	_loose_end(Vector2(data.cable[-1][0], data.cable[-1][1]), 1.0, 3.4, "CableLooseEnd")
	_far_cable()
	for index in range(1, data.cable.size() - 1):
		var foot := _ground(data.cable[index][0] + 2.0, data.cable[index][1])
		_build.column(foot, foot + Vector3.UP * 3.2, 0.3, 0.18, IRON, 6)
		_build.box(foot + Vector3.UP * 3.35, Vector3(0.8, 0.4, 0.8), IRON)
		_commit("Beacon%d" % index)
		if index <= 4:
			_glow(foot + Vector3.UP * 3.8, Color(1.0, 0.8, 0.25), 0.4, "BeaconLamp%d" % index)
