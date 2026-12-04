extends Node2D


func _on_death_zone_body_entered(body: Node2D) -> void:
	if body == $Player:
		$Player.die()
		get_tree().reload_current_scene.call_deferred()
