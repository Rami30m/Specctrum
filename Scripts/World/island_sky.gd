extends CanvasLayer

@onready var sky: ShaderMaterial = $Sky.material


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		sky.set_shader_parameter(&"camera_position", camera.get_screen_center_position())
