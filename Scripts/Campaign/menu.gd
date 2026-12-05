extends Control

const ART_SIZE := Vector2(1500, 1000)

@onready var _new_game: Button = %NewGame
@onready var _continue: Button = %Continue


func _ready() -> void:
	HealthUI.hide()
	resized.connect(_fit_art)
	_fit_art()
	_continue.disabled = not GameState.has_campaign_save()
	_new_game.pressed.connect(GameState.start_new_campaign)
	_continue.pressed.connect(_continue_campaign)
	if _continue.disabled:
		_new_game.grab_focus()
	else:
		_continue.grab_focus()


func _fit_art() -> void:
	var factor := maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	$Art.scale = Vector2.ONE * factor
	$Art.position = (size - ART_SIZE * factor) * 0.5


func _continue_campaign() -> void:
	if not GameState.continue_campaign():
		_continue.disabled = true
		_new_game.grab_focus()


func _exit_tree() -> void:
	if is_instance_valid(HealthUI):
		HealthUI.show()
