extends Node
## Carries health between scenes. A campaign started from the menu also saves
## its last checkpoint to disk. Standalone test scenes use in-memory checkpoints.

const FIRST_LEVEL := "res://Scenes/Levels/Level1.tscn"
const SECOND_LEVEL := "res://Scenes/Levels/Level2.tscn"
const SAVE_PATH := "user://spectrum_campaign.cfg"

signal checkpoint_changed
## For UI. Emitted only when the player walks into a Checkpoint (not on teleport arrival or respawn).
signal checkpoint_reached
## For UI. Emitted when a player spawns and whenever its health changes.
signal player_health_changed(current: int, maximum: int)
signal weapon_abilities_changed

## -1 = nothing carried over; the player keeps its default (max_health).
## Teleporting keeps this value. Only death resets it (respawn at full health).
var health := -1
## Last checkpoint touched, in any scene. Empty = none yet.
var checkpoint_scene := ""
var checkpoint_id: StringName = &""
var _campaign_active := false
var weapon_abilities := 0
var _use_player_loadout := true
var _checkpoint_health := -1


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
	if _campaign_active and scene_path in [FIRST_LEVEL, SECOND_LEVEL]:
		var player := find_player()
		_checkpoint_health = player.health if player else health
		_save_campaign_checkpoint()
	checkpoint_changed.emit()


func start_new_campaign() -> void:
	_campaign_active = true
	_use_player_loadout = true
	health = -1
	set_checkpoint(FIRST_LEVEL, &"")
	TeleportManager.travel(FIRST_LEVEL, &"")


func has_campaign_save() -> bool:
	return _read_campaign_save() != null


func continue_campaign() -> bool:
	var saved := _read_campaign_save()
	if saved == null:
		return false
	_campaign_active = true
	health = saved.get_value("campaign", "health")
	_checkpoint_health = health
	# Saves written before abilities were gated had all three abilities available.
	var legacy_loadout := WeathervaneWeapon.Ability.PEBBLE | WeathervaneWeapon.Ability.GUST | WeathervaneWeapon.Ability.LEVITATION
	var abilities: Variant = saved.get_value("campaign", "weapon_abilities", legacy_loadout)
	_use_player_loadout = not abilities is int or abilities < 0
	if not _use_player_loadout:
		weapon_abilities = abilities
		weapon_abilities_changed.emit()
	checkpoint_scene = saved.get_value("campaign", "scene")
	checkpoint_id = StringName(saved.get_value("campaign", "checkpoint"))
	TeleportManager.travel(checkpoint_scene, checkpoint_id)
	return true


func _read_campaign_save() -> ConfigFile:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var saved := ConfigFile.new()
	if saved.load(SAVE_PATH) != OK:
		return null
	var scene = saved.get_value("campaign", "scene", "")
	var id = saved.get_value("campaign", "checkpoint", false)
	var hp = saved.get_value("campaign", "health", false)
	if scene not in [FIRST_LEVEL, SECOND_LEVEL] or not id is String or not hp is int:
		return null
	if hp != -1 and hp < 1:
		return null
	return saved


func initialize_weapon_abilities(starting_abilities: int) -> void:
	if _use_player_loadout:
		_use_player_loadout = false
		weapon_abilities = starting_abilities
		weapon_abilities_changed.emit()


func set_weapon_ability_enabled(ability: WeathervaneWeapon.Ability, enabled: bool) -> void:
	var updated := weapon_abilities | ability if enabled else weapon_abilities & ~ability
	if updated == weapon_abilities:
		return
	weapon_abilities = updated
	weapon_abilities_changed.emit()
	if _campaign_active:
		_save_campaign_checkpoint()


func _save_campaign_checkpoint() -> void:
	var saved := ConfigFile.new()
	saved.set_value("campaign", "scene", checkpoint_scene)
	saved.set_value("campaign", "checkpoint", String(checkpoint_id))
	saved.set_value("campaign", "health", _checkpoint_health)
	# A new game can be saved before the player scene has entered the tree.
	saved.set_value("campaign", "weapon_abilities", -1 if _use_player_loadout else weapon_abilities)
	var pending := SAVE_PATH + ".tmp"
	var error := saved.save(pending)
	if error == OK:
		error = DirAccess.rename_absolute(pending, SAVE_PATH)
	if error != OK:
		push_warning("Cannot save campaign checkpoint: %s" % error_string(error))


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
