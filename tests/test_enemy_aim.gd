extends Node


const EnemyAim := preload("res://scripts/enemy_aim.gd")
const DepthScript := preload("res://scripts/creature_depth.gd")
const BeamScene: PackedScene = preload("res://scenes/fx_rainbow_beam.tscn")
const MINOTAUR := "res://scenes/creatures/enemy_minotaur1.tscn"
const CREATURES_DIR := "res://scenes/creatures/"


func _spawn(path: String, pos: Vector2) -> Node2D:
	var e: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	add_child(e)
	e.global_position = pos
	return e


func test_every_creature_is_aimed_at_the_body() -> void:
	for f in DirAccess.get_files_at(CREATURES_DIR):
		if not f.ends_with(".tscn"):
			continue
		var e: Node2D = _spawn(CREATURES_DIR + f, Vector2(500.0, 500.0))
		if e.has_method("get_aim_lift") and e.get("frame_sprite") != null:
			var b: Rect2 = e.call("_visual_bounds")
			var y: float = -EnemyAim.lift(e)
			assert(absf(-y - EnemyAim.lift_of_bounds(b)) < 0.1, "%s: tablo eski, tools/gen_enemy_aim_table.gd koş" % f)
			var frac: float = (b.end.y - y) / maxf(1.0, b.size.y)
			assert(frac > 0.4 and frac < 0.75, "%s: nişan gövdede değil (ayaktan %%%d)" % [f, int(frac * 100.0)])
		e.free()


func test_minotaur_chest_and_scaling() -> void:
	var e: Node2D = _spawn(MINOTAUR, Vector2(500.0, 500.0))
	var small: float = EnemyAim.lift(e)
	assert(small > 18.0 and small < 35.0, "minotaur göğsü: %f" % small)
	e.call("_scale_body", 1.5)
	assert(absf(EnemyAim.lift(e) - small * 1.5) < 0.5, "büyüyünce göğüs de yükselir: %f" % EnemyAim.lift(e))
	e.free()


func test_plain_nodes_have_no_lift() -> void:
	var n := Node2D.new()
	add_child(n)
	n.global_position = Vector2(10.0, 20.0)
	assert(EnemyAim.point(n) == Vector2(10.0, 20.0), "yaratık olmayan hedef kendi noktası")
	n.free()


func test_projectile_query_reaches_the_chest() -> void:
	var w: Object = ClassDB.instantiate("EnemyWorld")
	var e := Node2D.new()
	add_child(e)
	e.position = Vector2(500.0, 500.0)
	var slot: int = int(w.call("add_enemy", e, null, e.position, {"radius": 15.0, "speed": 0.0, "aim_lift": 60.0}))
	assert(slot >= 0, "kayıt")
	var chest: Array = w.call("query_segment", Vector2(540.0, 440.0), Vector2(490.0, 440.0), 4.0)
	assert(chest.size() == 1, "göğse giden mermi değer")
	assert((w.call("query_segment", Vector2(540.0, 500.0), Vector2(490.0, 500.0), 4.0) as Array).size() == 1, "ayak hâlâ değer")
	assert((w.call("query_segment", Vector2(540.0, 410.0), Vector2(490.0, 410.0), 4.0) as Array).is_empty(), "başın üstünden geçen değmez")
	assert((w.call("query_segment", Vector2(540.0, 530.0), Vector2(490.0, 530.0), 4.0) as Array).is_empty(), "ayağın altından geçen değmez")
	w.call("set_aim_lift", slot, 0.0)
	assert((w.call("query_segment", Vector2(540.0, 440.0), Vector2(490.0, 440.0), 4.0) as Array).is_empty(), "yükseklik 0 = eski daire")
	e.free()
	if w is Node:
		(w as Node).free()


func test_lightning_staff_is_above_every_creature_layer() -> void:
	var top: int = DepthScript.DOME_FRONT_Z + DepthScript.FRONT_Z
	for path: String in ["res://scenes/fx_lightning_beam.tscn", "res://scenes/fx_lightning_chain.tscn"]:
		var fx: Node2D = (load(path) as PackedScene).instantiate() as Node2D
		add_child(fx)
		assert(not fx.z_as_relative and fx.z_index > top, "%s yaratıkların üstünde" % path)
		fx.free()


func test_rainbow_beam_is_above_every_creature_layer() -> void:
	var fx: Node2D = BeamScene.instantiate() as Node2D
	add_child(fx)
	var top: int = DepthScript.DOME_FRONT_Z + DepthScript.FRONT_Z
	assert(not fx.z_as_relative and fx.z_index > top, "ışın yaratıkların üstünde")
	assert((fx.get("_scatter") as Node2D).z_index > top, "saçılma yaratıkların üstünde")
	fx.call("play_tick", [Vector2(5.0, 5.0)], false)
	assert((fx.get("_impacts")[0][0] as Node2D).z_index > top, "isabet patlaması yaratıkların üstünde")
	fx.free()
