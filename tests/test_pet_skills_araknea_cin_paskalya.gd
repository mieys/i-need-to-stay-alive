extends Node

## Araknea (tırmanıp yeme + kaka), Cin (aralıklı sandık + şans), Paskalya (toplama, sepet, otomatik verme, +%20 yiyecek/iksir).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const ArakneaAv := preload("res://scripts/araknea_av.gd")
const CinSandik := preload("res://scripts/cin_sandik.gd")
const PaskalyaSepet := preload("res://scripts/paskalya_sepet.gd")
const DamlaIslatma := preload("res://scripts/damla_islatma.gd")
const BalonKorku := preload("res://scripts/balon_korku.gd")
const FoodDropScript := preload("res://scripts/food_drop.gd")

var _nodes: Array = []


class FakeOwner extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var damage_bonus: float = 100.0
	var health: float = 100.0
	var max_health: float = 100.0
	var item_shield_hp: float = 50.0
	var item_shield_max: float = 50.0
	var healed: float = 0.0

	func heal(amount: float, _boost: bool = true, _src: StringName = &"", _quiet: bool = false) -> void:
		healed += amount
		health = minf(max_health, health + amount)


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var health: float = 300.0
	var max_health: float = 300.0
	var _body_radius: float = 10.0
	var stuns: int = 0
	var slows: int = 0
	var pushes: int = 0

	func apply_knockback_distance(_dir: Vector2, _dist: float) -> void:
		pushes += 1
	var _slow_timer: float = 0.0

	func apply_slow(_p: float, d: float, _allow_boss: bool = false) -> void:
		slows += 1
		_slow_timer = d

	func take_damage(amount: float, _crit: bool = false, _pen: float = 0.0, _area: bool = false) -> void:
		health -= amount
		if health <= 0.0:
			is_dead = true

	func apply_stun(_d: float) -> void:
		stuns += 1


func _end() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()


func _owner(at: Vector2) -> FakeOwner:
	var o := FakeOwner.new()
	add_child(o)
	_nodes.append(o)
	o.global_position = at
	return o


func _pet(o: Node2D, kind: String) -> Node2D:
	var pet: Node2D = SimplePetScript.new()
	o.add_child(pet)
	pet.setup(o, kind, false)
	return pet


func test_catalog_numbers_and_stats() -> void:
	assert(PetCatalog.stats("cin").get("luck", 0.0) == 10.0, "cin +10 şans")
	assert(is_equal_approx(float(PetCatalog.stats("paskalya").get("consumable_bonus", 0.0)), 0.2), "paskalya +%20 tüketilebilir")
	assert(PetCatalog.STAT_LABELS.has("luck") and PetCatalog.STAT_LABELS.has("consumable_bonus"), "yeni stat etiketleri")
	var p: Node = PlayerScene.instantiate()
	assert("consumable_bonus" in p and "luck" in p, "oyuncuda stat alanları")
	p.free()
	assert(is_equal_approx(ArakneaAv.bite_damage(100.0, 400.0), 100.0 * 0.2 + 400.0 * 0.03 * 0.25), "ısırık formülü")
	assert(ArakneaAv.bite_damage(0.0, 1.0e5, true) * 10.0 < ArakneaAv.bite_damage(0.0, 1.0e5, false), "bossta azami can payı çok düşük")
	assert(Enemy.chest_tier_for_enemy_tier(1) == 0 and Enemy.chest_tier_for_enemy_tier(5) == 2 and Enemy.chest_tier_for_enemy_tier(12) == 5, "sandık kademesi")


