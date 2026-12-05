class_name WeathervaneWeapon
extends Node2D
## Player's weathervane. Hold a mouse button to aim at the cursor, release to act.
##
## RMB: aim and release a gust once it is unlocked.
##
## LMB: action is picked by what is under the cursor when LMB is pressed:
##   - a movable prop with levitation unlocked -> depends on rigid_control:
##       FLICK: drag the mouse and release; the box gets an impulse in the drag
##         direction. Longer drag = stronger (clamped at flick_max_drag). Same impulse
##         for every box, so heavier boxes move less.
##       GRAB: while LMB is held the box is pulled toward the cursor by a capped force
##         (heavier boxes lag more). On release it keeps its current velocity, so a
##         fast mouse swing throws it. The holder passes through a held box.
##     Range / line-of-sight are only checked when grabbing. Only PhysicsBox or bodies
##     in group "grabbable" can be flicked/grabbed (enemies are RigidBody2D too).
##     A box that is out of range / out of sight does nothing (no pebble either).
##   - anywhere else -> the nearest solid object (StaticBody2D / TileMapLayer) to the
##     holder, within pebble_search_radius, spawns a pebble on its surface. The pebble
##     flies to the holder; release to throw it (it ricochets, see Pebble). Releasing
##     before it arrives throws it as soon as it arrives.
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
signal flicked(body: RigidBody2D, impulse: Vector2)
signal grabbed(body: RigidBody2D)
signal released(body: RigidBody2D, velocity: Vector2)

enum Mode { IDLE, GUST, PEBBLE, FLICK, GRAB }
## Values are individual bits in the saved set of unlocked abilities.
enum Ability { PEBBLE = 1, GUST = 2, LEVITATION = 4 }
## What LMB does on a rigid body once levitation is unlocked.
enum RigidControl { FLICK, GRAB }

## Abilities granted at the start of a run. Later levels keep the player's unlocks.
@export_flags("Pebble:1", "Gust:2", "Levitation:4") var starting_abilities: int = Ability.PEBBLE
@export var magic_light : PackedScene 

@export_group("Gust")
@export var gust_range := 220.0
@export_range(5.0, 180.0) var gust_cone_deg := 50.0
@export var gust_force := 700.0
@export var gust_damage := 1
@export var gust_cooldown := 0.4
## Physics layers the gust can hit (bodies and areas).
@export_flags_2d_physics var gust_mask := 1
## Layers checked for solid walls that block the gust from reaching things behind them.
@export_flags_2d_physics var gust_sight_mask := 1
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
## How far from the cursor to look for a solid object to pull a pebble out of.
@export var pebble_search_radius := 600.0
## Speed of the new pebble flying from its source to the hold point.
@export var pebble_fly_speed := 1400.0
## Seconds after throwing a pebble before a new one can be summoned.
@export_range(0.0, 5.0, 0.05) var pebble_cooldown := 0.5
## Physics layers checked for static objects that can spawn pebbles.
@export_flags_2d_physics var source_mask := 1
## How far in front of the vane the held pebble floats.
@export var hold_distance := 34.0
## Lerp weight for the pebble rising from the ground to the hold point.
@export var hold_follow_speed := 14.0
@export var show_trajectory := true
## Length of each trajectory preview segment.
@export var trajectory_length := 900.0

@export_group("Rigid Bodies")
## FLICK = drag and release for an impulse. GRAB = hold to pull it to the cursor.
@export var rigid_control := RigidControl.FLICK

@export_group("Flick")
## If off, rigid bodies can be grabbed at any distance (flick_range is ignored).
@export var flick_use_range := true
## Max distance from the vane to the cursor to grab a rigid body.
@export var flick_range := 260.0
## If on, the body can only be grabbed when nothing blocks the line from the vane to it.
@export var flick_require_line_of_sight := true
## Physics layers that block line of sight (walls, other boxes...).
@export_flags_2d_physics var flick_sight_mask := 1

