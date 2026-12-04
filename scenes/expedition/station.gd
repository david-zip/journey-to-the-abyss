class_name ResearchStation
extends Node3D
## The research base blockout. The floor plan is the list of walkable cells below;
## every empty cell that touches one becomes wall. Row 0 is the north end.

enum Door { CLOSED, OUTER_OPEN, INNER_OPEN }

const CELL := 1.2
const WIDTH := 24
const ROWS := 27
const HEIGHT := 3.0
const WALL := Color(0.30, 0.34, 0.34, 0.0)
const ROOF := Color(0.20, 0.22, 0.24, 0.0)
const DECK := Color(0.22, 0.21, 0.18, 0.0)
const FLOODED := Color(0.10, 0.24, 0.32, 0.0)
const DOOR := Color(0.55, 0.40, 0.16, 0.0)
const PAPER := Color(0.80, 0.74, 0.56, 0.0)
const MACHINE := Color(0.34, 0.22, 0.12, 0.0)

## Walkable cells as (first column, first row, columns, rows).
const FLOOR_PLAN: Dictionary = {
	"survey": Rect2i(7, 1, 10, 5),
	"survey_west_door": Rect2i(3, 2, 4, 2),
	"survey_east_door": Rect2i(17, 2, 4, 2),
	"crew_corridor": Rect2i(3, 4, 2, 17),
	"service_corridor": Rect2i(19, 4, 2, 17),
	"direct_north": Rect2i(11, 6, 2, 4),
	"direct_south": Rect2i(11, 14, 2, 4),
	"hub": Rect2i(7, 18, 10, 4),
	"hub_west": Rect2i(5, 19, 2, 2),
	"hub_east": Rect2i(17, 19, 2, 2),
	"log_door": Rect2i(5, 10, 1, 2),
	"log_room": Rect2i(6, 9, 4, 5),
	"generator_door": Rect2i(18, 10, 1, 2),
	"generator_room": Rect2i(14, 9, 4, 5),
	"inner_door": Rect2i(11, 22, 2, 1),
	"chamber": Rect2i(10, 23, 4, 3),
	"outer_door": Rect2i(11, 26, 2, 1),
}
## Sealed and flooded: it cuts the direct corridor.
const FLOODED_CELLS := Rect2i(11, 10, 2, 4)

var door_state := Door.CLOSED
var _walkable: Dictionary = {}
var _outer: StaticBody3D
var _inner: StaticBody3D


func _ready() -> void:
	for key: String in FLOOR_PLAN:
		var rect: Rect2i = FLOOR_PLAN[key]
		for column in range(rect.position.x, rect.end.x):
			for row in range(rect.position.y, rect.end.y):
				_walkable[Vector2i(column, row)] = true
	_build_shell()
	_outer = _door("OuterDoor", FLOOR_PLAN.outer_door)
	_inner = _door("InnerDoor", FLOOR_PLAN.inner_door)
	_build_fittings()


## World position of a cell's centre on the deck.
static func cell_position(column: float, row: float) -> Vector3:
	var airlock := ExpeditionLayout.AIRLOCK
	return Vector3(airlock.x + (column - (WIDTH - 1) * 0.5) * CELL, airlock.y, airlock.z - (ROWS - 1 - row) * CELL - CELL * 0.5)


static func log_point() -> Vector3:
	return cell_position(7.0, 11.0)


static func generator_point() -> Vector3:
	return cell_position(15.5, 11.0)


static func chart_point() -> Vector3:
	return cell_position(11.5, 2.5)


static func is_inside(point: Vector3) -> bool:
	var low := cell_position(0, 0)
	var high := cell_position(WIDTH - 1, ROWS - 1)
	return point.x > low.x and point.x < high.x and point.z > low.z and point.z < high.z + CELL * 0.5 and point.y < ExpeditionLayout.FOREST_Y + HEIGHT


## "outside", "chamber", "inside", or "" when too far from the airlock to use it.
func airlock_side(point: Vector3) -> String:
	var outer := cell_position(11.5, 26)
	var inner := cell_position(11.5, 22)
	if absf(point.x - outer.x) > 2.6 or point.z > outer.z + 3.5 or point.z < inner.z - 3.5:
		return ""
	if point.z > outer.z + 0.7:
		return "outside"
	if point.z < inner.z - 0.7:
		return "inside"
	return "chamber" if point.z < outer.z - 0.7 and point.z > inner.z + 0.7 else ""


## The door a cycle would open from where the diver stands.
func next_door(side: String) -> Door:
	match side:
		"outside":
			return Door.OUTER_OPEN
		"inside":
			return Door.INNER_OPEN
	return Door.INNER_OPEN if door_state == Door.OUTER_OPEN else Door.OUTER_OPEN


## Only one door of the airlock is ever open.
func set_door(state: Door) -> void:
	door_state = state
	_set_open(_outer, state == Door.OUTER_OPEN)
	_set_open(_inner, state == Door.INNER_OPEN)


func _set_open(door: StaticBody3D, open: bool) -> void:
	door.visible = not open
	door.get_child(0).set_deferred(&"disabled", open)


func _door(label: String, rect: Rect2i) -> StaticBody3D:
	var builder := BlockoutMesh.new()
	var centre := cell_position(rect.position.x + (rect.size.x - 1) * 0.5, rect.position.y)
	builder.box(centre + Vector3(0, HEIGHT * 0.5, 0), Vector3(rect.size.x * CELL, HEIGHT, 0.24), DOOR)
	# commit() adds the collider as the first child, which _set_open switches.
	return builder.commit(self, label) as StaticBody3D


