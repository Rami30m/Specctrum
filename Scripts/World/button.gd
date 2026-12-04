extends Area2D
class_name PuzzleButton
## Puzzle button that drives doors.
##
## Modes:
##   TOUCH - pressed while any body overlaps the button area
##           (emits pressed / released, is_pressed tracks the state).
##   SHOT  - emits `shot` each time a pebble hits the HitBox child.
##           How long that keeps a door open is set on the door.

signal pressed
signal released
signal shot

enum Mode { TOUCH, SHOT }

@export var mode: Mode = Mode.TOUCH

var is_pressed := false
var _bodies_on_me := 0

@onready var _hitbox: StaticBody2D = $HitBox

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Pebbles skip Area2Ds, so SHOT mode needs the HitBox body. Drop it otherwise.
	if mode != Mode.SHOT:
		_hitbox.queue_free()
		_hitbox = null

func _on_body_entered(body):
	if mode != Mode.TOUCH:
		return
	_bodies_on_me += 1
	if not is_pressed:
		is_pressed = true
		pressed.emit()

func _on_body_exited(body):
	if mode != Mode.TOUCH:
		return
	_bodies_on_me -= 1
	if _bodies_on_me <= 0 and is_pressed:
		is_pressed = false
		released.emit()

## Called by HitBox when a pebble hits it.
func on_pebble_hit(_pebble):
	if mode == Mode.SHOT:
		shot.emit()