@export_group("Grab")
## How hard the held body chases the cursor (higher = snappier).
@export var grab_stiffness := 12.0
## Radius around the cursor where the body is not pulled further in; it just
## brakes to a stop, so it does not keep jittering toward the exact cursor point.
@export var grab_deadzone := 24.0
## Max pull force. Max acceleration = this / mass, so heavy bodies lag behind.
@export var grab_max_force := 6000.0
## Speed cap while held. Also caps the throw speed on release.
@export var grab_max_speed := 1400.0
## Turn off gravity while held (otherwise heavy bodies may sag or not lift at all).
@export var grab_ignore_gravity := true
## Angular damp while held, so the body does not spin wildly. -1 = keep its own.
@export var grab_angular_damp := 4.0
## Impulse at full drag length. Velocity gained = impulse / body mass.
@export var flick_max_impulse := 900.0
## Drag length (world units) that gives full strength.
@export var flick_max_drag := 160.0
## Shorter drags are ignored on release (cancels the flick).
@export var flick_min_drag := 8.0
## Physics layers checked for rigid bodies under the cursor.
@export_flags_2d_physics var flick_mask := 1

## Direction to point at while not aiming. Vector2.ZERO = keep current angle.
var hint_direction := Vector2.ZERO
var is_aiming := false


@onready var _hints = preload("res://Scenes/UI/weapon_hints.tscn").instantiate()
@onready var _skills = preload("res://Scenes/UI/skill_cooldowns.tscn").instantiate()
var _cursor_point := PhysicsPointQueryParameters2D.new()
var _cursor_area := PhysicsShapeQueryParameters2D.new()

var _mode := Mode.IDLE
## Mouse button that started the current action; only its release ends it.
var _button := MOUSE_BUTTON_NONE
var _held: Pebble
## False while the new pebble is still flying from its source to the holder.
var _pebble_arrived := false
## LMB was released before the pebble arrived: throw it on arrival.
var _throw_queued := false
var _flick_body: RigidBody2D
## Cursor position in screen space at press, so camera movement does not change the drag.
var _flick_start_screen := Vector2.ZERO
var _grab_body: RigidBody2D
var _grab_saved_gravity := 1.0
var _grab_saved_angular_damp := 0.0
var _grab_saved_damp_mode := RigidBody2D.DAMP_MODE_COMBINE
## Released bodies still ignoring the holder; the exception is removed once they
## stop overlapping it, so the player is never stuck inside a dropped box.
var _pending_exceptions: Array[RigidBody2D] = []
var _trajectory := PackedVector2Array()
var _cooldown_left := 0.0
var _pebble_cooldown_left := 0.0
var _flash_left := 0.0
const FLASH_TIME := 0.15

var _grab_light: Node2D
var _object_wind: GPUParticles2D
const WIND_POWER := preload("res://Scenes/Weapon/ability_wind_power.tscn")

## Add a RigidBody2D to this group to make it grabbable without the PhysicsBox script.
const GRABBABLE_GROUP := &"grabbable"
## Leniency radius for "is the cursor on a static object".
const SOURCE_PICK_RADIUS := 8.0
## Caps the preview between facing polished walls.
const MAX_PREVIEW_SEGMENTS := 12
## Rays cast around the holder to find the nearest solid object for a pebble.
const PEBBLE_SEARCH_RAYS := 32
## The flying pebble counts as arrived this close to the hold point.
const PEBBLE_ARRIVE_DISTANCE := 6.0
## How far off the source surface a new pebble appears.
const PEBBLE_SURFACE_OFFSET := 6.0
## Max non-solid objects the gust sight ray looks past before giving up.
const GUST_SIGHT_MAX_HITS := 8


func _ready() -> void:
	GameState.initialize_weapon_abilities(starting_abilities)
	_cursor_point.collide_with_areas = true
	var radius := CircleShape2D.new()
	radius.radius = SOURCE_PICK_RADIUS
	_cursor_area.shape = radius
	_hints.name = &"WeaponHints"
	add_child(_hints)
	_skills.name = &"SkillCooldowns"
	add_child(_skills)
	GameState.weapon_abilities_changed.connect(_on_abilities_changed)


func has_ability(ability: Ability) -> bool:
	return (GameState.weapon_abilities & ability) != 0


func set_ability_enabled(ability: Ability, enabled: bool) -> void:
	GameState.set_weapon_ability_enabled(ability, enabled)


