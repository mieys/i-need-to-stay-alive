extends Node

## Çelik Testere (Çakram kalıcı özelliği): tanım sayıları, çarptığı yerde durup alandaki herkesi kesmesi, yavaşlatma, artan hasar,
## finalde ikinci durak, uzak kopyanın kasterin mesajlarıyla durup atlaması, eski kaydın taşınması.

const BoomerangScene: PackedScene = preload("res://scenes/boomerang_projectile.tscn")
const BoomerangScript: GDScript = preload("res://scripts/boomerang_projectile.gd")
const TestereScript: GDScript = preload("res://scripts/weapon_traits/celik_testere.gd")
const WeaponTraitsScript: GDScript = preload("res://scripts/weapon_traits/weapon_traits.gd")
const EnchantFx: GDScript = preload("res://scripts/enchant_fx.gd")


class FakeEnemy extends Node2D:
	var hits: int = 0
	var amounts: Array = []
	var slowed: float = 0.0
	var is_dead: bool = false

	func _init() -> void:
		add_to_group("enemies")

	func take_damage(amount: float, _crit: bool = false, _pen: float = 0.0, _area: bool = false) -> void:
		hits += 1
		amounts.append(amount)

	func apply_element(kind: String, p: Dictionary) -> void:
		if kind == "slow":
			slowed = float(p.get("pct", 0.0))


class FakeOwner extends Node2D:
	var damage_bonus: float = 100.0


var _spawned: Array = []


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	add_child(e)
	e.global_position = pos
	_spawned.append(e)
	return e


func _proj(at: Vector2) -> Area2D:
	var p: Area2D = BoomerangScene.instantiate() as Area2D
	add_child(p)
	p.set("impact_sounds", [] as Array[AudioStream])
	p.set("impact_scene", null)
	p.global_position = at
	_spawned.append(p)
	return p


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	await get_tree().physics_frame


const STEP := 1.0 / 60.0


func _saw_proj(at: Vector2, over: Dictionary = {}) -> Area2D:
	var p: Area2D = _proj(at)
	var d: Dictionary = {"damage": 60.0, "saw_dur": 1.2, "saw_tick": 0.2, "saw_radius": 32.0, "saw_ratio": 0.5, "saw_slow": 0.3}
	d.merge(over, true)
	for k in d:
		p.set(k, d[k])
	p.set_physics_process(false)
	return p


func _run(p: Area2D, sec: float) -> void:
	for i in range(int(round(sec / STEP))):
		p._move_physics(STEP)


func test_definition_numbers_and_old_record_migrates() -> void:
	assert(str(WeaponTraitsScript.TRAITS["boomerang"]) == "celik_testere", "çakramın özelliği Çelik Testere")
	assert(not WeaponTraitsScript.DEFS.has("seken_celik") and not ResourceLoader.exists("res://scripts/weapon_traits/seken_celik.gd"), "Seken Çelik kalktı")
	var base: Dictionary = EnchantDefs.resolve({"id": "celik_testere", "ups": [], "final": false}, "boomerang")
	assert(is_equal_approx(float(base["saw_dur"]), 1.2) and is_equal_approx(float(base["saw_tick"]), 0.2) and is_equal_approx(float(base["saw_ap"]), 0.15), "temel: 1,2 sn, 0,2 sn'de %15")
	assert(is_equal_approx(float(base["saw_radius"]), 32.0) and is_equal_approx(float(base["saw_slow"]), 0.3) and is_zero_approx(float(base["saw_next_dur"])), "32 birim, %30 yavaş, ikinci durak yok")
	var full: Dictionary = EnchantDefs.resolve({"id": "celik_testere", "ups": [0, 1, 2, 3], "final": true}, "boomerang")
	assert(is_equal_approx(float(full["saw_dur"]), 1.8) and is_equal_approx(float(full["saw_tick"]), 0.16) and is_equal_approx(float(full["saw_radius"]), 42.0), "geliştirmeler")
	assert(is_equal_approx(float(full["saw_ramp"]), 0.08) and is_equal_approx(float(full["saw_ramp_max"]), 0.4), "artış %8, en çok %40")
	assert(is_equal_approx(float(full["saw_next_dur"]), 0.9) and is_equal_approx(float(full["saw_next_range"]), 140.0), "final: 0,9 sn, 140 birim")
	var old: Dictionary = {"key": "boomerang", "enchant": {"id": "seken_celik", "ups": [0, 2], "final": false}}
	assert(EnchantDefs.ensure_trait(old) and str(old["enchant"]["id"]) == "celik_testere" and (old["enchant"]["ups"] as Array).size() == 2, "eski kayıt geliştirmeleriyle taşınır")


