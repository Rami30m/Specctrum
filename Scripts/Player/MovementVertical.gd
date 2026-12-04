class_name MovementGravityJump extends MovementSource

@export var gravity: float = 1400.0
@export var jump_speed: float = 700.0
@export var max_fall_speed: float = 900.0
@export var jump_action: StringName = "space"   # добавь действие "jump" в Input Map
@export var coyote_time: float = 0.1
@export var jump_buffer: float = 0.1
@export var jump_cut: float = 0.5               # множитель скорости при раннем отпускании

var _coyote: float = 0.0
var _buffer: float = 0.0


func _init() -> void:
	channel = MoveChannel.VERTICAL


func get_velocity(delta) -> Vector2:
	if body == null:
		return Vector2.ZERO
		
	if body.is_on_floor():
		_coyote = coyote_time
		if velocity.y > 0.0:
			velocity.y = 0.0
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		
		
	if Input.is_action_just_pressed(jump_action):
		_buffer = jump_buffer
		
	else:
		_buffer = maxf(_buffer - delta, 0.0)

	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -jump_speed
		_buffer = 0.0
		_coyote = 0.0

	if Input.is_action_just_released(jump_action) and velocity.y < 0.0:
		velocity.y *= jump_cut
		
	if body.is_on_ceiling() and velocity.y < 0.0:
		velocity.y = 0.0

	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	
	return Vector2(0.0, velocity.y)
