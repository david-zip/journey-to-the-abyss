class_name StationGrounds
extends Node3D
## The seabed round the station in the walk test: growth, left-behind gear and an
## excavation of eldritch stonework north of the main office. The plant shapes are
## WorldGrowth's and the gear and stonework WorldRuins', reused without changing them.

## Colours: calm blue, amber and violet; near the stones the writing's green.
const CALM: Array[Color] = [Color(0.25, 0.65, 1.0), Color(1.0, 0.62, 0.2), Color(0.65, 0.4, 1.0)]
const WRONG := Color(0.30, 0.95, 0.55)
## Kind: how often, smallest, largest. No hybrids: those belong to the temple.
const FLORA: Dictionary = {
	"polyps": [3.0, 0.8, 2.0], "anemone": [2.0, 0.8, 2.2], "fungus": [2.0, 0.8, 2.2], "pods": [1.5, 0.9, 2.4],
	"crystals": [1.0, 0.8, 2.8], "veins": [1.0, 1.0, 2.2], "kelp": [2.0, 3.0, 9.0], "lantern": [1.0, 2.0, 5.0],
	"coil": [0.7, 2.0, 4.5], "toadstool": [0.5, 3.5, 10.0],
}
const STEP := 4.6
const REACH := 28.0
## The excavation, in metres from the hub (east, south), and the ground kept open for
## the view of it from the office.
const DIG := Vector2(0, -100)
const VIEWSHED := Rect2(-24, -140, 48, 69)
## Metres east and south of the hub that growth may be scattered over.
const SPREAD := Rect2(-100, -130, 180, 200)
## Left-behind gear as [what, east, south, degrees].
const GEAR: Array = [
	["camp", -50, 58, 20], ["sled", -16, 52, 75], ["crates", 15, 54, -30], ["dead_lamp", -8, 64, 0],
	["basket", -48, 38, 40], ["lift_bag", 52, 22, 0], ["rack", 58, -8, 15], ["canister", 54, -52, 60],
	["toppled", 24, -60, 10], ["drone", -50, -50, 130], ["basket", -76, 2, -20], ["stakes", -80, -44, 0],
	["crates", 56, -22, 55], ["sled", 46, 46, -60], ["dead_lamp", -80, 34, 0], ["canister", -26, -66, -15],
	["crates", -66, -40, 100], ["lift_bag", -40, 56, 0], ["rack", 20, -76, -40], ["toppled", 32, 60, 150],
	["canister", 14, -50, 20], ["crates", -44, 22, 5],
]

var growth := WorldGrowth.new()
var ruins := WorldRuins.new()
var gear_built := 0
## Plants by kind, for checks.
var planted: Dictionary = {}

var _random := RandomNumberGenerator.new()
var _pending: Dictionary = {}
var _origin: Vector3
## Metres from a point to the nearest room or corridor edge.
var _clearance: Callable


func setup(origin: Vector3, clearance: Callable) -> void:
	_origin = origin
	_clearance = clearance
	_random.seed = 77
	growth.name = "Growth"
	add_child(growth)
	growth.material.shader = WorldGrowth.SHADER
	growth.material.set_shader_parameter(&"clip_to_sub", false)
	growth._random.seed = 4471
	ruins.name = "Ruins"
	ruins._growth = growth.material
	ruins._random.seed = WorldRuins.SEED
	add_child(ruins)
	_scatter()
	_gear()
	_excavation()


## A plant at a point on the seabed. Call `finish` once all are placed.
func plant(kind: String, at: Vector3, size: float, color: Color, held := 0.0) -> void:
	var cell := Vector3i(floori(at.x / WorldGrowth.CELL), 0, floori(at.z / WorldGrowth.CELL))
	var key := [kind, cell]
	if not _pending.has(key):
		_pending[key] = []
	(_pending[key] as Array).append([at.x, at.y, at.z, 0.0, 1.0, 0.0, size, color.r, color.g, color.b, held, _random.randf()])
	planted[kind] = int(planted.get(kind, 0)) + 1


