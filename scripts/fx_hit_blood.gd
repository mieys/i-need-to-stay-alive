extends "res://scripts/fx_animation.gd"


const CreatureBlood := preload("res://scripts/creature_blood.gd")
const TintShader: Shader = preload("res://shaders/blood_tint.gdshader")
const DEATH_META := &"death_blood_color"
const DEATH_GROUP := &"creature_death_blood"
const DEATH_MAX_ALIVE := 12
const DEATH_ENABLED := false
const DEATH_SCENES: Array[String] = [
	"res://scenes/fx_hit_blood_1.tscn",
	"res://scenes/fx_hit_blood_2.tscn",
	"res://scenes/fx_hit_blood_3.tscn",
]
static var _shared_material: ShaderMaterial = null
static var _death_packed: Array[PackedScene] = []


static func spawn_death(enemy: Node2D, at: Vector2) -> void:
	if not DEATH_ENABLED or enemy == null or not enemy.is_inside_tree():
		return
	var tree: SceneTree = enemy.get_tree()
	var parent: Node = tree.current_scene
	if parent == null or tree.get_node_count_in_group(DEATH_GROUP) >= DEATH_MAX_ALIVE:
		return
	if _death_packed.is_empty():
		for p in DEATH_SCENES:
			_death_packed.append(load(p) as PackedScene)
	var fx: Node2D = _death_packed[randi() % _death_packed.size()].instantiate() as Node2D
	fx.set_meta(DEATH_META, CreatureBlood.color_for(enemy))
	fx.add_to_group(DEATH_GROUP)
	parent.add_child(fx)
	fx.global_position = at
	fx.rotation = randf() * TAU


func _ready() -> void:
	if not has_meta(DEATH_META):
		visible = false
		super._ready()
		return
	if _shared_material == null:
		_shared_material = ShaderMaterial.new()
		_shared_material.shader = TintShader
	material = _shared_material
	var c: Color = get_meta(DEATH_META)
	self_modulate = Color(c.r, c.g, c.b, self_modulate.a)
	super._ready()
