@tool
class_name Teleporter
extends Area2D
## Walk-in teleporter. Link a pair across scenes by ID:
##   entrance.target_scene     = the scene the exit lives in
##   entrance.target_portal_id = exit.portal_id
## Leave target_scene empty for an exit-only teleporter.
## For a two-way pair, fill in both sides.

## This teleporter's name. Must be unique within its scene.
@export var portal_id: StringName = &"a":
	set(v):
		portal_id = v
		queue_redraw()
@export_file("*.tscn") var target_scene: String
## portal_id of the teleporter to arrive at in target_scene.
@export var target_portal_id: StringName:
	set(v):
		target_portal_id = v
		queue_redraw()
## Player position on arrival, relative to this teleporter.
@export var arrival_offset := Vector2.ZERO
## Give both teleporters of a pair the same color so they read as a pair.
@export var pair_color := Color(0.4, 0.8, 1.0):
	set(v):
		pair_color = v
		queue_redraw()

# False right after the player arrives here, until they step out.
# Stops a two-way pair from bouncing the player straight back.
var _armed := true


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"spawn_point")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# --- spawn point interface (used by TeleportManager) ---

func get_spawn_id() -> StringName:
	return portal_id


func get_spawn_position() -> Vector2:
	return global_position + arrival_offset


func on_player_arrived(player: Player) -> void:
	_armed = false
	# Physics is paused during the fade; overlap data is only valid after it resumes.
	while get_tree().paused:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	# If arrival_offset puts the player outside the area, body_exited never fires.
	if not is_instance_valid(player) or not overlaps_body(player):
		_armed = true


# --- internals ---

func _is_player(body: Node) -> bool:
	return body is Player


func _on_body_entered(body: Node) -> void:
	if not _armed or not _is_player(body) or target_scene.is_empty():
		return
	TeleportManager.travel(target_scene, target_portal_id)


func _on_body_exited(body: Node) -> void:
	if _is_player(body):
		_armed = true


# Placeholder visual. Swap for a sprite later.
func _draw() -> void:
	var size := _get_size()
	var rect := Rect2(-size / 2.0, size)
	draw_rect(rect, Color(pair_color, 0.35))
	draw_rect(rect, pair_color, false, 2.0)
	if Engine.is_editor_hint():
		var label := str(portal_id)
		if target_portal_id != &"":
			label += " -> " + str(target_portal_id)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.position.y - 4),
				label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, pair_color)


func _get_size() -> Vector2:
	var cs := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		return (cs.shape as RectangleShape2D).size
	return Vector2(48, 96)
