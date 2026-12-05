class_name CameraShake
extends RefCounted
## Shakes the active Camera2D by jittering its `offset`, then puts it back.
## Works on whatever camera the viewport uses, so the player scene needs no changes.
##
##   CameraShake.shake(self, 8.0, 0.15)

const _TWEEN_META := &"_camera_shake_tween"
const _BASE_META := &"_camera_shake_base"


## strength: max offset in pixels. duration: seconds; the shake fades out over it.
static func shake(context: Node, strength := 8.0, duration := 0.15) -> void:
	if context == null or not context.is_inside_tree():
		return
	var cam := context.get_viewport().get_camera_2d()
	if cam == null:
		return

	# A new shake replaces a running one instead of stacking offsets.
	var base: Vector2 = cam.get_meta(_BASE_META) if cam.has_meta(_BASE_META) else cam.offset
	var old: Tween = cam.get_meta(_TWEEN_META) if cam.has_meta(_TWEEN_META) else null
	if old and old.is_valid():
		old.kill()
	cam.set_meta(_BASE_META, base)

	var tween := cam.create_tween()
	cam.set_meta(_TWEEN_META, tween)
	tween.tween_method(
		func(t: float) -> void:
			var s := strength * (1.0 - t)
			cam.offset = base + Vector2(randf_range(-s, s), randf_range(-s, s)),
		0.0, 1.0, duration)
	tween.tween_callback(func() -> void:
		cam.offset = base
		cam.remove_meta(_BASE_META)
		cam.remove_meta(_TWEEN_META))
