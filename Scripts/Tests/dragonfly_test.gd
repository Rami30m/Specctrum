extends Node2D

@onready var player: Player = $Player
@onready var dragonfly = $Dragonfly


func _ready() -> void:
	player.health_changed.connect(_show_player_hp)
	dragonfly.health_changed.connect(_show_dragonfly_hp)
	_show_player_hp(player.health, player.max_health)
	_show_dragonfly_hp(dragonfly.health, dragonfly.max_health)
	player.died.connect(_restart_after_death, CONNECT_ONE_SHOT)


func _show_player_hp(current: int, maximum: int) -> void:
	$DevHUD/PlayerHP.text = "Игрок   %d / %d HP" % [current, maximum]


func _show_dragonfly_hp(current: int, maximum: int) -> void:
	$DevHUD/DragonflyHP.text = "Стрекоза   %d / %d HP" % [current, maximum]


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		$DevHUD.visible = not $DevHUD.visible
		get_viewport().set_input_as_handled()


func _on_death_zone_body_entered(body: Node2D) -> void:
	if body == player:
		player.die()
	elif is_instance_valid(dragonfly) and body == dragonfly:
		dragonfly.die()


func _restart_after_death() -> void:
	get_tree().reload_current_scene.call_deferred()
