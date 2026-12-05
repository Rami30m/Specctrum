extends Node
## Autoload "GameState". In memory only: resets when the game closes.
## Carries player health between scenes and remembers the last checkpoint.
## Hooks the Player from outside, so Player.gd needs no changes.

signal checkpoint_changed
## For UI. Emitted only when the player walks into a Checkpoint (not on teleport arrival or respawn).
signal checkpoint_reached
## For UI. Emitted when a player spawns and whenever its health changes.
signal player_health_changed(current: int, maximum: int)

## -1 = nothing carried over; the player keeps its default (max_health).
## Teleporting keeps this value. Only death resets it (respawn at full health).
var health := -1
## Last checkpoint touched, in any scene. Empty = none yet.
var checkpoint_scene := ""
var checkpoint_id: StringName = &""


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	# The first scene enters the tree before autoloads are ready, so node_added missed it.
	_scan(get_tree().root)


func _scan(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_scan(child)


func set_checkpoint(scene_path: String, id: StringName) -> void:
	checkpoint_scene = scene_path
	checkpoint_id = id
	checkpoint_changed.emit()


func is_checkpoint(scene_path: String, id: StringName) -> bool:
	return checkpoint_scene == scene_path and checkpoint_id == id


func find_player() -> Player:
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Player:
			return node
	return null


func current_scene_path() -> String:
	var scene := get_tree().current_scene
	return scene.scene_file_path if scene else ""


func _on_node_added(node: Node) -> void:
	if node is Player and not node.is_node_ready():
		node.ready.connect(_hook_player.bind(node), CONNECT_ONE_SHOT)
	elif EnemyHealthBar.should_attach(node):
		# Deferred: can't add children while the enemy is still entering the tree.
		_attach_enemy_bar.call_deferred(node)


func _attach_enemy_bar(enemy: Node) -> void:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree() \
			or not EnemyHealthBar.should_attach(enemy):
		return
	var bar := EnemyHealthBar.new()
	bar.name = "HealthBar"
	enemy.add_child(bar)


# Runs right after Player._ready (which resets health to max_health) and before
# the parent scene's _ready, so scene scripts already see the carried-over health.
func _hook_player(player: Player) -> void:
	if health > 0:
		# Set directly: emitting health_changed would play the get-hit animation.
		player.health = mini(health, player.max_health)
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	player_health_changed.emit(player.health, player.max_health)


## Heals the player by up to `amount`, capped at max_health. Returns how much was healed.
## Does not emit Player.health_changed, so the get-hit animation doesn't play.
func heal_player(player: Player, amount: int) -> int:
	if not is_instance_valid(player) or amount <= 0 or player.health <= 0:
		return 0
	var healed := mini(amount, player.max_health - player.health)
	if healed <= 0:
		return 0
	player.health += healed
	_on_player_health_changed(player.health, player.max_health)
	return healed


func _on_player_health_changed(current: int, maximum: int) -> void:
	health = current
	player_health_changed.emit(current, maximum)


func _on_player_died() -> void:
	health = -1  # Respawn at full health.
	if checkpoint_scene.is_empty():
		TeleportManager.travel(current_scene_path(), &"")
	else:
		TeleportManager.travel(checkpoint_scene, checkpoint_id)
