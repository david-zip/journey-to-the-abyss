class_name WorldRuins
extends Node3D
## Placeholders for what was left in the cavern: gear built to survive underwater (sealed
## cases, subsea floodlights, lift bags), thinning out with distance, then eldritch stonework that looks grown rather than built. None of it can
## be entered. Positions come from tools/cave_bake.py. All shapes and signs are
## original and generated here.

const STONE := Color(0.035, 0.045, 0.042, 0.0)
const STEEL := Color(0.16, 0.17, 0.18, 0.0)
const PAINT := Color(0.55, 0.32, 0.03, 0.0)
## Pressure cases and canisters: dull anodised metal with safety-orange fittings.
const CASE := Color(0.10, 0.12, 0.13, 0.0)
const ORANGE := Color(0.62, 0.17, 0.02, 0.0)
const SIGN := Color(0.30, 1.0, 0.55)
const VIEW := 420.0
## The arch pieces have their own random sequence, so the shapes stay put.
const SEED := 1931

var _build := BlockoutMesh.new()
var _signs := BlockoutMesh.new()
var _random := RandomNumberGenerator.new()
var _writing := BlockoutMesh.glow_material(SIGN, 0.55)
var _flickers: Array[OmniLight3D] = []
var _time := 0.0
var _growth: ShaderMaterial


func setup(meta: Dictionary, growth: ShaderMaterial) -> void:
	_growth = growth
	_random.seed = SEED
	for index in range(meta.sites.size()):
		var site: Array = meta.sites[index]
		var at := Vector3(site[1], site[2], -site[3])
		var turn := Basis(Vector3.UP, -deg_to_rad(site[4]))
		var label := "%s%d" % [String(site[0]).to_pascal_case(), index]
		match String(site[0]):
			"crates": _crates(at, turn)
			"sled": _sled(at, turn)
			"work_lamp": _lamp(at, false)
			"flicker_lamp": _lamp(at, true)
			"camp": _camp(at, turn)
			"stakes": _stakes(at)
			"rack": _rack(at, turn)
			"arch_half": _arch(at, turn.x, 34.0, 22.0, 2.4, 0.62)
			"ring": _ring(meta.ring)
			"fallen": _fallen(at, turn)
			"toppled_gear": _toppled(at, turn)
			"drone": _drone(at, turn)
			"stone": _carved_stone(at, turn)
			"log": _log(at)
		_build.commit(self, label, true, VIEW)
		_signs.commit(self, label + "Signs", false, VIEW, _writing)
	_shaft(meta.writing)
	# A weak, wrong light where the hybrids lie, at the head of the way down.
	_light(Vector3(-214, -366, -3196), Color(0.75, 0.45, 0.40), 1.1, 34.0)
	_light(Vector3(-204, -418, -3300), Color(0.55, 0.65, 0.40), 1.0, 30.0)


## The writing swells and fades unevenly, and failing lamps stutter.
func _process(delta: float) -> void:
	_time += delta
	var breath := 0.42 + 0.20 * sin(_time * 0.9) + 0.08 * sin(_time * 2.3 + 1.7)
	_writing.albedo_color = Color(SIGN.r * breath, SIGN.g * breath, SIGN.b * breath)
	# What grows near the stones breathes with the writing.
	_growth.set_shader_parameter(&"breath", breath)
	for index in range(_flickers.size()):
		var wave := sin(_time * 13.0 + index * 4.0) + sin(_time * 5.3 + index)
		_flickers[index].light_energy = 0.15 if wave > 1.1 else 2.2