func test_araknea_latches_stuns_eats_until_dead_and_poops() -> void:
	var o := _owner(Vector2(30000, 30000))
	var pet: Node2D = _pet(o, "araknea")
	var e := FakeEnemy.new()
	add_child(e)
	_nodes.append(e)
	e.global_position = o.global_position + Vector2(60, 0)
	assert(not ArakneaAv.edible(null), "boş hedef yenmez")
	e.is_boss = true
	assert(ArakneaAv.edible(e), "boss da yenir")
	e.is_boss = false
	assert(ArakneaAv.edible(e), "normal yaratık yenir")
	var av: RefCounted = pet.act
	assert(av != null, "araknea davranışı kurulmalı")
	av._start_chase(e)
	var poops_before: int = get_tree().get_nodes_in_group("araknea_poop").size()
	var lifted: bool = false
	assert(pet.shadow != null and pet.shadow.visible, "araknea'nın gölgesi var")
	for i in 600:
		pet._process(1.0 / 60.0)
		if av.state == ArakneaAv.S.EAT:
			assert(pet.global_position.distance_to(e.global_position) < 3.0, "yaratığın üstünde durur")
			assert(not pet.shadow.visible, "kafadayken yer gölgesi gizli")
			lifted = lifted or pet.lift > 5.0
		if e.is_dead:
			break
	assert(e.is_dead, "ölene kadar yer: can %f" % e.health)
	assert(e.stuns > 0, "yerken hareketsiz bırakır")
	assert(lifted, "kafasına tırmanır (sprite yukarıda)")
	pet._process(1.0 / 60.0)
	assert(av.eaten == 1 and av.state == ArakneaAv.S.POOP, "yedikten sonra kaka yapmaya durur")
	var stand: Vector2 = pet.global_position
	var poop: Node2D = null
	for i in 80:
		pet._process(1.0 / 60.0)
		if av.state == ArakneaAv.S.POOP:
			assert(pet.global_position.distance_to(stand) < 0.01, "kaka yaparken kımıldamaz")
		var ps: Array = get_tree().get_nodes_in_group("araknea_poop")
		if poop == null and ps.size() > poops_before:
			poop = ps[ps.size() - 1]
			var butt: Vector2 = ArakneaAv.butt_point(pet, av._face)
			assert(poop.global_position.distance_to(butt) < 0.5, "kaka popodan çıkar")
			assert(poop.scale.x < EntityScale.SIZE, "küçük başlar")
	assert(poop != null, "arkasında kaka bırakır")
	assert(av.state == ArakneaAv.S.REST and is_equal_approx(pet.lift, 0.0) and pet.shadow.visible, "sonra yere iner, gölge döner")
	await get_tree().create_timer(ArakneaAv.POOP_EMERGE + 0.5).timeout
	assert(is_instance_valid(poop) and poop.modulate.a > 0.9 and is_equal_approx(poop.scale.x, EntityScale.SIZE), "çıktıktan sonra yerde durur")
	var poops: Array = get_tree().get_nodes_in_group("araknea_poop")
	for k in poops:
		(k as Node).queue_free()
	_end()


func test_araknea_pins_only_normal_creatures() -> void:
	var o := _owner(Vector2(36000, 30000))
	var pet: Node2D = _pet(o, "araknea")
	var e := FakeEnemy.new()
	add_child(e)
	_nodes.append(e)
	e.is_elite = true
	e.health = 1.0e9
	e.max_health = 1.0e9
	e.global_position = o.global_position + Vector2(30, 0)
	pet.act._start_chase(e)
	for i in 60:
		pet._process(1.0 / 60.0)
	assert(pet.act.state == ArakneaAv.S.EAT and e.health < 1.0e9, "elit de yenir")
	assert(e.stuns == 0, "elit sabitlenmez")
	assert(ArakneaAv.pins(FakeEnemy.new()), "normal yaratık sabitlenir")
	_end()


func test_araknea_releases_when_owner_runs_off() -> void:
	var o := _owner(Vector2(31000, 30000))
	var pet: Node2D = _pet(o, "araknea")
	var e := FakeEnemy.new()
	add_child(e)
	_nodes.append(e)
	e.health = 1.0e9
	e.max_health = 1.0e9
	e.global_position = o.global_position + Vector2(30, 0)
	pet.act._start_chase(e)
	for i in 60:
		pet._process(1.0 / 60.0)
	assert(pet.act.state == ArakneaAv.S.EAT, "yemeye başladı")
	o.global_position += Vector2(PetCatalog.ARAKNEA_LEASH + 50.0, 0)
	pet._process(1.0 / 60.0)
	assert(pet.act.state == ArakneaAv.S.IDLE and pet.act.target == null, "sahip çok uzaklaşınca bırakır")
	_end()


func test_cin_gives_chest_straight_to_owner() -> void:
	var o := _owner(Vector2(32000, 30000))
	var pet: Node2D = _pet(o, "cin")
	var cs: RefCounted = pet.act
	assert(cs != null and is_equal_approx(cs.timer, PetCatalog.CIN_FIRST_CHEST), "ilk sandık sayacı")
	var saved_tiers: Array = GameManager.pending_chest_tiers.duplicate()
	var saved_gold: Dictionary = GameManager.pending_chest_gold.duplicate(true)
	var before: int = GameManager.pending_chest_tiers.size()
	var drops_before: int = get_tree().get_nodes_in_group("chest_drops").size()
	o.is_dead = true
	cs.drive(PetCatalog.CIN_FIRST_CHEST + 1.0)
	assert(cs.timer > 0.0 and GameManager.pending_chest_tiers.size() == before, "sahip ölüyken sayaç durur")
	o.is_dead = false
	cs.drive(PetCatalog.CIN_FIRST_CHEST + 1.0)
	assert(is_equal_approx(cs.timer, PetCatalog.CIN_CHEST_INTERVAL), "sandıktan sonra aralık başa sarar")
	assert(GameManager.pending_chest_tiers.size() == before + 1, "sandık doğrudan sahibin sırasına girer")
	assert((GameManager.pending_chest_gold["normal"] as Array).size() >= 1, "sandık altını da sahibe")
	await get_tree().process_frame
	assert(get_tree().get_nodes_in_group("chest_drops").size() == drops_before, "yere paylaşılan sandık düşmez")
	GameManager.pending_chest_tiers = saved_tiers
	GameManager.pending_chest_gold = saved_gold
	_end()


