class_name Player extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

const KNOCKBACK_DECELERATION := 900.0

@export_range(1, 1000, 1, "or_greater") var max_health := 10
@onready var health := max_health

var _knockback := MovementSource.new()


func _ready() -> void:
	_knockback.id = "knockback"
	_knockback.channel = MoveChannel.EXTERNAL
	$MovementComponent.add_source(_knockback)


func apply_knockback(impulse: Vector2) -> void:
	_knockback.velocity += impulse


func take_damage(amount: int) -> void:
	if amount <= 0 or health == 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()
		queue_free()


func die() -> void:
	take_damage(health)


func _physics_process(delta: float) -> void:
	move_and_slide()
	_knockback.velocity = _knockback.velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECELERATION * delta)
