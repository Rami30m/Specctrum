extends CanvasLayer
## Autoload "HealthUI". Player health bar, shown in every scene that has a Player.
## Also shows a short "Checkpoint reached" message.

const MESSAGE_HOLD := 1.5
const MESSAGE_FADE := 0.5

@onready var _health_row: Control = $Margin
@onready var _bar: ProgressBar = %Bar
@onready var _label: Label = %Value
@onready var _message: Label = %CheckpointMessage

var _message_tween: Tween


func _ready() -> void:
	_health_row.visible = false
	_message.modulate.a = 0.0
	GameState.player_health_changed.connect(_on_health_changed)
	GameState.checkpoint_reached.connect(_show_checkpoint_message)


func _show_checkpoint_message() -> void:
	if _message_tween:
		_message_tween.kill()
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(MESSAGE_HOLD)
	_message_tween.tween_property(_message, "modulate:a", 0.0, MESSAGE_FADE)


func _on_health_changed(current: int, maximum: int) -> void:
	_health_row.visible = true
	_bar.max_value = maximum
	_bar.value = current
	_label.text = "%d / %d" % [current, maximum]