func test_damla_wets_nearest_to_owner_first() -> void:
	var o := _owner(Vector2(34000, 30000))
	var pet: Node2D = _pet(o, "damla")
	var ds: RefCounted = pet.act
	assert(ds != null, "damla davranışı kurulmalı")
	var es: Array = []
	for i in 9:
		var e := FakeEnemy.new()
		add_child(e)
		_nodes.append(e)
		e.add_to_group("enemies")
		e.global_position = o.global_position + Vector2(20.0 + 15.0 * i, 0.0)
		es.append(e)
	var far := FakeEnemy.new()
	add_child(far)
	_nodes.append(far)
	far.add_to_group("enemies")
	far.global_position = o.global_position + Vector2(PetCatalog.DAMLA_RADIUS + 30.0, 0.0)
	var boss := FakeEnemy.new()
	add_child(boss)
	_nodes.append(boss)
	boss.add_to_group("enemies")
	boss.is_boss = true
	boss.global_position = o.global_position + Vector2(5.0, 0.0)
	es[0]._slow_timer = 5.0
	var picked: Array = DamlaIslatma.pick_targets(get_tree(), o.global_position)
	assert(picked.size() == PetCatalog.DAMLA_TARGETS, "en çok %d hedef: %d" % [PetCatalog.DAMLA_TARGETS, picked.size()])
	assert(picked[0] == es[1], "önce sahibe en yakın kuru yaratık")
	assert(not picked.has(es[0]), "hâlâ ıslak olan sona kalır")
	assert(not picked.has(far) and not picked.has(boss), "menzil dışı ve boss ıslanmaz")
	ds.timer = 0.0
	ds.drive(0.016)
	assert(is_equal_approx(ds.timer, PetCatalog.DAMLA_SPLASH_EVERY), "sıçratınca sayaç başa sarar")
	await get_tree().create_timer(DamlaIslatma.FLIGHT + 0.3).timeout
	var wet: int = 0
	for e in es:
		wet += int(e.slows > 0)
	assert(wet == PetCatalog.DAMLA_TARGETS, "6 yaratık yavaşladı: %d" % wet)
	for n in get_tree().get_nodes_in_group("damla_su"):
		(n as Node).queue_free()
	_end()


func test_paskalya_roll_and_need_rules() -> void:
	var seen := {}
	for i in 100:
		seen[PaskalyaSepet.roll_item(float(i) / 100.0)] = true
	for k: String in PetCatalog.PASKALYA_LOOT:
		assert(seen.has(k), "torbada %s çıkabilir" % k)
	assert(PaskalyaSepet.pick_for_need(["potion", "food1"], 0.9, 0.9) == "", "ihtiyaç yokken vermez")
	assert(PaskalyaSepet.pick_for_need(["food1", "food2"], 0.3, 0.9) == "food2", "can düşükse en iyi yiyecek")
	assert(PaskalyaSepet.pick_for_need(["buff"], 0.3, 0.9) == "buff", "yiyecek yoksa hız otu")
	assert(PaskalyaSepet.pick_for_need(["food1", "potion"], 0.9, 0.1) == "potion", "mana düşükse iksir")
	assert(PaskalyaSepet.pick_for_need(["food1"], 0.9, 0.1) == "", "mana için yiyecek vermez")


func test_paskalya_runs_to_owner_and_hands_food_with_bonus() -> void:
	var o := _owner(Vector2(33000, 30000))
	var pet: Node2D = _pet(o, "paskalya")
	var ps: RefCounted = pet.act
	ps.basket = ["food1"]
	pet.global_position = o.global_position + Vector2(80, 0)
	o.health = 30.0
	for i in 240:
		pet._process(1.0 / 60.0)
		if ps.given > 0:
			break
	assert(ps.given == 1 and ps.basket.is_empty(), "sepetten verdi")
	var want: float = float(FoodDropScript.FOOD_TIER_HEAL_PERCENT[1]) * 100.0
	assert(o.healed > want * 1.15, "+%%20 etkili (evcil düğümünden okunur): %f" % o.healed)
	_end()


func test_paskalya_player_gets_consumable_bonus_and_food_heals_more() -> void:
	var saved: String = GameManager.selected_pet
	GameManager.selected_pet = "paskalya"
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(is_equal_approx(float(p.consumable_bonus), 0.2), "paskalya pasifi uygulandı: %f" % float(p.consumable_bonus))
	assert(is_equal_approx(PetCatalog.consumable_mult(p), 1.2), "katsayı 1.2")
	GameManager.selected_pet = saved
	p.queue_free()