## One limb: a tapering, knuckled, wandering length of black stone from the floor.
## `reach` is how far along the curve it gets before it is broken off.
func _limb(foot: Vector3, bend: Vector3, tip: Vector3, thick: float, reach: float, inward: Vector3) -> void:
	var steps := 12
	var previous := foot + Vector3.DOWN * 2.0
	var wide := thick * 1.5
	var side := (tip - foot).cross(Vector3.UP).normalized()
	var phase := _random.randf_range(0.0, TAU)
	var last := int(steps * reach)
	for step in range(1, last + 1):
		var t := float(step) / steps
		var point := foot.lerp(bend, t).lerp(bend.lerp(tip, t), t)
		point += side * sin(t * 9.0 + phase) * thick * 0.9 * t
		var knuckle := 1.0 + (0.35 if step % 3 == 0 else 0.0)
		var radius := lerpf(thick, thick * 0.25, t) * knuckle
		_build.column(previous, point, wide, radius, STONE, 5)
		# A hooked spur on the outside, curling back the wrong way.
		if step % 3 == 0 and step < steps - 1:
			var out := (-inward + Vector3.UP * _random.randf_range(-0.2, 0.8) + side * _random.randf_range(-0.7, 0.7)).normalized()
			var elbow := point + out * radius * 3.2
			_build.column(point, elbow, radius * 0.55, radius * 0.28, STONE, 4)
			_build.column(elbow, elbow + (Vector3.DOWN + out * 0.3) * radius * 2.0, radius * 0.28, 0.02, STONE, 3)
		if step > 1 and step < last and step % 2 == 0:
			_sign((previous + point) * 0.5 + inward * (maxf(wide, radius) + 0.12), inward, minf(radius * 1.5, 2.7))
		previous = point
		wide = radius
	if reach < 1.0:
		# The broken end, and what fell from it.
		for chunk in range(5):
			var drop := foot + (tip - foot) * _random.randf_range(0.2, 0.7)
			drop.y = foot.y + _random.randf_range(0.0, 1.2)
			var size := thick * _random.randf_range(0.4, 0.9)
			_build.rock(drop, Vector3(size * 1.6, size * 0.8, size), STONE, chunk + 3, 0.3, _random.randf_range(0.0, TAU))


## Two limbs that lean together and miss each other. `broken` below 1 snaps one short.
func _arch(centre: Vector3, along: Vector3, span: float, height: float, thick: float, broken := 1.0) -> void:
	var across := along.cross(Vector3.UP).normalized()
	for side: float in [-1.0, 1.0]:
		var foot := centre + along * side * span * 0.5
		var bend := foot + Vector3.UP * height * 1.5 + along * side * span * 0.18
		var tip := centre + Vector3.UP * height * (1.0 + side * 0.09) - along * side * span * 0.09 + across * side * thick * 1.6
		_limb(foot, bend, tip, thick, broken if side > 0.0 else 1.0, -along * side)


