class_name StationMap
extends Control
## A floor plan of the station with the walker's position and heading, coloured by wing.
## It opens turned the way the walker faces; N again fixes north up, and again closes it.
## A test aid, not the game's paper chart.

## Seconds between redraws while open.
const REDRAW := 0.1
## East and south limits of the plan, in metres from the hub.
const PLAN := Rect2(-76, -76, 144, 130)
const WING_COLORS: Dictionary = {
	"Entry": Color(0.22, 0.30, 0.34), "Utility": Color(0.36, 0.24, 0.10), "Living": Color(0.12, 0.32, 0.20),
	"Science": Color(0.27, 0.18, 0.40), "Command": Color(0.12, 0.24, 0.45),
}

var walk: StationWalk
## True while the top of the plan is the way the walker faces, else north.
var turning := true
var _wait := 0.0


## Closed, turning with the walker, north up, closed again.
func cycle() -> void:
	if not visible:
		visible = true
		turning = true
	elif turning:
		turning = false
	else:
		visible = false
	queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = REDRAW
		queue_redraw()


func _draw() -> void:
	var base := walk.base
	var forward := -walk.diver.global_basis.z
	var heading := Vector2(forward.x, forward.z).normalized()
	# The turn that puts the heading at the top of the screen.
	var turn := heading.angle_to(Vector2.UP) if turning else 0.0
	var centre := PLAN.get_center()
	# Turned, the plan must fit at any angle.
	var span := Vector2.ONE * PLAN.size.length() * 0.86 if turning else PLAN.size
	var scale := minf(size.x / span.x, size.y / span.y) * 0.92
	var spot := func(at: Vector3) -> Vector2: return size * 0.5 + (Vector2(at.x, at.z) - centre).rotated(turn) * scale
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.03, 0.05, 0.9))
	var deck := Color(0.20, 0.27, 0.30)
	for link: Array in StationLayout.LINKS:
		draw_line(spot.call(base.centre_of(link[0])), spot.call(base.centre_of(link[1])), deck, WorldBase.HALF * 2.0 * scale)
	for wing: String in StationLayout.WINGS:
		for key: String in StationLayout.WINGS[wing]:
			var middle: Vector2 = spot.call(base.centre_of(key))
			var radius := base.radius_of(key) * scale
			draw_circle(middle, radius, WING_COLORS[wing])
			draw_arc(middle, radius, 0.0, TAU, 40, Color(0.55, 0.65, 0.68), 1.0, true)
			var title: String = StationLayout.ROOMS[key][0]
			draw_string(font, middle + Vector2(-60, 4), title, HORIZONTAL_ALIGNMENT_CENTER, 120, 12)
	var hatch: Vector2 = spot.call(walk.hatch_outside())
	draw_circle(hatch, 4.0, Color(1.0, 0.6, 0.15))
	draw_string(font, hatch + Vector2(8, 4), "Hatch", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	if walk.direct_blocked():
		var shut: Vector2 = spot.call((base.centre_of("airlock") + base.centre_of("hub")) * 0.5)
		draw_line(shut + Vector2(-8, 0), shut + Vector2(8, 0), Color(1.0, 0.35, 0.1), 4.0)
	var row := 0
	for wing: String in StationLayout.WINGS:
		var corner := Vector2(size.x - 130, 20 + row * 20)
		draw_rect(Rect2(corner, Vector2(14, 14)), WING_COLORS[wing])
		draw_string(font, corner + Vector2(22, 12), wing, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		row += 1
	# The walker: an arrowhead pointing the way faced.
	var at: Vector2 = spot.call(walk.diver.global_position)
	var ahead := heading.rotated(turn)
	var side := ahead.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + ahead * 11.0, at - ahead * 6.0 + side * 6.0, at - ahead * 6.0 - side * 6.0]),
		Color(0.35, 1.0, 0.45))
	draw_string(font, Vector2(14, size.y - 14), "STATION PLAN   %s" % ("up is the way you face   N: north up" if turning else "north up   N: close"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
