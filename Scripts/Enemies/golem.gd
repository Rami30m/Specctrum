extends RigidBody2D

signal health_changed(current: int, maximum: int)

const EnemyKnockback := preload("res://Scripts/Enemies/enemy_knockback.gd")

@export_range(1, 100) var max_health := 5
@export var walk_speed := 48.0
@export var walk_acceleration := 210.0
@export var patrol_distance := 90.0
@export_range(1, 10) var melee_damage := 1
@export_range(0.1, 10.0) var attack_interval := 1.0
@export var show_attack_area := false:
	set(value):
		show_attack_area = value
		queue_redraw()
## Size multiplier for the hit impact sprite (pebble/box hits). See HitFeedback.
@export var impact_scale := 1.8

@export_group("Box Wrecking")
## Every PhysicsBox the golem touches is wrecked. This is the chance it gets
## smashed to debris; otherwise the golem throws it (and the box hurts the player).
@export_range(0.0, 1.0) var box_smash_chance := 0.5
## Launch velocity of a thrown box. x is flipped toward the box's side.
@export var box_throw_velocity := Vector2(320.0, -300.0)
## How far past the golem's body a box still counts as touching.
@export var box_reach := 8.0
## A thrown box is left alone for this long, so it is not re-hit while flying off.
@export var box_rehit_delay := 0.6
@export_group("")

@onready var health := max_health
@onready var _home_x := global_position.x
@onready var _aggro: Area2D = $AggroArea
@onready var _melee: Area2D = $AttackArea
@onready var _sprite: AnimatedSprite2D = $Sprite

var _patrol_direction := 1.0
var _attack_cooldown := 0.0
var _box_sensor: Area2D
## PhysicsBox -> msec time until which the golem ignores it.
var _box_ignore_until := {}
## Set in _integrate_forces when a melee hit lands; _process starts the attack animation.
var _attack_started := false
## 1.0 = facing right (the sprites face right), -1.0 = left.
var _facing := 1.0


func _ready() -> void:
	# Built in code so golem.tscn stays untouched. Boxes add a collision exception
	# with enemies, so the golem never bumps them physically; this area finds them.
	var body_shape := $CollisionShape2D.shape as RectangleShape2D
	var rect := RectangleShape2D.new()
	rect.size = body_shape.size + Vector2.ONE * box_reach * 2.0
	var sensor_shape := CollisionShape2D.new()
	sensor_shape.shape = rect
	_box_sensor = Area2D.new()
	_box_sensor.collision_layer = 0
	_box_sensor.monitorable = false
	_box_sensor.add_child(sensor_shape)
	add_child(_box_sensor)
	_sprite.animation_finished.connect(_on_animation_finished)


func _process(_delta: float) -> void:
	if health == 0:
		return
	if _attack_started:
		_attack_started = false
		_sprite.play(&"attack")
		_sprite.set_frame_and_progress(0, 0.0)
	elif not (_sprite.animation == &"attack" and _sprite.is_playing()):
		if absf(linear_velocity.x) > 5.0:
			_facing = signf(linear_velocity.x)
			_sprite.play(&"walk")
		else:
			_sprite.play(&"idle")
	_sprite.flip_h = _facing < 0.0


func _physics_process(_delta: float) -> void:
	if health == 0:
		return
	var now := Time.get_ticks_msec()
	for box in _box_ignore_until.keys():
		if not is_instance_valid(box) or now >= _box_ignore_until[box]:
			_box_ignore_until.erase(box)
	for body in _box_sensor.get_overlapping_bodies():
		if body is PhysicsBox and not body.is_queued_for_deletion() and not _box_ignore_until.has(body):
			# Let a player-thrown box land its hit (damage + impact + shake) first;
			# the sensor is bigger than the box hitbox and would wreck it too early.
			if (body as PhysicsBox).is_thrown():
				continue
			_wreck_box(body)


func _wreck_box(box: PhysicsBox) -> void:
	if randf() < box_smash_chance:
		box.smash()
		return
	var side := signf(box.global_position.x - global_position.x)
	if is_zero_approx(side):
		side = _patrol_direction
	box.golem_throw(Vector2(box_throw_velocity.x * side, box_throw_velocity.y))
	_box_ignore_until[box] = Time.get_ticks_msec() + int(box_rehit_delay * 1000.0)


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
				_attack_started = true
				var side := signf(target.global_position.x - x)
				if not is_zero_approx(side):
					_facing = side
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
		_start_death()


## Plays the death animation; the golem is removed when it ends.
func _start_death() -> void:
	# Stop colliding with and hurting anything while the death animation plays.
	collision_layer = 0
	_aggro.set_deferred(&"monitoring", false)
	_melee.set_deferred(&"monitoring", false)
	_box_sensor.set_deferred(&"monitoring", false)
	set_deferred(&"freeze", true)
	show_attack_area = false
	_sprite.flip_h = _facing < 0.0
	_sprite.play(&"dead")


func _on_animation_finished() -> void:
	if _sprite.animation == &"dead":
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
