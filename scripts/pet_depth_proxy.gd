extends Node2D


const GROUP := "ysort_pets"

var pet: Node2D = null


static func host(proxy_script: GDScript, p: Node2D, owner_node: Node2D, visual: Node2D) -> Node2D:
	var main: Node = owner_node.get_parent() if owner_node != null else null
	if main == null or not main.has_method("_creature_foot_y"):
		return null
	var h: Node2D = proxy_script.new()
	h.pet = p
	h.name = "PetDepth_" + str(p.name)
	h.add_to_group(GROUP)
	h.process_priority = 100
	visual.name = "AnimatedSprite2D"
	h.add_child(visual)
	h.visible = false
	main.add_child.call_deferred(h)
	return h


func _ready() -> void:
	sync()


func _process(_delta: float) -> void:
	sync()


func sync() -> void:
	if not is_instance_valid(pet):
		queue_free()
		return
	if not pet.is_inside_tree():
		visible = false
		return
	global_position = pet.global_position
	global_scale = pet.global_scale
	modulate = pet.modulate
	visible = pet.is_visible_in_tree()
