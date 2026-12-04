@tool
class_name SpawnEntry
extends Resource
## One enemy type for an EnemySpawner: which scene to spawn and how many.

@export var scene: PackedScene:
	set(value):
		scene = value
		emit_changed()

@export_range(0, 50) var count := 1:
	set(value):
		count = maxi(0, value)
		emit_changed()


func get_display_name() -> String:
	if scene == null:
		return "(empty)"
	return scene.resource_path.get_file().get_basename()
