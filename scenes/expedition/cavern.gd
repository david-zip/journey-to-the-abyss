class_name CavernPassage
extends Node3D
## The wreck cavern and the deeper passage, swept as one rock tube from the mouth
## to the forest. The large wreck is the existing Wreck.tscn, placed by the scene.

const ROCK := Color(0.18, 0.22, 0.21, 0.0)
const FLOOR := Color(0.26, 0.28, 0.25, 0.6)
const PALE := Color(0.50, 0.52, 0.45, 0.0)
const HULL := Color(0.55, 0.42, 0.12, 0.0)
const DARK := Color(0.05, 0.05, 0.05, 0.0)
const SEGMENTS := 28
const RING_SPACING := 12.0


func _ready() -> void:
	_build_tube()
	_build_passage_mouth()
	_build_passage_marks()
	_build_mini_sub()
	_build_chart_case()


func _build_tube() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 510
	var builder := BlockoutMesh.new()
	var previous := PackedVector3Array()
	var previous_centre := Vector3.ZERO
	var block := 0
	var rings_in_block := 0
	var cave := ExpeditionLayout.CAVE
	for leg in range(cave.size() - 1):
		var from: Array = cave[leg]
		var to: Array = cave[leg + 1]
		var steps := maxi(1, ceili((from[0] as Vector3).distance_to(to[0]) / RING_SPACING))
		for step in range(steps + 1):
			if step == 0 and leg > 0:
				continue
			var t := float(step) / steps
			var centre: Vector3 = (from[0] as Vector3).lerp(to[0], t)
			var floor_clip := lerpf(maxf(from[3], -4000.0), maxf(to[3], -4000.0), t)
			# The end rings sit flush in their wall planes.
			var flush := (leg == 0 and step == 0) or (leg == cave.size() - 2 and step == steps)
			var ring := _ring(centre, lerpf(from[1], to[1], t), lerpf(from[2], to[2], t), floor_clip, 0.0 if flush else 1.8, random)
			if not previous.is_empty():
				var axis := (previous_centre + centre) * 0.5
				for index in range(SEGMENTS):
					var next := (index + 1) % SEGMENTS
					var a := previous[index]
					var b := previous[next]
					var c := ring[next]
					var d := ring[index]
					var middle := (a + b + c + d) * 0.25
					var color := FLOOR if middle.y < axis.y and absf(middle.x - axis.x) < (middle.y - axis.y) * -1.4 else ROCK
					builder.triangle(a, b, c, color, axis - (a + b + c) / 3.0)
					builder.triangle(a, c, d, color, axis - (a + c + d) / 3.0)
				rings_in_block += 1
				if rings_in_block >= 10:
					builder.commit(self, "Tube_%d" % block)
					block += 1
					rings_in_block = 0
			previous = ring
			previous_centre = centre
	builder.commit(self, "Tube_%d" % block)


## A rounded rectangle cross-section. Roughness only ever widens the opening,
## so the half sizes in the layout stay the guaranteed clearance.
func _ring(centre: Vector3, half_width: float, half_height: float, floor_clip: float, rough: float, random: RandomNumberGenerator) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for index in range(SEGMENTS):
		var angle := TAU * index / SEGMENTS
		var c := cos(angle)
		var s := sin(angle)
		var out := random.randf() * rough
		var point := centre + Vector3(signf(c) * pow(absf(c), 0.5) * (half_width + out), signf(s) * pow(absf(s), 0.5) * (half_height + out), 0)
		point.y = maxf(point.y, floor_clip)
		ring.append(point)
	return ring


## Pale teeth around the one opening that leads deeper.
func _build_passage_mouth() -> void:
	var builder := BlockoutMesh.new()
	var section := ExpeditionLayout.cave_section(-728.0)
	var centre: Vector3 = section[0]
	var half_width: float = section[1]
	var half_height: float = section[2]
	for index in range(9):
		var along := lerpf(-1.0, 1.0, index / 8.0)
		var top := centre + Vector3(along * half_width * 0.85, half_height, 0)
		builder.column(top, top + Vector3(0, -3.0 - 2.5 * (index % 2), 0.5), 1.6, 0.15, PALE, 6)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(centre.x + side * (half_width + 2.0), ExpeditionLayout.CAVERN_FLOOR_Y, centre.z + 4)
		builder.column(base, base + Vector3(-side * 3.0, half_height * 1.7, 0), 3.4, 0.8, PALE, 7)
	builder.commit(self, "PassageMouth")


