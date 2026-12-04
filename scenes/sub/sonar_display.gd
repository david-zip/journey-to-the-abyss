class_name SonarDisplay
extends Control

const INK := Color(0.56, 0.91, 0.53)
const CONTACT := Color(0.96, 0.88, 0.5)
const DIM := Color(0.18, 0.39, 0.24)
var sonar: PrototypeSonar
var vessel_online := true
## One round mark, reused for every return. An antialiased circle per return cost
## several milliseconds a redraw in enclosed water, where every ray comes back.
static var _dot: ImageTexture


static func _dot_texture() -> ImageTexture:
	if _dot == null:
		var image := Image.create(6, 6, false, Image.FORMAT_RGBA8)
		for x in range(6):
			for y in range(6):
				var distance := Vector2(x - 2.5, y - 2.5).length()
				image.set_pixel(x, y, Color(1, 1, 1, clampf(2.5 - distance, 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(image)
	return _dot


func _draw() -> void:
	if not vessel_online:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.005, 0.012, 0.009))
		return
	if sonar == null:
		return
	var font := ThemeDB.fallback_font
	var center := Vector2(size.x * 0.42, size.y * 0.56)
	var radius := minf(size.x * 0.31, size.y * 0.36)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.052, 0.034, 0.98))
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), DIM, false)
	for ring in range(1, 4):
		draw_arc(center, radius * ring / 3, 0, TAU, 48, DIM, 1, true)
	draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), DIM)
	draw_line(center - Vector2(0, radius), center + Vector2(0, radius), DIM)
	var mode := "AUTO" if sonar.automatic else "MANUAL"
	var coverage := "FULL" if sonar.full_sweep else "CONE"
	var status := "OFF"
	if sonar.powered:
		status = "%.1fs" % maxf(0.0, sonar.deadline - sonar.clock) if sonar.automatic else "READY"
	draw_string(font, Vector2(12, 21), "%s   %s   %s" % [mode, coverage, status], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	if sonar.powered and not sonar.full_sweep:
		var angle := deg_to_rad(sonar.aim.x) - PI / 2
		draw_arc(center, radius + 4, angle - 0.24, angle + 0.24, 16, INK, 2, true)
		draw_string(font, Vector2(size.x * 0.76, 54), "%+.0f°" % sonar.aim.y, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	if sonar.frame.is_empty():
		return
	var limit: float = sonar.frame.range
	var forward: Vector3 = -sonar.frame.basis.z
	var heading := fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)
	draw_string(font, Vector2(12, size.y - 9), "SHOT %03.0f°  %.0fm  /  %.0fm" % [heading, sonar.frame.depth, limit], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM.lightened(0.28))
	# A ring runs out to full range while echoes could still arrive, so an empty shot reads as sent.
	var listening := 2.0 * limit / PrototypeSonar.WAVE_SPEED
	var since: float = sonar.clock - sonar.frame.time
	if sonar.powered and since < listening:
		draw_arc(center, maxf(2.0, radius * since / listening), 0, TAU, 48, INK, 1.5, true)
	elif sonar.powered and sonar.frame_returns == 0 and since < PrototypeSonar.PERSISTENCE:
		draw_string(font, Vector2(size.x * 0.70, size.y - 30), "NO RETURN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	var marked: Array[Vector2] = []
	for echo in sonar.echoes:
		var age: float = sonar.clock - echo.time
		var fade := 1.0 - clampf(age / PrototypeSonar.PERSISTENCE, 0, 1)
		var point: Vector2 = center + Vector2(sin(echo.bearing), -cos(echo.bearing)) * (echo.range / limit) * radius
		if echo.contact:
			continue
		draw_texture(_dot_texture(), point - Vector2(3, 3), Color(INK, fade))
		var has_nearby_label := false
		for label in marked:
			if point.distance_squared_to(label) < 900.0:
				has_nearby_label = true
				break
		if not has_nearby_label:
			marked.append(point)
			draw_string(font, point + Vector2(4, -2), "%+.0f" % echo.depth, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK, fade * 0.85))

	for echo in sonar.echoes:
		if not echo.contact:
			continue
		var age: float = sonar.clock - echo.time
		var ink := Color(CONTACT, 1.0 - clampf(age / PrototypeSonar.PERSISTENCE, 0, 1))
		var point: Vector2 = center + Vector2(sin(echo.bearing), -cos(echo.bearing)) * (echo.range / limit) * radius
		draw_polyline(PackedVector2Array([
			point + Vector2.UP * 6, point + Vector2.RIGHT * 6, point + Vector2.DOWN * 6,
			point + Vector2.LEFT * 6, point + Vector2.UP * 6,
		]), ink, 1.6, true)
		draw_string(font, point + Vector2(8, -6), "%+.0f" % echo.depth,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
