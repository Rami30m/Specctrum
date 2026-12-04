@tool
extends Control

const WIND := Color("#92dfdf")
const PEBBLE := Color("#edbb7e")
const OBJECT := Color("#b6b4f6")

@export var action: StringName = &"wind":
	set(value):
		if action != value:
			action = value
			queue_redraw()

@export var cursor_badge := false


func _draw() -> void:
	var icon_scale := minf(size.x, size.y) / 24.0
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * icon_scale)
	if cursor_badge:
		draw_circle(Vector2.ZERO, 11.5, Color("#19212bf0"), true, -1, true)
		draw_arc(Vector2.ZERO, 11.2, 0, TAU, 40, Color("#718392"), 0.8, true)

	match action:
		&"wind":
			draw_line(Vector2(-7, -3), Vector2(3, -3), WIND, 1.7, true)
			draw_arc(Vector2(3, -5.5), 2.5, -PI, PI / 2.0, 14, WIND, 1.7, true)
			draw_line(Vector2(-5, 1), Vector2(8, 1), WIND, 1.7, true)
			draw_line(Vector2(-8, 5), Vector2(0, 5), WIND, 1.7, true)
			draw_arc(Vector2(0, 7), 2.0, -PI / 2.0, PI / 3.0, 10, WIND, 1.7, true)
		&"pebble":
			var stone := PackedVector2Array([
				Vector2(-8, 3), Vector2(-5, -4), Vector2(1, -7),
				Vector2(7, -3), Vector2(8, 3), Vector2(3, 6), Vector2(-5, 6)
			])
			draw_colored_polygon(stone, PEBBLE.darkened(0.18))
			stone.append(stone[0])
			draw_polyline(stone, PEBBLE, 1.4, true)
			draw_polyline(PackedVector2Array([Vector2(-5, -3), Vector2(0, -1), Vector2(6, -3)]), PEBBLE, 1.3, true)
		&"object":
			var cube := PackedVector2Array([
				Vector2(0, -8), Vector2(7, -4), Vector2(7, 4), Vector2(0, 8),
				Vector2(-7, 4), Vector2(-7, -4), Vector2(0, -8)
			])
			draw_polyline(cube, OBJECT, 1.7, true)
			draw_polyline(PackedVector2Array([Vector2(-7, -4), Vector2(0, 0), Vector2(7, -4)]), OBJECT, 1.4, true)
			draw_line(Vector2(0, 0), Vector2(0, 8), OBJECT, 1.4, true)
