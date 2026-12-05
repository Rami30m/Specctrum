@tool
class_name Checkpoint
extends Area2D
## Walk in to save. On death the player respawns at the last checkpoint touched,
## loading its scene if needed, at full health.
## checkpoint_id must be unique in its scene, and must not match any teleporter portal_id there.

@export var checkpoint_id: StringName = &"cp1":
	set(v):
		checkpoint_id = v
		queue_redraw()
## Player position on respawn, relative to this checkpoint.
@export var arrival_offset := Vector2.ZERO
@export var inactive_color := Color(0.55, 0.55, 0.55):
	set(v):
		inactive_color = v
		queue_redraw()
@export var active_color := Color(1.0, 0.85, 0.2):
	set(v):
		active_color = v
		queue_redraw()

var _active := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"spawn_point")
	body_entered.connect(_on_body_entered)
	GameState.checkpoint_changed.connect(_refresh)
	_refresh()


# --- spawn point interface (used by TeleportManager) ---

func get_spawn_id() -> StringName:
	return checkpoint_id


func get_spawn_position() -> Vector2:
	return global_position + arrival_offset


func on_player_arrived(_player: Player) -> void:
	pass


# --- internals ---

func _on_body_entered(body: Node) -> void:
	if body is Player and not _active:
		GameState.set_checkpoint(GameState.current_scene_path(), checkpoint_id)
		GameState.checkpoint_reached.emit()


func _refresh() -> void:
	_active = GameState.is_checkpoint(GameState.current_scene_path(), checkpoint_id)
	queue_redraw()


# Placeholder visual. Swap for a sprite later.
func _draw() -> void:
	var size := _get_size()
	var rect := Rect2(-size / 2.0, size)
	var color := active_color if _active else inactive_color
	draw_rect(rect, Color(color, 0.35))
	draw_rect(rect, color, false, 2.0)
	if Engine.is_editor_hint():
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.position.y - 4),
				str(checkpoint_id), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, color)


func _get_size() -> Vector2:
	var cs := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		return (cs.shape as RectangleShape2D).size
	return Vector2(32, 96)
