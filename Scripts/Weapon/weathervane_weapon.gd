class_name WeathervaneWeapon
extends Node2D
## Player's weathervane. Hold RMB to aim at the cursor, release to act.
##
## Action is picked by what is under the cursor when RMB is pressed:
##   - any static object (StaticBody2D / TileMapLayer, within pickup_range) -> pull
##     up a pebble, hold it while aiming, release to throw it (it ricochets, see Pebble).
##   - anything else -> aim a gust, release to fire it.
##
## Gust contract (duck-typed, so the other programmer's scripts need no reference to this one):
##   - target.activate()                  -> level weathervanes / vortex switches
##   - target.on_gust_hit(Vector2, int)   -> impulse and damage for susceptible targets
##   - target.apply_knockback(Vector2)    -> impulse for other pushable targets
##
## Recoil: if the gust is fired at a solid static object (StaticBody2D / TileMapLayer)
## within gust_range, the holder is launched the opposite way. The push goes through
## the holder's MovementComponent (see MovementRecoil), or apply_knockback() if it
## has none. Firing into empty air gives no recoil.
##
## This script is the ONLY owner of its own rotation. Do not rotate this node from
## elsewhere: set `hint_direction` instead (e.g. toward the level objective) and it
## will point there whenever the player is not aiming.

signal gust_fired(direction: Vector2)
signal recoiled(impulse: Vector2)
signal pebble_picked(pebble: Pebble)
signal pebble_thrown(pebble: Pebble)

enum Mode { IDLE, GUST, PEBBLE }

@export var gust_range := 220.0
@export_range(5.0, 180.0) var gust_cone_deg := 50.0
@export var gust_force := 700.0
@export var gust_damage := 1
@export var gust_cooldown := 0.4
## Physics layers the gust can hit (bodies and areas).
@export_flags_2d_physics var gust_mask := 1
## How fast the vane turns, in radians-ish per second (lerp weight).
@export var turn_speed := 18.0

@export_group("Recoil")
## Launch speed when the solid object is point-blank.
@export var recoil_force := 850.0
## Fraction of recoil_force left when the object is at the edge of gust_range.
@export_range(0.0, 1.0) var recoil_min_falloff := 0.45
## Physics layers that count as solid for recoil.
@export_flags_2d_physics var recoil_mask := 1

@export_group("Pebbles")
@export var pebble_scene: PackedScene = preload("res://Scenes/Weapon/pebble.tscn")
## Max distance from the vane to the cursor for a pebble pickup.
@export var pickup_range := 260.0
## Physics layers checked for static objects under the cursor.
@export_flags_2d_physics var source_mask := 1
## How far in front of the vane the held pebble floats.
@export var hold_distance := 34.0
## Lerp weight for the pebble rising from the ground to the hold point.
@export var hold_follow_speed := 14.0
@export var show_trajectory := true
## Length of each trajectory preview segment.
@export var trajectory_length := 900.0

## Direction to point at while not aiming. Vector2.ZERO = keep current angle.
var hint_direction := Vector2.ZERO
var is_aiming := false

var _mode := Mode.IDLE
var _held: Pebble
var _trajectory := PackedVector2Array()
var _cooldown_left := 0.0
var _flash_left := 0.0
const FLASH_TIME := 0.15
## Leniency radius for "is the cursor on a static object".
const SOURCE_PICK_RADIUS := 8.0
## Caps the preview between facing polished walls.
const MAX_PREVIEW_SEGMENTS := 12


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_begin_action()
		elif is_aiming:
			_end_action()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# RMB released outside the window never arrives; drop the action instead of
	# leaving a pebble stuck in the air.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_cancel_action()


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

	if _mode == Mode.PEBBLE:
		if is_instance_valid(_held):
			_held.global_position = _held.global_position.lerp(
				_hold_point(_held), clampf(hold_follow_speed * delta, 0.0, 1.0))
			_update_trajectory()
		else:
			_held = null
			_mode = Mode.IDLE
			is_aiming = false

	queue_redraw()


