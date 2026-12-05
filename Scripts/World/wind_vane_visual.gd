@tool
extends Node2D

const BRASS := Color("#c89050")
const BRASS_LIGHT := Color("#f6d597")
const BRASS_DARK := Color("#65503e")
const AIR := Color("#95e2e4")

var _size := Vector2.ZERO
@onready var _surge: GPUParticles2D = $SurgeBase
@onready var _wind: GPUParticles2D = $Wind


func _ready() -> void:
	set_notify_transform(true)
	# Each vane has its own length and width, even when several are active.
	_surge.process_material = _surge.process_material.duplicate()
	_wind.process_material = _wind.process_material.duplicate()
	_place_surge_at_base()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(_surge):
		_place_surge_at_base()
		queue_redraw()


func _place_surge_at_base() -> void:
	_surge.position = Vector2(0, 30).rotated(-global_rotation)


func configure(length_px: float, width_px: float, speed: float) -> void:
	_size = Vector2(length_px, width_px)
	queue_redraw()
	if not is_instance_valid(_wind):
		return

	var surge_material := _surge.process_material as ParticleProcessMaterial
	surge_material.emission_box_extents = Vector3(1, width_px * 0.5, 1)
	_surge.visibility_rect = Rect2(-40, -width_px * 0.5 - 40, 80, width_px + 80)

	# Keep the final particles inside the far end of the acceleration zone.
	var travel := minf(length_px, speed * _wind.lifetime)
	var emission_length := length_px - travel
	var wind_material := _wind.process_material as ParticleProcessMaterial
	wind_material.emission_box_extents = Vector3(emission_length * 0.5, width_px * 0.5, 1)
	wind_material.direction = Vector3.RIGHT
	wind_material.gravity = Vector3.ZERO
	wind_material.initial_velocity_min = travel / _wind.lifetime
	wind_material.initial_velocity_max = travel / _wind.lifetime
	_wind.position = Vector2(emission_length * 0.5, 0)
	_wind.visibility_rect = Rect2(-_wind.position.x, -width_px * 0.5, length_px, width_px).grow(16)


func set_active(value: bool) -> void:
	_surge.emitting = value
	_wind.emitting = value
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint() and _size.x > 0.0:
		draw_rect(Rect2(Vector2(0, -_size.y * 0.5), _size), Color(AIR, 0.36), false, 1.0)

	draw_set_transform(Vector2.ZERO, -global_rotation)
	draw_line(Vector2.ZERO, Vector2(0, 31), BRASS_DARK, 6.0)
	draw_line(Vector2(-1, 0), Vector2(-1, 31), BRASS, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 27), Vector2(5, 27), Vector2(10, 34), Vector2(-10, 34)]), BRASS)
	draw_arc(Vector2.ZERO, 11.0, 0, TAU, 24, BRASS, 2.0, true)
	draw_circle(Vector2.ZERO, 5.5, BRASS_DARK, true, -1, true)
	draw_circle(Vector2.ZERO, 3.0, AIR if _wind and _wind.emitting else BRASS_LIGHT, true, -1, true)
