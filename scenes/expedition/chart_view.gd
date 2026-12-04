class_name ChartView
extends Control
## The cockpit paper charts. They never show where the sub is: the player works that
## out from heading, depth, landmarks and sonar.

enum Page { SHELF, OLD_EXPEDITION, RUINS }

const SHEET := Vector2(900, 600)
const PAPER := Color(0.82, 0.77, 0.62)
const INK := Color(0.13, 0.11, 0.08)
const FAINT := Color(0.13, 0.11, 0.08, 0.35)
const RED := Color(0.55, 0.12, 0.08)
const GREEN := Color(0.17, 0.34, 0.2)

var page := Page.SHELF
var _centre := Vector2.ZERO
var _scale := 1.0
var _middle := Vector2.ZERO


func show_page(value: Page) -> void:
	page = value
	visible = true
	queue_redraw()


func _draw() -> void:
	var fit := minf(size.x / (SHEET.x + 30), size.y / (SHEET.y + 30))
	draw_set_transform((size - SHEET * fit) * 0.5, 0.0, Vector2.ONE * fit)
	draw_rect(Rect2(Vector2.ZERO, SHEET), PAPER)
	draw_rect(Rect2(Vector2(8, 8), SHEET - Vector2(16, 16)), FAINT, false, 2.0)
	match page:
		Page.SHELF:
			_draw_shelf()
		Page.OLD_EXPEDITION:
			_draw_old()
		Page.RUINS:
			_draw_ruins()
	_text(Vector2(24, SHEET.y - 20), "N  next chart / put away", 14, FAINT)


## Chart position of a world point given as (x, z). North (-Z) is up.
func _map(world: Vector2) -> Vector2:
	return _middle + (world - _centre) * _scale


func _frame(centre: Vector2, scale: float, middle: Vector2) -> void:
	_centre = centre
	_scale = scale
	_middle = middle


func _text(at: Vector2, value: String, font_size := 16, color := INK) -> void:
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _label(world: Vector2, value: String, offset := Vector2(8, 5), font_size := 14) -> void:
	_text(_map(world) + offset, value, font_size)


func _north_and_scale(at: Vector2, metres: float) -> void:
	draw_line(at + Vector2(0, 34), at, INK, 2.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 10), at + Vector2(0, -4), at + Vector2(6, 10)]), INK)
	_text(at + Vector2(-14, -10), "000°", 14)
	var bar := at + Vector2(-metres * _scale * 0.5, 60)
	draw_line(bar, bar + Vector2(metres * _scale, 0), INK, 2.0)
	for end: float in [0.0, metres * _scale]:
		draw_line(bar + Vector2(end, -5), bar + Vector2(end, 5), INK, 2.0)
	_text(bar + Vector2(0, 22), "%d m" % int(metres), 14)


