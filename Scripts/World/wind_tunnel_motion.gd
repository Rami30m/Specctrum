class_name WindTunnelMotion extends MovementSource


func _init() -> void:
	channel = MoveChannel.EXTERNAL
	# Suspend gravity while carried and clear stored falling speed before release.
	priority = 1
	blocks = MoveChannel.VERTICAL
	nullifyes = MoveChannel.VERTICAL
