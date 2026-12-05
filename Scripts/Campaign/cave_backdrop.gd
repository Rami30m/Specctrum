extends CanvasLayer

@export var deep_cavern := false

@onready var _material: ShaderMaterial = $Field.material


func _ready() -> void:
	_material.set_shader_parameter(&"deep_cavern", deep_cavern)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		_material.set_shader_parameter(&"camera_position", camera.get_screen_center_position())