func _draw_shelf() -> void:
	_frame(Vector2(-70, 250), 0.325, Vector2(330, 305))
	_text(Vector2(24, 36), "UPPER SHELF · seabed about 320 m", 22)
	var west := ExpeditionLayout.SHELF_MIN_X
	var east := ExpeditionLayout.SHELF_MAX_X
	var south := ExpeditionLayout.SHELF_SOUTH_Z
	# Cliff, with hachures falling away to the north.
	draw_line(_map(Vector2(west, 0)), _map(Vector2(east, 0)), INK, 3.0)
	for x in range(int(west), int(east), 28):
		draw_line(_map(Vector2(x, 0)), _map(Vector2(x - 6, -22)), INK, 1.0)
	_label(Vector2(east, 0), "CLIFF", Vector2(10, 5), 16)
	# South headwall: terraces. West: upright slabs. East: boulders.
	for tier in range(3):
		draw_line(_map(Vector2(west, south + tier * 18)), _map(Vector2(east, south + tier * 18)), INK, 2.0)
	_label(Vector2(-60, south), "terraced headwall", Vector2(0, 32))
	for z in range(10, int(south), 38):
		draw_line(_map(Vector2(west - 26, z)), _map(Vector2(west, z + 6)), INK, 3.0)
	_label(Vector2(west, 760), "upright", Vector2(-76, 0))
	_label(Vector2(west, 760), "slabs", Vector2(-76, 16))
	for index in range(24):
		var z := 20.0 + index * 41.0
		draw_arc(_map(Vector2(east + 4, z)), 5.0 + (index * 7) % 5, 0, TAU, 10, INK, 1.5)
	_label(Vector2(east, 760), "heaped", Vector2(18, 0))
	_label(Vector2(east, 760), "boulders", Vector2(18, 16))
	# Biomes.
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for index in range(110):
		var at := ExpeditionLayout.KELP_CENTRE + Vector2(random.randf_range(-1, 1), random.randf_range(-1, 1)) * ExpeditionLayout.KELP_RADIUS * 0.72
		var base := _map(at)
		draw_polyline(PackedVector2Array([base, base + Vector2(2, -4), base + Vector2(-1, -8), base + Vector2(1, -12)]), GREEN, 1.2)
	for index in range(260):
		var at := ExpeditionLayout.SAND_CENTRE + Vector2(random.randf_range(-1, 1), random.randf_range(-1, 1)) * ExpeditionLayout.SAND_RADIUS * 0.75
		draw_circle(_map(at), 1.0, FAINT)
	_label(Vector2(-440, 170), "KELP FOREST", Vector2(0, 0), 16)
	_label(Vector2(260, 540), "OPEN SAND", Vector2(0, 0), 16)
	var trail := ExpeditionLayout.CORAL_TRAIL
	for index in range(trail.size() - 1):
		for step in range(3):
			var at := _map(trail[index].lerp(trail[index + 1], step / 3.0)) + Vector2(9 if step % 2 == 0 else -9, 0)
			draw_line(at, at + Vector2(-3, -6), RED, 1.4)
			draw_line(at, at + Vector2(3, -6), RED, 1.4)
			draw_line(at, at + Vector2(0, 4), RED, 1.4)
	_label(Vector2(30, 255), "coral ridge", Vector2(18, 0))
	_label(Vector2(30, 255), "taller to the north", Vector2(18, 16))
	# Landmarks.
	var anvil := _map(ExpeditionLayout.ANVIL)
	draw_rect(Rect2(anvil + Vector2(-9, -9), Vector2(18, 6)), INK)
	draw_rect(Rect2(anvil + Vector2(-3, -4), Vector2(6, 10)), INK)
	_label(ExpeditionLayout.ANVIL, "THE ANVIL", Vector2(14, 18), 16)
	var arch := _map(ExpeditionLayout.RIB_ARCH)
	draw_arc(arch, 10, PI, TAU, 12, INK, 3.0)
	_label(ExpeditionLayout.RIB_ARCH, "rib arch", Vector2(14, 5))
	var anchor := _map(ExpeditionLayout.ANCHOR)
	draw_line(anchor + Vector2(0, -9), anchor + Vector2(0, 7), INK, 2.0)
	draw_arc(anchor, 7, 0, PI, 8, INK, 2.0)
	_label(ExpeditionLayout.ANCHOR, "lost anchor", Vector2(12, 5))
	var chimneys := _map(ExpeditionLayout.CHIMNEYS)
	for spec: Vector2 in [Vector2(-5, 18), Vector2(1, 13), Vector2(7, 9)]:
		draw_line(chimneys + Vector2(spec.x, 5), chimneys + Vector2(spec.x, 5 - spec.y), INK, 3.0)
	_label(ExpeditionLayout.CHIMNEYS, "three chimneys", Vector2(14, 5))
	var whale := _map(ExpeditionLayout.WHALE_FALL)
	draw_line(whale + Vector2(0, -9), whale + Vector2(0, 9), INK, 2.0)
	for rib in range(-2, 3):
		draw_arc(whale + Vector2(0, rib * 4 + 4), 7, PI, TAU, 8, INK, 1.2)
	_label(ExpeditionLayout.WHALE_FALL, "whale bones", Vector2(13, 5))
	var stone := _map(ExpeditionLayout.STANDING_STONE)
	draw_colored_polygon(PackedVector2Array([stone + Vector2(-4, 6), stone + Vector2(1, -14), stone + Vector2(5, 6)]), INK)
	_label(ExpeditionLayout.STANDING_STONE, "standing stone", Vector2(11, 5))
	# The crossing.
	var bearing := ExpeditionLayout.heading_to(ExpeditionLayout.ANVIL, Vector2(ExpeditionLayout.MOUTH_X, ExpeditionLayout.FAR_WALL_Z))
	var start := _map(ExpeditionLayout.ANVIL) + Vector2(0, -12)
	var end := _map(Vector2(ExpeditionLayout.MOUTH_X * 0.4, -190))
	draw_dashed_line(start, end, RED, 2.5, 8.0)
	var along := (end - start).normalized()
	draw_colored_polygon(PackedVector2Array([end + along * 12, end + along.orthogonal() * 6, end - along.orthogonal() * 6]), RED)
	_text(Vector2(470, 70), "TO THE K-07 CAVERN", 18, RED)
	_text(Vector2(470, 94), "Leave the rim at the Anvil.", 15)
	_text(Vector2(470, 114), "Steer %03.0f°.  Open water, about 520 m." % bearing, 15)
	_text(Vector2(470, 134), "Come down to %d m on the way." % int(ExpeditionLayout.APPROACH_DEPTH), 15)
	_text(Vector2(470, 154), "Two fang rocks frame the mouth and one", 15)
	_text(Vector2(470, 172), "pillar splits it. A pale seam in the far", 15)
	_text(Vector2(470, 190), "wall runs downhill into it.", 15)
	_north_and_scale(Vector2(820, 430), 200.0)


