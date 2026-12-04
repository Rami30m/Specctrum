extends Node2D

@export_node_path("RigidBody2D") var enemy_path: NodePath
@export var enemy_name: String

@onready var player: Player = $Player
@onready var enemy = get_node(enemy_path)


func _ready() -> void:
	player.health_changed.connect(_show_player_hp)
	enemy.health_changed.connect(_show_enemy_hp)
	_show_player_hp(player.health, player.max_health)
	_show_enemy_hp(enemy.health, enemy.max_health)
	player.died.connect(_restart_after_death, CONNECT_ONE_SHOT)


func _show_player_hp(current: int, maximum: int) -> void:
	$DevHUD/PlayerHP.text = "Игрок   %d / %d HP" % [current, maximum]


func _show_enemy_hp(current: int, maximum: int) -> void:
	$DevHUD/EnemyHP.text = "%s   %d / %d HP" % [enemy_name, current, maximum]


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		$DevHUD.visible = not $DevHUD.visible
		get_viewport().set_input_as_handled()


func _on_death_zone_body_entered(body: Node2D) -> void:
	if body == player:
		player.die()
	elif is_instance_valid(enemy) and body == enemy:
		enemy.die()


func _restart_after_death() -> void:
	get_tree().reload_current_scene.call_deferred()
