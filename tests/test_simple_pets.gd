extends Node

## Yeni evcil havuzu (2026-12-08): Masaüstü "pets" kaynaklarından 6 basit evcil; 4 yön x idle/walk, tek stat pasifi, uzak kukla.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const DamageStatsScript: GDScript = preload("res://scripts/damage_stats.gd")

var _nodes: Array = []
var _saved_pet: String = ""


func _begin() -> void:
	_saved_pet = GameManager.selected_pet


func _end() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	GameManager.selected_pet = _saved_pet


func _player(pet: String) -> Node:
	GameManager.selected_pet = pet
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_nodes.append(p)
	return p


func test_every_simple_pet_has_eight_clips_one_stat_and_egg_price() -> void:
	assert(PetCatalog.SIMPLE_KEYS.size() == 11, "11 yeni evcil")
	for k: String in PetCatalog.SIMPLE_KEYS:
		assert(PetCatalog.is_valid(k) and PetCatalog.is_simple(k), k)
		var sf: SpriteFrames = PetCatalog.frames(k)
		assert(sf != null, "%s kareleri yüklenmeli" % k)
		for kind in ["idle_", "walk_"]:
			for d in ["down", "left", "right", "up"]:
				var a := StringName(kind + d)
				assert(sf.has_animation(a) and sf.get_frame_count(a) > 0, "%s: %s eksik" % [k, a])
		assert(PetCatalog.stats(k).size() == 1 and PetCatalog.stat_lines(k).size() == 1, "%s tek stat" % k)
		assert(MetaProgressScript.cost("pet", k) > 0 and not MetaProgressScript.is_starter("pet", k), "%s yumurtadan çıkar" % k)
		assert(PetCatalog.NAMES.has(k) and PetCatalog.description(k) != "", k)
	for k: String in ["kopek", "kelebek", "peri", "slime", "hayalet"]:
		assert(not PetCatalog.is_simple(k), "eski evciller kendi betikleriyle kalır: %s" % k)


func test_shelved_pets_are_not_offered() -> void:
	for k: String in PetCatalog.SHELVED:
		assert(PetCatalog.is_valid(k) and not PetCatalog.is_playable(k), "%s rafta" % k)
		assert(not PetCatalog.playable_keys().has(k), "%s seçim listesinde yok" % k)
		assert(not MetaProgressScript.egg_pool().has(k), "%s yumurtadan çıkmaz" % k)
		for it: Dictionary in MetaProgressScript.locked_items():
			assert(str(it["key"]) != k, "%s mağazada yok" % k)


func test_stat_properties_exist_on_player() -> void:
	var p: Node = PlayerScene.instantiate()
	for k: String in PetCatalog.SIMPLE_KEYS:
		for prop: String in PetCatalog.stats(k):
			assert(prop in p, "%s: oyuncuda %s yok" % [k, prop])
			assert(PetCatalog.STAT_LABELS.has(prop), "%s etiketi yok" % prop)
	p.free()


func test_simple_pet_attaches_and_applies_stat_once() -> void:
	_begin()
	var base: Node = _player("")
	await get_tree().process_frame
	var p: Node = _player("araknea")
	await get_tree().process_frame
	assert(p.has_node(SimplePetScript.NODE_NAME), "evcil düğümü kurulmalı")
	assert(is_equal_approx(p.crit_chance_bonus, base.crit_chance_bonus + 0.06), "araknea +%%6 kritik: %f / %f" % [p.crit_chance_bonus, base.crit_chance_bonus])
	p._setup_pet()
	await get_tree().process_frame
	assert(is_equal_approx(p.crit_chance_bonus, base.crit_chance_bonus + 0.06), "ikinci kurulum stat eklememeli")
	var d: Node = _player("damla")
	await get_tree().process_frame
	assert(is_equal_approx(d.item_health_regen, base.item_health_regen + 4.0), "damla +4 can yenilenmesi")
	_end()


func test_simple_pet_follows_and_faces_move_direction() -> void:
	_begin()
	var owner_node := Node2D.new()
	add_child(owner_node)
	_nodes.append(owner_node)
	owner_node.global_position = Vector2(1000, 1000)
	var pet: Node2D = SimplePetScript.new()
	owner_node.add_child(pet)
	pet.setup(owner_node, "araknea", true)
	for i in 90:
		owner_node.global_position.x += 3.0
		pet._process(1.0 / 60.0)
	assert(pet.current_clip() == &"walk_right", "sağa yürürken walk_right: %s" % pet.current_clip())
	assert(pet.global_position.distance_to(owner_node.global_position) < 80.0, "sahibine yetişir")
	for i in 180:
		pet._process(1.0 / 60.0)
	assert(String(pet.current_clip()).begins_with("idle_"), "durunca idle: %s" % pet.current_clip())
	owner_node.global_position = Vector2(5000, 5000)
	pet._process(1.0 / 60.0)
	assert(pet.global_position.distance_to(owner_node.global_position) < 80.0, "çok uzaksa sahibin yanına atlar")
	_end()


func test_flying_pet_floats_above_its_foot() -> void:
	_begin()
	var owner_node := Node2D.new()
	add_child(owner_node)
	_nodes.append(owner_node)
	var ground: Node2D = SimplePetScript.new()
	owner_node.add_child(ground)
	ground.setup(owner_node, "damla", true)
	var air: Node2D = SimplePetScript.new()
	owner_node.add_child(air)
	air.setup(owner_node, "balon", true)
	air._process(0.016)
	ground._process(0.016)
	assert(air._sprite.offset.y < air._foot_y - 5.0, "uçan evcil yerden yüksekte")
	assert(is_equal_approx(ground._sprite.offset.y, ground._foot_y), "yer evcili ayağı üstünde")
	for k: String in PetCatalog.SIMPLE_KEYS:
		assert(SimplePetScript.SHADOWS.has(k) == (k != "kaplumbaga"), "%s: yer gölgesi yalnız kaplumbağada yok" % k)
	assert(air.shadow != null and air.shadow.visible, "balonun gölgesi kurulur")
	_end()


func test_remote_simple_pet_puppet_follows_heartbeat_kind() -> void:
	_begin()
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	assert(not rp.has_node(SimplePetScript.NODE_NAME), "başlangıçta kukla yok")
	rp.simple_pet_event("balon")
	var a: Node = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(a != null and a.is_puppet and a.kind == "balon", "ilk nabızda kukla kurulur")
	rp.simple_pet_event("balon")
	assert(rp.get_node(SimplePetScript.NODE_NAME) == a, "aynı tür: ikinci kukla yok")
	rp.simple_pet_event("damla")
	var b: Node = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(b != null and b != a and b.kind == "damla", "tür değişince kukla yenilenir")
	rp.simple_pet_event("kopek")
	assert(rp.get_node(SimplePetScript.NODE_NAME) == b, "basit olmayan tür yok sayılır")
	_end()


func test_tooltip_shows_constant_stat_without_empty_note() -> void:
	var lines: PackedStringArray = DamageStatsScript.pet_live_lines("damla", {})
	assert(lines.size() == 1 and lines[0].contains("+4"), "damla canlı satırı: %s" % str(lines))
	var tip: String = DamageStatsScript.pet_tooltip_bbcode("araknea", {})
	assert(tip.contains("6") and not tip.contains("henüz"), "stat evcili 'henüz bir şey yapmadı' demez: %s" % tip)
