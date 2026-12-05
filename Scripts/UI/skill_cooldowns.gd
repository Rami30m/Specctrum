extends CanvasLayer
## Player skill bar under the HP bar: wind gust (RMB) and pebble (LMB) with cooldowns.
## Created by WeathervaneWeapon, which calls set_cooldowns() every frame.

@onready var _wind = %WindSlot
@onready var _pebble = %PebbleSlot


func _ready() -> void:
	GameState.weapon_abilities_changed.connect(_refresh_slots)
	_refresh_slots()


func _refresh_slots() -> void:
	var abilities := GameState.weapon_abilities
	_wind.get_parent().visible = (abilities & WeathervaneWeapon.Ability.GUST) != 0
	_pebble.get_parent().visible = (abilities & WeathervaneWeapon.Ability.PEBBLE) != 0


func set_cooldowns(gust_left: float, gust_total: float, pebble_left: float, pebble_total: float) -> void:
	_wind.set_cooldown(gust_left, gust_total)
	_pebble.set_cooldown(pebble_left, pebble_total)
