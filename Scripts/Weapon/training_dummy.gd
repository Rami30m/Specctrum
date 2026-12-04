class_name TrainingDummy
extends CharacterBody2D
## Test enemy. Receives knockback from the gust and damage from pebbles (later).

@export var max_health := 5
@export var ground_friction := 1400.0
@export var air_friction := 200.0

var health := 0


func _ready() -> void:
	health = max_health


func apply_knockback(impulse: Vector2) -> void:
	velocity += impulse
	_flash(Color(0.6, 0.85, 1.0))


func take_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
	_flash(Color(1.0, 0.4, 0.4))
	if health == 0:
		queue_free()


func _physics_process(delta: float) -> void:
	velocity += get_gravity() * delta
	var friction := ground_friction if is_on_floor() else air_friction
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	move_and_slide()


func _flash(color: Color) -> void:
	modulate = color
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.25)
