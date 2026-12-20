extends Node

const LichFlame := preload("res://scripts/enemy_projectile.gd")


func _effect_calls() -> void:
	NetworkManager.broadcast_projectile("res://scenes/fire_projectile.tscn", Vector2(10, 10), Vector2.RIGHT, 0.0, Vector2.ZERO, Vector2.ZERO, 7, {})
	NetworkManager.broadcast_enemy_projectile(Vector2(20, 20), Vector2.UP, false, Color.WHITE, 0)
	NetworkManager.broadcast_wave_fx(Vector2(30, 30), "/root/yok", "attack", 7, 0)


func _children_added_on(scene: Node) -> int:
	get_tree().root.add_child(scene)
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = scene
	var before: int = scene.get_child_count()
	_effect_calls()
	var added: int = scene.get_child_count() - before
	get_tree().current_scene = prev
	scene.free()
	return added


func test_menu_scene_gets_no_match_effects() -> void:
	var added: int = _children_added_on(Control.new())
	assert(added == 0, "lobi/seçim ekranına oyun efekti doğmamalı: %d" % added)


func test_game_world_still_gets_match_effects() -> void:
	var added: int = _children_added_on(Node2D.new())
	assert(added >= 3, "oyun sahnesinde efektler eskisi gibi doğmalı: %d" % added)
