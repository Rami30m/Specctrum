class_name MovementInput extends MovementSource

@export var speed: float = 300.0
@export var horizontal_only: bool = true   # платформер: только влево-вправо

var direction := Vector2.ZERO
var directionBuffer := Vector2.RIGHT       # последнее ненулевое направление (куда смотрит игрок)


func _init() -> void:
	channel = MoveChannel.MAIN


func get_velocity(delta) -> Vector2:
	if horizontal_only:
		direction = Vector2(Input.get_axis("a", "d"), 0.0)
	else:
		direction = Input.get_vector("a", "d", "w", "s")
	if direction != Vector2.ZERO:
		directionBuffer = direction
	velocity = direction * speed
	return velocity
