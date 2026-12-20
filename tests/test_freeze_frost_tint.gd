extends Node

## Donma gorseli (2026-12-10): yaratigin ustune buz kristali bindirilmez; yaratigin kendi sprite'i
## hit_flash.gdshader'in frost_* parametreleriyle buz mavisine boyanir. Buz ayaktan basa yayilir,
## donma bitince sprite eski haline (frost_amount 0, kendi olusturdugu materyal kalkar) doner.

const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const HitFlashShader: Shader = preload("res://shaders/hit_flash.gdshader")

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for node: Node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()


func _sprite(enemy: Node) -> CanvasItem:
	var s: CanvasItem = enemy.get_node_or_null("AnimatedSprite2D") as CanvasItem
	if s == null:
		s = enemy.get_node_or_null("Sprite2D") as CanvasItem
	return s


func test_freeze_tints_creature_instead_of_crystal_overlay() -> void:
	NetworkManager.is_multiplayer_active = false
	var enemy: Node2D = EnemyScene.instantiate()
	add_child(enemy)
	_spawned.append(enemy)
	await get_tree().process_frame
	var spr: CanvasItem = _sprite(enemy)
	assert(spr != null, "yaratigin sprite'i olmali")

	enemy.call("apply_freeze_full", 3.0)
	var fx: Node = enemy.get("_freeze_status_fx")
	assert(fx != null and is_instance_valid(fx), "donma FX dugumu olusmali")
	assert(not (fx is AnimatedSprite2D) and not (fx is Sprite2D), "ustune buz kristali cizilmemeli")

	var m: ShaderMaterial = spr.material as ShaderMaterial
	assert(m != null and m.shader == HitFlashShader, "sprite buz shader'i almali")

	# Giris basi: buz cizgisi ayakta, henuz kaplama yok.
	fx.set("_elapsed", 0.0)
	fx.call("_apply_frost")
	var line0: float = float(m.get_shader_parameter("frost_line"))
	assert(float(m.get_shader_parameter("frost_amount")) > 0.0, "frost_amount acik olmali")

	# Tam donmus: buz cizgisi yukari cikmis (yerel y kuculur).
	fx.set("_elapsed", 1.0)
	fx.call("_apply_frost")
	var line1: float = float(m.get_shader_parameter("frost_line"))
	assert(line1 < line0, "buz ayaktan basa yayilmali (%s -> %s)" % [line0, line1])
	assert(float(fx.call("get_night_glow_energy")) > 0.0, "donmusken hafif gece isigi olmali")

	# Donma bitince sprite eski haline doner.
	enemy.call("_process_freeze", 10.0)
	await get_tree().process_frame
	assert(not is_instance_valid(fx), "donma FX'i kalkmali")
	var after: ShaderMaterial = spr.material as ShaderMaterial
	assert(after == null or float(after.get_shader_parameter("frost_amount")) == 0.0, "donma bitince mavi renk kalkmali")
	_cleanup()
