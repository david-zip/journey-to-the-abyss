class_name StationMap
extends Control
## A floor plan of the station with the walker's position and heading, north up.
## A test aid, not the game's paper chart.

## Seconds between redraws while open.
const REDRAW := 0.1
## East and south limits of the plan, in metres from the hub.
const PLAN := Rect2(-76, -76, 132, 128)

var walk: StationWalk
var _wait := 0.0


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
	var scale := minf(size.x / PLAN.size.x, size.y / PLAN.size.y) * 0.92
	var offset := size * 0.5 - PLAN.get_center() * scale
	var spot := func(at: Vector3) -> Vector2: return offset + Vector2(at.x, at.z) * scale
	var font := ThemeDB.fallback_font
	var base := walk.base
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.03, 0.05, 0.9))
	var deck := Color(0.20, 0.27, 0.30)
	for link: Array in StationLayout.LINKS:
		draw_line(spot.call(base.centre_of(link[0])), spot.call(base.centre_of(link[1])), deck, WorldBase.HALF * 2.0 * scale)
	for key: String in StationLayout.ROOMS:
		var middle: Vector2 = spot.call(base.centre_of(key))
		var radius := base.radius_of(key) * scale
		draw_circle(middle, radius, Color(0.28, 0.24, 0.12) if key == StationWalk.SURVEY else deck)
		draw_arc(middle, radius, 0.0, TAU, 40, Color(0.55, 0.65, 0.68), 1.0, true)
		var title: String = StationLayout.ROOMS[key][0]
		draw_string(font, middle + Vector2(-60, 4), title, HORIZONTAL_ALIGNMENT_CENTER, 120, 12)
	var hatch: Vector2 = spot.call(walk.hatch_outside())
	draw_circle(hatch, 4.0, Color(1.0, 0.6, 0.15))
	draw_string(font, hatch + Vector2(8, 4), "Hatch", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	if walk.direct_blocked():
		var shut: Vector2 = spot.call((base.centre_of("airlock") + base.centre_of("hub")) * 0.5)
		draw_line(shut + Vector2(-8, 0), shut + Vector2(8, 0), Color(1.0, 0.35, 0.1), 4.0)
	# The walker: an arrowhead pointing the way faced.
	var at: Vector2 = spot.call(walk.diver.global_position)
	var forward := -walk.diver.global_basis.z
	var ahead := Vector2(forward.x, forward.z).normalized()
	var side := ahead.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + ahead * 11.0, at - ahead * 6.0 + side * 6.0, at - ahead * 6.0 - side * 6.0]),
		Color(0.35, 1.0, 0.45))
	draw_string(font, Vector2(14, size.y - 14), "STATION PLAN   north up   N closes", HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
