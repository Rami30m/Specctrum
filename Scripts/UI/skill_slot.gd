extends Control
## One skill icon with a radial cooldown sweep and the seconds left.
## Call set_cooldown() every frame; left <= 0 means the skill is ready.

const BACKGROUND := Color("#19212bf0")
const RING_READY := Color("#92dfdf")
const RING_COOLING := Color("#4a5864")
const SWEEP := Color(0.02, 0.03, 0.05, 0.72)
const SWEEP_POINTS := 40

## Icon to draw (see weapon_hint_icon.gd): &"wind", &"pebble" or &"object".
@export var action: StringName = &"wind"
## Ring colour when the skill is ready.
@export var ready_color := RING_READY

var _left := 0.0
var _total := 0.0
var _icon: Control
var _overlay: Control
var _seconds: Label


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

	_icon = preload("res://Scripts/UI/weapon_hint_icon.gd").new()
	_icon.action = action
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_icon)
	_icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)

	_overlay = Control.new()
	_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_sweep)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_seconds = Label.new()
	_seconds.mouse_filter = MOUSE_FILTER_IGNORE
	_seconds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seconds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seconds.add_theme_font_size_override(&"font_size", 13)
	_seconds.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_seconds.add_theme_constant_override(&"outline_size", 4)
	add_child(_seconds)
	_seconds.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_refresh()


func set_cooldown(left: float, total: float) -> void:
	left = maxf(left, 0.0)
	if is_equal_approx(left, _left) and is_equal_approx(total, _total):
		return
	_left = left
	_total = total
	_refresh()


func is_ready() -> bool:
	return _left <= 0.0


func _refresh() -> void:
	if _seconds == null:
		return
	_seconds.text = "%.1f" % _left if _left > 0.0 else ""
	_icon.modulate.a = 1.0 if is_ready() else 0.45
	queue_redraw()
	_overlay.queue_redraw()


func _radius() -> float:
	return minf(size.x, size.y) * 0.5 - 1.0


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, _radius(), BACKGROUND, true, -1, true)
	var ring := ready_color if is_ready() else RING_COOLING
	draw_arc(center, _radius(), 0, TAU, SWEEP_POINTS, ring, 1.5, true)


## Dark pie over the part of the cooldown still remaining, shrinking clockwise.
func _draw_sweep() -> void:
	if is_ready() or _total <= 0.0:
		return
	var frac := clampf(_left / _total, 0.0, 1.0)
	var center := size * 0.5
	var radius := _radius() - 1.0
	var points := PackedVector2Array([center])
	var steps := maxi(2, ceili(SWEEP_POINTS * frac))
	var start := -PI / 2.0
	for i in steps + 1:
		points.append(center + Vector2.from_angle(start + TAU * frac * i / steps) * radius)
	_overlay.draw_colored_polygon(points, SWEEP)
