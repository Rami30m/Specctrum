class_name MovementSource extends Resource

var id: String
var velocity: Vector2
var blocks: int = 0   # битовая маска какие источники блокирует
var nullifyes: int = 0   # битовая маска какие источники обнуляет
var channel: int = 0 #сам канал источник
var on_priority_changed: Callable  # выставляется снаружи при добавлении
var body : CharacterBody2D #Body that gets velocity


var priority: int:
	get: return priority
	set(v):
		priority = v
		if on_priority_changed.is_valid():
			on_priority_changed.call()	
#приоретет над другими скоростями того же типа и класса 	
func get_velocity(delta) -> Vector2:
	return velocity
	

	
func nulify() -> void:
	velocity = Vector2.ZERO