func _begin_action() -> void:
	_cancel_action()
	is_aiming = true
	if _find_static_under_cursor() and _spawn_pebble():
		_mode = Mode.PEBBLE
	else:
		_mode = Mode.GUST


func _end_action() -> void:
	is_aiming = false
	match _mode:
		Mode.PEBBLE:
			_throw_held()
		Mode.GUST:
			try_fire()
	_mode = Mode.IDLE


func _cancel_action() -> void:
	if is_instance_valid(_held):
		_held.queue_free()
	_held = null
	_trajectory.clear()
	_mode = Mode.IDLE
	is_aiming = false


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
	_apply_recoil(dir)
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
	query.exclude = _holder_exclude()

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
		var falloff := lerpf(1.0, 0.4, clampf(dist / gust_range, 0.0, 1.0))
		var push_dir := dir if dist <= 0.001 else (dir + to_target / dist).normalized()
		var impulse := push_dir * gust_force * falloff
		if target.has_method("on_gust_hit"):
			target.call("on_gust_hit", impulse, gust_damage)
		elif target.has_method("apply_knockback"):
			target.call("apply_knockback", impulse)


# --- Recoil ----------------------------------------------------------------

## Launches the holder away from a solid object the gust was fired into.
func _apply_recoil(dir: Vector2) -> void:
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + dir * gust_range, recoil_mask, _holder_exclude())
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var solid: Object = hit["collider"]
	if not (solid is StaticBody2D or solid is TileMapLayer):
		return
	var dist := global_position.distance_to(hit["position"])
	var falloff := lerpf(1.0, recoil_min_falloff, clampf(dist / gust_range, 0.0, 1.0))
	var impulse := -dir * recoil_force * falloff

	var holder := get_parent()
	var mover := _find_movement_component(holder)
	if mover != null:
		_recoil_through_movement(mover, impulse)
	elif holder != null and holder.has_method("apply_knockback"):
		holder.call("apply_knockback", impulse)
	else:
		return
	recoiled.emit(impulse)


## Pirate-cannon style: the new push replaces the old one instead of stacking,
## and an upward push cancels any fall (but does not add on top of a jump).
func _recoil_through_movement(mover: MovementComponent, impulse: Vector2) -> void:
	var recoil := mover.movement_sources.get("recoil") as MovementRecoil
	if recoil == null:
		recoil = MovementRecoil.new()
		mover.add_source(recoil)

	var gravity: MovementGravityJump = null
	for s in mover.sources_array:
		if s is MovementGravityJump:
			gravity = s
			break

	if gravity != null:
		# Vertical goes into the jump source so its gravity/floor/ceiling code shapes the arc.
		if impulse.y < 0.0:
			gravity.velocity.y = minf(gravity.velocity.y, impulse.y)
		else:
			gravity.velocity.y = maxf(gravity.velocity.y, impulse.y)
		recoil.velocity = Vector2(impulse.x, 0.0)
	else:
		recoil.velocity = impulse


func _find_movement_component(holder: Node) -> MovementComponent:
	if holder == null:
		return null
	for child in holder.get_children():
		if child is MovementComponent:
			return child
	return null


# --- Pebbles ---------------------------------------------------------------

## Returns the static object under the cursor (pebbles can come from any), or null.
func _find_static_under_cursor() -> Node:
	var cursor := get_global_mouse_position()
	if global_position.distance_to(cursor) > pickup_range:
		return null
	var shape := CircleShape2D.new()
	shape.radius = SOURCE_PICK_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, cursor)
	query.collision_mask = source_mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = _holder_exclude()
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
		var body: Object = hit["collider"]
		if body is StaticBody2D or body is TileMapLayer:
			return body
	return null


func _spawn_pebble() -> bool:
	var scene := pebble_scene
	if scene == null:
		push_warning("WeathervaneWeapon: no pebble scene set")
		return false
	var node := scene.instantiate()
	var pebble := node as Pebble
	if pebble == null:
		push_warning("WeathervaneWeapon: pebble scene root must use pebble.gd")
		node.free()
		return false

	# Pebbles live in the world, not under the (moving) player.
	get_tree().current_scene.add_child(pebble)
	# Spawn where the cursor touched the object; it then rises to the hold point.
	pebble.global_position = get_global_mouse_position()
	var holder := get_parent()
	if holder is PhysicsBody2D:
		pebble.add_collision_exception_with(holder)
	_held = pebble
	pebble_picked.emit(pebble)
	return true


