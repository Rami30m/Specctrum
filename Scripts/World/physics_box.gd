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
## - Enemies (anything with take_damage() not in group "player") are never pushed by
##   the box. A slightly bigger hitbox, swept along the box's motion, spots them just
##   before contact; the box then ignores their collision, bounces off on its own and
##   deals damage = floor(mass * speed toward the enemy / momentum_per_damage).
##   Works for thrown, flicked and held boxes.

signal hit_enemy(enemy: Node2D, damage: int)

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

@export_group("Damage")
## Momentum (mass * speed) needed per point of damage.
## Example with 500: mass 1 at 600 px/s = 1, at 1200 px/s = 2; mass 4 at 300 px/s = 2.
@export var momentum_per_damage := 500.0
## Below this speed toward the enemy there is no damage (box only bounces off).
@export var damage_min_speed := 200.0
@export var max_damage := 5
## Seconds before the same enemy can be damaged again by this box.
@export var hit_cooldown := 0.4
## Extra hitbox size around the box, so enemies are found just before they touch it.
@export var hit_margin := 4.0

var _hit_shape: RectangleShape2D
## Enemies whose collision with this box is currently off. Restored once apart.
var _ignored := {}
## Enemy -> seconds left before it can be damaged again.
var _cooldowns := {}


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
	_hit_shape = RectangleShape2D.new()
	_hit_shape.size = size + Vector2.ONE * hit_margin * 2.0
	queue_redraw()


# --- Enemy hits ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _hit_shape == null:
		return
	for enemy in _cooldowns.keys():
		_cooldowns[enemy] -= delta
		if _cooldowns[enemy] <= 0.0 or not is_instance_valid(enemy):
			_cooldowns.erase(enemy)
	_restore_separated()
	# Sweep the hitbox along this frame's motion so fast throws cannot skip past.
	for enemy in _enemies_in_hitbox(linear_velocity * delta):
		if _ignored.has(enemy):
			continue
		_ignored[enemy] = true
		add_collision_exception_with(enemy)
		if enemy is PhysicsBody2D:
			(enemy as PhysicsBody2D).add_collision_exception_with(self)
		_hit(enemy)


func _hit(enemy: Node2D) -> void:
	var n := (enemy.global_position - global_position).normalized()
	if n == Vector2.ZERO:
		n = linear_velocity.normalized()
	var closing := linear_velocity.dot(n)
	if closing <= 0.0:
		return
	# Bounce off like a wall: flip the part of the velocity that points at the enemy.
	linear_velocity -= n * closing * (1.0 + bounce)
	if closing < damage_min_speed or _cooldowns.has(enemy):
		return
	var damage := mini(floori(mass * closing / momentum_per_damage), max_damage)
	if damage <= 0:
		return
	_cooldowns[enemy] = hit_cooldown
	enemy.call("take_damage", damage)
	hit_enemy.emit(enemy, damage)


## Turns collision back on for ignored enemies that no longer touch the hitbox.
func _restore_separated() -> void:
	if _ignored.is_empty():
		return
	var touching := _enemies_in_hitbox(Vector2.ZERO)
	for enemy in _ignored.keys():
		if not is_instance_valid(enemy):
			_ignored.erase(enemy)
		elif not touching.has(enemy):
			remove_collision_exception_with(enemy)
			if enemy is PhysicsBody2D:
				(enemy as PhysicsBody2D).remove_collision_exception_with(self)
			_ignored.erase(enemy)


func _enemies_in_hitbox(motion: Vector2) -> Array[Node2D]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _hit_shape
	query.transform = global_transform
	query.motion = motion
	query.collision_mask = collision_mask
	query.collide_with_areas = false
	var exclude: Array[RID] = [get_rid()]
	query.exclude = exclude
	var found: Array[Node2D] = []
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 16):
		var node := hit["collider"] as Node2D
		if _is_enemy(node) and not found.has(node):
			found.append(node)
	return found


func _is_enemy(node: Node2D) -> bool:
	return node != null and node != self and not (node is PhysicsBox) and node.has_method("take_damage") and not node.is_in_group(&"player")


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