## A few shapes along the descent so one stretch can be told from another.
func _build_passage_marks() -> void:
	var builder := BlockoutMesh.new()
	# A fallen slab leaning on the west wall at the first bend.
	var section := ExpeditionLayout.cave_section(-1170.0)
	var centre: Vector3 = section[0]
	builder.column(centre + Vector3(-section[1], -section[2], 0), centre + Vector3(-section[1] + 6.0, section[2], -10), 3.5, 2.0, PALE.darkened(0.3), 5)
	builder.commit(self, "LeaningSlab")
	# A pale band right around the passage, halfway down.
	section = ExpeditionLayout.cave_section(-1630.0)
	centre = section[0]
	var previous := Vector3.ZERO
	for index in range(17):
		var angle := TAU * index / 16.0
		var c := cos(angle)
		var s := sin(angle)
		var point := centre + Vector3(signf(c) * pow(absf(c), 0.5) * section[1], signf(s) * pow(absf(s), 0.5) * section[2], 0)
		if index > 0:
			builder.column(previous, point, 0.8, 0.8, PALE, 4)
		previous = point
	builder.commit(self, "PaleBand")
	# The first faint points of the forest's light.
	var random := RandomNumberGenerator.new()
	random.seed = 1960
	var glow := BlockoutMesh.new()
	for index in range(34):
		var z := random.randf_range(-2450.0, -1950.0)
		section = ExpeditionLayout.cave_section(z)
		var side := -1.0 if random.randf() < 0.5 else 1.0
		var at: Vector3 = section[0] + Vector3(side * (section[1] - 0.5), random.randf_range(-0.7, 0.5) * section[2], 0)
		glow.rock(at, Vector3.ONE * random.randf_range(0.12, 0.3), Color.WHITE, index)
	glow.commit(self, "PassageGlow", false, 90.0, BlockoutMesh.glow_material(Color(0.2, 0.75, 0.62), 0.8))


## The small transport sub from the large wreck, caught on a ledge where the passage opens out.
func _build_mini_sub() -> void:
	var builder := BlockoutMesh.new()
	var at := ExpeditionLayout.MINI_SUB
	var turn := Basis(Vector3.UP, deg_to_rad(38.0)) * Basis(Vector3.BACK, deg_to_rad(-14.0))
	var along := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var up := 1.2
	builder.column(along.call(-3.0, up, 0), along.call(3.0, up, 0), 1.5, 1.5, HULL, 9)
	builder.column(along.call(3.0, up, 0), along.call(4.4, up, 0), 1.5, 0.5, HULL, 9)
	builder.column(along.call(-3.0, up, 0), along.call(-5.0, up + 0.2, 0), 1.5, 0.35, HULL, 9)
	builder.column(along.call(0.6, up + 1.3, 0), along.call(0.6, up + 2.5, 0), 0.8, 0.6, HULL, 8)
	# Open hatch, viewport, tail planes and skids.
	builder.column(along.call(0.6, up + 2.5, 0), along.call(-0.4, up + 3.1, 0), 0.5, 0.5, PALE, 8)
	builder.column(along.call(4.2, up, 0), along.call(4.55, up, 0), 0.6, 0.55, DARK, 9)
	builder.box(along.call(-4.4, up, 0), Vector3(0.7, 0.14, 4.2), HULL.darkened(0.3), turn)
	builder.box(along.call(-4.4, up + 0.8, 0), Vector3(0.7, 1.9, 0.14), HULL.darkened(0.3), turn)
	for side: float in [-1.0, 1.0]:
		builder.column(along.call(-2.2, -0.2, side * 1.2), along.call(2.2, -0.2, side * 1.2), 0.18, 0.18, DARK, 5)
		builder.column(along.call(0.0, -0.1, side * 1.2), along.call(0.0, up - 0.6, side * 0.9), 0.14, 0.14, DARK, 5)
	builder.commit(self, "MiniSub")
	builder.column(Vector3(at.x + 5, ExpeditionLayout.FOREST_Y - 2.0, at.z - 1), Vector3(at.x + 1, at.y - 1.2, at.z), 7.0, 3.4, ROCK, 7)
	builder.commit(self, "MiniSubLedge")
	# Its emergency lamp has not quite died.
	var lamp := along.call(0.6, up + 2.7, 0.9) as Vector3
	builder.rock(lamp, Vector3.ONE * 0.28, Color.WHITE, 3, 0.0)
	builder.commit(self, "MiniSubLamp", false, 0.0, BlockoutMesh.glow_material(Color(1.0, 0.45, 0.12), 0.9))
	var glow := OmniLight3D.new()
	glow.position = lamp + Vector3(-0.6, 0.8, 0.8)
	glow.light_color = Color(1.0, 0.5, 0.18)
	glow.light_energy = 1.4
	glow.omni_range = 11.0
	glow.light_cull_mask = 1
	add_child(glow)


## A pale document case inside the bow break marks where the old chart is recovered.
func _build_chart_case() -> void:
	var builder := BlockoutMesh.new()
	var at := ExpeditionLayout.WRECK_ORIGIN + ExpeditionLayout.OLD_CHART_LOCAL
	at.y = ExpeditionLayout.CAVERN_FLOOR_Y + 0.35
	builder.box(at, Vector3(0.9, 0.5, 0.6), Color(0.78, 0.68, 0.42, 0.0))
	builder.commit(self, "OldChartCase")