func _build_shell() -> void:
	var walls := BlockoutMesh.new()
	var roof := BlockoutMesh.new()
	var deck := BlockoutMesh.new()
	var flooded := BlockoutMesh.new()
	var up := Vector3(0, HEIGHT * 0.5, 0)
	for column in range(WIDTH):
		for row in range(ROWS):
			var cell := Vector2i(column, row)
			var at := cell_position(column, row)
			if _walkable.has(cell):
				roof.box(at + Vector3(0, HEIGHT + 0.1, 0), Vector3(CELL, 0.2, CELL), ROOF)
				# Drawn just above the flat seabed, which carries the collision.
				var y := Vector3(0, 0.012, 0)
				var half := CELL * 0.5
				deck.quad(at + y + Vector3(-half, 0, -half), at + y + Vector3(half, 0, -half), at + y + Vector3(half, 0, half),
					at + y + Vector3(-half, 0, half), DECK, Vector3.UP)
			elif FLOODED_CELLS.has_point(cell):
				flooded.box(at + up, Vector3(CELL, HEIGHT, CELL), FLOODED)
			elif _touches_floor(cell):
				walls.box(at + up, Vector3(CELL, HEIGHT, CELL), WALL)
	walls.commit(self, "Walls")
	roof.commit(self, "Roof")
	deck.commit(self, "Deck", false)
	flooded.commit(self, "FloodedCompartment")


func _touches_floor(cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if _walkable.has(cell + Vector2i(x, y)):
				return true
	return false


func _build_fittings() -> void:
	var builder := BlockoutMesh.new()
	# Expedition log on a desk.
	var desk := log_point()
	builder.box(desk + Vector3(0, 0.75, 0), Vector3(1.6, 0.1, 0.9), DECK.lightened(0.2))
	builder.box(desk + Vector3(0, 0.37, 0), Vector3(1.4, 0.7, 0.7), ROOF)
	builder.box(desk + Vector3(0.1, 0.85, 0), Vector3(0.45, 0.09, 0.32), PAPER)
	# Generator.
	var machine := generator_point()
	builder.box(machine + Vector3(0, 0.65, 0), Vector3(2.0, 1.3, 1.5), MACHINE)
	builder.column(machine + Vector3(-0.6, 1.3, 0), machine + Vector3(-0.6, 2.9, 0), 0.22, 0.22, ROOF, 8)
	builder.column(machine + Vector3(0.3, 1.3, -0.4), machine + Vector3(0.3, 1.9, -0.4), 0.45, 0.45, MACHINE.lightened(0.2), 8)
	# Chart table in the survey room, with the physical ruins chart on it.
	var table := chart_point()
	builder.box(table + Vector3(0, 0.82, 0), Vector3(2.2, 0.1, 1.3), DECK.lightened(0.2))
	builder.box(table + Vector3(0, 0.4, 0), Vector3(0.25, 0.8, 0.25), ROOF)
	builder.commit(self, "Fittings")
	builder.box(table + Vector3(0, 0.89, 0), Vector3(1.1, 0.02, 0.8), PAPER)
	builder.commit(self, "RuinsChartSheet", false)
	# Mast and a slumped roof plate give the outline something to read against the growth.
	var north := cell_position(11.5, 0)
	builder.column(north + Vector3(0, HEIGHT, 0), north + Vector3(0, HEIGHT + 9.0, 0), 0.3, 0.1, WALL, 5)
	builder.box(north + Vector3(0, HEIGHT + 6.0, 0), Vector3(4.0, 0.15, 0.15), WALL)
	builder.box(cell_position(5, 15) + Vector3(0, HEIGHT + 0.7, 0), Vector3(4.5, 0.2, 6.0), ROOF, Basis(Vector3.BACK, 0.28))
	builder.commit(self, "Silhouette")
	_sign("AIRLOCK", cell_position(11.5, 26) + Vector3(0, 3.35, 0.65), 0.0)
	_sign("CREW  ←", cell_position(8.0, 18) + Vector3(0, 2.2, -0.58), 0.0)
	_sign("→  SERVICE", cell_position(15.0, 18) + Vector3(0, 2.2, -0.58), 0.0)
	_sign("FLOODED · SEALED", cell_position(11.5, 14) + Vector3(0, 2.0, -0.57), 0.0)
	_sign("SURVEY ROOM", cell_position(11.5, 1) + Vector3(0, 2.2, -0.57), 0.0)
	_sign("EXPEDITION LOG", cell_position(7.5, 9) + Vector3(0, 2.2, -0.57), 0.0)
	_sign("GENERATOR  (OFF)", cell_position(15.5, 9) + Vector3(0, 2.2, -0.57), 0.0)
	# The one thing still powered: a small amber lamp over the airlock.
	var lamp := cell_position(11.5, 26) + Vector3(0, 3.8, 0.5)
	builder.box(lamp, Vector3(0.28, 0.18, 0.18), Color.WHITE)
	builder.commit(self, "AirlockLamp", false, 0.0, BlockoutMesh.glow_material(Color(1.0, 0.62, 0.2), 0.9))
	var glow := OmniLight3D.new()
	glow.position = lamp + Vector3(0, -0.3, 0.5)
	glow.light_color = Color(1.0, 0.62, 0.2)
	glow.light_energy = 0.8
	glow.omni_range = 6.0
	glow.light_cull_mask = 1
	add_child(glow)


## Stencilled lettering that only a lamp reveals.
func _sign(text: String, at: Vector3, yaw: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.rotation.y = yaw
	label.pixel_size = 0.006
	label.font_size = 40
	label.shaded = true
	label.modulate = Color(0.85, 0.8, 0.62)
	label.outline_size = 0
	add_child(label)
