extends AudioStreamPlayer

## Autoload: background music. Loops for the whole game and survives scene changes.

const MUSIC_PATH := "res://Assets/BackgroundSound/GameJamDungeon.mp3"

@export var music_volume_db := -8.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keep playing while paused
	stream = load(MUSIC_PATH)
	volume_db = music_volume_db
	play()
