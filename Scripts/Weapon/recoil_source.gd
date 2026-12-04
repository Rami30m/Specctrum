class_name MovementRecoil extends MovementSource
## Gust recoil for the player's MovementComponent (EXTERNAL channel).
##
## Adds a decaying push on top of the other sources, so the player keeps
## input control while flying. The weathervane writes the vertical part straight
## into MovementGravityJump.velocity.y (so gravity, landing and ceilings are
## handled by the existing jump code); this source only carries what is left:
## the horizontal part, or everything if the body has no gravity source.

## Deceleration while on the floor (px/s^2). High = short slide after landing.
@export var ground_friction := 2200.0
## Deceleration in the air (px/s^2). Low = long cannon-style flight.
@export var air_friction := 350.0


func _init() -> void:
	id = "recoil"
	channel = MoveChannel.EXTERNAL


func get_velocity(delta) -> Vector2:
	var friction := air_friction
	if body != null:
		# Stop pushing into whatever we just hit instead of sticking to it.
		if body.is_on_wall():
			var n := body.get_wall_normal()
			var into := velocity.dot(n)
			if into < 0.0:
				velocity -= n * into
		if body.is_on_floor():
			friction = ground_friction
			velocity.y = minf(velocity.y, 0.0)
		if body.is_on_ceiling():
			velocity.y = maxf(velocity.y, 0.0)
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	return velocity
