class_name WorldData
extends RefCounted
## The baked seabed from tools/world_map.py: a height and a biome every few metres.
## World x is east and -z is north. Grid column i runs east, row j runs north.

const FOLDER := "res://scenes/world/data/"
const OPEN_SEABED := -70.0
const OPEN_BLEND_CELLS := 75.0

var cell: float
var tile_cells: int
var tiles := Vector2i.ZERO
## Samples along each axis of the whole grid.
var size := Vector2i.ZERO
var west: float
var south: float
var biome_names: Array = []
var colors := PackedColorArray()
var landmarks: Array = []
var wrecks: Array = []
## Forward outposts as [name, east, north, kind].
var outposts: Array = []
var cable: Array = []
## The cable's other half, from the far lip of the chasm to the cave mouth.
var far_cable: Array = []
## The planning map's frame: west edge, north edge and pixels per metre.
var map_frame: Dictionary = {}
## Cells left out of the seabed so the cave mouth passes into the far wall.
var _cut := Rect2()
## Only ground below this height is cut: higher up, the rock covers the passage.
var _cut_below := 0.0
var _heights := PackedByteArray()
var _biomes := PackedByteArray()
var _step: float


func _init() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "world.json"))
	cell = meta.cell
	tile_cells = int(meta.tile_cells)
	tiles = Vector2i(int(meta.tiles_x), int(meta.tiles_n))
	size = tiles * tile_cells + Vector2i.ONE
	west = meta.x0
	south = meta.n0
	_step = meta.height_step
	biome_names = meta.biomes
	for entry: Array in meta.ground:
		var color := Color(entry[0] / 255.0, entry[1] / 255.0, entry[2] / 255.0).srgb_to_linear()
		# Alpha carries how strongly the terrain shader draws sand ripples.
		color.a = entry[3] / 255.0
		colors.append(color)
	landmarks = meta.landmarks
	wrecks = meta.wrecks
	outposts = meta.outposts
	cable = meta.cable
	far_cable = meta.far_cable
	map_frame = meta.map
	_heights = FileAccess.get_file_as_bytes(FOLDER + "heights.bin")
	_biomes = FileAccess.get_file_as_bytes(FOLDER + "biomes.bin")
	var cave: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "cave.json"))
	var mouth: Array = cave.mouth
	_cut = Rect2(mouth[0], mouth[2], mouth[1] - mouth[0], mouth[3] - mouth[2])
	_cut_below = cave.mouth_ceiling


func is_complete() -> bool:
	return _heights.size() == size.x * size.y * 2 and _biomes.size() == size.x * size.y


## True when the cells from sample (i, j), `span` on a side, are part of the cave mouth.
func is_cut(i: int, j: int, span := 1) -> bool:
	if not _cut.intersects(Rect2(west + i * cell, south + j * cell, span * cell, span * cell)):
		return false
	var lowest := minf(minf(sample(i, j), sample(i + span, j)), minf(sample(i, j + span), sample(i + span, j + span)))
	return lowest < _cut_below


## Height of a grid sample. Past the baked grid the ground settles to open seabed
## (or stays as deep as it was), so there is no edge to reach.
func sample(i: int, j: int) -> float:
	var inside_i := clampi(i, 0, size.x - 1)
	var inside_j := clampi(j, 0, size.y - 1)
	var height := _heights.decode_s16((inside_j * size.x + inside_i) * 2) * _step
	var past := maxi(absi(i - inside_i), absi(j - inside_j))
	if past == 0:
		return height
	return lerpf(height, minf(height, OPEN_SEABED), minf(past / OPEN_BLEND_CELLS, 1.0))


func biome_at_sample(i: int, j: int) -> int:
	return _biomes[clampi(j, 0, size.y - 1) * size.x + clampi(i, 0, size.x - 1)]


## Grid coordinates, with fractions, of a world position.
func grid(x: float, z: float) -> Vector2:
	return Vector2((x - west) / cell, (-z - south) / cell)


## Height of the seabed under a world position.
func floor_y(x: float, z: float) -> float:
	var at := grid(x, z)
	var i := floori(at.x)
	var j := floori(at.y)
	var t := at - Vector2(i, j)
	return lerpf(lerpf(sample(i, j), sample(i + 1, j), t.x), lerpf(sample(i, j + 1), sample(i + 1, j + 1), t.x), t.y)


func biome_name(x: float, z: float) -> String:
	var at := grid(x, z)
	return biome_names[biome_at_sample(roundi(at.x), roundi(at.y))]
