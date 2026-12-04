extends CanvasLayer
## Autoload "TeleportManager". Fades out, changes scene, fades back in,
## then puts the player at the spawn point (Teleporter or Checkpoint) with the given id.
## Arriving at a spawn point also makes it the current checkpoint.

const FADE_TIME := 0.25

var _busy := false
var _fade: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


## spawn_id empty = keep the player where the scene places it.
func travel(scene_path: String, spawn_id: StringName) -> void:
	if _busy:
		return
	_busy = true
	get_tree().paused = true
	await _tween_fade(1.0)

	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("TeleportManager: can't load '%s' (error %d)" % [scene_path, err])
	else:
		await get_tree().scene_changed
		_place_player(spawn_id)

	get_tree().paused = false
	await _tween_fade(0.0)
	_busy = false


func _place_player(spawn_id: StringName) -> void:
	if spawn_id == &"":
		return
	var player := GameState.find_player()
	if player == null:
		return
	for node in get_tree().get_nodes_in_group(&"spawn_point"):
		if node.get_spawn_id() != spawn_id:
			continue
		player.global_position = node.get_spawn_position()
		player.velocity = Vector2.ZERO
		player.reset_physics_interpolation()
		var camera := player.get_viewport().get_camera_2d()
		if camera:
			camera.reset_smoothing()
		node.on_player_arrived(player)
		GameState.set_checkpoint(GameState.current_scene_path(), spawn_id)
		return
	push_warning("TeleportManager: no teleporter/checkpoint with id '%s' in %s"
			% [spawn_id, GameState.current_scene_path()])


func _tween_fade(alpha: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "modulate:a", alpha, FADE_TIME)
	await t.finished