func test_remote_puppet_shows_poop_from_event() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	var before: int = get_tree().get_nodes_in_group("araknea_poop").size()
	rp.simple_pet_act("araknea", ArakneaAv.ACT_POOP, Vector2(100, 100), 1.0)
	var sp: Node = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.kind == "araknea" and sp.is_puppet, "olay kuklayı kurar")
	assert(sp.act.state == ArakneaAv.S.POOP, "kukla da durup kaka yapar")
	for i in 40:
		sp._process(1.0 / 60.0)
	var poops: Array = get_tree().get_nodes_in_group("araknea_poop")
	assert(poops.size() == before + 1, "uzak oyuncuda da kaka görünür")
	for k in poops:
		(k as Node).queue_free()
	rp.simple_pet_act("araknea", ArakneaAv.ACT_LATCH, Vector2(100, 100), 0.0)
	assert(sp.act.state == ArakneaAv.S.EAT, "kukla yeme durumuna geçer")
	_end()


func test_balon_gets_scared_then_pops_and_reinflates() -> void:
	assert(BalonKorku.face_level(1.0) == 0 and BalonKorku.face_level(0.6) == 1 and BalonKorku.face_level(0.4) == 2, "yüz kademeleri")
	var o := _owner(Vector2(35000, 30000))
	var pet: Node2D = _pet(o, "balon")
	var bk: RefCounted = pet.act
	assert(bk != null, "balon davranışı kurulmalı")
	var near := FakeEnemy.new()
	add_child(near)
	_nodes.append(near)
	near.add_to_group("enemies")
	near.global_position = o.global_position + Vector2(40, 0)
	var boss := FakeEnemy.new()
	add_child(boss)
	_nodes.append(boss)
	boss.add_to_group("enemies")
	boss.is_boss = true
	boss.global_position = o.global_position + Vector2(-40, 0)
	pet._process(0.016)
	assert(pet._sprite.sprite_frames == BalonKorku.FACES[0], "can doluyken gülen yüz")
	o.health = 60.0
	pet._process(0.016)
	assert(pet._sprite.sprite_frames == BalonKorku.FACES[1], "%%60 canda endişeli")
	o.health = 40.0
	pet._process(0.016)
	assert(pet._sprite.sprite_frames == BalonKorku.FACES[2], "%%40 canda korkmuş")
	assert(not bk.popped and pet.visible, "%%30 üstünde patlamaz")
	o.health = 25.0
	pet._process(0.016)
	assert(bk.popped and not pet.visible and bk.pops == 1, "%%30 altında patlar")
	assert(near.pushes == 1 and near.stuns == 1, "yakındaki yaratık savrulur + sersemler")
	assert(boss.pushes == 0 and boss.stuns == 0, "boss etkilenmez")
	assert(get_tree().get_nodes_in_group("balon_patlama").size() > 0, "patlama parçaları")
	bk.drive(PetCatalog.BALON_COOLDOWN * 0.5)
	assert(bk.popped and bk.pops == 1, "bekleme sırasında tekrar patlamaz")
	bk.drive(PetCatalog.BALON_COOLDOWN * 0.5 + 0.1)
	assert(not bk.popped and pet.visible, "bekleme bitince yeniden şişer")
	assert(pet._sprite.scale.x < 1.0, "küçükten büyüyerek şişer")
	o.health = 90.0
	for i in 60:
		pet._process(0.016)
	assert(is_equal_approx(pet._sprite.scale.x, 1.0) and pet._sprite.sprite_frames == BalonKorku.FACES[0], "can dolunca yine güler")
	for n in get_tree().get_nodes_in_group("balon_patlama"):
		(n as Node).queue_free()
	_end()


func test_balon_puppet_pops_from_event_without_effects() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	rp.health = 20.0
	rp.max_health = 100.0
	var near := FakeEnemy.new()
	add_child(near)
	_nodes.append(near)
	near.add_to_group("enemies")
	rp.simple_pet_act("balon", BalonKorku.ACT_POP, Vector2.ZERO, 0.0)
	var sp: Node2D = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.is_puppet and sp.act.popped and not sp.visible, "kukla da patlar")
	sp._process(0.016)
	assert(sp._sprite.sprite_frames == BalonKorku.FACES[2], "kukla yüzü uzak oyuncunun canından")
	assert(near.pushes == 0 and near.stuns == 0, "kukla etki uygulamaz")
	rp.simple_pet_act("balon", BalonKorku.ACT_INFLATE, Vector2.ZERO, 0.0)
	assert(not sp.act.popped and sp.visible, "kukla yeniden şişer")
	for n in get_tree().get_nodes_in_group("balon_patlama"):
		(n as Node).queue_free()
	_end()