## A kind picked by how common it is, at a size within its range.
func plant_any(at: Vector3, color: Color, largest := INF, kinds: Array = []) -> void:
	var names: Array = FLORA.keys() if kinds.is_empty() else kinds
	var total := 0.0
	for kind: String in names:
		total += FLORA[kind][0]
	var pick := _random.randf() * total
	for kind: String in names:
		pick -= FLORA[kind][0]
		if pick <= 0.0:
			var size := minf(_random.randf_range(FLORA[kind][1], FLORA[kind][2]), largest)
			# Giant mushrooms are solid: keep their caps off the walls.
			if kind == "toadstool" and float(_clearance.call(at)) < size * 0.5 + 1.0:
				kind = "polyps"
				size = 1.2
			plant(kind, at, size, color)
			return


func finish() -> void:
	var shapes: Dictionary = {}
	for key: Array in _pending:
		var kind: String = key[0]
		if not shapes.has(kind):
			shapes[kind] = growth._shape(kind)
		growth._plant(kind, shapes[kind], _pending[key])
	_pending.clear()


func _scatter() -> void:
	var east := SPREAD.position.x
	while east < SPREAD.end.x:
		var south := SPREAD.position.y
		while south < SPREAD.end.y:
			var offset := Vector2(east + _random.randf_range(-2.0, 2.0), south + _random.randf_range(-2.0, 2.0))
			south += STEP
			var at := _origin + Vector3(offset.x, 0, offset.y)
			var away: float = _clearance.call(at)
			# Keep the office view and the walk from the start to the hatch open.
			var approach := absf(offset.x) < 5.0 and offset.y > 36.0
			if away < 2.0 or away > REACH or approach or VIEWSHED.has_point(offset) or _random.randf() < 0.18:
				continue
			var color := CALM[_random.randi() % CALM.size()]
			plant_any(at, color)
			for extra in range(_random.randi_range(0, 2)):
				var near := at + Vector3(_random.randf_range(-2.0, 2.0), 0, _random.randf_range(-2.0, 2.0))
				if float(_clearance.call(near)) > 1.8:
					plant_any(near, color, 2.0, ["polyps", "anemone", "fungus", "veins"])
		east += STEP


func _gear() -> void:
	for entry: Array in GEAR:
		var at := _origin + Vector3(entry[1], 0, entry[2])
		if float(_clearance.call(at)) < 3.0:
			continue
		_place(entry[0], at, Basis(Vector3.UP, deg_to_rad(entry[3])))
		gear_built += 1


func _place(what: String, at: Vector3, turn: Basis) -> void:
	match what:
		"camp": ruins._camp(at, turn)
		"sled": ruins._sled(at, turn)
		"crates": ruins._crates(at, turn)
		"basket": ruins._basket(at, turn)
		"lift_bag": ruins._lift_bag(at, 6.0)
		"rack": ruins._rack(at, turn)
		"canister": ruins._canister(at + Vector3.UP * 0.5, turn, 2.6, 0.5)
		"toppled": ruins._toppled(at, turn)
		"drone": ruins._drone(at, turn)
		"stakes": ruins._stakes(at)
		"dead_lamp":
			# A floodlight whose battery has died: the frame, no light.
			var before := ruins.get_child_count()
			ruins._lamp(at, false)
			for index in range(before, ruins.get_child_count()):
				(ruins.get_child(index) as Node3D).visible = false
	_commit("Gear_%s%d" % [what, gear_built])


func _commit(label: String) -> void:
	ruins._build.commit(ruins, label, true, WorldRuins.VIEW)
	ruins._signs.commit(ruins, label + "Signs", false, WorldRuins.VIEW, ruins._writing)


