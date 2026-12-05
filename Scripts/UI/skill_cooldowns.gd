extends CanvasLayer
## Player skill bar under the HP bar: wind gust (RMB) and pebble (LMB) with cooldowns.
## Created by WeathervaneWeapon, which calls set_cooldowns() every frame.

@onready var _wind = %WindSlot
@onready var _pebble = %PebbleSlot


func set_cooldowns(gust_left: float, gust_total: float, pebble_left: float, pebble_total: float) -> void:
	_wind.set_cooldown(gust_left, gust_total)
	_pebble.set_cooldown(pebble_left, pebble_total)
