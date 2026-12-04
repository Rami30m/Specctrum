extends RigidBody2D

signal health_changed(current: int, maximum: int)

enum Phase { WANDER, RAM, RECOVER, FALL }

const WANDER_RANGE := Vector2(110.0, 55.0)
const WANDER_SPEED := 75.0
const WANDER_ACCELERATION := 180.0
const RAM_SPEED := 540.0
const RAM_DURATION := 0.8
const RECOVERY_TIME := 0.9
const KNOCKBACK_SPEED := 420.0
const FALL_DURATION := 0.75

@export_range(1, 100) var max_health := 3
@export_range(0, 100) var ram_damage := 1
@onready var health := max_health
@onready var _home := global_position
@onready var _aggro: Area2D = $AggroArea

var _phase := Phase.WANDER
var _time_left := 0.0
var _wander_target := Vector2.ZERO
var _ram_direction := Vector2.RIGHT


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
	var position_now := state.transform.origin
	_time_left -= state.step
	match _phase:
		Phase.WANDER:
			for body in _aggro.get_overlapping_bodies():
				if body is CharacterBody2D and body.is_in_group(&"player"):
					_ram_direction = position_now.direction_to(body.global_position)
					# A single impulse leaves the charge open to gusts and collisions.
					state.apply_central_impulse(_ram_direction * RAM_SPEED * mass)
					_phase = Phase.RAM
					_time_left = RAM_DURATION
					return

			if _time_left <= 0.0 or position_now.distance_to(_wander_target) < 8.0:
				_wander_target = _home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * WANDER_RANGE
				_time_left = randf_range(1.0, 2.5)
			var desired := (_wander_target - position_now).limit_length(WANDER_SPEED)
			var steering := (desired - state.linear_velocity).limit_length(WANDER_ACCELERATION * state.step)
			state.apply_central_impulse(steering * mass)

		Phase.RAM:
			for index in state.get_contact_count():
				var body := state.get_contact_collider_object(index)
				if body is CharacterBody2D and body.is_in_group(&"player"):
					var side := signf(body.global_position.x - position_now.x)
					if is_zero_approx(side):
						side = -1.0 if _ram_direction.x < 0.0 else 1.0
					var push := Vector2(side, -0.45).normalized()
					if body.has_method("apply_knockback"):
						body.call("apply_knockback", push * KNOCKBACK_SPEED)
					else:
						body.velocity += push * KNOCKBACK_SPEED
					if body.has_method("take_damage"):
						body.call("take_damage", ram_damage)
					state.apply_central_impulse(-push * 90.0 * mass)
					_begin_recovery()
					return
			if _time_left <= 0.0 or state.get_contact_count() > 0:
				_begin_recovery()

		Phase.RECOVER:
			if _time_left <= 0.0:
				_phase = Phase.WANDER

		Phase.FALL:
			if _time_left <= 0.0:
				gravity_scale = 0.0
				_phase = Phase.WANDER


func _begin_recovery() -> void:
	_phase = Phase.RECOVER
	_time_left = RECOVERY_TIME