## The earlier expedition's sheet: older, rougher contours and one marked place.
func _draw_old() -> void:
	_frame(Vector2(-140, -2810), 1.35, Vector2(450, 330))
	draw_rect(Rect2(Vector2(8, 8), SHEET - Vector2(16, 16)), Color(0.45, 0.30, 0.12, 0.12))
	_text(Vector2(24, 36), "SURVEY SHEET 4 · floor about 2,000 m · an earlier expedition", 20)
	var random := RandomNumberGenerator.new()
	random.seed = 61
	for contour: Array in [[Vector2(-330, -2720), 55.0], [Vector2(10, -2690), 48.0], [Vector2(-300, -2990), 66.0], [Vector2(-90, -3030), 40.0]]:
		for ring in range(3):
			var points := PackedVector2Array()
			for index in range(25):
				var radius: float = contour[1] * (1.0 - ring * 0.27) * (1.0 + 0.16 * sin(index % 24 * 1.7 + ring))
				points.append(_map(contour[0] + Vector2.from_angle(TAU * index / 24.0) * radius))
			draw_polyline(points, FAINT, 1.0)
	# The ridge as they drew it: right shape, tips a little off.
	var ridge: Array[PackedVector2Array] = [
		PackedVector2Array([ExpeditionLayout.RIDGE_STEM + Vector2(-6, 14), ExpeditionLayout.RIDGE_FORK + Vector2(3, 2)]),
		PackedVector2Array([ExpeditionLayout.RIDGE_FORK + Vector2(3, 2), ExpeditionLayout.RIDGE_WEST_TIP + Vector2(14, -8)]),
		PackedVector2Array([ExpeditionLayout.RIDGE_FORK + Vector2(3, 2), ExpeditionLayout.RIDGE_EAST_TIP + Vector2(-5, 9)]),
	]
	for limb in ridge:
		draw_line(_map(limb[0]), _map(limb[1]), INK, 8.0)
	_label(ExpeditionLayout.RIDGE_FORK, "FORKED RIDGE", Vector2(-152, 6), 17)
	_label(ExpeditionLayout.RIDGE_FORK, "tall, pale crests", Vector2(-152, 24))
	var base := _map(ExpeditionLayout.CLEARING + Vector2(3, -34))
	draw_rect(Rect2(base - Vector2(11, 11), Vector2(22, 22)), RED, false, 3.0)
	draw_line(base - Vector2(11, 11), base + Vector2(11, 11), RED, 2.0)
	draw_line(base + Vector2(-11, 11), base + Vector2(11, -11), RED, 2.0)
	_text(base + Vector2(20, 5), "RESEARCH BASE", 18, RED)
	_text(Vector2(560, 480), "Growth stands thick about the base.", 15)
	_text(Vector2(560, 500), "Clearing on its south side.", 15)
	_text(Vector2(560, 520), "Soundings are old. Trust the ridge.", 15)
	_north_and_scale(Vector2(800, 280), 100.0)


## The chart recovered at the base: where the ruins lie.
func _draw_ruins() -> void:
	_text(Vector2(24, 36), "DEEP SURVEY · side elevation, looking east", 22)
	# Elevation. Horizontal is world z with north to the left, vertical is depth.
	var at := func(z: float, depth: float) -> Vector2: return Vector2(790 + (z - 620) * 0.175, 70 + depth * 0.13)
	var shelf := PackedVector2Array([at.call(620, 320), at.call(0, 320), at.call(0, 1500), at.call(0, 3650)])
	draw_polyline(shelf, INK, 3.0)
	_text(at.call(450, 300), "upper shelf 320 m", 15)
	draw_polyline(PackedVector2Array([at.call(-480, 200), at.call(-480, 458), at.call(-700, 458), at.call(-700, 480),
		at.call(-2500, 1940), at.call(-3200, 1940)]), INK, 2.0)
	draw_polyline(PackedVector2Array([at.call(-480, 3650), at.call(-480, 510), at.call(-720, 510), at.call(-2500, 2000), at.call(-3200, 2000)]), INK, 2.0)
	_text(at.call(-900, 410), "cavern 510 m", 15)
	_text(at.call(-2900, 2090), "base · forest 2,000 m", 15)
	var depth := -ExpeditionLayout.RUINS.y
	var ruins: Vector2 = at.call(ExpeditionLayout.RUINS.z, depth)
	for index in range(5):
		var x := ruins.x - 34 + index * 17
		var height := 12.0 + (index * 13) % 22
		draw_rect(Rect2(x - 5, ruins.y - height, 10, height), RED)
	_text(ruins + Vector2(46, -6), "RUINS · %d m" % int(depth), 20, RED)
	draw_dashed_line(at.call(ExpeditionLayout.RUINS.z, 420), ruins - Vector2(0, 40), RED, 2.0, 9.0)
	_text(Vector2(560, 300), "Directly beneath the open water", 16, RED)
	_text(Vector2(560, 322), "between the shelf and the cavern.", 16, RED)
	draw_line(at.call(0, 320), at.call(-480, 320), FAINT, 1.0)
	_text(at.call(-420, 290), "crossing", 14, FAINT)
