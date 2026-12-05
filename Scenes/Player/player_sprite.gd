extends AnimatedSprite2D

## One-shot animations that the movement animations must not interrupt.
const ONE_SHOTS: Array[StringName] = [&"gethit", &"swing"]

@onready var _player: Player = get_parent()
@onready var _movement: MovementComponent = _player.get_node("MovementComponent")
@onready var _weathervane: WeathervaneWeapon = _player.get_node_or_null("Weathervane")

## Horizontal direction of the last gust. The sprite faces it while swinging.
var _swing_dir_x := 0.0


func _ready() -> void:
	_player.health_changed.connect(_on_health_changed)
	if _weathervane != null:
		_weathervane.gust_fired.connect(_on_gust_fired)


func _physics_process(_delta: float) -> void:
	var direction := Input.get_axis(&"a", &"d")
	if animation == &"swing" and is_playing():
		if not is_zero_approx(_swing_dir_x):
			flip_h = _swing_dir_x < 0.0
	elif not is_zero_approx(direction):
		flip_h = direction < 0.0

	if animation in ONE_SHOTS and is_playing():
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


func _on_gust_fired(direction: Vector2) -> void:
	_swing_dir_x = direction.x
	play(&"swing")
	set_frame_and_progress(0, 0.0)
