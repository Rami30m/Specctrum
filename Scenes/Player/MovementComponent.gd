class_name MovementComponent extends Node
var sources_array: Array[MovementSource] = []
var sources_dirty: bool = false
var movement_sources: Dictionary = {}
var body : CharacterBody2D
@export var source_templates: Array[MovementSource] = []


func _ready() -> void:
	body = get_parent() as CharacterBody2D
	if body == null:
		push_error("MovementComponent: родитель должен быть CharacterBody2D")
		set_physics_process(false)
		return
	#body.set_meta(META_KEY, self)

	for s in sources_array:          # добавленные до _ready
		s.setup(body)
	if not source_templates.is_empty():
		for t in source_templates:
			if t != null:
				add_from_template(t)
	else:
		_create_default_sources()
		
		
func add_from_template(template: MovementSource) -> void:
	add_source(template.duplicate() as MovementSource)

func _create_default_sources() -> void:
	var run := MovementInput.new()
	run.id = "run"
	run.speed = 300.0
	add_source(run)

	var gj := MovementGravityJump.new()
	gj.id = "gravity_jump"
	add_source(gj)

# add with add source, then it sorts so their pririty work right. 
#removing also triggers it

func add_source(s: MovementSource) -> void:
	movement_sources[s.id] = s
	s.on_priority_changed = func(): sources_dirty = true
	s.body = body
	sources_array.append(s)
	sources_dirty = true
	
func remove_source(id: String) -> void:
	if not movement_sources.has(id):
		return
	var s: MovementSource = movement_sources[id]
	movement_sources.erase(id)
	sources_array.erase(s)
	sources_dirty = true
	
#sort bullshit. Also makes source clean so there no further sorts	
	
func sort_sources() -> void:
	sources_array.sort_custom(_sort_by_priority)
	sources_dirty = false
	
func _sort_by_priority(a: MovementSource, b: MovementSource) -> bool:
	return a.priority > b.priority

#the final method that should be called and returns its velocity.
#based on architecture could be called from parent 
#every tick at the end of the physics process or can 
func _physics_process(delta: float) -> void:
	body.velocity = _calculateVelocity(delta)
func _calculateVelocity(delta)  -> Vector2:
	if sources_dirty:
		sort_sources()
	var final_velocity = Vector2.ZERO
	var blocked_mask = 0
	var nullify_mask = 0
	for s in sources_array:
		if nullify_mask & s.channel != 0:
			s.nulify()          # source gets self nulified
		if blocked_mask & s.channel != 0:
			continue    #if there no blocks so loop gooes on
		final_velocity += s.get_velocity(delta)
		blocked_mask |= s.blocks
		nullify_mask |= s.nullifyes
		#print(blocked_mask)
	
	body.velocity = final_velocity
	print(body.velocity)
	return final_velocity