## A sign: a few strokes between points of a skewed lattice, with a hooked tail.
## `facing` is the way it can be read from.
func _sign(at: Vector3, facing: Vector3, size: float) -> void:
	var right := facing.cross(Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := right.cross(facing).normalized()
	var point := func(index: int) -> Vector3:
		var column := index % 3 - 1
		var row := index / 3 - 1
		return at + (right * (column + row * 0.35) + up * row * 1.2) * size * 0.45
	var from := _random.randi_range(0, 8)
	for stroke in range(_random.randi_range(3, 5)):
		var to := (from + _random.randi_range(1, 7)) % 9
		_signs.column(point.call(from), point.call(to), size * 0.06, size * 0.035, Color.WHITE, 3)
		from = to
	var end: Vector3 = point.call(from)
	_signs.column(end, end + (right * _random.randf_range(-0.6, 0.6) - up * 0.5) * size, size * 0.045, 0.01, Color.WHITE, 3)


## The cathedral: seven arches' worth of limbs round a leaning stone, with the
## scaffolding of the people who were copying it down.
func _ring(footings: Array) -> void:
	var feet: Array[Vector3] = []
	for entry: Array in footings:
		feet.append(Vector3(entry[0], entry[1], -entry[2]))
	var middle := Vector3.ZERO
	for foot in feet:
		middle += foot / feet.size()
	for index in range(feet.size()):
		var foot := feet[index]
		var inward := Vector3(middle.x - foot.x, 0, middle.z - foot.z).normalized()
		var height := 26.0 + float((index * 17) % 19)
		var broken := 0.55 if index == 2 or index == 5 else 1.0
		var tip := foot + inward * 27.0 + Vector3.UP * height + inward.cross(Vector3.UP) * (7.0 if index % 2 else -4.0)
		_limb(foot, foot + Vector3.UP * height * 1.5 - inward * 5.0, tip, 3.0, broken, inward)
		_build.commit(self, "RingLimb%d" % index, true, VIEW)
		_signs.commit(self, "RingSigns%d" % index, false, VIEW, _writing)
	# The leaning stone at the centre, written on every face.
	var base := Vector3(middle.x, middle.y - 6.0, middle.z)
	var head := base + Vector3(4.0, 27.0, -2.0)
	_build.column(base, head, 4.6, 1.4, STONE, 5)
	for row in range(9):
		var t := 0.2 + row * 0.085
		var radius := lerpf(4.6, 1.4, t)
		for face in range(5):
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * face / 5.0 + row * 0.2)
			_sign(base.lerp(head, t) + out * (radius + 0.12), out, 1.5)
	# Scaffolding against the two limbs nearest the way in, which is to the west.
	for index in [3, 4]:
		var foot := feet[index]
		var stand := foot + Vector3(middle.x - foot.x, 0, middle.z - foot.z).normalized() * 7.0
		stand.y = foot.y
		for corner: Vector3 in [Vector3(-3, 0, -2), Vector3(3, 0, -2), Vector3(3, 0, 2), Vector3(-3, 0, 2)]:
			_build.column(stand + corner + Vector3.DOWN * 2, stand + corner + Vector3.UP * 13, 0.18, 0.18, PAINT, 4)
		for level: float in [4.0, 8.5, 13.0]:
			_build.box(stand + Vector3.UP * level, Vector3(6.6, 0.25, 4.6), STEEL)
		_build.column(stand + Vector3(-3, 0, -2), stand + Vector3(3, 8.5, -2), 0.12, 0.12, PAINT, 4)
	var flood := feet[3].lerp(middle, 0.45)
	_lamp(flood, true, 55.0)
	_light(base.lerp(head, 0.5) + Vector3(0, 0, 7), SIGN, 1.4, 45.0)
	for index in range(3):
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 3.0 + 0.7)
		_light(Vector3(middle.x, middle.y + 6.0, middle.z) + out * 28.0, SIGN, 0.9, 40.0)


func _fallen(at: Vector3, turn: Basis) -> void:
	var along := turn.x
	var previous := at - along * 16.0 + Vector3.UP * 1.0
	for piece in range(5):
		var next := previous + along * 6.0 + Vector3(0, _random.randf_range(-0.8, 1.2), _random.randf_range(-1.6, 1.6))
		# Leave gaps where it shattered.
		if piece != 2:
			var radius := _random.randf_range(1.4, 2.3)
			_build.column(previous, next, radius, radius * 0.8, STONE, 5)
			_sign((previous + next) * 0.5 + Vector3.UP * (radius + 0.1), Vector3.UP, 1.1)
		previous = next


func _carved_stone(at: Vector3, turn: Basis) -> void:
	_build.column(at + Vector3.DOWN, at + Vector3.UP * 6.5, 2.2, 1.5, STONE, 5)
	_build.rock(at + Vector3.UP * 7.2, Vector3(2.0, 1.1, 2.0), STONE, 9, 0.35)
	for row in range(4):
		_sign(at + Vector3.UP * (1.6 + row * 1.3) + turn.z * (2.1 - row * 0.15), turn.z, 0.9)
	_light(at + turn.z * 4.0 + Vector3.UP * 4.0, SIGN, 1.0, 18.0)


## Signs on the walls of the way down, thicker the deeper it goes.
func _shaft(spots: Array) -> void:
	for entry: Array in spots:
		var at := Vector3(entry[0], entry[1], -entry[2])
		_sign(at, Vector3(entry[3], entry[4], -entry[5]).normalized(), _random.randf_range(1.2, 2.4))
	_signs.commit(self, "ShaftSigns", false, VIEW, _writing)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_cull_mask = 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 220.0
	light.distance_fade_length = 80.0
	add_child(light)
	return light


