class_name Player extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

@export_range(1, 1000, 1, "or_greater") var max_health := 10
@onready var health := max_health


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


func _physics_process(_delta: float) -> void:
	move_and_slide()
