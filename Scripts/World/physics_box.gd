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
##   before contact. It bounces off and deals its size tier's damage once per throw.
## - Players (CharacterBody2D in group "player") nudge the box when they walk into
##   it: an impulse on first touch, then a small force while they keep pushing.
##   move_and_slide() never pushes rigid bodies, so the box reads the player's
##   slide collisions itself.
## - Golems wreck boxes they walk into: smash() breaks it into debris, golem_throw()
##   flings it and the box hurts the first player it hits.

signal hit_enemy(enemy: Node2D, damage: int)
signal hit_player(player: Node2D, damage: int)

const EnemyKnockback := preload("res://Scripts/Enemies/enemy_knockback.gd")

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
@export_enum("Small:1", "Medium:2", "Large:3") var throw_damage: int = 2
## Slower releases count as setting the box down.
@export var min_throw_speed := 60.0
## Extra hitbox size around the box, so enemies are found just before they touch it.
@export var hit_margin := 4.0

@export_group("Hit Feedback")
## Played on top of an enemy the thrown box damages. Empty = default Imcts sprite.
@export var impact_scene: PackedScene = preload("res://Scenes/Weapon/impact_effect.tscn")
## Camera shake on damaging hit: max offset in pixels. 0 = off.
@export var hit_shake_strength := 10.0
@export var hit_shake_duration := 0.18

@export_group("Player Push")
## Impulse when a player first bumps into the box. Heavier boxes move less.
@export var player_push_impulse := 5
## Force each physics frame while the player keeps walking into it. 0 = off.
@export var player_push_force := 3
## Ignore pushes from above/below (standing on the box or hitting it from under).
@export var player_push_sideways_only := true

@export_group("Golem")
## Damage a golem-thrown box deals to the player it hits.
@export_range(0, 10) var golem_throw_damage := 1
## Spin given to a golem-thrown box (rad/s).
@export var golem_throw_spin := 8.0

var _player_touching := false
var _hit_shape: RectangleShape2D
## Enemies whose collision with this box is currently off. Restored once apart.
var _ignored := {}
var _thrown := false
## Set by golem_throw(). The box hurts the first player it hits until it settles.
var _hostile := false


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
	max_contacts_reported = 4


func begin_throw(launch_velocity: Vector2) -> void:
	_thrown = launch_velocity.length() >= min_throw_speed


func cancel_throw() -> void:
	_thrown = false


## True while a player throw can still damage an enemy.
func is_thrown() -> bool:
	return _thrown


## Called by a golem. Flings the box; it hurts the first player it hits.
func golem_throw(launch_velocity: Vector2) -> void:
	cancel_throw()
	sleeping = false
	linear_velocity = launch_velocity
	angular_velocity = signf(launch_velocity.x) * golem_throw_spin
	_hostile = true


## Called by a golem. Breaks the box into debris and removes it.
func smash() -> void:
	if is_queued_for_deletion():
		return
	var debris := CPUParticles2D.new()
	debris.one_shot = true
	debris.explosiveness = 1.0
	debris.amount = 16
	debris.lifetime = 0.7
	debris.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	debris.emission_rect_extents = size * 0.5
	debris.direction = Vector2.UP
	debris.spread = 70.0
	debris.initial_velocity_min = 90.0
	debris.initial_velocity_max = 240.0
	debris.gravity = Vector2(0.0, 700.0)
	debris.angular_velocity_min = -360.0
	debris.angular_velocity_max = 360.0
	debris.scale_amount_min = 3.0
	debris.scale_amount_max = clampf(minf(size.x, size.y) * 0.2, 4.0, 12.0)
	debris.color = color
	debris.finished.connect(debris.queue_free)
	get_parent().add_child(debris)
	debris.global_position = global_position
	debris.emitting = true
	queue_free()


func apply_knockback(impulse: Vector2) -> void:
	cancel_throw()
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

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	# A box at rest loses the throw even if someone moves it again later.
	if _thrown and state.get_contact_count() > 0 and state.linear_velocity.length() < min_throw_speed:
		cancel_throw()
	if _hostile and state.get_contact_count() > 0 and state.linear_velocity.length() < min_throw_speed:
		_hostile = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _hit_shape == null:
		return
	_restore_separated()
	_update_player_push()
	if _hostile:
		_hit_player(linear_velocity * delta)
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
	if not _thrown:
		return
	cancel_throw()
	enemy.call("take_damage", throw_damage)
	HitFeedback.play(self, enemy, impact_scene, hit_shake_strength, hit_shake_duration)
	hit_enemy.emit(enemy, throw_damage)


func _hit_player(motion: Vector2) -> void:
	for node in _bodies_in_hitbox(motion):
		if not node.is_in_group(&"player") or not node.has_method("take_damage"):
			continue
		_hostile = false
		if node is CharacterBody2D:
			EnemyKnockback.push_away(node as CharacterBody2D, global_position.x, signf(linear_velocity.x))
		node.call("take_damage", golem_throw_damage)
		hit_player.emit(node, golem_throw_damage)
		return


func _update_player_push() -> void:
	var push_dir := Vector2.ZERO
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as CharacterBody2D
		if player == null:
			continue
		for i in player.get_slide_collision_count():
			var col := player.get_slide_collision(i)
			if col.get_collider() != self:
				continue
			# Normal points from the box to the player; push the other way.
			var dir := -col.get_normal()
			if player_push_sideways_only and absf(dir.y) > 0.7:
				continue
			push_dir += dir
	if push_dir == Vector2.ZERO:
		_player_touching = false
		return
	push_dir = push_dir.normalized()
	cancel_throw()
	sleeping = false
	if not _player_touching:
		apply_central_impulse(push_dir * player_push_impulse)
	elif player_push_force > 0.0:
		apply_central_force(push_dir * player_push_force)
	_player_touching = true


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
	var found: Array[Node2D] = []
	for node in _bodies_in_hitbox(motion):
		if _is_enemy(node):
			found.append(node)
	return found


func _bodies_in_hitbox(motion: Vector2) -> Array[Node2D]:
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
		if node != null and not found.has(node):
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