## A subsea floodlight on a weighted frame, cabled to its battery canister.
func _lamp(at: Vector3, failing: bool, reach := 30.0) -> void:
	_build.box(at + Vector3.UP * 0.15, Vector3(1.8, 0.3, 1.4), STEEL)
	var head := at + Vector3.UP * 2.4
	for side: float in [-0.65, 0.65]:
		_build.column(at + Vector3(side, 0.2, 0), head + Vector3(side, 0, 0), 0.09, 0.09, ORANGE, 5)
	_build.column(head + Vector3(-0.7, 0, 0), head + Vector3(0.7, 0, 0), 0.07, 0.07, ORANGE, 5)
	# The round pressure housing, with a thick rim round the port.
	_build.column(head + Vector3(0, 0, -0.5), head + Vector3(0, 0, 0.3), 0.3, 0.5, CASE, 10)
	_build.column(head + Vector3(0, 0, 0.3), head + Vector3(0, 0, 0.45), 0.58, 0.58, STEEL, 10)
	var lens := BlockoutMesh.new()
	lens.column(head + Vector3(0, 0, 0.45), head + Vector3(0, 0, 0.5), 0.42, 0.42, Color.WHITE, 10)
	lens.commit(self, "Lens", false, VIEW, BlockoutMesh.glow_material(Color(1.0, 0.92, 0.7), 1.0))
	var pod := at + Vector3(2.2, 0.4, -1.4)
	_canister(pod, Basis(Vector3.UP, 0.5), 1.4, 0.38)
	_build.column(head + Vector3(0, 0, -0.5), at + Vector3(0.6, 0.15, -1.2), 0.05, 0.05, STEEL, 4)
	_build.column(at + Vector3(0.6, 0.15, -1.2), pod, 0.05, 0.05, STEEL, 4)
	var light := _light(head + Vector3(0, 0.1, 1.0), Color(1.0, 0.9, 0.68), 2.2, reach)
	if failing:
		_flickers.append(light)


## A sealed canister lying down: domed ends held by bolted collars.
func _canister(at: Vector3, turn: Basis, length: float, radius: float) -> void:
	var half := turn.x * length * 0.5
	_build.column(at - half, at + half, radius, radius, CASE, 10)
	for end: float in [-1.0, 1.0]:
		_build.column(at + half * end * 0.86, at + half * end, radius * 1.16, radius * 1.16, ORANGE, 10)
		_build.column(at + half * end, at + half * end * 1.18, radius * 0.9, radius * 0.3, STEEL, 10)


## A watertight transport case: lid seam, strapped bands and lifting handles.
func _case(at: Vector3, turn: Basis) -> void:
	_build.box(at, Vector3(1.7, 1.0, 1.1), CASE, turn)
	_build.box(at + turn * Vector3(0, 0.2, 0), Vector3(1.76, 0.1, 1.16), STEEL, turn)
	for x: float in [-0.55, 0.55]:
		_build.box(at + turn * Vector3(x, 0, 0), Vector3(0.14, 1.06, 1.18), ORANGE, turn)
	for end: float in [-0.95, 0.95]:
		_build.box(at + turn * Vector3(end, 0.05, 0), Vector3(0.1, 0.12, 0.5), STEEL, turn)


## An open steel basket for lowering loose gear.
func _basket(at: Vector3, turn: Basis) -> void:
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.0, 1.0]:
			_build.column(at + turn * Vector3(x, 0, z), at + turn * Vector3(x, 1.3, z), 0.08, 0.08, ORANGE, 4)
	for y: float in [0.1, 1.3]:
		for z: float in [-1.0, 1.0]:
			_build.box(at + turn * Vector3(0, y, z), Vector3(3.1, 0.12, 0.12), ORANGE, turn)
		for x: float in [-1.5, 1.5]:
			_build.box(at + turn * Vector3(x, y, 0), Vector3(0.12, 0.12, 2.0), ORANGE, turn)
	_canister(at + turn * Vector3(-0.2, 0.45, -0.4), turn, 2.0, 0.3)
	_canister(at + turn * Vector3(0.3, 0.45, 0.45), turn, 1.7, 0.3)


