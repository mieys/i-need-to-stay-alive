extends Node

## Cila planı madde 2: betiklerdeki `const X := preload("...tscn")` sabiti dairesel yükleme yüzünden BOŞ (0 düğümlü) sahne
## olarak gelebiliyordu (yemek / mıknatıs yazısı çıkmıyor, toplama yarıda kalıyordu). Oyun sahnesi yüklendikten sonra
## yüklü hiçbir betikte boş PackedScene sabiti kalmamalı.


class SahteOyuncu:
	extends Node2D
	signal health_changed(current: float, maximum: float)
	var health: float = 50.0
	var max_health: float = 100.0

	func take_damage(_amount: float) -> void:
		pass


func _new_player() -> SahteOyuncu:
	var player := SahteOyuncu.new()
	add_child(player)
	player.add_to_group("player")
	return player


func _floating_texts() -> Array[String]:
	var out: Array[String] = []
	for child: Node in get_children():
		var label: Label = child.get_node_or_null("Label") as Label
		if label != null and not child.is_queued_for_deletion():
			out.append(label.text)
	return out


func _clear() -> void:
	for child: Node in get_children():
		child.free()


func test_food_pickup_heals_shows_text_and_removes_drop() -> void:
	var player: SahteOyuncu = _new_player()
	var food: Area2D = (load("res://scenes/food_drop.tscn") as PackedScene).instantiate()
	add_child(food)
	food.tier = 2
	food.call("_on_body_entered", player)
	assert(is_equal_approx(player.health, 66.0), "can dolar: %f" % player.health)
	assert(_floating_texts() == ["16"], "yeşil sayı çıkar: %s" % str(_floating_texts()))
	assert(food.is_queued_for_deletion(), "yemek silinir")
	_clear()


func test_magnet_pickup_shows_text_and_removes_drop() -> void:
	var player: SahteOyuncu = _new_player()
	var magnet: Area2D = (load("res://scenes/magnet_drop.tscn") as PackedScene).instantiate()
	add_child(magnet)
	magnet.call("_on_body_entered", player)
	assert(_floating_texts() == ["MIKNATIS!"], "mıknatıs yazısı çıkar: %s" % str(_floating_texts()))
	assert(magnet.is_queued_for_deletion(), "mıknatıs silinir")
	_clear()


func _script_paths(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_script_paths(dir.path_join(d)))
	return out


func test_no_loaded_script_holds_an_empty_scene_constant() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	assert(main_scene != null and main_scene.get_state().get_node_count() > 0, "oyun sahnesi yüklenir")
	var bad: Array[String] = []
	var scanned: int = 0
	for path: String in _script_paths("res://scripts"):
		if not ResourceLoader.has_cached(path):
			continue
		var script: GDScript = load(path) as GDScript
		if script == null:
			continue
		scanned += 1
		var constants: Dictionary = script.get_script_constant_map()
		for key: Variant in constants:
			var value: Variant = constants[key]
			if value is PackedScene and (value as PackedScene).get_state().get_node_count() == 0:
				bad.append("%s %s" % [path.get_file(), str(key)])
	print("test_bos_sahne: taranan betik %d, boş sahne sabiti %s" % [scanned, str(bad)])
	assert(scanned > 100, "oyun betikleri yüklü olmalı: %d" % scanned)
	assert(bad.is_empty(), "boş sahne sabiti: %s" % str(bad))
