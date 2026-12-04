extends RefCounted

const SPEED := 420.0
const DECELERATION := 900.0


static func push_away(target: CharacterBody2D, origin_x: float, facing_x: float) -> Vector2:
	var side := signf(target.global_position.x - origin_x)
	if is_zero_approx(side):
		side = -1.0 if facing_x < 0.0 else 1.0
	var direction := Vector2(side, -0.45).normalized()
	var impulse := direction * SPEED
	if target.has_method("apply_knockback"):
		target.call("apply_knockback", impulse)
		return direction
	var movement := target.get_node_or_null("MovementComponent") as MovementComponent
	if movement == null:
		target.velocity += impulse
		return direction

	var source := MovementSource.new()
	source.id = "enemy_knockback_%d" % source.get_instance_id()
	source.channel = MoveChannel.EXTERNAL
	source.velocity = impulse
	movement.add_source(source)
	var decay := movement.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	decay.tween_property(source, "velocity", Vector2.ZERO, SPEED / DECELERATION)
	decay.tween_callback(movement.remove_source.bind(source.id))
	return direction