## A lift bag still straining at its strap, as used to float heavy parts into place.
func _lift_bag(at: Vector3, height: float) -> void:
	_case(at + Vector3.UP * 0.5, Basis.IDENTITY)
	var bag := at + Vector3.UP * height
	_build.column(at + Vector3.UP, bag, 0.05, 0.05, STEEL, 4)
	_build.column(bag, bag + Vector3.UP * 1.1, 0.2, 1.1, ORANGE, 9)
	_build.rock(bag + Vector3.UP * 1.5, Vector3(1.2, 0.9, 1.2), ORANGE, 7, 0.06)


func _crates(at: Vector3, turn: Basis) -> void:
	_case(at + turn * Vector3(0, 0.5, 0), turn)
	_case(at + turn * Vector3(2.0, 0.5, 0.4), turn * Basis(Vector3.UP, 0.3))
	_case(at + turn * Vector3(0.9, 1.55, 0.1), turn * Basis(Vector3.UP, -0.15))
	_canister(at + turn * Vector3(-0.3, 0.45, 2.0), turn * Basis(Vector3.UP, 0.7), 2.4, 0.45)


## A cargo sled: runners, a bed, and lashed-down pipe and canisters.
func _sled(at: Vector3, turn: Basis) -> void:
	for side: float in [-1.0, 1.0]:
		_build.box(at + turn * Vector3(side * 1.4, 0.2, 0), Vector3(0.25, 0.35, 6.0), STEEL, turn)
		_build.box(at + turn * Vector3(side * 1.4, 1.0, 2.8), Vector3(0.2, 1.6, 0.2), ORANGE, turn)
	_build.box(at + turn * Vector3(0, 0.7, 0), Vector3(2.9, 0.2, 5.2), PAINT, turn)
	for pipe in range(3):
		var x := -1.0 + pipe * 0.6
		_build.column(at + turn * Vector3(x, 1.1, -2.5), at + turn * Vector3(x, 1.1, 2.5), 0.26, 0.26, STEEL, 6)
	_canister(at + turn * Vector3(0.95, 1.25, 0), turn * Basis(Vector3.UP, PI / 2.0), 3.0, 0.42)
	for z: float in [-1.6, 1.6]:
		_build.box(at + turn * Vector3(0, 1.4, z), Vector3(2.9, 0.1, 0.18), ORANGE, turn)


## The staging point: a winch on its skid, cable drums, stacked pipe, a basket, a
## power module and lift bags. Everything is built to sit on the seabed.
func _camp(at: Vector3, turn: Basis) -> void:
	_build.box(at + turn * Vector3(0, 0.4, 0), Vector3(4.0, 1.0, 3.0), STEEL, turn)
	_build.column(at + turn * Vector3(-1.6, 1.8, 0), at + turn * Vector3(1.6, 1.8, 0), 0.9, 0.9, PAINT, 8)
	for drum in range(3):
		var spot := at + turn * Vector3(-6.0 + drum * 2.8, 1.3, 5.0)
		_build.column(spot + turn * Vector3(-0.8, 0, 0), spot + turn * Vector3(0.8, 0, 0), 0.8, 0.8, CASE, 10)
		for end: float in [-0.9, 0.9]:
			_build.column(spot + turn * Vector3(end - 0.1, 0, 0), spot + turn * Vector3(end + 0.1, 0, 0), 1.3, 1.3, STEEL, 12)
	for row in range(3):
		for pipe in range(4 - row):
			var offset := Vector3(5.5 + pipe * 0.8 + row * 0.4, 0.4 + row * 0.7, -4.0)
			_build.column(at + turn * offset, at + turn * (offset + Vector3(0, 0, 8)), 0.4, 0.4, STEEL, 6)
	_crates(at + turn * Vector3(-7, 0, -3), turn)
	_basket(at + turn * Vector3(0, 0, -7), turn)
	# The power module: a frame full of battery canisters.
	var power := at + turn * Vector3(6.5, 0, 6.0)
	_build.box(power + Vector3.UP * 0.2, Vector3(3.2, 0.4, 2.4), ORANGE, turn)
	for row in range(2):
		for item in range(3):
			_canister(power + turn * Vector3(0, 0.75 + row * 0.75, -0.75 + item * 0.75), turn, 2.6, 0.32)
	_lift_bag(at + turn * Vector3(-4, 0, -9), 7.0)


