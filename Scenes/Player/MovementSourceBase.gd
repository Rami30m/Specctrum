class_name MovementBase extends MovementSource

@export var direction := Vector2.ZERO
@export var speed : float = 0.0  

func _init() -> void:
	channel = MoveChannel.MAIN
	
func get_velocity(delta) -> Vector2:
	velocity =  direction * speed 
	return velocity
	
