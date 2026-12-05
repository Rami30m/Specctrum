@tool
extends Node2D

var _phase := 0.0


func _ready() -> void:
	_phase = fposmod(global_position.x * 0.13, TAU)
	set_process(not Engine.is_editor_hint())


func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 6.5, TAU * 5.0)
	$Light.energy = 1.15 + sin(_phase) * 0.07 + sin(_phase * 2.4) * 0.04
	queue_redraw()


func _draw() -> void:
	var drift := sin(_phase) * 2.1
	var lift := cos(_phase * 2.4) * 1.5
	# Wall bracket and the metal brazier.
	draw_line(Vector2(-8, 31), Vector2(2, 24), Color("#536067"), 4.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 10), Vector2(4,10), Vector2(1,33), Vector2(-3,34)]), Color("#6f5340"))
	draw_colored_polygon(PackedVector2Array([Vector2(-9,7), Vector2(9,7), Vector2(5,15), Vector2(-4,15)]), Color("#4b4747"))
	draw_line(Vector2(-9,7), Vector2(9,7), Color("#bc9569"), 2.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-5,7), Vector2(-8,-1), Vector2(-4,-10),
		Vector2(-3,-5), Vector2(2 + drift,-21 + lift), Vector2(3,-8), Vector2(7,-12),
		Vector2(8,1), Vector2(4,7)]), Color("#e97737"))
	draw_colored_polygon(PackedVector2Array([Vector2(-3,6), Vector2(-4,0), Vector2(drift,-11 + lift),
		Vector2(2,-4), Vector2(4,-7), Vector2(4,3), Vector2(2,6)]), Color("#ffdd87"))
	draw_line(Vector2(drift, -25 + lift), Vector2(drift + 0.6, -27 + lift), Color("#e4ae6f"), 1.2)