## Black stonework half out of the silt, with the diggers' grid, scaffold and lifting
## gear round it. Tallest at the back, so it reads from the office windows.
func _excavation() -> void:
	var centre := _origin + Vector3(DIG.x, 0, DIG.y)
	# Offsets below are as seen from +x; the office is to the south.
	var face := Basis(Vector3.UP, -PI / 2.0)
	var at := func(offset: Vector3) -> Vector3: return centre + face * offset
	ruins._arch(at.call(Vector3(-8, 0, 0)), face * Vector3.BACK, 22.0, 15.0, 1.7)
	ruins._arch(at.call(Vector3(-22, 0, -12)), face * Vector3(0.4, 0, 1).normalized(), 14.0, 9.0, 1.1, 0.55)
	ruins._arch(at.call(Vector3(-17, 0, 15)), face * Vector3(-0.3, 0, 1).normalized(), 11.0, 7.0, 0.9)
	_commit("DigArches")
	ruins._carved_stone(at.call(Vector3(3, -1.5, -9)), face * Basis(Vector3.UP, PI / 2.0))
	ruins._carved_stone(at.call(Vector3(-3, -3.0, 8)), face * Basis(Vector3.UP, PI / 2.0 + 0.3))
	_commit("DigStones")
	ruins._fallen(at.call(Vector3(8, -0.8, 6)), face * Basis(Vector3.UP, 1.1))
	_commit("DigFallen")
	# The survey grid: stakes joined by lines.
	var steel := WorldRuins.STEEL
	for column in range(5):
		for row in range(7):
			var foot := Vector3(-2.0 + column * 3.5, 0, -10.5 + row * 3.5)
			ruins._build.column(at.call(foot), at.call(foot + Vector3.UP * 1.1), 0.07, 0.07, steel, 4)
			if column < 4:
				ruins._build.column(at.call(foot + Vector3.UP), at.call(foot + Vector3(3.5, 1.0, 0)), 0.025, 0.025, WorldRuins.PAINT, 3)
			if row < 6:
				ruins._build.column(at.call(foot + Vector3.UP), at.call(foot + Vector3(0, 1.0, 3.5)), 0.025, 0.025, WorldRuins.PAINT, 3)
	_commit("DigGrid")
	# Spoil heaped along both sides of the cut.
	for side: float in [-1.0, 1.0]:
		for heap in range(9):
			var spot: Vector3 = at.call(Vector3(-16.0 + heap * 3.6, 0.2, side * _random.randf_range(18.0, 21.0)))
			ruins._build.rock(spot, Vector3(2.4, _random.randf_range(0.9, 2.2), 2.4), Color(0.09, 0.10, 0.09, 0.6), heap + int(side) * 20, 0.3)
	_commit("DigSpoil")
	# Scaffold against the great arch's nearer foot.
	var stand := Vector3(-4, 0, -11)
	for corner: Vector3 in [Vector3(-2, 0, -2), Vector3(2, 0, -2), Vector3(2, 0, 2), Vector3(-2, 0, 2)]:
		ruins._build.column(at.call(stand + corner), at.call(stand + corner + Vector3.UP * 9.0), 0.15, 0.15, WorldRuins.PAINT, 4)
	for level: float in [3.0, 6.0, 9.0]:
		ruins._build.box(at.call(stand + Vector3.UP * level), Vector3(4.4, 0.18, 4.4), steel)
	_commit("DigScaffold")
	ruins._lift_bag(at.call(Vector3(10, 0, -8)), 5.0)
	ruins._crates(at.call(Vector3(15, 0, 12)), face * Basis(Vector3.UP, 2.0))
	ruins._rack(at.call(Vector3(16, 0.8, -13)), face * Basis(Vector3.UP, PI / 2.0))
	ruins._sled(at.call(Vector3(19, 0, 6)), face * Basis(Vector3.UP, 0.4))
	_commit("DigGear")
	ruins._lamp(at.call(Vector3(13, 0, -2)), true, 26.0)
	_commit("DigLamp")
	# The writing's own light on the stones.
	for spot: Vector3 in [Vector3(-3, 7, -6), Vector3(-5, 11, 5), Vector3(-20, 5, -10), Vector3(2, 4, 3), Vector3(-15, 4, 14)]:
		ruins._light(at.call(spot), WorldRuins.SIGN, 2.2, 20.0)
	# What grows here is held by the stones: larger, coiled and green.
	for index in range(60):
		var spot: Vector3 = at.call(Vector3(_random.randf_range(-24.0, 12.0), 0, _random.randf_range(-20.0, 20.0)))
		if index % 3 == 0:
			plant("coil", spot, _random.randf_range(1.5, 4.5), WRONG, 0.85)
		else:
			plant("veins", spot, _random.randf_range(1.2, 2.8), WRONG, 0.85)
