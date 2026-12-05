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
## Optional enemy whose health must reach zero before players can travel.
@export_node_path("PhysicsBody2D") var required_enemy: NodePath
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
var _locked := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"spawn_point")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if not required_enemy.is_empty():
		_locked = true
		var enemy := get_node_or_null(required_enemy)
		if enemy != null and enemy.has_signal(&"health_changed"):
			enemy.connect(&"health_changed", _on_enemy_health_changed)
			if enemy.is_node_ready() and enemy.get("health") == 0:
				_on_enemy_health_changed(0, 0)
		else:
			push_warning("Teleporter: invalid required_enemy at %s" % get_path())
		queue_redraw()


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
	if _locked or not _armed or not _is_player(body) or target_scene.is_empty():
		return
	TeleportManager.travel(target_scene, target_portal_id)


func _on_body_exited(body: Node) -> void:
	if _is_player(body):
		_armed = true


func _on_enemy_health_changed(current: int, _maximum: int) -> void:
	if not _locked or current > 0:
		return
	_locked = false
	queue_redraw()
	# A player already in the portal won't produce a second body_entered signal.
	_check_waiting_player.call_deferred()


func _check_waiting_player() -> void:
	for body in get_overlapping_bodies():
		if _is_player(body):
			_on_body_entered(body)
			return


# Placeholder visual. Swap for a sprite later.
func _draw() -> void:
	var size := _get_size()
	var rect := Rect2(-size / 2.0, size)
	var sealed := _locked or (Engine.is_editor_hint() and not required_enemy.is_empty())
	var color := Color(0.54, 0.43, 0.38) if sealed else pair_color
	draw_rect(rect, Color(color, 0.35))
	draw_rect(rect, color, false, 2.0)
	if sealed:
		draw_arc(Vector2(0, -3), 5, PI, TAU, 12, color.lightened(0.35), 2.0, true)
		draw_rect(Rect2(-8, -3, 16, 12), color.lightened(0.35))
		draw_circle(Vector2(0, 2), 1.7, color.darkened(0.65))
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
