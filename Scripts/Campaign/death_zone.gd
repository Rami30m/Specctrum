extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("die"):
		body.call("die")
	elif body is RigidBody2D:
		body.queue_free()
