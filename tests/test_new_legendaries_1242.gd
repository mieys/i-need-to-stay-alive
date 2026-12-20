extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const NEW_KEYS := ["kor_kuresi", "soguran_hale", "dev_kani_muskasi", "silahsor_kabzasi", "esintinin_lutfu", "yuva_feneri"]

var _made: Array = []


func _cleanup() -> void:
	for n in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.owned_items = []


func _player() -> Node:
	GameManager.owned_items = []
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_made.append(p)
	p.max_item_slots = 6
	(p as Node2D).global_position = Vector2(6000.0, 6000.0)
	return p


func test_defs_and_icons() -> void:
	for k in NEW_KEYS:
		assert(Items.DEFS.has(k) and Items.KEYS.has(k), k)
		assert(Items.kademe(k) == Items.KADEME_EFSANEVI, k)
		assert(ResourceLoader.exists(Items.icon_path(k)), "%s ikon" % k)
		assert(not str(Items.get_def(k).get("passive", "")).contains("{"), "%s pasif şablonu dolu" % k)
	assert(Items.is_support_only("esintinin_lutfu"), "Esintinin Lütfu destek karakterlerine")


func test_dev_kani_power_follows_max_health() -> void:
	var p: Node = _player()
	var ap0: float = p.damage_bonus
	assert(p.acquire_item("dev_kani_muskasi", {}, 0))
	p._process_new_item_passives(0.016)
	var want: float = 10.0 + floorf(p.max_health * 0.02)
	assert(absf(p.damage_bonus - ap0 - want) < 0.01, "10 + azami canın %%2'si güç: fark %s, istenen %s" % [p.damage_bonus - ap0, want])
	p._apply_stat_dict({"max_health": 500.0}, 1.0)
	p._process_new_item_passives(0.016)
	want = 10.0 + floorf(p.max_health * 0.02)
	assert(absf(p.damage_bonus - ap0 - want) < 0.01, "can artınca güç de artar")
	p.sell_owned_item(0)
	assert(absf(p.damage_bonus - ap0) < 0.01, "satınca güç geri gider: %s" % (p.damage_bonus - ap0))
	_cleanup()


func test_silahsor_weapon_damage_mult() -> void:
	var p: Node = _player()
	var m0: float = p.item_damage_mult_bonus
	assert(p.acquire_item("silahsor_kabzasi", {}, 0))
	assert(is_equal_approx(p.item_damage_mult_bonus - m0, 0.18), "%18 silah hasarı")
	_cleanup()


func test_kor_aura_damages_nearby_only() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	var p: Node = _player()
	assert(p.acquire_item("kor_kuresi", {}, 0))
	var near: Node2D = EnemyScene.instantiate()
	add_child(near)
	_made.append(near)
	near.global_position = (p as Node2D).global_position + Vector2(30.0, 0.0)
	var far: Node2D = EnemyScene.instantiate()
	add_child(far)
	_made.append(far)
	far.global_position = (p as Node2D).global_position + Vector2(600.0, 0.0)
	near.max_health = 100000.0
	near.health = 100000.0
	far.health = far.max_health
	await get_tree().physics_frame
	await get_tree().physics_frame
	var h_near: float = near.health
	var h_far: float = far.health
	p._item_kor_pulse()
	assert(near.health < h_near, "yakındaki yaratık yanar: %s -> %s" % [h_near, near.health])
	assert(is_equal_approx(far.health, h_far), "uzaktaki yanmaz")
	var aura: Node = p.get_meta("_item_aura_kor", null)
	assert(aura != null and is_instance_valid(aura), "aura FX oyuncuya bağlı")
	p._item_kor_pulse()
	var count: int = 0
	for c in p.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("fx_item_aura.gd") and not c.is_queued_for_deletion():
			count += 1
	assert(count == 1, "ikinci tik yeni aura açmaz, eskisini tazeler: %d" % count)
	await get_tree().process_frame
	var ember: Node2D = aura.get_ember()
	assert(ember.get_parent() == p and is_equal_approx(ember.radius, Items.val("kor_kuresi", "radius")), "ateş aurası hasar menzili kadar")
	for i in 8:
		ember._process(0.1)
	assert(ember.layers().size() == 2 and (ember.layers()[0] as Node2D).visible, "ateş aurası görünür")
	aura._process(5.0)
	ember._process(1.0)
	aura._process(0.1)
	assert(aura.is_queued_for_deletion(), "tik kesilince aura söner")
	get_tree().current_scene = prev
	_cleanup()


func test_hale_drains_enemy_shield_into_mana_shield() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	var p: Node = _player()
	assert(p.acquire_item("soguran_hale", {}, 0))
	p.item_shield_max = 500.0
	p.item_shield_hp = 0.0
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_made.append(e)
	e.global_position = (p as Node2D).global_position + Vector2(50.0, 0.0)
	await get_tree().physics_frame
	e.enable_item_shield(0.5, 1.0)
	var s0: float = e.item_shield_hp
	assert(s0 > 0.0)
	p._item_hale_pulse()
	assert(is_equal_approx(e.item_shield_hp, s0 * 0.97), "yaratık kalkanının %%3'ü gider: %s / %s" % [e.item_shield_hp, s0])
	assert(p.item_shield_hp > 0.0, "emilen kalkan mana kalkanına eklenir")
	var pulls: Array = (p as Node).get_children().filter(func(c: Node) -> bool: return c.get_script() != null and str(c.get_script().resource_path).ends_with("fx_item_hale_pull.gd"))
	assert(pulls.size() == 1 and (pulls[0].get("targets") as Array).size() == 1, "emilen yaratığa tek şimşek çekme FX'i")
	e.is_elite = true
	var s1: float = e.item_shield_hp
	p._item_hale_pulse()
	assert(is_equal_approx(e.item_shield_hp, s1 * 0.995), "elitte %0,5")
	get_tree().current_scene = prev
	_cleanup()


func test_yuva_cooldowns_faster() -> void:
	var p: Node = _player()
	assert(is_equal_approx(p._spirit_cd_rate(), 1.0))
	assert(p.acquire_item("yuva_feneri", {}, 0))
	assert(is_equal_approx(p._spirit_cd_rate(), 1.25), "%20 kısa bekleme = 1,25 hız")
	assert(is_equal_approx(float(GameManager._revive_item_rate.get(0, 1.0)), 1.25), "tek oyunculuda kalp yenilenmesi de hızlanır")
	_cleanup()
	GameManager._revive_item_rate.clear()
