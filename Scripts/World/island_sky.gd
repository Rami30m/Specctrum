extends CanvasLayer

const ISLAND_SCALE := 0.7

## World position whose view is centered on the three registered panoramas.
@export var framing_center := Vector2(1250, -960)

@onready var distant_cliffs: Sprite2D = $Background0
@onready var floating_ruins: Sprite2D = $Background1
@onready var near_islands: Sprite2D = $Background2


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	var view_center := camera.get_screen_center_position() if camera else framing_center
	var offset := view_center - framing_center
	var frame := get_viewport().get_visible_rect().size
	_place_panorama(distant_cliffs, frame, offset * Vector2(0.035, 0.025), 1.11)
	_place_panorama(floating_ruins, frame, offset * Vector2(0.15, 0.065), 1.23, ISLAND_SCALE)
	_place_panorama(near_islands, frame, offset * Vector2(0.28, 0.11), 1.38, ISLAND_SCALE)


func _place_panorama(layer: Sprite2D, frame: Vector2, offset: Vector2, overscan: float, art_scale := 1.0) -> void:
	var art_size := layer.texture.get_size()
	var cover := maxf(frame.x / art_size.x, frame.y / art_size.y) * overscan
	layer.scale = Vector2.ONE * cover * art_scale
	var margin := (art_size * cover - frame) * 0.5
	layer.position = frame * 0.5 - offset.clamp(-margin, margin)
