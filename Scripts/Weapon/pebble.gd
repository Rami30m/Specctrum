class_name Pebble
extends CharacterBody2D
## Rock pulled up and thrown by the weathervane.
##
## While held it has no physics; the weapon moves it. After launch() it flies and
## ricochets off solid surfaces using the surface normal.
##
## Bounce rules:
##   - Starts with `start_bounces` chances (1 by default).
##   - Normal surface: if chances <= 0 the pebble breaks; otherwise it spends one
##     and bounces.
##   - Polished surface (body in group "polished"): always bounces. No check, no
##     chance spent, no speed lost.
##   - It also breaks when it hits a target, or as a safety net when `lifetime`
##     runs out (ends polished-only loops and pebbles flying off the map).
##
## Collision layer is 0 on purpose: nothing (including the player) can stand on or
## be blocked by a pebble. The pebble itself scans `collision_mask` for walls/targets.
##
## Hooks for later systems (damage scaling, puzzles):
##   signals launched / bounced / hit_target / expired
##   target.take_damage(int)        -> enemies; pebble is consumed
##   target.on_pebble_hit(Pebble)   -> puzzle targets/switches; pebble is consumed

signal launched(velocity: Vector2)
signal bounced(collider: Object, normal: Vector2, bounces_left: int)
signal hit_target(target: Object)
signal expired

## Add a StaticBody2D (or TileMapLayer) to this group to make it polished.
const POLISHED_GROUP := &"polished"

@export var speed := 900.0
## Bounce chances a new pebble gets. Only normal (non-polished) surfaces use them.
@export var start_bounces := 1
## 0 = straight lines (predictable ricochet puzzles). 1 = full world gravity.
@export var gravity_scale := 0.0
## Fraction of speed kept on each bounce.
@export_range(0.0, 1.0) var bounce_keep := 1.0
@export var damage := 1
## Seconds of flight before the pebble breaks on its own.
@export var lifetime := 4.0
## Breaks if it slows below this (only matters with gravity or bounce_keep < 1).
@export var min_speed := 60.0
@export var color := Color(0.6, 0.56, 0.5)

@export_group("Hit Feedback")
## Played on top of an enemy the pebble damages. Empty = default Imcts sprite.
@export var impact_scene: PackedScene = preload("res://Scenes/Weapon/impact_effect.tscn")
## Camera shake on damaging hit: max offset in pixels. 0 = off.
@export var hit_shake_strength := 8.0
@export var hit_shake_duration := 0.15
@export_group("")

var bounces_left := 0
var is_held := true

var _life_left := 0.0

## Collisions resolved per physics frame. Caps work in tight corners; leftover
## motion is dropped. `lifetime` still ends polished-only loops.
const MAX_HITS_PER_FRAME := 4


func get_radius() -> float:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is CircleShape2D:
		return (cs.shape as CircleShape2D).radius
	return 6.0


func launch(direction: Vector2) -> void:
	is_held = false
	bounces_left = start_bounces
	_life_left = lifetime
	velocity = direction.normalized() * speed
	launched.emit(velocity)


func _physics_process(delta: float) -> void:
	if is_held:
		return

	_life_left -= delta
	if _life_left <= 0.0:
		_expire()
		return

	velocity += get_gravity() * gravity_scale * delta
	var motion := velocity * delta

	# move_and_collide sweeps the shape, so fast pebbles do not tunnel through walls.
	for i in MAX_HITS_PER_FRAME:
		var col := move_and_collide(motion)
		if col == null:
			break

		var collider := col.get_collider()
		if _try_hit_target(collider):
			return
		var polished := is_polished(collider)
		if not polished:
			# Normal surface: check first, then spend a chance.
			if bounces_left <= 0:
				_expire()
				return
			bounces_left -= 1

		var n := col.get_normal()
		# Only reflect what points into the surface, so grazing hits cannot be
		# flipped back into the wall and get stuck.
		if velocity.dot(n) < 0.0:
			velocity = velocity.bounce(n)
		var rest := col.get_remainder()
		motion = rest.bounce(n) if rest.dot(n) < 0.0 else rest
		if not polished:
			velocity *= bounce_keep
			motion *= bounce_keep
		bounced.emit(collider, n, bounces_left)

	if velocity.length() < min_speed:
		_expire()


static func is_polished(body: Object) -> bool:
	return body is Node and (body as Node).is_in_group(POLISHED_GROUP)


func _try_hit_target(collider: Object) -> bool:
	if collider == null:
		return false
	var hit := false
	if collider.has_method("on_pebble_hit"):
		collider.call("on_pebble_hit", self)
		hit = true
	if collider.has_method("take_damage"):
		if not (collider is Node and collider.is_in_group(&"pebble_immune")):
			collider.call("take_damage", damage)
			_play_hit_feedback(collider)
		hit = true
	if hit:
		hit_target.emit(collider)
		queue_free()
	return hit


## Impact sprite over the enemy + camera shake. The gust does not use this.
func _play_hit_feedback(target: Object) -> void:
	HitFeedback.play(self, target, impact_scene, hit_shake_strength, hit_shake_duration)


func _expire() -> void:
	expired.emit()
	queue_free()


func _draw() -> void:
	var r := get_radius()
	draw_circle(Vector2.ZERO, r, color)
	draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.35, color.lightened(0.3))
