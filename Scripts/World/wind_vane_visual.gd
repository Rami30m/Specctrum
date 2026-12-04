@tool
extends Node2D

const BRASS := Color("#c89050")
const BRASS_LIGHT := Color("#f6d597")
const BRASS_DARK := Color("#65503e")
const AIR := Color("#95e2e4")
const STREAK_SPACING := 95.0

var _size := Vector2.ZERO
var _speed := 0.0
var _active := false
var _streak_offset := 0.0


func _ready() -> void:
	set_notify_transform(true)
	set_process(_active)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func configure(length_px: float, width_px: float, speed: float) -> void:
	_size = Vector2(length_px, width_px)
	_speed = speed
	queue_redraw()


func set_active(value: bool) -> void:
	_active = value
	set_process(value)
	queue_redraw()


func _process(delta: float) -> void:
	_streak_offset = fposmod(_streak_offset + _speed * delta, STREAK_SPACING)
	queue_redraw()


func _draw() -> void:
	var tunnel := Rect2(Vector2(0.0, -_size.y * 0.5), _size)
	if _active and tunnel.has_area():
		draw_rect(tunnel, Color(AIR, 0.08))
		draw_line(tunnel.position, Vector2(tunnel.end.x, tunnel.position.y), Color(AIR, 0.36), 1.0, true)
		draw_line(Vector2(0, tunnel.end.y), tunnel.end, Color(AIR, 0.36), 1.0, true)
		_draw_streaks()
	elif Engine.is_editor_hint() and tunnel.has_area():
		draw_rect(tunnel, Color(AIR, 0.36), false, 1.0)

	# The stand stays upright while the dial and arrow follow the tunnel's rotation.
	draw_set_transform(Vector2.ZERO, -global_rotation)
	draw_line(Vector2.ZERO, Vector2(0, 31), BRASS_DARK, 6.0)
	draw_line(Vector2(-1, 0), Vector2(-1, 31), BRASS, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 27), Vector2(5, 27), Vector2(10, 34), Vector2(-10, 34)]), BRASS)
	draw_set_transform(Vector2.ZERO)

	draw_line(Vector2(-22, 0), Vector2(20, 0), BRASS, 3.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(30, 0), Vector2(12, -8), Vector2(16, 0), Vector2(12, 8)]), BRASS_LIGHT)
	draw_colored_polygon(PackedVector2Array([Vector2(30, 0), Vector2(16, 0), Vector2(12, 8)]), BRASS)
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(-25, 8 * side), Vector2(-15, 8 * side), Vector2(-9, 0), Vector2(-19, 0)]), BRASS)
	draw_circle(Vector2.ZERO, 5.5, BRASS_DARK, true, -1, true)
	draw_circle(Vector2.ZERO, 3.0, AIR if _active else BRASS_LIGHT, true, -1, true)


func _draw_streaks() -> void:
	for lane in 3:
		var y := (lane - 1) * _size.y * 0.27
		var head := fposmod(_streak_offset + lane * 37.0, STREAK_SPACING)
		var streak_length := 26.0 + lane * 4.0
		while head - streak_length < _size.x:
			var tail := maxf(0.0, head - streak_length)
			var tip := minf(head, _size.x)
			draw_line(Vector2(tail, y), Vector2(tip, y), Color(AIR, 0.34), 2.0, true)
			if head <= _size.x:
				draw_circle(Vector2(head, y), 1.5, Color(AIR, 0.72))
			head += STREAK_SPACING
