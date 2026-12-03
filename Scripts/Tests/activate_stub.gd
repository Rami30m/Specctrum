extends Area2D
## Stand-in for Programmer 1's level weathervane. Only implements the shared
## contract: activate() turns the (fake) vortex on for `duration` seconds.

@export var duration := 3.0

var _time_left := 0.0


func activate() -> void:
	_time_left = duration
	modulate = Color(0.4, 1.0, 0.5)
	print("[stub] activate() called, vortex on for %.1fs" % duration)


func _process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			modulate = Color.WHITE
