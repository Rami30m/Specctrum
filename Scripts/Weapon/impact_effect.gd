class_name ImpactEffect
extends AnimatedSprite2D
## One-shot hit sprite (Assets/Imcts). Plays once on top of whatever it was spawned
## over, then frees itself. Spawned by Pebble when it damages a target.


func _ready() -> void:
	animation_finished.connect(queue_free)
	play(&"default")