func test_stops_at_hit_and_saws_everyone_inside() -> void:
	var a: FakeEnemy = _enemy(Vector2(1010, 1000))
	var b: FakeEnemy = _enemy(Vector2(1000, 1025))
	var far: FakeEnemy = _enemy(Vector2(1090, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(1000, 1000))
	p._on_body_entered(a)
	assert(a.hits == 1 and is_equal_approx(float(a.amounts[0]), 60.0), "çarpma tam hasar: %s" % str(a.amounts))
	assert(p.get("_returning") == false and int(p.get("saws_done")) == 1, "dönmez, testere başlar")
	p._on_body_entered(b)
	assert(b.hits == 0, "testere sürerken değme ayrıca vurmaz")
	_run(p, 0.6)
	assert(p.global_position.distance_to(Vector2(1000, 1000)) < 0.01, "yerinde durur")
	_run(p, 0.6)
	assert(a.hits == 7 and b.hits == 6, "1,2 sn'de 6 kesik: a=%d b=%d" % [a.hits, b.hits])
	assert(is_equal_approx(float(b.amounts[0]), 30.0) and is_equal_approx(float(b.amounts[-1]), 30.0), "kesik %%30, artış yok: %s" % str(b.amounts))
	assert(is_equal_approx(b.slowed, 0.3), "%30 yavaşlatır")
	assert(far.hits == 0, "alan dışı vurulmaz")
	assert(p.get("_returning") == true, "süre bitince döner")
	await _cleanup()


func test_ramp_is_per_enemy_and_capped() -> void:
	var a: FakeEnemy = _enemy(Vector2(2005, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(2000, 1000), {"saw_dur": 1.8, "saw_ramp": 0.08, "saw_ramp_max": 0.4})
	p._on_body_entered(a)
	_run(p, 1.8)
	assert(a.hits == 10, "9 kesik + çarpma: %d" % a.hits)
	assert(is_equal_approx(float(a.amounts[1]), 30.0) and is_equal_approx(float(a.amounts[2]), 32.4), "her kesik %%8 artar: %s" % str(a.amounts))
	assert(is_equal_approx(float(a.amounts[-1]), 42.0), "en çok %%40: %s" % str(a.amounts))
	await _cleanup()


func test_final_hops_once_to_another_enemy() -> void:
	var a: FakeEnemy = _enemy(Vector2(3005, 1000))
	var b: FakeEnemy = _enemy(Vector2(3100, 1000))
	var c: FakeEnemy = _enemy(Vector2(3220, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(3000, 1000), {"saw_next_dur": 0.9, "saw_next_range": 140.0, "speed": 240.0})
	p._on_body_entered(a)
	_run(p, 1.2)
	assert(int(p.get("hops_done")) == 1 and p.get("_leg_target") == b, "menzildeki kesilmemiş düşmana atlar")
	p._on_body_entered(a)
	assert(int(p.get("saws_done")) == 1, "yolda kesilmiş düşman durdurmaz")
	p.global_position = Vector2(3095, 1000)
	p._on_body_entered(b)
	assert(int(p.get("saws_done")) == 2 and b.hits == 0, "ikinci testere başlar, ayrıca çarpma hasarı yok")
	_run(p, 0.9)
	assert(b.hits == 5, "0,9 sn'de 5 kesik: %d" % b.hits)
	assert(p.get("_returning") == true and int(p.get("hops_done")) == 1 and c.hits == 0, "tek atlama, sonra döner")
	await _cleanup()


func test_final_returns_when_nobody_else_is_near() -> void:
	var a: FakeEnemy = _enemy(Vector2(4005, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(4000, 1000), {"saw_next_dur": 0.9, "saw_next_range": 140.0})
	p._on_body_entered(a)
	_run(p, 1.2)
	assert(p.get("_returning") == true and int(p.get("hops_done")) == 0, "başka düşman yoksa döner")
	await _cleanup()


func test_hop_whose_target_vanished_returns() -> void:
	var a: FakeEnemy = _enemy(Vector2(5005, 1000))
	var b: FakeEnemy = _enemy(Vector2(5100, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(5000, 1000), {"saw_next_dur": 0.9, "saw_next_range": 140.0, "speed": 240.0})
	p._on_body_entered(a)
	_run(p, 1.2)
	b.is_dead = true
	_run(p, 1.0)
	assert(p.get("_returning") == true and int(p.get("saws_done")) == 1, "hedef öldüyse ve orada kimse yoksa döner")
	await _cleanup()


func test_network_copy_follows_casters_messages() -> void:
	var a: FakeEnemy = _enemy(Vector2(6005, 1000))
	await get_tree().physics_frame
	var c: Area2D = _saw_proj(Vector2(6000, 1000), {"saw_dur": 0.0})
	c.set_meta("network_spawned", true)
	EnchantFx.apply_projectile_look(c, {"props": {"saw_dur": 1.2, "saw_tick": 0.2, "saw_radius": 32.0, "saw_next_dur": 0.9, "net_pid": 4242}})
	c._on_body_entered(a)
	assert(int(c.get("saws_done")) == 0 and float(c.get("_await_leg")) > 0.0, "kopya kasterin mesajını bekler")
	EnchantFx.spawn(get_tree(), "chakram_saw", Vector2(6010, 1004), {"pid": 4242, "dur": 1.2})
	_run(c, 0.5)
	assert(int(c.get("saws_done")) == 1 and c.global_position.distance_to(Vector2(6010, 1004)) < 0.01, "kasterin noktasında döner")
	assert((c.get("_mill") as CanvasItem).visible, "testere dişleri görünür")
	assert(a.hits == 0, "kopya hasar vermez")
	EnchantFx.spawn(get_tree(), "chakram_leg", Vector2(6010, 1004), {"pid": 4242, "to": Vector2(6010, 1090)})
	assert(int(c.get("hops_done")) == 1 and (c.get("direction") as Vector2).y > 0.99, "kasterin hedefine atlar")
	EnchantFx.spawn(get_tree(), "chakram_saw", Vector2(6010, 1088), {"pid": 4242, "dur": 0.9})
	_run(c, 0.95)
	assert(int(c.get("saws_done")) == 2 and c.get("_returning") == true, "ikinci testereden sonra döner")
	var c2: Area2D = _saw_proj(Vector2(6000, 1000), {"net_pid": 0})
	c2.set_meta("network_spawned", true)
	c2._on_body_entered(a)
	_run(c2, 0.5)
	assert(c2.get("_returning") == true, "mesaj gelmezse kendisi döner")
	var c3: Area2D = _saw_proj(Vector2(6000, 1000), {"saw_next_dur": 0.9})
	c3.set_meta("network_spawned", true)
	c3.set("net_pid", 4343)
	EnchantFx.spawn(get_tree(), "chakram_saw", Vector2(6000, 1000), {"pid": 4343, "dur": 1.2})
	EnchantFx.spawn(get_tree(), "chakram_back", Vector2(6000, 1000), {"pid": 4343})
	assert(c3.get("_returning") == true, "kaster dönünce kopya da döner")
	await _cleanup()
	EnchantFx.spawn(get_tree(), "chakram_leg", Vector2.ZERO, {"pid": 4242, "to": Vector2.ONE})


func test_behavior_configures_shot_and_attack_speed_speeds_up_ticks() -> void:
	var w: Node2D = (load("res://scenes/weapon_boomerang.tscn") as PackedScene).instantiate() as Node2D
	var owner_node := FakeOwner.new()
	add_child(owner_node)
	_spawned.append(owner_node)
	owner_node.add_child(w)
	assert(is_equal_approx(float(w.get("card_damage_bonus_ratio")), 0.35), "çarpma %35")
	var beh: Node = TestereScript.new()
	w.add_child(beh)
	beh.call("setup", w, EnchantDefs.resolve({"id": "celik_testere", "ups": [], "final": false}, "boomerang"))
	var p: Area2D = _proj(Vector2(7000, 1000))
	beh.call("projectile_extra", p, null, false)
	assert(is_equal_approx(float(p.get("saw_ratio")), 0.15 / 0.35), "çarpma %35 iken kesik %15")
	var slow_tick: float = float(p.get("saw_tick"))
	assert(is_equal_approx(slow_tick, 0.2), "temel aralık 0,2: %s" % slow_tick)
	w.call("set_fire_rate_mult", 0.5)
	beh.call("projectile_extra", p, null, false)
	assert(float(p.get("saw_tick")) < slow_tick * 0.8, "silah hızı kesme sıklığını artırır: %s" % p.get("saw_tick"))
	var look: Dictionary = beh.call("look_extra", p, {})
	assert(is_equal_approx(float(look["props"]["saw_dur"]), 1.2) and int(look["props"]["net_pid"]) == int(p.get("net_pid")), "uzak kopya ayarları")
	await _cleanup()


func test_returns_early_when_nobody_is_left_to_cut() -> void:
	var a: FakeEnemy = _enemy(Vector2(8005, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(8000, 1000))
	p._on_body_entered(a)
	_run(p, 0.5)
	assert(p.get("_returning") == false, "kesecek düşman varken döner durur")
	a.is_dead = true
	_run(p, 0.25)
	assert(p.get("_returning") == true and p.get("saw_cut_short") == true, "kimse kalmayınca bir sonraki kesikte döner")
	await _cleanup()


func test_early_end_hops_right_away_in_final() -> void:
	var a: FakeEnemy = _enemy(Vector2(9005, 1000))
	var b: FakeEnemy = _enemy(Vector2(9100, 1000))
	await get_tree().physics_frame
	var p: Area2D = _saw_proj(Vector2(9000, 1000), {"saw_next_dur": 0.9, "saw_next_range": 140.0, "speed": 240.0})
	p._on_body_entered(a)
	a.is_dead = true
	_run(p, 0.25)
	assert(int(p.get("hops_done")) == 1 and p.get("_leg_target") == b, "beklemeden sıradakine atlar")
	await _cleanup()


func test_second_chakram_is_spaced_and_capped() -> void:
	var owner_node := FakeOwner.new()
	add_child(owner_node)
	_spawned.append(owner_node)
	var w: Node2D = (load("res://scenes/weapon_boomerang.tscn") as PackedScene).instantiate() as Node2D
	owner_node.add_child(w)
	(w.get_node("FireTimer") as Timer).stop()
	var beh: Node = TestereScript.new()
	w.add_child(beh)
	beh.call("setup", w, EnchantDefs.resolve({"id": "celik_testere", "ups": [], "final": false}, "boomerang"))
	w.set("enchant_behavior", beh)
	assert(int(w.get("max_active_projectiles")) == 2, "havada en çok 2")
	assert(is_zero_approx(float(w.call("throw_wait_left"))), "elindeyken hemen atılır")
	w.set("_projectiles_in_flight", 1)
	w.set("_last_throw_msec", Time.get_ticks_msec())
	var wait: float = float(w.call("throw_wait_left"))
	assert(wait > 1.0 and wait < 1.2, "ikincisi yarım tur sonra: %s" % wait)
	w.set("_last_throw_msec", Time.get_ticks_msec() - 1300)
	assert(is_zero_approx(float(w.call("throw_wait_left"))), "aralık dolunca atılır")
	w.set("_projectiles_in_flight", 2)
	assert(not is_finite(float(w.call("throw_wait_left"))), "üçüncüsü atılmaz")
	var icon: CanvasItem = w.get("icon_sprite") as CanvasItem
	icon.visible = false
	w.call("_show_thrown_icon_if_free")
	assert(not icon.visible, "ikisi de havadayken el boş")
	w.call("_on_boomerang_returned")
	assert(icon.visible, "biri dönünce elde görünür")
	w.set("_projectiles_in_flight", 0)
	await _cleanup()
