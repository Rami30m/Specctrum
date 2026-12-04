extends CharacterBody2D

const WALK_SPEED := 230.0
const ACCELERATION := 800.0
const JUMP_SPEED := 380.0


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("ui_left", "ui_right")
	velocity.x = move_toward(velocity.x, direction * WALK_SPEED, ACCELERATION * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = -JUMP_SPEED
	move_and_slide()
