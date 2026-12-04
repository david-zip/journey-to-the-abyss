class_name Crossing
extends Node3D
## The cliff below the upper shelf and the far wall with the cavern mouth.
## The water between them, down to the ruins depth, is deliberately empty.

const CLIFF := Color(0.19, 0.23, 0.23, 0.0)
const FAR := Color(0.17, 0.21, 0.22, 0.0)
const FANG := Color(0.44, 0.47, 0.43, 0.0)
const SEAM := Color(0.72, 0.70, 0.55, 0.0)
const BLOCK := 120.0
const WALL_TOP := -200.0
const BOTTOM := -3600.0


func _ready() -> void:
	_build_cliff()
	_build_far_wall()
	_build_mouth_marks()


func _build_cliff() -> void:
	var levels: Array[float] = [ExpeditionLayout.SHELF_Y, -327, -340, -358, -382, -412, -450, -498, -560, -660, -840, -1150, -1700, -2500, BOTTOM]
	var from := ExpeditionLayout.SHELF_MIN_X
	_sheet("Cliff", from, ExpeditionLayout.SHELF_MAX_X, 10.0, levels, CLIFF,
		func(x: float, y: float) -> float:
			# Flush with the shelf rim, then ribbed outward over the drop.
			if is_equal_approx(y, ExpeditionLayout.SHELF_Y):
				return ExpeditionLayout.SHELF_NORTH_Z
			return ExpeditionLayout.SHELF_NORTH_Z - _bulge(x, y, 7.0),
		Vector3(0, 0, -1), Rect2())


func _build_far_wall() -> void:
	var levels: Array[float] = [WALL_TOP]
	var y := WALL_TOP - 14.0
	while y > -570.0:
		levels.append(y)
		y -= 14.0
	levels.append_array([-640, -760, -950, -1300, -1900, -2700, BOTTOM])
	var hole := Rect2(ExpeditionLayout.MOUTH_X - ExpeditionLayout.MOUTH_HALF_WIDTH, ExpeditionLayout.MOUTH_BOTTOM_Y,
		ExpeditionLayout.MOUTH_HALF_WIDTH * 2.0, ExpeditionLayout.MOUTH_TOP_Y - ExpeditionLayout.MOUTH_BOTTOM_Y)
	for edge: float in [hole.position.y, hole.end.y]:
		levels = levels.filter(func(level: float) -> bool: return absf(level - edge) > 6.0)
		levels.append(edge)
	levels.sort()
	levels.reverse()
	_sheet("FarWall", ExpeditionLayout.MOUTH_X - 570.0, ExpeditionLayout.MOUTH_X + 570.0, 12.0, levels, FAR,
		func(x: float, at_y: float) -> float:
			var clear := Vector2(x - ExpeditionLayout.MOUTH_X, (at_y + ExpeditionLayout.APPROACH_DEPTH) * 1.4).length()
			return ExpeditionLayout.FAR_WALL_Z + _bulge(x, at_y, 6.0) * smoothstep(42.0, 66.0, clear),
		Vector3(0, 0, 1), hole)


static func _bulge(x: float, y: float, depth: float) -> float:
	var value := sin(x * 0.071 + y * 0.029) * sin(x * 0.023 - y * 0.087) + 0.5 * sin(x * 0.19 + y * 0.13)
	return clampf(value * 0.5 + 0.5, 0.0, 1.0) * depth


## A vertical rock face from `from` to `to`, split into blocks for culling.
func _sheet(label: String, from: float, to: float, step: float, levels: Array[float], color: Color,
		depth: Callable, outward: Vector3, hole: Rect2) -> void:
	var lines: Array[float] = []
	var x := from
	while x < to:
		if hole.size == Vector2.ZERO or (absf(x - hole.position.x) > 6.0 and absf(x - hole.end.x) > 6.0):
			lines.append(x)
		x += step
	lines.append(to)
	if hole.size != Vector2.ZERO:
		lines.append(hole.position.x)
		lines.append(hole.end.x)
		lines.sort()
	var builder := BlockoutMesh.new()
	var block := 0
	var start := lines[0]
	for column in range(lines.size() - 1):
		var left := lines[column]
		var right := lines[column + 1]
		for row in range(levels.size() - 1):
			var top := levels[row]
			var low := levels[row + 1]
			if hole.size != Vector2.ZERO and hole.has_point(Vector2((left + right) * 0.5, (top + low) * 0.5)):
				continue
			builder.quad(Vector3(left, top, depth.call(left, top)), Vector3(right, top, depth.call(right, top)),
				Vector3(right, low, depth.call(right, low)), Vector3(left, low, depth.call(left, low)), color, outward)
		if right - start >= BLOCK or column == lines.size() - 2:
			builder.commit(self, "%s_%d" % [label, block])
			block += 1
			start = right


func _build_mouth_marks() -> void:
	var builder := BlockoutMesh.new()
	var x := ExpeditionLayout.MOUTH_X
	var wall := ExpeditionLayout.FAR_WALL_Z
	# Two fangs frame the mouth.
	for side: float in [-1.0, 1.0]:
		var half := ExpeditionLayout.MOUTH_HALF_WIDTH
		var base := Vector3(x + side * (half + 10.0), ExpeditionLayout.MOUTH_BOTTOM_Y - 21.0, wall + 8.0)
		builder.column(base, Vector3(x + side * (half + 4.0), ExpeditionLayout.MOUTH_TOP_Y + 22.0, wall + 5.0), 9.0, 1.0, FANG, 7)
		builder.column(base + Vector3(side * 12.0, 0, -2), Vector3(x + side * (half + 17.0), ExpeditionLayout.MOUTH_TOP_Y, wall + 4.0), 6.0, 0.8, FANG.darkened(0.2), 6)
	builder.commit(self, "Fangs")
	# One pillar splits the opening and one tooth hangs beside it.
	var pillar := x + ExpeditionLayout.MOUTH_PILLAR_X
	builder.column(Vector3(pillar + 1.0, ExpeditionLayout.MOUTH_BOTTOM_Y - 4.0, wall), Vector3(pillar - 1.0, ExpeditionLayout.MOUTH_TOP_Y + 4.0, wall - 1.0), 3.8, 2.4, FANG, 7)
	var tooth := x + ExpeditionLayout.MOUTH_TOOTH_X
	builder.column(Vector3(tooth, ExpeditionLayout.MOUTH_TOP_Y + 3.0, wall), Vector3(tooth + 1.5, -ExpeditionLayout.APPROACH_DEPTH - 1.0, wall + 1.0), 4.5, 0.4, FANG, 7)
	builder.commit(self, "MouthRock")
	# A pale seam in the rock runs downhill into the mouth from either side.
	for side: float in [-1.0, 1.0]:
		var previous := Vector3(x + side * 46.0, -ExpeditionLayout.APPROACH_DEPTH, wall + 5.0)
		for step in range(1, 17):
			var out := 46.0 + step * 20.0
			var next := Vector3(x + side * out, -ExpeditionLayout.APPROACH_DEPTH + (out - 46.0) * 0.085,
				wall + 5.0 + _bulge(x + side * out, -ExpeditionLayout.APPROACH_DEPTH, 3.0))
			builder.column(previous, next, 1.7, 1.7, SEAM, 5)
			previous = next
	builder.commit(self, "Seam")
