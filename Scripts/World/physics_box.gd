@tool
class_name PhysicsBox
extends RigidBody2D
## Pushable physics box. Give each instance its own `size` and `mass` (RigidBody2D
## property) to make light/heavy, small/big boxes.
##
## - Weathervane flick (RMB on the box, drag, release) calls apply_central_impulse()
##   directly. Same impulse for every box, so heavy boxes move less.
## - Gust pushes it through apply_knockback(Vector2) (duck-typed contract).
## - Sits on collision layer 1 like the world, so the player can stand on it.
##   Pebbles can NOT be pulled from it (only StaticBody2D / TileMapLayer give pebbles).

@export var size := Vector2(48, 48):
	set(value):
		size = value.max(Vector2(4, 4))
		_apply_size()
@export var color := Color(0.62, 0.45, 0.28):
	set(value):
		color = value
		queue_redraw()
## How much speed is kept when hitting walls/floor (0 = dead stop, 1 = no loss).
@export_range(0.0, 1.0) var bounce := 0.45
## Surface friction. Low = slides and skids, high = grips and tumbles.
@export_range(0.0, 1.0) var friction := 0.4


func _ready() -> void:
	_apply_size()
	if Engine.is_editor_hint():
		return
	# Built at runtime (not saved in the scene) so each box keeps its own values.
	var mat := PhysicsMaterial.new()
	mat.bounce = bounce
	mat.friction = friction
	physics_material_override = mat
	# Fast throws would otherwise tunnel through thin walls.
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE


func apply_knockback(impulse: Vector2) -> void:
	sleeping = false
	apply_central_impulse(impulse)


func _apply_size() -> void:
	if not is_inside_tree():
		return
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null:
		return
	# Own shape per box, so resizing one instance never resizes the others.
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	var inset := minf(minf(size.x, size.y) * 0.15, 6.0)
	draw_rect(rect, color.darkened(0.35))
	draw_rect(rect.grow(-inset), color)
	# Cross planks so rotation is visible.
	var a := rect.position + Vector2(inset, inset)
	var b := rect.end - Vector2(inset, inset)
	draw_line(a, b, color.darkened(0.35), inset)
	draw_line(Vector2(a.x, b.y), Vector2(b.x, a.y), color.darkened(0.35), inset)
