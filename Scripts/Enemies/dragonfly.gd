extends RigidBody2D

signal health_changed(current: int, maximum: int)

enum Phase { WANDER, RAM, RECOVER, FALL, RISE, CROSS }

const WANDER_RANGE := Vector2(110.0, 55.0)
const WANDER_SPEED := 75.0
const WANDER_ACCELERATION := 180.0
const RAM_SPEED := 540.0
const RAM_DURATION := 0.8
const RECOVERY_TIME := 0.9
const EnemyKnockback := preload("res://Scripts/Enemies/enemy_knockback.gd")
const FALL_DURATION := 0.75
const LOOK_AHEAD := 66.0
const CLIMB_STEP := 24.0
const MAX_OBSTACLE_CLIMB := 120.0
const BYPASS_SPEED := 180.0

@export_range(1, 100) var max_health := 3
@export_range(0, 100) var ram_damage := 1
## Maximum height of powered flight above the spawn point, in pixels.
@export_range(0, 512) var max_flight_height := 128.0
@onready var health := max_health
@onready var _home := global_position
@onready var _aggro: Area2D = $AggroArea
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

var _phase := Phase.WANDER
var _time_left := 0.0
var _wander_target := Vector2.ZERO
var _ram_direction := Vector2.RIGHT
var _bypass_target := Vector2.ZERO
var _obstacle_hit := KinematicCollision2D.new()


func _physics_process(_delta: float) -> void:
	var animation := &"attack" if _phase == Phase.RAM else &"idle"
	if _sprite.animation != animation:
		_sprite.play(animation)
	if _phase == Phase.RAM:
		if not is_zero_approx(_ram_direction.x):
			_sprite.flip_h = _ram_direction.x < 0.0
	elif absf(linear_velocity.x) > 1.0:
		_sprite.flip_h = linear_velocity.x < 0.0


func apply_knockback(impulse: Vector2) -> void:
	apply_central_impulse(impulse)


func on_gust_hit(impulse: Vector2, damage: int) -> void:
	apply_knockback(impulse)
	_phase = Phase.FALL
	_time_left = FALL_DURATION
	gravity_scale = 1.0
	take_damage(damage)


func take_damage(amount: int) -> void:
	if amount <= 0 or health == 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		queue_free()


func die() -> void:
	take_damage(health)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if health == 0:
		return
	_update_flight(state)
	if _phase != Phase.FALL:
		# Brake at the ceiling, or descend if a gust carried us above it.
		var distance_to_ceiling := _home.y - max_flight_height - state.transform.origin.y
		var limit_y := minf(distance_to_ceiling / state.step, WANDER_SPEED)
		state.linear_velocity.y = maxf(state.linear_velocity.y, limit_y)


func _update_flight(state: PhysicsDirectBodyState2D) -> void:
	var position_now := state.transform.origin
	_time_left -= state.step
	match _phase:
		Phase.WANDER:
			for body in _aggro.get_overlapping_bodies():
				if body is CharacterBody2D and body.is_in_group(&"player"):
					var target: Vector2 = body.global_position
					target.y = maxf(target.y, _home.y - max_flight_height)
					if _try_bypass(state, target - position_now):
						return
					_ram_direction = position_now.direction_to(target)
					# A single impulse leaves the charge open to gusts and collisions.
					state.apply_central_impulse((_ram_direction * RAM_SPEED - state.linear_velocity) * mass)
					_phase = Phase.RAM
					_time_left = RAM_DURATION
					return

			if _time_left <= 0.0 or position_now.distance_to(_wander_target) < 8.0:
				_wander_target = _home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * WANDER_RANGE
				_time_left = randf_range(1.0, 2.5)
			var offset := _wander_target - position_now
			if _try_bypass(state, offset):
				return
			var desired := offset.limit_length(WANDER_SPEED)
			var steering := (desired - state.linear_velocity).limit_length(WANDER_ACCELERATION * state.step)
			state.apply_central_impulse(steering * mass)

		Phase.RAM:
			for index in state.get_contact_count():
				var body := state.get_contact_collider_object(index)
				if body is CharacterBody2D and body.is_in_group(&"player"):
					var push := EnemyKnockback.push_away(body, position_now.x, _ram_direction.x)
					if body.has_method("take_damage"):
						body.call("take_damage", ram_damage)
					state.apply_central_impulse(-push * 90.0 * mass)
					_begin_recovery()
					return
			if _time_left > 0.0 and _try_bypass(state, _ram_direction * LOOK_AHEAD):
				return
			if _time_left <= 0.0 or state.get_contact_count() > 0:
				_begin_recovery()

		Phase.RECOVER:
			state.linear_velocity = state.linear_velocity.move_toward(Vector2.ZERO, RAM_SPEED * state.step)
			if _time_left <= 0.0:
				_phase = Phase.WANDER

		Phase.FALL:
			if _time_left <= 0.0:
				gravity_scale = 0.0
				_phase = Phase.WANDER

		Phase.RISE, Phase.CROSS:
			var waypoint := _bypass_target
			if _phase == Phase.RISE:
				waypoint.x = position_now.x
			var offset := waypoint - position_now
			state.linear_velocity = (offset / state.step).limit_length(BYPASS_SPEED)
			if _time_left <= 0.0:
				_begin_recovery()
			elif offset.length() < 2.0:
				_phase = Phase.CROSS if _phase == Phase.RISE else Phase.WANDER
				if _phase == Phase.WANDER:
					_time_left = 0.0


func _try_bypass(state: PhysicsDirectBodyState2D, motion: Vector2) -> bool:
	if absf(motion.x) < 1.0:
		return false
	var start := state.transform
	if not test_move(start, motion.limit_length(LOOK_AHEAD), _obstacle_hit):
		return false
	var obstacle := _obstacle_hit.get_collider() as Node
	if obstacle == null or obstacle.is_in_group(&"player"):
		return false
	# Sweep the whole body up, then across, before committing to either leg.
	var across := Vector2(_obstacle_hit.get_travel().x + signf(motion.x) * LOOK_AHEAD, 0)
	var headroom := minf(MAX_OBSTACLE_CLIMB, start.origin.y - (_home.y - max_flight_height))
	var climb := 0.0
	while climb < headroom:
		climb = minf(climb + CLIMB_STEP, headroom)
		var up := Vector2.UP * climb
		if test_move(start, up):
			break
		if not test_move(start.translated(up), across):
			_bypass_target = start.origin + up + across
			_phase = Phase.RISE
			_time_left = (climb + across.length()) / BYPASS_SPEED + 0.5
			state.linear_velocity = Vector2.ZERO
			return true
	return false


func _begin_recovery() -> void:
	_phase = Phase.RECOVER
	_time_left = RECOVERY_TIME