## Survey stakes in a loose grid.
func _stakes(at: Vector3) -> void:
	for column in range(4):
		for row in range(3):
			var foot := at + Vector3(column * 4.0 - 6.0, 0, row * 4.0 - 4.0)
			_build.column(foot + Vector3.DOWN * 1.5, foot + Vector3.UP * 1.8, 0.08, 0.08, STEEL, 4)
			_build.box(foot + Vector3.UP * 1.9, Vector3(0.45, 0.3, 0.06), PAINT)


func _rack(at: Vector3, turn: Basis) -> void:
	for shelf in range(3):
		_build.box(at + Vector3.UP * (0.5 + shelf * 0.9), Vector3(4.0, 0.12, 1.0), STEEL, turn)
		for jar in range(5):
			var foot := at + turn * Vector3(-1.6 + jar * 0.8, 0.56 + shelf * 0.9, 0)
			# Sealed core-sample tubes with screw caps.
			_build.column(foot, foot + Vector3.UP * 0.55, 0.2, 0.2, CASE, 8)
			_build.column(foot + Vector3.UP * 0.55, foot + Vector3.UP * 0.68, 0.23, 0.23, ORANGE, 8)
	for side: float in [-2.0, 2.0]:
		_build.column(at + turn * Vector3(side, -0.8, 0), at + turn * Vector3(side, 2.5, 0), 0.1, 0.1, PAINT, 4)


## Gear abandoned in a hurry: a frame on its side, spilled crates, a dead lamp.
func _toppled(at: Vector3, turn: Basis) -> void:
	_build.box(at + turn * Vector3(0, 1.0, 0), Vector3(5.0, 1.6, 2.6), STEEL, turn * Basis(Vector3.BACK, 0.5))
	for item in range(4):
		var offset := Vector3(_random.randf_range(-6, 6), 0.5, _random.randf_range(-5, 5))
		_case(at + turn * offset, Basis(Vector3(1, 0.4, 0.3).normalized(), _random.randf_range(-0.9, 0.9)))
	_build.column(at + turn * Vector3(3, 0.3, 3), at + turn * Vector3(7, 0.6, 4), 0.1, 0.08, PAINT, 4)


## A lost survey drone, nose down on the end of its snapped tether, still blinking.
func _drone(at: Vector3, turn: Basis) -> void:
	var tilt := turn * Basis(Vector3.RIGHT, -0.5)
	_build.rock(at + Vector3.UP * 0.9, Vector3(0.8, 0.6, 1.4), PAINT, 4, 0.05)
	for side: float in [-1.0, 1.0]:
		_build.box(at + Vector3.UP * 1.0 + tilt * Vector3(side * 1.2, 0, 0.6), Vector3(1.4, 0.1, 0.7), STEEL, tilt)
	_build.column(at + Vector3.UP * 1.2, at + turn * Vector3(1.0, 0.15, 5.0), 0.06, 0.06, ORANGE, 4)
	_flickers.append(_light(at + Vector3.UP * 2.2, Color(1.0, 0.25, 0.15), 2.2, 14.0))


## A researcher's log, sealed in a data pod with a locator lamp.
func _log(at: Vector3) -> void:
	_canister(at + Vector3.UP * 0.4, Basis(Vector3.UP, 0.6), 0.9, 0.3)
	_build.column(at + Vector3.UP * 0.65, at + Vector3.UP * 1.05, 0.05, 0.05, STEEL, 5)
	_flickers.append(_light(at + Vector3.UP * 1.4, Color(0.4, 0.8, 1.0), 2.2, 9.0))