func _on_abilities_changed() -> void:
	if (_mode == Mode.GUST and not has_ability(Ability.GUST)
			or _mode == Mode.PEBBLE and not has_ability(Ability.PEBBLE)
			or _mode in [Mode.FLICK, Mode.GRAB] and not has_ability(Ability.LEVITATION)):
		_cancel_action()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var button: MouseButton = event.button_index
	if button != MOUSE_BUTTON_LEFT and button != MOUSE_BUTTON_RIGHT:
		return
	if event.pressed:
		# One action at a time: the other button is ignored until this one ends
		# (including a pebble still flying in with a queued throw).
		if _mode == Mode.IDLE and _button == MOUSE_BUTTON_NONE:
			_begin_action(button)
			if _mode == Mode.IDLE:
				return
	elif button == _button:
		_end_action()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Mouse button released outside the window never arrives; drop the action instead of
	# leaving a pebble stuck in the air.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_cancel_action()


func _process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_pebble_cooldown_left = maxf(_pebble_cooldown_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_skills.set_cooldowns(_cooldown_left, gust_cooldown, _pebble_cooldown_left, pebble_cooldown)

	var want := Vector2.ZERO
	if is_aiming:
		want = get_global_mouse_position() - global_position
	elif hint_direction != Vector2.ZERO:
		want = hint_direction
	if want.length_squared() > 0.0001:
		global_rotation = lerp_angle(global_rotation, want.angle(), clampf(turn_speed * delta, 0.0, 1.0))

	if _mode == Mode.PEBBLE:
		if is_instance_valid(_held):
			var hold := _hold_point(_held)
			if _pebble_arrived:
				_held.global_position = _held.global_position.lerp(
					hold, clampf(hold_follow_speed * delta, 0.0, 1.0))
			else:
				_held.global_position = _held.global_position.move_toward(hold, pebble_fly_speed * delta)
				_pebble_arrived = _held.global_position.distance_to(hold) <= PEBBLE_ARRIVE_DISTANCE
			if _pebble_arrived and _throw_queued:
				_throw_held()
				_finish_action()
			else:
				_update_trajectory()
		else:
			_held = null
			_finish_action()
	elif _mode == Mode.FLICK and not is_instance_valid(_flick_body):
		_flick_body = null
		_finish_action()
	elif _mode == Mode.GRAB and not is_instance_valid(_grab_body):
		_grab_body = null
		_finish_action()

	queue_redraw()


func _begin_action(button: MouseButton) -> void:
	_cancel_action()
	_button = button
	is_aiming = true
	if button == MOUSE_BUTTON_RIGHT:
		if not has_ability(Ability.GUST):
			return
		_mode = Mode.GUST
	else:
		_begin_left_action()
	if _mode == Mode.IDLE:
		return
	_button = button
	is_aiming = true
	_update_hint(_mode)


## LMB press: grab/flick a box under the cursor, otherwise summon a pebble.
func _begin_left_action() -> void:
	var box := _cursor_box()
	_mode = _left_mode(box)
	match _mode:
		Mode.GRAB:
			_start_grab(box)
		Mode.FLICK:
			_flick_body = box
			_start_object_wind(box)
			if box is PhysicsBox:
				(box as PhysicsBox).cancel_throw()
			_flick_start_screen = get_viewport().get_mouse_position()
		Mode.PEBBLE:
			if _pebble_cooldown_left > 0.0:
				_mode = Mode.IDLE
				return
			var holder := get_parent() as Node2D
			var origin := holder.global_position if holder != null else global_position
			var source: Variant = _find_pebble_source(origin)
			if source == null or not _spawn_pebble(source):
				_mode = Mode.IDLE


func _left_mode(box: RigidBody2D) -> Mode:
	if box != null:
		if not _can_reach_box(box):
			return Mode.IDLE
		return Mode.GRAB if rigid_control == RigidControl.GRAB else Mode.FLICK
	return Mode.PEBBLE if has_ability(Ability.PEBBLE) else Mode.IDLE


func _end_action() -> void:
	_button = MOUSE_BUTTON_NONE
	match _mode:
		Mode.PEBBLE:
			if not _pebble_arrived:
				# Keep aiming; _process throws it once it reaches the holder.
				_throw_queued = true
				return
			_throw_held()
		Mode.GUST:
			try_fire()
		Mode.FLICK:
			_release_flick()
		Mode.GRAB:
			_release_grab(true)
	_finish_action()


func _finish_action() -> void:
	if is_instance_valid(_object_wind):
		_object_wind.emitting = false
		if _object_wind.is_inside_tree():
			# Let the last particles on the released box fade out.
			_object_wind.get_tree().create_timer(_object_wind.lifetime, false).timeout.connect(_object_wind.queue_free)
		else:
			_object_wind.queue_free()
	_object_wind = null
	_mode = Mode.IDLE
	_button = MOUSE_BUTTON_NONE
	_throw_queued = false
	is_aiming = false


func _cancel_action() -> void:
	if is_instance_valid(_held):
		_held.queue_free()
	_held = null
	_flick_body = null
	_release_grab()
	_trajectory.clear()
	_finish_action()


func try_fire() -> bool:
	if not has_ability(Ability.GUST) or _cooldown_left > 0.0:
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
	_play_wind_burst(global_position + dir * hold_distance)
	gust_fired.emit(dir)
	return true


func _play_wind_burst(at: Vector2) -> void:
	var wind := WIND_POWER.instantiate() as GPUParticles2D
	wind.one_shot = true
	wind.explosiveness = 1.0
	get_tree().current_scene.add_child(wind)
	wind.global_position = at
	wind.emitting = true
	get_tree().create_timer(wind.lifetime, false).timeout.connect(wind.queue_free)


func _start_object_wind(body: RigidBody2D) -> void:
	_object_wind = WIND_POWER.instantiate() as GPUParticles2D
	body.add_child(_object_wind)
	_object_wind.emitting = true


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
		if _gust_blocked(target):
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


## True if a solid object (StaticBody2D / TileMapLayer) sits between the vane and
## the target. Movable things (boxes, enemies) in the way do not block the gust.
func _gust_blocked(target: Node2D) -> bool:
	var space := get_world_2d().direct_space_state
	var exclude := _holder_exclude()
	if target is CollisionObject2D:
		exclude.append((target as CollisionObject2D).get_rid())
	for i in GUST_SIGHT_MAX_HITS:
		var query := PhysicsRayQueryParameters2D.create(
			global_position, target.global_position, gust_sight_mask, exclude)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		var collider: Object = hit["collider"]
		if collider is StaticBody2D or collider is TileMapLayer:
			return true
		# Something non-solid in the way: look past it.
		exclude.append(hit["rid"])
	return false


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


## Grabbable rigid body under the cursor (nearest to it), or null. Range and
## line of sight are not checked here, see _can_reach_box().
func _cursor_box() -> RigidBody2D:
	if not has_ability(Ability.LEVITATION):
		return null
	var cursor := get_global_mouse_position()
	var space := get_world_2d().direct_space_state
	_cursor_point.position = cursor
	_cursor_point.collision_mask = flick_mask
	_cursor_point.exclude = _holder_exclude()
	var hits := space.intersect_point(_cursor_point, 16)
	if hits.is_empty():
		# Small leniency radius around small props.
		_cursor_area.transform = Transform2D(0.0, cursor)
		_cursor_area.collision_mask = flick_mask
		_cursor_area.exclude = _cursor_point.exclude
		hits = space.intersect_shape(_cursor_area, 16)
	var best: RigidBody2D = null
	var best_dist := INF
	for hit in hits:
		var body := hit["collider"] as RigidBody2D
		if body == null or body.freeze or (body.collision_layer & flick_mask) == 0:
			continue
		if not (body is PhysicsBox or body.is_in_group(GRABBABLE_GROUP)):
			continue
		var d := body.global_position.distance_squared_to(cursor)
		if d < best_dist:
			best = body
			best_dist = d
	return best


func _can_reach_box(body: RigidBody2D) -> bool:
	var cursor := get_global_mouse_position()
	if flick_use_range and global_position.distance_to(cursor) > flick_range:
		return false
	return not flick_require_line_of_sight or _has_line_of_sight(body, cursor)


## Where to spawn a pebble: the closest surface point of a solid object to `point`
## (the holder), within pebble_search_radius, nudged out along the surface normal.
## Null if none found.
func _find_pebble_source(point: Vector2) -> Variant:
	var space := get_world_2d().direct_space_state
	var exclude := _holder_exclude()
	var best: Variant = null
	var best_dist := INF
	for i in PEBBLE_SEARCH_RAYS:
		var dir := Vector2.from_angle(TAU * i / PEBBLE_SEARCH_RAYS)
		var query := PhysicsRayQueryParameters2D.create(
			point, point + dir * pebble_search_radius, source_mask, exclude)
		# Look past non-solid bodies (boxes, enemies) to the solid behind them.
		for _attempt in 4:
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				break
			if _is_solid(hit["collider"]):
				var d := point.distance_to(hit["position"])
				if d < best_dist:
					best_dist = d
					best = hit["position"] + (hit["normal"] as Vector2) * PEBBLE_SURFACE_OFFSET
				break
			var skip := query.exclude
			skip.append(hit["rid"])
			query.exclude = skip
	return best


static func _is_solid(collider: Object) -> bool:
	return collider is StaticBody2D or collider is TileMapLayer


func _update_hint(mode: Mode) -> void:
	match mode:
		Mode.FLICK, Mode.GRAB:
			_hints.set_action(&"object")
		Mode.PEBBLE:
			_hints.set_action(&"pebble")
		Mode.GUST:
			_hints.set_action(&"wind")
		_:
			_hints.set_action(&"wind" if has_ability(Ability.GUST) else &"")


# --- Grab ------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if _mode == Mode.IDLE:
		_update_hint(_left_mode(_cursor_box()))
	_update_pending_exceptions()
	if _mode != Mode.GRAB or not is_instance_valid(_grab_body):
		return
	var body := _grab_body
	var to_cursor := get_global_mouse_position() - body.global_position
	# Pull only toward the edge of the deadzone; inside it the wanted velocity is 0.
	var dist := to_cursor.length()
	var pull := Vector2.ZERO
	if dist > grab_deadzone:
		pull = to_cursor / dist * (dist - grab_deadzone)
	var want_vel := (pull * grab_stiffness).limit_length(grab_max_speed)
	# Force toward the wanted velocity, scaled by mass but capped, so light bodies
	# snap to the cursor and heavy ones swing behind it.
	var force := ((want_vel - body.linear_velocity) * grab_stiffness * body.mass).limit_length(grab_max_force)
	body.sleeping = false
	body.apply_central_force(force)
	grabbed.emit(body)
	if body.linear_velocity.length() > grab_max_speed:
		body.linear_velocity = body.linear_velocity.limit_length(grab_max_speed)


func _start_grab(body: RigidBody2D) -> void:
	_grab_body = body
	_start_object_wind(body)
	if body is PhysicsBox:
		(body as PhysicsBox).cancel_throw()
	_grab_saved_gravity = body.gravity_scale
	_grab_saved_angular_damp = body.angular_damp
	_grab_saved_damp_mode = body.angular_damp_mode
	if grab_ignore_gravity:
		body.gravity_scale = 0.0
	if grab_angular_damp >= 0.0:
		body.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
		body.angular_damp = grab_angular_damp
	var holder := get_parent() as PhysicsBody2D
	if holder != null:
		_pending_exceptions.erase(body)
		body.add_collision_exception_with(holder)
		holder.add_collision_exception_with(body)
	body.sleeping = false
	if magic_light != null:
		_grab_light = magic_light.instantiate()
		body.add_child(_grab_light)


## Lets go of the held body. It keeps its current velocity (no extra impulse).
func _release_grab(player_released := false) -> void:
	if is_instance_valid(_grab_light):
		_grab_light.queue_free()
	_grab_light = null
	var body := _grab_body
	_grab_body = null
	if not is_instance_valid(body):
		return
	body.gravity_scale = _grab_saved_gravity
	body.angular_damp = _grab_saved_angular_damp
	body.angular_damp_mode = _grab_saved_damp_mode
	if player_released and body is PhysicsBox:
		(body as PhysicsBox).begin_throw(body.linear_velocity)
	if get_parent() is PhysicsBody2D and not _pending_exceptions.has(body):
		_pending_exceptions.append(body)
	released.emit(body, body.linear_velocity)


func _update_pending_exceptions() -> void:
	if _pending_exceptions.is_empty():
		return
	var holder := get_parent() as PhysicsBody2D
	for body in _pending_exceptions.duplicate():
		if not is_instance_valid(body):
			_pending_exceptions.erase(body)
		elif holder == null or not _overlaps(body, holder):
			if holder != null:
				body.remove_collision_exception_with(holder)
				holder.remove_collision_exception_with(body)
			_pending_exceptions.erase(body)


func _overlaps(body: CollisionObject2D, other: CollisionObject2D) -> bool:
	var space := get_world_2d().direct_space_state
	for child in body.get_children():
		var cs := child as CollisionShape2D
		if cs == null or cs.shape == null or cs.disabled:
			continue
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = cs.shape
		query.transform = cs.global_transform
		query.collision_mask = other.collision_layer
		var exclude: Array[RID] = [body.get_rid()]
		query.exclude = exclude
		for hit in space.intersect_shape(query, 8):
			if hit["collider"] == other:
				return true
	return false


## True if a ray from the vane reaches the body (its center or the grab point)
## without hitting anything else first.
func _has_line_of_sight(body: RigidBody2D, grab_point: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	for target in [body.global_position, grab_point]:
		var query := PhysicsRayQueryParameters2D.create(
			global_position, target, flick_sight_mask | body.collision_layer, _holder_exclude())
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit["collider"] == body:
			return true
	return false


## Drag since LMB press, in world units, clamped to flick_max_drag.
func _flick_drag() -> Vector2:
	var screen_delta := get_viewport().get_mouse_position() - _flick_start_screen
	var drag := get_canvas_transform().affine_inverse().basis_xform(screen_delta)
	return drag.limit_length(flick_max_drag)


func _release_flick() -> void:
	var body := _flick_body
	_flick_body = null
	if not is_instance_valid(body):
		return
	var drag := _flick_drag()
	if drag.length() < flick_min_drag:
		return
	var impulse := drag / flick_max_drag * flick_max_impulse
	body.sleeping = false
	body.apply_central_impulse(impulse)
	if body is PhysicsBox:
		(body as PhysicsBox).begin_throw(impulse / body.mass)
	flicked.emit(body, impulse)


# --- Pebbles ---------------------------------------------------------------

func _spawn_pebble(at: Vector2) -> bool:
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
	# Spawn on the source object; it then flies to the hold point.
	pebble.global_position = at
	_pebble_arrived = false
	_throw_queued = false
	var holder := get_parent()
	if holder is PhysicsBody2D:
		pebble.add_collision_exception_with(holder)
	_held = pebble
	_play_wind_burst(at)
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
	_play_wind_burst(pebble.global_position)
	_pebble_cooldown_left = pebble_cooldown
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
	# Throws always start at the hold point, so preview from there while it flies in.
	var from := _held.global_position if _pebble_arrived else _hold_point(_held)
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
	# The weapon is visible in the character art. Keep the directional cue outside it.
	if is_aiming or hint_direction != Vector2.ZERO:
		draw_colored_polygon(PackedVector2Array([Vector2(48, 0), Vector2(40, -4), Vector2(40, 4)]), Color.WHITE)

	if _mode == Mode.GUST or _flash_left > 0.0:
		var alpha := 0.12 if _flash_left <= 0.0 else 0.45 * (_flash_left / FLASH_TIME) + 0.1
		var half := deg_to_rad(gust_cone_deg) * 0.5
		var points := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			points.append(Vector2.from_angle(lerpf(-half, half, i / 8.0)) * gust_range)
		draw_colored_polygon(points, Color(0.7, 0.9, 1.0, alpha))

	if _mode == Mode.FLICK and is_instance_valid(_flick_body):
		_draw_flick_arrow()
	elif _mode == Mode.GRAB and is_instance_valid(_grab_body):
		var from := to_local(_grab_body.global_position)
		var to := to_local(get_global_mouse_position())
		draw_dashed_line(from, to, Color(0.7, 0.9, 1.0, 0.5), 2.0, 8.0)
		draw_circle(to, 4.0, Color(0.7, 0.9, 1.0, 0.7))
		if grab_deadzone > 0.0:
			draw_arc(to, grab_deadzone, 0.0, TAU, 32, Color(0.7, 0.9, 1.0, 0.25), 1.5)

	if _trajectory.size() >= 2:
		var local := PackedVector2Array()
		for p in _trajectory:
			local.append(to_local(p))
		draw_polyline(local, Color(1.0, 0.95, 0.7, 0.35), 2.0)


## Arrow from the grabbed body along the drag. Brighter = stronger.
func _draw_flick_arrow() -> void:
	var drag := _flick_drag()
	var from := _flick_body.global_position
	var strength := drag.length() / flick_max_drag
	var col := Color(1.0, 0.95, 0.7).lerp(Color(1.0, 0.45, 0.25), strength)
	draw_circle(to_local(from), 5.0, col)
	if drag.length() < flick_min_drag:
		return
	var tip := from + drag
	var dir := drag.normalized()
	var side := dir.orthogonal() * 7.0
	draw_line(to_local(from), to_local(tip - dir * 10.0), col, 3.0)
	draw_colored_polygon(PackedVector2Array([
		to_local(tip), to_local(tip - dir * 14.0 + side), to_local(tip - dir * 14.0 - side)]), col)
