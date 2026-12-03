class_name WeathervaneWeapon
extends Node2D
## Player's weathervane. Hold RMB to aim at the cursor, release to fire a gust.
##
## Gust contract (duck-typed, so the other programmer's scripts need no reference to this one):
##   - target.activate()                  -> level weathervanes / vortex switches
##   - target.apply_knockback(Vector2)    -> enemies, dummies
##
## This script is the ONLY owner of its own rotation. Do not rotate this node from
## elsewhere: set `hint_direction` instead (e.g. toward the level objective) and it
## will point there whenever the player is not aiming.

signal gust_fired(direction: Vector2)

@export var gust_range := 220.0
@export_range(5.0, 180.0) var gust_cone_deg := 50.0
@export var gust_force := 700.0
@export var gust_cooldown := 0.4
## Physics layers the gust can hit (bodies and areas).
@export_flags_2d_physics var gust_mask := 1
## How fast the vane turns, in radians-ish per second (lerp weight).
@export var turn_speed := 18.0

## Direction to point at while not aiming. Vector2.ZERO = keep current angle.
var hint_direction := Vector2.ZERO
var is_aiming := false

var _cooldown_left := 0.0
var _flash_left := 0.0
const FLASH_TIME := 0.15


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			is_aiming = true
		elif is_aiming:
			is_aiming = false
			try_fire()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)

	var want := Vector2.ZERO
	if is_aiming:
		want = get_global_mouse_position() - global_position
	elif hint_direction != Vector2.ZERO:
		want = hint_direction
	if want.length_squared() > 0.0001:
		global_rotation = lerp_angle(global_rotation, want.angle(), clampf(turn_speed * delta, 0.0, 1.0))

	queue_redraw()


func try_fire() -> bool:
	if _cooldown_left > 0.0:
		return false
	_cooldown_left = gust_cooldown
	_flash_left = FLASH_TIME
	# Fire toward the cursor even if the vane has not finished turning.
	var dir := (get_global_mouse_position() - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.from_angle(global_rotation)
	global_rotation = dir.angle()
	_apply_gust(dir)
	gust_fired.emit(dir)
	return true


func _apply_gust(dir: Vector2) -> void:
	var shape := CircleShape2D.new()
	shape.radius = gust_range
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = gust_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var holder := get_parent()
	if holder is CollisionObject2D:
		query.exclude = [holder.get_rid()]

	var half_cone := deg_to_rad(gust_cone_deg) * 0.5
	var seen := {}
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var target := hit["collider"] as Node2D
		if target == null or seen.has(target):
			continue
		seen[target] = true

		var to_target := target.global_position - global_position
		var dist := to_target.length()
		if dist > 0.001 and absf(dir.angle_to(to_target)) > half_cone:
			continue

		if target.has_method("activate"):
			target.call("activate")
		if target.has_method("apply_knockback"):
			var falloff := lerpf(1.0, 0.4, clampf(dist / gust_range, 0.0, 1.0))
			var push_dir := dir if dist <= 0.001 else (dir + to_target / dist).normalized()
			target.call("apply_knockback", push_dir * gust_force * falloff)


func _draw() -> void:
	# Placeholder vane: arrow pointing along local +X.
	draw_colored_polygon(PackedVector2Array([Vector2(28, 0), Vector2(14, -8), Vector2(14, 8)]), Color.WHITE)
	draw_line(Vector2(-18, 0), Vector2(16, 0), Color.WHITE, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-26, -12), Vector2(-10, 0), Vector2(-26, 12)]), Color.LIGHT_GRAY)

	if is_aiming or _flash_left > 0.0:
		var alpha := 0.12 if _flash_left <= 0.0 else 0.45 * (_flash_left / FLASH_TIME) + 0.1
		var half := deg_to_rad(gust_cone_deg) * 0.5
		var points := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			points.append(Vector2.from_angle(lerpf(-half, half, i / 8.0)) * gust_range)
		draw_colored_polygon(points, Color(0.7, 0.9, 1.0, alpha))
