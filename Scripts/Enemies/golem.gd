extends RigidBody2D

signal health_changed(current: int, maximum: int)

const EnemyKnockback := preload("res://Scripts/Enemies/enemy_knockback.gd")

@export_range(1, 100) var max_health := 5
@export var walk_speed := 48.0
@export var walk_acceleration := 210.0
@export var patrol_distance := 90.0
@export_range(1, 10) var melee_damage := 1
@export_range(0.1, 10.0) var attack_interval := 1.0
@export var show_attack_area := true:
	set(value):
		show_attack_area = value
		queue_redraw()

@onready var health := max_health
@onready var _home_x := global_position.x
@onready var _aggro: Area2D = $AggroArea
@onready var _melee: Area2D = $AttackArea

var _patrol_direction := 1.0
var _attack_cooldown := 0.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if health == 0:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - state.step)
	var grounded := false
	for index in state.get_contact_count():
		if state.get_contact_local_normal(index).y < -0.6:
			grounded = true
			break
	if not grounded:
		return

	var x := state.transform.origin.x
	var target := _player_in(_aggro)
	var direction := _patrol_direction
	if target != null:
		if _melee.overlaps_body(target):
			direction = 0.0
			if _attack_cooldown <= 0.0:
				_attack_cooldown = attack_interval
				EnemyKnockback.push_away(target, x, _patrol_direction)
				target.take_damage(melee_damage)
		else:
			direction = signf(target.global_position.x - x)
	else:
		if x >= _home_x + patrol_distance:
			_patrol_direction = -1.0
		elif x <= _home_x - patrol_distance:
			_patrol_direction = 1.0
		direction = _patrol_direction

	var desired_x := direction * walk_speed
	var change := move_toward(state.linear_velocity.x, desired_x, walk_acceleration * state.step)
	state.apply_central_impulse(Vector2((change - state.linear_velocity.x) * mass, 0.0))


func _player_in(area: Area2D) -> Player:
	for body in area.get_overlapping_bodies():
		if body is Player and body.health > 0:
			return body
	return null


func on_gust_hit(impulse: Vector2, damage: int) -> void:
	apply_central_impulse(impulse)
	take_damage(damage)


func take_damage(amount: int, from_player := true) -> void:
	if amount <= 0 or health == 0:
		return
	if from_player:
		var target := _player_in(_melee)
		if target != null:
			EnemyKnockback.push_away(target, global_position.x, _patrol_direction)
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		queue_free()


func die() -> void:
	take_damage(health, false)


func _draw() -> void:
	if not show_attack_area:
		return
	var collider: CollisionShape2D = $AttackArea/CollisionShape2D
	var size := (collider.shape as RectangleShape2D).size
	var rect := Rect2(to_local(collider.global_position) - size * 0.5, size)
	draw_rect(rect, Color(1.0, 0.25, 0.18, 0.2))
	draw_rect(rect, Color(1.0, 0.42, 0.28, 0.95), false, 2.0)
