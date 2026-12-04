extends StaticBody2D

enum Mode { ALL, ANY }

@export var buttons: Array[PuzzleButton] = []
@export var mode: Mode = Mode.ALL
@export var slide_time := 0.5
## Seconds a SHOT button counts as pressed after a pebble hits it.
## Another hit restarts the countdown.
@export var stay_open_time := 3.0

var _closed_y: float
var _tween: Tween
var _is_open := false
var _shot_timers := {}  # PuzzleButton -> Timer (SHOT buttons only)

func _ready():
	_closed_y = $Sprite2D.position.y
	for b in buttons:
		b.pressed.connect(_check)
		b.released.connect(_check)
		if b.mode == PuzzleButton.Mode.SHOT:
			var t := Timer.new()
			t.one_shot = true
			t.timeout.connect(_check)
			add_child(t)
			_shot_timers[b] = t
			b.shot.connect(_on_button_shot.bind(b))
	_check()

func _on_button_shot(b: PuzzleButton):
	_shot_timers[b].start(stay_open_time)
	_check()

func _is_active(b: PuzzleButton) -> bool:
	if _shot_timers.has(b):
		return not _shot_timers[b].is_stopped()
	return b.is_pressed

func _check():
	if buttons.is_empty():
		close()
		return
	var states = buttons.map(_is_active)
	var should_open = states.all(func(s): return s) if mode == Mode.ALL else states.any(func(s): return s)
	if should_open:
		open()
	else:
		close()

func open():
	if _is_open:
		return
	_is_open = true
	var sprite: Sprite2D = $Sprite2D
	var height := sprite.get_rect().size.y * sprite.scale.y
	_slide_to(_closed_y - height).tween_callback(
		$CollisionShape2D.set_deferred.bind("disabled", true))

func close():
	if not _is_open and _tween:
		return
	_is_open = false
	$CollisionShape2D.set_deferred("disabled", false)
	_slide_to(_closed_y)

func _slide_to(y: float) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property($Sprite2D, "position:y", y, slide_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _tween
