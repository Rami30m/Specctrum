@tool
extends Area2D
## Grants the selected ability when the player touches the pickup.

const ICONS := {
	WeathervaneWeapon.Ability.PEBBLE: &"pebble",
	WeathervaneWeapon.Ability.GUST: &"wind",
	WeathervaneWeapon.Ability.LEVITATION: &"object",
}

@export var ability: WeathervaneWeapon.Ability = WeathervaneWeapon.Ability.GUST:
	set(value):
		ability = value
		if is_node_ready():
			_refresh()


func _ready() -> void:
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		GameState.weapon_abilities_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	$Icon.action = ICONS[ability]
	if not Engine.is_editor_hint():
		visible = (GameState.weapon_abilities & ability) == 0


func _on_body_entered(body: Node2D) -> void:
	if visible and body is Player:
		var weapon := body.get_node_or_null(^"Weathervane") as WeathervaneWeapon
		if weapon:
			weapon.set_ability_enabled(ability, true)