func _throw_held() -> void:
	_trajectory.clear()
	if not is_instance_valid(_held):
		_held = null
		return
	var pebble := _held
	_held = null
	# Snap to the hold point (clear of walls and the source surface) so a quick
	# click-release never launches from inside the ground.
	pebble.global_position = _hold_point(pebble)
	var dir := get_global_mouse_position() - pebble.global_position
	if dir.length_squared() < 1.0:
		dir = _aim_dir()
	global_rotation = (get_global_mouse_position() - global_position).angle()
	pebble.launch(dir)
	pebble_thrown.emit(pebble)


func _aim_dir() -> Vector2:
	var dir := (get_global_mouse_position() - global_position).normalized()
	return dir if dir != Vector2.ZERO else Vector2.from_angle(global_rotation)


## Point in front of the vane, pulled back if a wall is in the way.
func _hold_point(pebble: Pebble) -> Vector2:
	var dir := _aim_dir()
	var target := global_position + dir * hold_distance
	var query := PhysicsRayQueryParameters2D.create(global_position, target, pebble.collision_mask, _holder_exclude())
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit:
		target = hit["position"] - dir * (pebble.get_radius() + 1.0)
	return target


## Straight-line ricochet preview (ignores pebble gravity). Follows the same
## bounce rules as Pebble: polished surfaces are free, others spend a chance.
func _update_trajectory() -> void:
	_trajectory.clear()
	if not show_trajectory or not is_instance_valid(_held):
		return
	var from := _held.global_position
	var dir := (get_global_mouse_position() - from).normalized()
	if dir == Vector2.ZERO:
		return
	var space := get_world_2d().direct_space_state
	var chances := _held.start_bounces
	_trajectory.append(from)
	for i in MAX_PREVIEW_SEGMENTS:
		var query := PhysicsRayQueryParameters2D.create(from, from + dir * trajectory_length, _held.collision_mask, _holder_exclude())
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			_trajectory.append(from + dir * trajectory_length)
			break
		_trajectory.append(hit["position"])
		var collider: Object = hit["collider"]
		if collider and (collider.has_method("take_damage") or collider.has_method("on_pebble_hit")):
			break
		if not Pebble.is_polished(collider):
			if chances <= 0:
				break
			chances -= 1
		var n: Vector2 = hit["normal"]
		dir = dir.bounce(n)
		from = hit["position"] + n * 0.5


func _holder_exclude() -> Array[RID]:
	var holder := get_parent()
	if holder is CollisionObject2D:
		return [holder.get_rid()]
	return []


func _draw() -> void:
	# Placeholder vane: arrow pointing along local +X.
	draw_colored_polygon(PackedVector2Array([Vector2(28, 0), Vector2(14, -8), Vector2(14, 8)]), Color.WHITE)
	draw_line(Vector2(-18, 0), Vector2(16, 0), Color.WHITE, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-26, -12), Vector2(-10, 0), Vector2(-26, 12)]), Color.LIGHT_GRAY)

	if _mode == Mode.GUST or _flash_left > 0.0:
		var alpha := 0.12 if _flash_left <= 0.0 else 0.45 * (_flash_left / FLASH_TIME) + 0.1
		var half := deg_to_rad(gust_cone_deg) * 0.5
		var points := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			points.append(Vector2.from_angle(lerpf(-half, half, i / 8.0)) * gust_range)
		draw_colored_polygon(points, Color(0.7, 0.9, 1.0, alpha))

	if _trajectory.size() >= 2:
		var local := PackedVector2Array()
		for p in _trajectory:
			local.append(to_local(p))
		draw_polyline(local, Color(1.0, 0.95, 0.7, 0.35), 2.0)
