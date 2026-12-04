class_name EnemyHealthBar
extends Node2D
## Small health bar floating above an enemy.
## GameState adds one automatically to every non-Player Node2D that has
## a health_changed(current, maximum) signal and a max_health property,
## so enemy scenes don't need to include it.

const SIZE := Vector2(36, 5)
## Space between the enemy's top edge and the bar.
const GAP := 8.0
## true = hide the bar until the enemy takes damage.
const HIDE_WHEN_FULL := false
const BG_COLOR := Color(0.1, 0.1, 0.1, 0.8)
const FILL_COLOR := Color(0.95, 0.35, 0.2)

var _current := 1
var _maximum := 1


static func should_attach(node: Node) -> bool:
	return node is Node2D and not (node is Player) \
			and node.has_signal(&"health_changed") and "max_health" in node \
			and not node.has_node(^"HealthBar")


func _ready() -> void:
	var enemy := get_parent() as Node2D
	_maximum = maxi(1, enemy.max_health)
	_current = enemy.health if "health" in enemy else _maximum
	enemy.health_changed.connect(_on_health_changed)
	position = Vector2(0.0, _top_of(enemy) - GAP)
	z_index = 10
	_update()


func _on_health_changed(current: int, maximum: int) -> void:
	_current = current
	_maximum = maxi(1, maximum)
	_update()


func _update() -> void:
	visible = _current > 0 and not (HIDE_WHEN_FULL and _current >= _maximum)
	queue_redraw()


func _draw() -> void:
	var bg := Rect2(Vector2(-SIZE.x / 2.0, -SIZE.y), SIZE)
	draw_rect(bg.grow(1.0), BG_COLOR)
	var fill := bg
	fill.size.x *= clampf(float(_current) / _maximum, 0.0, 1.0)
	draw_rect(fill, FILL_COLOR)


# Highest point of the enemy's body collision shape or sprite, in local space.
func _top_of(enemy: Node2D) -> float:
	var top := INF
	for child in enemy.get_children():
		if child is CollisionShape2D and child.shape:
			var r: Rect2 = child.shape.get_rect()
			top = minf(top, child.position.y + r.position.y * child.scale.y)
		elif child is Sprite2D and child.texture:
			top = minf(top, child.position.y - child.texture.get_height() * absf(child.scale.y) / 2.0)
		elif child is AnimatedSprite2D and child.sprite_frames \
				and child.sprite_frames.get_frame_count(child.animation) > 0:
			var tex: Texture2D = child.sprite_frames.get_frame_texture(child.animation, 0)
			top = minf(top, child.position.y - tex.get_height() * absf(child.scale.y) / 2.0)
	return top if top != INF else -32.0
