@tool
class_name EnemySpawner
extends Area2D
## Spawns enemies when the player enters the area.
## Each SpawnEntry in `entries` gets `count` Marker2D spawn points as direct
## children. Markers are created/removed automatically in the editor;
## drag them to where each enemy should appear.

signal spawned(enemies: Array[Node])
## The first nonempty wave has started. Overlapping waves share one encounter.
signal encounter_started
## Emitted after the last living enemy spawned by this spawner dies.
signal cleared
## Emitted when the first player enters or the last player leaves the area.
signal player_presence_changed

const NEW_POINT_SPACING := 12.0

@export var entries: Array[SpawnEntry] = []:
	set(value):
		entries = value
		_connect_entries()
		_request_sync()

## If true, spawns only the first time the player enters.
@export var one_shot := true

@export_group("Editor Preview")
## Font size of the spawn point labels (editor only).
@export_range(1, 32) var label_size := 5:
	set(value):
		label_size = value
		queue_redraw()
## Radius of the spawn point dots (editor only).
@export_range(0.5, 16.0, 0.5) var dot_radius := 2.0:
	set(value):
		dot_radius = value
		queue_redraw()

var _sync_queued := false
var _has_spawned := false
var is_cleared := false
var _living_enemies: Dictionary[int, bool] = {}
var encounter_active: bool:
	get:
		return not _living_enemies.is_empty()
var _players_inside: Dictionary[int, bool] = {}
var player_inside: bool:
	get:
		return not _players_inside.is_empty()


func _ready() -> void:
	_connect_entries()
	if Engine.is_editor_hint():
		_sync_points()
		return
	set_process(false)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	# Redraw labels while markers are dragged in the editor.
	if Engine.is_editor_hint():
		queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	var id := body.get_instance_id()
	if not body.is_in_group(&"player") or _players_inside.has(id):
		return
	_players_inside[id] = true
	if _players_inside.size() == 1:
		player_presence_changed.emit()
	if one_shot and _has_spawned:
		return
	_has_spawned = true
	_spawn_all()


func _on_body_exited(body: Node2D) -> void:
	if _players_inside.erase(body.get_instance_id()) and _players_inside.is_empty():
		player_presence_changed.emit()


func _spawn_all() -> void:
	var points := _get_points_node()
	var target_parent := get_parent()
	if points == null or target_parent == null:
		return
	var enemies: Array[Node] = []
	var was_active := encounter_active
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null or entry.scene == null:
			continue
		for i in entry.count:
			var marker := points.get_node_or_null(_point_name(entry_index, i)) as Node2D
			if marker == null:
				push_warning("%s: missing spawn point %s" % [name, _point_name(entry_index, i)])
				continue
			var enemy := entry.scene.instantiate()
			if enemy is Node2D:
				# Set before adding so enemies that cache their home position in _ready get the right one.
				enemy.position = _to_parent_local(target_parent, marker.global_position)
			_track_enemy(enemy)
			target_parent.add_child.call_deferred(enemy)
			enemies.append(enemy)
	if not enemies.is_empty():
		is_cleared = false
		if not was_active:
			encounter_started.emit()
	spawned.emit(enemies)


func _track_enemy(enemy: Node) -> void:
	var id := enemy.get_instance_id()
	_living_enemies[id] = true
	if enemy.has_signal(&"health_changed"):
		enemy.connect(&"health_changed", _on_enemy_health_changed.bind(id))
	elif enemy.has_signal(&"died"):
		enemy.connect(&"died", _on_enemy_died.bind(id), CONNECT_ONE_SHOT)
	else:
		# Enemies without a health signal may implement death with queue_free().
		enemy.tree_exiting.connect(_on_enemy_exiting.bind(enemy))


func _on_enemy_health_changed(current: int, _maximum: int, id: int) -> void:
	if current <= 0:
		_on_enemy_died(id)


func _on_enemy_exiting(enemy: Node) -> void:
	if enemy.is_queued_for_deletion():
		_on_enemy_died(enemy.get_instance_id())


func _on_enemy_died(id: int) -> void:
	if _living_enemies.erase(id) and _living_enemies.is_empty():
		is_cleared = true
		cleared.emit()


func _to_parent_local(parent: Node, global_pos: Vector2) -> Vector2:
	if parent is Node2D:
		return (parent as Node2D).to_local(global_pos)
	return global_pos


# --- Editor spawn point syncing ---

func _point_name(entry_index: int, point_index: int) -> String:
	return "Entry%d_%d" % [entry_index, point_index]


func _get_points_node() -> Node2D:
	return self


func _connect_entries() -> void:
	for entry in entries:
		if entry != null and not entry.changed.is_connected(_request_sync):
			entry.changed.connect(_request_sync)


func _request_sync() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree() or _sync_queued:
		return
	_sync_queued = true
	_sync_points.call_deferred()


func _sync_points() -> void:
	_sync_queued = false
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var scene_root := get_tree().edited_scene_root
	if scene_root == null:
		return
	var owner_node := scene_root
	var points := _get_points_node()

	var wanted := {}
	var total := 0
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null:
			continue
		for i in entry.count:
			var point_name := _point_name(entry_index, i)
			wanted[point_name] = true
			if points.get_node_or_null(point_name) == null:
				var marker := Marker2D.new()
				marker.name = point_name
				marker.position = Vector2(NEW_POINT_SPACING * (total + 1), 0.0)
				points.add_child(marker)
				marker.owner = owner_node
			total += 1

	for child in points.get_children():
		# Only touch our own markers; leave CollisionShape2D and anything else alone.
		if child is Marker2D and String(child.name).begins_with("Entry") \
				and not wanted.has(String(child.name)):
			child.queue_free()

	queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var points := _get_points_node()
	if points == null:
		return
	var font := ThemeDB.fallback_font
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null:
			continue
		var label := entry.get_display_name()
		for i in entry.count:
			var marker := points.get_node_or_null(_point_name(entry_index, i)) as Node2D
			if marker == null:
				continue
			var pos := to_local(marker.global_position)
			draw_circle(pos, dot_radius, Color(1, 0.3, 0.3, 0.8))
			draw_string(font, pos + Vector2(dot_radius + 1.0, -dot_radius), "%s %d" % [label, i + 1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color.WHITE)
