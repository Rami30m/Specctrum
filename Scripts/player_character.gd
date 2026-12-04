class_name PlatformPlayer
extends CharacterBody2D

@export var max_speed: float = 300.0
@export var acceleration: float = 600.0
@export var deceleration: float = 1000.0
@export var gravity: float = 1200.0

var zone_bonuses: Dictionary = {}


func _physics_process(delta: float) -> void:
<<<<<<< HEAD
	var direction := Input.get_axis("ui_left", "ui_right")

	if is_zero_approx(direction):
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
=======
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("Jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction := Input.get_axis("MoveLeft", "MoveRight")

	if direction:
		velocity.x = direction * SPEED
>>>>>>> 5c86d4dc6165eaffd18a89561ca8324dd1d77f2e
	else:
		var bonus := 0.0
		for zone_bonus in zone_bonuses.values():
			bonus = maxf(bonus, float(zone_bonus))

		var target_speed := direction * max_speed
		velocity.x = move_toward(
			velocity.x, target_speed, (acceleration + bonus) * delta
		)

	if not is_on_floor():
		velocity.y += gravity * delta

	move_and_slide()


func enter_speed_zone(zone: Area2D, bonus: float) -> void:
	zone_bonuses[zone] = bonus


func exit_speed_zone(zone: Area2D) -> void:
	zone_bonuses.erase(zone)
