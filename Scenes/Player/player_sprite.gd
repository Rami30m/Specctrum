extends AnimatedSprite2D


func _physics_process(_delta: float) -> void:
	var direction := Input.get_axis(&"a", &"d")
	if not is_zero_approx(direction):
		flip_h = direction < 0.0
