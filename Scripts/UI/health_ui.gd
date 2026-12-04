extends CanvasLayer
## Autoload "HealthUI". Player health bar, shown in every scene that has a Player.

@onready var _bar: ProgressBar = %Bar
@onready var _label: Label = %Value


func _ready() -> void:
	visible = false
	GameState.player_health_changed.connect(_on_health_changed)


func _on_health_changed(current: int, maximum: int) -> void:
	visible = true
	_bar.max_value = maximum
	_bar.value = current
	_label.text = "%d / %d" % [current, maximum]
