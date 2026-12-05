class_name HitFeedback
extends RefCounted
## Impact sprite on the target + camera shake, in one call.
## Used by Pebble and PhysicsBox when they damage an enemy. The gust does not use it.

const DEFAULT_IMPACT := preload("res://Scenes/Weapon/impact_effect.tscn")


static func play(context: Node, target: Object, impact_scene: PackedScene = DEFAULT_IMPACT,
		shake_strength := 8.0, shake_duration := 0.15) -> void:
	# Empty falls back to the default: scenes re-saved by the editor can store null.
	if impact_scene == null:
		impact_scene = DEFAULT_IMPACT
	if target is Node2D:
		var t := target as Node2D
		var fx := impact_scene.instantiate() as Node2D
		# Parent to the world, not the enemy, so it still finishes if the hit kills it.
		var parent := t.get_parent() if t.get_parent() else context.get_tree().current_scene
		parent.add_child(fx)
		fx.global_position = t.global_position
		# Big enemies can export `impact_scale` (duck-typed) to enlarge the sprite.
		var s = t.get("impact_scale")
		if s is float or s is int:
			fx.scale *= float(s)
	if shake_strength > 0.0:
		CameraShake.shake(context, shake_strength, shake_duration)
