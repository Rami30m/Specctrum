extends StaticBody2D

enum Mode { ALL, ANY }
enum SpawnerTrigger { CLEARED, PLAYER_INSIDE }

## Activating these sources moves the door away from Starts Open.
@export var buttons: Array[Area2D] = []
## These sources restore Starts Open. With both lists, commands last until the next
## activation. A button in both lists toggles; a shared spawner starts/resets on combat/clear.
@export var reset_buttons: Array[Area2D] = []
@export var mode: Mode = Mode.ALL
## Trigger for a spawner assigned to a single list.
@export var spawner_trigger := SpawnerTrigger.CLEARED
## An active trigger closes a door that starts open, or opens one that starts closed.
@export var starts_open := false
## With Reset Buttons empty, keep the triggered state after its source turns off.
@export var permanent := false
@export var slide_time := 0.5
## Seconds a SHOT button counts as pressed after a pebble hits it.
## Another hit restarts the countdown.
@export var stay_open_time := 3.0

var _closed_y: float
var _open_y: float
var _tween: Tween
var _is_open := false
var _latched := false
var _shot_timers := {}  # PuzzleButton -> Timer (SHOT buttons only)

func _ready():
	var sprite: Sprite2D = $Sprite2D
	_closed_y = sprite.position.y
	_open_y = _closed_y - sprite.get_rect().size.y * sprite.scale.y
	_is_open = starts_open
	sprite.position.y = _open_y if starts_open else _closed_y
	$CollisionShape2D.disabled = starts_open
	var connected := {}
	for source in buttons + reset_buttons:
		if is_instance_valid(source) and not connected.has(source):
			connected[source] = true
			_connect_source(source)
	if reset_buttons.is_empty():
		_update_held_sources()
	elif _matches(buttons, false) and not _matches(reset_buttons, true):
		_set_open(not starts_open)

func _connect_source(source: Area2D) -> void:
	if source is PuzzleButton:
		if source.mode == PuzzleButton.Mode.SHOT:
			var timer := Timer.new()
			timer.one_shot = true
			timer.timeout.connect(_update_held_sources)
			add_child(timer)
			_shot_timers[source] = timer
			source.shot.connect(_on_button_shot.bind(source))
		else:
			source.pressed.connect(_on_activation.bind(source))
			source.released.connect(_update_held_sources)
	elif source is EnemySpawner:
		if buttons.has(source) and reset_buttons.has(source):
			source.encounter_started.connect(_command.bind(false))
			source.cleared.connect(_command.bind(true))
		elif spawner_trigger == SpawnerTrigger.PLAYER_INSIDE:
			source.player_presence_changed.connect(_on_presence_changed.bind(source))
		else:
			source.cleared.connect(_on_activation.bind(source))
			source.spawned.connect(_update_held_sources.unbind(1))

func _on_button_shot(b: PuzzleButton) -> void:
	_shot_timers[b].start(stay_open_time)
	_on_activation(b)

func _on_presence_changed(source: EnemySpawner) -> void:
	if source.player_inside:
		_on_activation(source)
	else:
		_update_held_sources()

func _on_activation(source: Area2D) -> void:
	if reset_buttons.is_empty():
		_update_held_sources()
	else:
		var restore := reset_buttons.has(source) and (not buttons.has(source) or _is_open != starts_open)
		_command(restore)

func _is_active(source: Area2D, restore: bool) -> bool:
	if source is EnemySpawner:
		if buttons.has(source) and reset_buttons.has(source):
			return source.is_cleared if restore else source.encounter_active
		return source.player_inside if spawner_trigger == SpawnerTrigger.PLAYER_INSIDE else source.is_cleared
	if _shot_timers.has(source):
		return not _shot_timers[source].is_stopped()
	return source is PuzzleButton and source.is_pressed

func _matches(sources: Array[Area2D], restore: bool) -> bool:
	if sources.is_empty():
		return false
	var test := _is_active.bind(restore)
	return sources.all(test) if mode == Mode.ALL else sources.any(test)

func _command(restore: bool) -> void:
	if _matches(reset_buttons if restore else buttons, restore):
		_set_open(starts_open if restore else not starts_open)

func _update_held_sources() -> void:
	if not reset_buttons.is_empty() or _latched or buttons.is_empty():
		return
	var active := _matches(buttons, false)
	_latched = permanent and active
	_set_open(starts_open != active)

func _set_open(value: bool) -> void:
	if value:
		open()
	else:
		close()

func open():
	if _is_open:
		return
	_is_open = true
	_slide_to(_open_y).tween_callback(
		$CollisionShape2D.set_deferred.bind("disabled", true))

func close():
	if not _is_open:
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
