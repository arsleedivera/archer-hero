extends Control


func _draw() -> void:
	var size := get_rect().size
	var center := size * 0.5
	var body_color := Color(0.78, 0.12, 0.08)
	var wing_color := Color(0.25, 0.08, 0.08)
	var horn_color := Color(1.0, 0.72, 0.28)
	var fire_color := Color(1.0, 0.48, 0.08)

	draw_polygon(
		PackedVector2Array([
			Vector2(center.x - 36, center.y + 8),
			Vector2(center.x - 170, center.y - 44),
			Vector2(center.x - 88, center.y + 42),
		]),
		PackedColorArray([wing_color, wing_color, wing_color])
	)
	draw_polygon(
		PackedVector2Array([
			Vector2(center.x + 36, center.y + 8),
			Vector2(center.x + 170, center.y - 44),
			Vector2(center.x + 88, center.y + 42),
		]),
		PackedColorArray([wing_color, wing_color, wing_color])
	)

	draw_circle(center + Vector2(0, 16), 48, body_color)
	draw_circle(center + Vector2(0, -34), 34, body_color)
	draw_polygon(
		PackedVector2Array([
			center + Vector2(-16, -66),
			center + Vector2(-36, -104),
			center + Vector2(-2, -76),
		]),
		PackedColorArray([horn_color, horn_color, horn_color])
	)
	draw_polygon(
		PackedVector2Array([
			center + Vector2(16, -66),
			center + Vector2(36, -104),
			center + Vector2(2, -76),
		]),
		PackedColorArray([horn_color, horn_color, horn_color])
	)
	draw_circle(center + Vector2(-13, -42), 4, Color.WHITE)
	draw_circle(center + Vector2(13, -42), 4, Color.WHITE)
	draw_circle(center + Vector2(-12, -42), 2, Color.BLACK)
	draw_circle(center + Vector2(14, -42), 2, Color.BLACK)
	draw_line(center + Vector2(-16, -20), center + Vector2(16, -20), Color(0.1, 0.02, 0.02), 3)

	draw_polygon(
		PackedVector2Array([
			center + Vector2(0, 0),
			center + Vector2(-18, 34),
			center + Vector2(18, 34),
		]),
		PackedColorArray([fire_color, Color(1.0, 0.8, 0.0), fire_color])
	)
