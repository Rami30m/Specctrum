extends CanvasLayer

const POINTER_OFFSET := Vector2(15, 12)

@onready var _cursor = $CursorIcon
var _mouse_inside := false


func _ready() -> void:
	var window := get_window()
	_mouse_inside = get_viewport().get_visible_rect().has_point(get_viewport().get_mouse_position())
	window.mouse_entered.connect(_on_mouse_entered)
	window.mouse_exited.connect(_on_mouse_exited)
	window.focus_exited.connect(_hide_cursor)
	GameState.weapon_abilities_changed.connect(_refresh_legend)
	_refresh_legend()
	_update_cursor()


func _refresh_legend() -> void:
	var abilities := GameState.weapon_abilities
	$Legend/Content/Actions/Wind.visible = (abilities & WeathervaneWeapon.Ability.GUST) != 0
	$Legend/Content/Actions/WindIcon.visible = $Legend/Content/Actions/Wind.visible
	$Legend/Content/Actions/Pebble.visible = (abilities & WeathervaneWeapon.Ability.PEBBLE) != 0
	$Legend/Content/Actions/PebbleIcon.visible = $Legend/Content/Actions/Pebble.visible
	$Legend/Content/Actions/Object.visible = (abilities & WeathervaneWeapon.Ability.LEVITATION) != 0
	$Legend/Content/Actions/ObjectIcon.visible = $Legend/Content/Actions/Object.visible
	$Legend.visible = abilities != 0
	$Legend.reset_size.call_deferred()


func set_action(action: StringName) -> void:
	_cursor.action = action
	if action == &"":
		_hide_cursor()


func _on_mouse_entered() -> void:
	_mouse_inside = true


func _on_mouse_exited() -> void:
	_mouse_inside = false
	_hide_cursor()


func _hide_cursor() -> void:
	_cursor.hide()


func _process(_delta: float) -> void:
	_update_cursor()


func _update_cursor() -> void:
	var viewport := get_viewport()
	var bounds := viewport.get_visible_rect()
	var mouse := viewport.get_mouse_position()
	_cursor.visible = _cursor.action != &"" and _mouse_inside and get_window().has_focus() and bounds.has_point(mouse)
	if not _cursor.visible:
		return
	var badge_position := mouse + POINTER_OFFSET
	if badge_position.x + _cursor.size.x > bounds.end.x:
		badge_position.x = mouse.x - POINTER_OFFSET.x - _cursor.size.x
	if badge_position.y + _cursor.size.y > bounds.end.y:
		badge_position.y = mouse.y - POINTER_OFFSET.y - _cursor.size.y
	_cursor.position = badge_position.clamp(bounds.position, (bounds.end - _cursor.size).max(bounds.position))
