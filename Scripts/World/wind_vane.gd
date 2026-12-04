@tool
extends Area2D
## Rotate the vane to aim its local +X axis along the crossing.

@export_range(16, 4000, 1, "or_greater", "suffix:px") var tunnel_length := 480.0:
	set(value):
		tunnel_length = maxf(value, 16.0)
		_update_tunnel()
@export_range(16, 600, 1, "or_greater", "suffix:px") var tunnel_width := 96.0:
	set(value):
		tunnel_width = maxf(value, 16.0)
		_update_tunnel()
@export_range(1, 1600, 1, "or_greater", "suffix:px/s") var wind_speed := 420.0:
	set(value):
		wind_speed = maxf(value, 1.0)
		_update_tunnel()
@export_range(0.1, 30, 0.1, "or_greater", "suffix:s") var duration := 4.0

var active := false
var _riders: Dictionary[Node2D, MovementComponent] = {}


func _ready() -> void:
	_update_tunnel()


func _update_tunnel() -> void:
	var collision := get_node_or_null("Tunnel/CollisionShape2D") as CollisionShape2D
	if collision == null:
		return
	var rect := collision.shape as RectangleShape2D
	rect.size = Vector2(tunnel_length, tunnel_width)
	collision.position = Vector2(tunnel_length * 0.5, 0)
	$Visual.configure(tunnel_length, tunnel_width, wind_speed)


## Called by the handheld weathervane when its gust reaches this Area2D.
func activate() -> void:
	if Engine.is_editor_hint():
		return
	$Timer.start(duration)
	if active:
		return
	active = true
	$Visual.set_active(true)
	for body in $Tunnel.get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node2D) -> void:
	if not active or not body.is_in_group(&"player") or _riders.has(body):
		return
	var movement := body.get_node_or_null("MovementComponent") as MovementComponent
	if movement == null:
		return
	var wind := MovementSource.new()
	wind.id = _source_id()
	wind.channel = MoveChannel.EXTERNAL
	# Suspend gravity while carried and clear stored falling speed before release.
	wind.priority = 1
	wind.blocks = MoveChannel.VERTICAL
	wind.nullifyes = MoveChannel.VERTICAL
	wind.velocity = global_transform.x.normalized() * wind_speed
	movement.add_source(wind)
	_riders[body] = movement


func _on_body_exited(body: Node2D) -> void:
	var movement: MovementComponent = _riders.get(body)
	if is_instance_valid(movement):
		movement.remove_source(_source_id())
	_riders.erase(body)


func _deactivate() -> void:
	active = false
	_clear_wind()
	$Visual.set_active(false)


func _clear_wind() -> void:
	for movement: MovementComponent in _riders.values():
		if is_instance_valid(movement):
			movement.remove_source(_source_id())
	_riders.clear()


func _exit_tree() -> void:
	_clear_wind()


func _source_id() -> String:
	return "wind_tunnel_%d" % get_instance_id()
