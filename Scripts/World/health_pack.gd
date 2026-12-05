@tool
class_name HealthPack
extends Area2D
## Walk in to heal. Disappears after use.
## If the player is already at full health it stays (unless consume_when_full is on).

@export_range(1, 100, 1, "or_greater") var heal_amount := 3
## true = picked up even at full health (wasted).
@export var consume_when_full := false
@export var color := Color(0.95, 0.25, 0.3):
	set(v):
		color = v
		queue_redraw()
## Bob height in pixels (0 = still).
@export var bob_height := 3.0
@export var bob_speed := 3.0

const SIZE := Vector2(18, 14)

var _time := 0.0
var _taken := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_time = randf() * TAU  # Packs placed side by side don't bob in sync.
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or bob_height <= 0.0:
		return
	_time += delta * bob_speed
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _taken or not body is Player:
		return
	var healed := GameState.heal_player(body, heal_amount)
	if healed <= 0 and not consume_when_full:
		return
	_taken = true
	set_deferred(&"monitoring", false)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2.ONE * 1.6, 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)


## A player standing in the pack at full health gets it once they're hurt.
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _taken:
		return
	for body in get_overlapping_bodies():
		if body is Player and body.health < body.max_health:
			_on_body_entered(body)
			return


# Placeholder visual: little med kit with a cross. Swap for a sprite later.
func _draw() -> void:
	var offset := Vector2(0.0, sin(_time) * bob_height)
	var rect := Rect2(-SIZE / 2.0 + offset, SIZE)
	# Handle.
	draw_rect(Rect2(rect.position + Vector2(SIZE.x * 0.3, -3.0), Vector2(SIZE.x * 0.4, 3.0)),
			color.darkened(0.4), false, 1.5)
	draw_rect(rect, Color(0.95, 0.95, 0.95))
	draw_rect(rect, color.darkened(0.4), false, 1.5)
	# Cross.
	var c := rect.get_center()
	var arm := SIZE.y * 0.3
	var w := SIZE.y * 0.22
	draw_rect(Rect2(c - Vector2(arm, w / 2.0), Vector2(arm * 2.0, w)), color)
	draw_rect(Rect2(c - Vector2(w / 2.0, arm), Vector2(w, arm * 2.0)), color)
