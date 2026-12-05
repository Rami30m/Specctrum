@tool
extends PointLight2D

@onready var lightNormal : Light2D = $NormalLight
@export var normalMultiplier : float = 2

func _physics_process(delta: float) -> void:
	lightNormal.color = color
	lightNormal.energy = energy * normalMultiplier
