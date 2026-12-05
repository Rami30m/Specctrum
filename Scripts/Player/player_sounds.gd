class_name PlayerSounds extends Node

## Character voice sounds. Child of the Player.
## - attack1 / attack2: random pick on every gust.
## - gethurt: when the player loses health (not on death).
## - idle: once after standing idle for idle_delay seconds; stops when moving.
## - sneer: when an enemy dies.

const ATTACKS: Array[AudioStream] = [
	preload("res://Assets/main-sounds/main-attack1.wav"),
	preload("res://Assets/main-sounds/main-attack2.wav"),
]
const GET_HURT: AudioStream = preload("res://Assets/main-sounds/main-gethurt.wav")
const IDLE: AudioStream = preload("res://Assets/main-sounds/main-idle.wav")
const SNEER: AudioStream = preload("res://Assets/main-sounds/main-sneer.wav")

@export var volume_db := 0.0
## Seconds of standing idle before the idle sound plays (and between repeats).
@export var idle_delay := 6.0
## Random pitch spread on attacks so repeated gusts don't sound identical.
@export_range(0.0, 0.5) var attack_pitch_variance := 0.08

@onready var _player: Player = get_parent()
@onready var _sprite: AnimatedSprite2D = _player.get_node("AnimatedSprite2D")
@onready var _weathervane: WeathervaneWeapon = _player.get_node_or_null("Weathervane")

var _attack_player: AudioStreamPlayer2D
var _hurt_player: AudioStreamPlayer2D
var _idle_player: AudioStreamPlayer2D
var _sneer_player: AudioStreamPlayer2D
var _last_health := 0
var _idle_time := 0.0


func _ready() -> void:
	_attack_player = _make_player()
	_hurt_player = _make_player(GET_HURT)
	_idle_player = _make_player(IDLE)
	_sneer_player = _make_player(SNEER)

	_last_health = _player.health
	_player.health_changed.connect(_on_health_changed)
	if _weathervane != null:
		_weathervane.gust_fired.connect(_on_gust_fired)

	# Enemies have no shared group: watch every node with a health_changed signal.
	get_tree().node_added.connect(_watch_enemy)
	_watch_tree(get_tree().root)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_watch_enemy):
		get_tree().node_added.disconnect(_watch_enemy)


func _process(delta: float) -> void:
	if _sprite.animation != &"idle":
		_idle_time = 0.0
		if _idle_player.playing:
			_idle_player.stop()
		return
	if _idle_player.playing:
		return
	_idle_time += delta
	if _idle_time >= idle_delay:
		_idle_time = 0.0
		_idle_player.play()


func _make_player(stream: AudioStream = null) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p


func _on_gust_fired(_direction: Vector2) -> void:
	_attack_player.stream = ATTACKS.pick_random()
	_attack_player.pitch_scale = randf_range(1.0 - attack_pitch_variance, 1.0 + attack_pitch_variance)
	_attack_player.play()


func _on_health_changed(current: int, _maximum: int) -> void:
	if current < _last_health and current > 0:
		_hurt_player.play()
	_last_health = current


func _watch_tree(node: Node) -> void:
	_watch_enemy(node)
	for child in node.get_children():
		_watch_tree(child)


func _watch_enemy(node: Node) -> void:
	if node == _player or node.is_in_group(&"player") or not node.has_signal(&"health_changed"):
		return
	var callback := _on_enemy_health_changed
	if not node.is_connected(&"health_changed", callback):
		node.connect(&"health_changed", callback)


func _on_enemy_health_changed(current: int, _maximum: int) -> void:
	if current == 0:
		_sneer_player.play()
