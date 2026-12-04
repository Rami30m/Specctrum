extends AnimatedSprite2D

@onready var _player: Player = get_parent()
@onready var _movement: MovementComponent = _player.get_node("MovementComponent")


func _ready() -> void:
	_player.health_changed.connect(_on_health_changed)


func _physics_process(_delta: float) -> void:
	var direction := Input.get_axis(&"a", &"d")
	if not is_zero_approx(direction):
		flip_h = direction < 0.0

	if animation == &"gethit" and is_playing():
		return
	var next := _movement_animation(direction)
	if animation != next:
		play(next)


func _movement_animation(direction: float) -> StringName:
	for source in _movement.sources_array:
		if source is WindTunnelMotion:
			return &"levitate"
	if not _player.is_on_floor():
		return &"jump"
	if direction * _player.get_real_velocity().x > 1.0:
		return &"run"
	return &"idle"


func _on_health_changed(current: int, _maximum: int) -> void:
	if current > 0:
		play(&"gethit")
		set_frame_and_progress(0, 0.0)
