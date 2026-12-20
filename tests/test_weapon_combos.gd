extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const Combos: GDScript = preload("res://scripts/weapon_combos.gd")
const StateScript: GDScript = preload("res://scripts/weapon_combo_state.gd")
const WeaponTraitsScript: GDScript = preload("res://scripts/weapon_traits/weapon_traits.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const ENEMY_HP := 60000.0

var _spawned: Array = []
var _saved_weapons: Array = []
var _prev_scene: Node = null


func _begin(keys: Array) -> Node2D:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = []
	for k in keys:
		GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(str(k), 1, 0))
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	p.global_position = Vector2(1000.0, 1000.0)
	p.max_health = 100000.0
	p.health = 100000.0
	for k in keys:
		assert(p.buy_weapon_copy(str(k), 1), "%s alınabilmeli" % k)
	return p


func _end() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	GameManager.owned_weapons = _saved_weapons
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func _weapon(p: Node, key: String) -> Node:
	for w in p.owned_weapon_nodes:
		if is_instance_valid(w) and str(w.get_meta("shop_key", "")) == key:
			return w
	return null


func _beh(p: Node, key: String) -> Node:
	var w: Node = _weapon(p, key)
	return w.get("enchant_behavior") if w != null else null


func _enemy(pos: Vector2, hp: float = ENEMY_HP) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_spawned.append(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.max_health = hp
	e.health = hp
	return e


func _util(n: int, metric: String) -> float:
	return float((BalanceLogScript.util_snapshot().get("c:%d" % n, {}) as Dictionary).get(metric, 0.0))


func test_table_has_210_rows_every_pair_once() -> void:
	assert(Combos.ROWS.size() == 210, "210 çift olmalı: %d" % Combos.ROWS.size())
	var counts: Dictionary = {Combos.KALICI: 0, Combos.ETKILESIM: 0, Combos.ARALIKLI: 0}
	var seen: Dictionary = {}
	for i in range(Combos.ROWS.size()):
		var r: Dictionary = Combos.ROWS[i]
		var a: String = str(r["a"])
		var b: String = str(r["b"])
		assert(int(r["n"]) == i + 1, "numaralar dokümanla aynı sırada: %s" % str(r))
		assert(a != b and WeaponTraitsScript.TRAITS.has(a) and WeaponTraitsScript.TRAITS.has(b), "geçersiz çift: %s" % str(r))
		assert(str(r["name"]) != "", "adı boş: %s" % str(r))
		var k: String = Combos.pair_key(a, b)
		assert(not seen.has(k), "çift iki kez yazılmış: %s" % k)
		seen[k] = true
		counts[str(r["type"])] = int(counts[str(r["type"])]) + 1
	assert(counts == {Combos.KALICI: 140, Combos.ETKILESIM: 46, Combos.ARALIKLI: 24}, "tür sayıları: %s" % str(counts))
	var keys: Array = WeaponTraitsScript.TRAITS.keys()
	assert(keys.size() == 21)
	for i in range(keys.size()):
		for j in range(i + 1, keys.size()):
			var r1: Dictionary = Combos.row_for(str(keys[i]), str(keys[j]))
			assert(not r1.is_empty() and r1 == Combos.row_for(str(keys[j]), str(keys[i])), "sıra fark etmez: %s %s" % [keys[i], keys[j]])
	assert(int(Combos.row_for("yay", "fire_staff")["n"]) == 45 and str(Combos.row(45)["name"]) == "Alevli Ok")


func test_live_combo_specs_are_well_formed() -> void:
	assert(Combos.FX.size() == Combos.ROWS.size(), "210 kombonun hepsi kodlu olmalı: %d" % Combos.FX.size())
	for n in Combos.FX:
		var r: Dictionary = Combos.row(int(n))
		assert(not r.is_empty(), "#%d tabloda yok" % n)
		var pair_keys: Array = [str(r["a"]), str(r["b"])]
		var sp: Dictionary = Combos.FX[n]
		assert(not sp.is_empty(), "#%d boş" % n)
		for wk in sp.get("stats", {}):
			assert(pair_keys.has(str(wk)), "#%d stat yanlış silaha: %s" % [n, wk])
		for wk in sp.get("look", {}):
			assert(pair_keys.has(str(wk)), "#%d kaplama yanlış silaha: %s" % [n, wk])
		for h in (sp.get("hit", []) as Array) + (sp.get("dmg", []) as Array):
			assert(pair_keys.has(str(h["on"])), "#%d etkisi yanlış silahta: %s" % [n, str(h)])
		for blk in ["ev", "tm", "add", "hurt", "pierce"]:
			for h in (sp.get(blk, []) as Array):
				assert(pair_keys.has(str(h["w"])), "#%d %s yanlış silahta: %s" % [n, blk, str(h)])
				if h.has("to"):
					assert(pair_keys.has(str(h["to"])), "#%d %s hedefi yanlış: %s" % [n, blk, str(h)])
		if sp.has("every"):
			assert(pair_keys.has(str(sp["every"]["on"])), "#%d every yanlış silahta" % n)
		var dv: Variant = sp.get("death", [])
		for d in ([dv] if dv is Dictionary else dv):
			assert(pair_keys.has(str(d["on"])), "#%d death yanlış silahta" % n)
		if sp.has("pair"):
			assert(str(r["type"]) == Combos.ETKILESIM, "#%d vuruş eşleşmesi yalnız Etkileşim kombolarında" % n)
		if sp.has("every"):
			assert(str(r["type"]) == Combos.ARALIKLI, "#%d zamanlı tetik yalnız Aralıklı kombolarında" % n)
		if str(r["type"]) == Combos.ETKILESIM:
			assert(sp.has("pair") or sp.has("ev") or sp.has("hit") or sp.has("tm"), "#%d Etkileşim kombosu bir etkileşimle tetiklenmeli" % n)
		if str(r["type"]) == Combos.ARALIKLI:
			var timed: bool = sp.has("every")
			for h in (sp.get("ev", []) as Array):
				timed = timed or h.has("cd") or h.has("every_n")
			assert(timed, "#%d Aralıklı kombo zamanlı olmalı" % n)


func test_only_own_first_three_weapons_form_pairs() -> void:
	var entries: Array = [{"key": "yay"}, {"key": "fire_staff"}, {"key": "dagger"}, {"key": "tabanca"}, {"key": "yay"}]
	assert(Combos.own_keys(entries) == ["yay", "fire_staff", "dagger"], "yalnız asıl 3 yuva: %s" % str(Combos.own_keys(entries)))
	assert(Combos.rows_for("yay", ["yay"]).is_empty(), "arkadaşın silahı listede yok: çift kurulmaz")
	assert(Combos.rows_for("tabanca", Combos.own_keys(entries)).is_empty(), "4. yuva sayılmaz")
	var rows: Array = Combos.rows_for("yay", ["yay", "fire_staff"])
	assert(rows.size() == 1 and int(rows[0]["n"]) == 45 and str(rows[0]["other"]) == "fire_staff" and int(rows[0]["lvl"]) == 1)
	assert(Combos.active(["yay", "fire_staff", "dagger"]) == [21, 27, 45], "üç çift de etkin: %s" % str(Combos.active(["yay", "fire_staff", "dagger"])))
	var p: Node2D = _begin(["yay"])
	assert((_beh(p, "yay").get("combos") as Array).is_empty(), "tek silahla kombo olmaz")
	_end()


func test_mirror_form_copies_do_not_form_pairs() -> void:
	var p: Node2D = _begin(["yay", "fire_staff"])
	var yay_w: Node = _weapon(p, "yay")
	assert(str(yay_w.get_meta("combo_sig", "")) == "45:1")
	p.call("_skill_talon_mirror_form")
	assert(p.owned_weapon_nodes.size() == 4 and GameManager.owned_weapons.size() == 2, "ayna kopyaları kayıtlara girmez")
	for i in range(2, 4):
		var c: Node = p.owned_weapon_nodes[i]
		var cb: Node = c.get("enchant_behavior")
		assert(cb == null or (cb.get("combos") as Array).is_empty(), "ayna kopyası kombo taşımaz")
	assert(str(yay_w.get_meta("combo_sig", "")) == "45:1" and is_instance_valid(yay_w.get("enchant_behavior")))
	p.call("_end_talon_mirror_form")
	assert(str(_weapon(p, "yay").get_meta("combo_sig", "")) == "45:1")
	_end()


func test_level_scaling_and_shared_stat_cap() -> void:
	assert(is_equal_approx(Combos.level_mult(1), 1.0) and is_equal_approx(Combos.level_mult(2), 1.5) and is_equal_approx(Combos.level_mult(3), 2.0))
	var h: Dictionary = {"chance": 0.15, "r": 40.0, "ap": 0.25}
	assert(is_equal_approx(Combos.param(30, h, "chance", 3), 0.15), "ihtimal seviyeyle değişmez")
	assert(is_equal_approx(Combos.param(30, h, "ap", 3), 0.5) and is_equal_approx(Combos.param(30, h, "r", 2), 60.0))
	var mk: Dictionary = Combos.stat_adds("makineli", [{"n": 207, "lvl": 3, "other": "kalkan"}])
	assert(is_equal_approx(float(mk["mag_add"]), 6.0), "adet statı Sv3'te sabit: %s" % str(mk))
	var uz: Dictionary = Combos.stat_adds("uzunkilic", [{"n": 190, "lvl": 3, "other": "gokkusagi"}, {"n": 192, "lvl": 1, "other": "kalkan"}])
	assert(is_equal_approx(float(uz["wave_range"]), 80.0) and is_equal_approx(float(uz["wave_push"]), 30.0), "iki kombo statı toplanır, Sv3 2 kat: %s" % str(uz))
	var st: Dictionary = {"id": "dip_atis", "pellets": 11}
	Combos.apply_stats(st, "pompali", [{"n": 194, "lvl": 1, "other": "uzunkilic"}])
	assert(int(st["pellets"]) == 12, "kart + kombo kart tavanının 2 katını geçmez: %s" % str(st))
	var st3: Dictionary = {"id": "dip_atis", "pellets": 6}
	Combos.apply_stats(st3, "pompali", [{"n": 194, "lvl": 1, "other": "uzunkilic"}])
	assert(st3["pellets"] is int and int(st3["pellets"]) == 8)


func test_crowd_limit_four_area_triggers_per_second() -> void:
	var st: RefCounted = StateScript.new()
	var ok: int = 0
	for i in range(10):
		if st.crowd_ok(5000, Combos.CROWD_PER_SEC):
			st.crowd_note(5000)
			ok += 1
	assert(ok == 4, "saniyede en çok 4: %d" % ok)
	assert(st.crowd_ok(6001, Combos.CROWD_PER_SEC), "bir saniye sonra yeniden açılır")


func test_uyumsuzluk_real_weapons_hit_iced_enemies_and_crowd_limit() -> void:
	var p: Node2D = _begin(["buz_asasi", "fire_staff"])
	var buz: Node = _beh(p, "buz_asasi")
	var fire: Node = _beh(p, "fire_staff")
	assert((buz.get("combos") as Array).size() == 1 and int(buz.get("combos")[0]["n"]) == 2)
	var es: Array = []
	for i in range(8):
		es.append(_enemy(Vector2(3000.0 + float(i) * 220.0, 3000.0)))
	await get_tree().physics_frame
	for e in es:
		e.call("apply_element", "slow", {"pct": 0.3, "dur": 9.0, "chill": true})
	var before: float = _util(2, "tetik")
	for e in es:
		buz.call("on_hit", e, 1.0, true, null)
		fire.call("combo_touch", e, 1.0)
	assert(is_equal_approx(_util(2, "tetik") - before, 4.0), "kalabalıkta katlanmaz: %s" % str(_util(2, "tetik") - before))
	var hurt: int = es.filter(func(e: Node) -> bool: return float(e.health) < ENEMY_HP).size()
	assert(hurt == 4, "4 buzlu düşman vurulur: %d" % hurt)
	_end()


func test_soguk_celik_marks_enemy_for_both_weapons() -> void:
	var p: Node2D = _begin(["buz_asasi", "dagger"])
	var buz: Node = _beh(p, "buz_asasi")
	var dag: Node = _beh(p, "dagger")
	var e: Node2D = _enemy(Vector2(3000.0, 3000.0))
	await get_tree().physics_frame
	var base_b: float = float(buz.call("modify_damage", 100.0, e))
	var base_d: float = float(dag.call("modify_damage", 100.0, e))
	dag.call("on_hit", e, 1.0, true, null)
	assert(is_equal_approx(float(buz.call("modify_damage", 100.0, e)), base_b), "tek silah vurunca iz yok")
	buz.call("on_hit", e, 1.0, true, null)
	assert(is_equal_approx(float(buz.call("modify_damage", 100.0, e)), base_b * 1.3), "kırılgan düşman Buz'dan +%30 alır")
	assert(is_equal_approx(float(dag.call("modify_damage", 100.0, e)), base_d * 1.3), "kırılgan düşman Bıçak'tan +%30 alır")
	var other: Node2D = _enemy(Vector2(3400.0, 3000.0))
	assert(is_equal_approx(float(buz.call("modify_damage", 100.0, other)), base_b), "başka düşman kırılgan değil")
	_end()


func test_kirik_zirh_makes_enemy_take_more_from_all() -> void:
	var p: Node2D = _begin(["topuz", "dagger"])
	var e: Node2D = _enemy(Vector2(3000.0, 3000.0))
	await get_tree().physics_frame
	_beh(p, "dagger").call("on_hit", e, 1.0, true, null)
	_beh(p, "topuz").call("on_hit", e, 1.0, true, null)
	assert(is_equal_approx(float(e.get("_vuln_pct")), 0.25), "her kaynaktan +%%25: %s" % str(e.get("_vuln_pct")))
	_end()


func test_alevli_ok_burns_and_coats_arrows_only_with_fire_staff() -> void:
	var p: Node2D = _begin(["yay", "fire_staff"])
	var e: Node2D = _enemy(Vector2(3000.0, 3000.0))
	await get_tree().physics_frame
	var yay: Node = _beh(p, "yay")
	yay.call("on_hit", e, 1.0, true, null)
	assert(bool(e.call("is_burning")), "ok tutuşturur")
	assert(str((yay.call("projectile_look", null) as Dictionary).get("trail", "")) == "fire", "oklar ateş kaplamalı (MP'ye bakışla gider)")
	_end()
	var p2: Node2D = _begin(["yay"])
	var e2: Node2D = _enemy(Vector2(3000.0, 3000.0))
	await get_tree().physics_frame
	var yay2: Node = _beh(p2, "yay")
	yay2.call("on_hit", e2, 1.0, true, null)
	assert(not bool(e2.call("is_burning")), "Ateş Asası yoksa yakmaz")
	assert(not (yay2.call("projectile_look", null) as Dictionary).has("trail"))
	_end()


func test_stat_combo_follows_buy_and_sell() -> void:
	var p: Node2D = _begin(["makineli", "kalkan"])
	var mw: Node = _weapon(p, "makineli")
	var with_combo: int = int(mw.get("max_ammo"))
	p.remove_owned_weapon(1)
	GameManager.owned_weapons.remove_at(1)
	await get_tree().process_frame
	assert(with_combo - int(mw.get("max_ammo")) == 6, "Mobil Siper: şarjör +6, Kalkan satılınca düşer: %d -> %d" % [with_combo, int(mw.get("max_ammo"))])
	assert((_beh(p, "makineli").get("combos") as Array).is_empty())
	_end()


func test_attack_speed_combo_is_separate_multiplier() -> void:
	var p: Node2D = _begin(["kalkan", "yay"])
	var w: Node = _weapon(p, "yay")
	var without: float = float(w.call("_effective_fire_wait"))
	preload("res://scripts/weapon_combo_runtime.gd").emit(_beh(p, "kalkan"), "bash", {"victims": []})
	var with_combo: float = float(w.call("_effective_fire_wait"))
	assert(is_equal_approx(with_combo, without / 1.6), "Kalkan Duvarı: darbe Yay'ı ayrı çarpanla %%60 hızlandırır: %s / %s" % [with_combo, without])
	_end()


func test_buyu_kalkani_shields_owner_every_6_seconds() -> void:
	var p: Node2D = _begin(["arcane", "kalkan"])
	p.set("item_shield_max", 1000.0)
	p.set("item_shield_hp", 0.0)
	var arc: Node = _beh(p, "arcane")
	for i in range(58):
		arc.call("_process", 0.1)
	assert(is_equal_approx(float(p.get("item_shield_hp")), 0.0), "6 sn dolmadan kalkan yok")
	arc.call("_process", 0.3)
	assert(float(p.get("item_shield_hp")) > 0.0, "6 sn'de bir kalkan")
	_end()


func test_cift_tetik_arms_every_4_seconds_and_fires_second_bolt() -> void:
	var p: Node2D = _begin(["crossbow", "tabanca"])
	var cb: Node = _beh(p, "crossbow")
	var e: Node2D = _enemy(Vector2(1100.0, 1000.0))
	await get_tree().physics_frame
	for i in range(41):
		cb.call("_process", 0.1)
	assert(bool((cb.get("combo_mem") as Dictionary).get("a79", false)), "4 sn'de hazır")
	var before: float = _util(79, "tetik")
	cb.call("after_fire", e, false)
	assert(is_equal_approx(_util(79, "tetik") - before, 1.0) and not bool((cb.get("combo_mem") as Dictionary).get("a79", false)))
	cb.call("after_fire", e, false)
	assert(is_equal_approx(_util(79, "tetik") - before, 1.0), "bir kez")
	_end()


func test_statik_yuk_dead_enemy_sparks_to_neighbours() -> void:
	var p: Node2D = _begin(["dagger", "lightning_staff"])
	var e: Node2D = _enemy(Vector2(3000.0, 3000.0), 200.0)
	var near: Node2D = _enemy(Vector2(3050.0, 3000.0))
	await get_tree().physics_frame
	_beh(p, "dagger").call("on_hit", e, 1.0, true, null)
	_beh(p, "lightning_staff").call("on_hit", e, 1.0, true, null)
	assert((e.get("_enchant_flags") as Dictionary).has("combo_chain"), "iki silah vurunca düşman yüklü")
	e.call("take_damage", 1000000.0, false, 0.0, true)
	await get_tree().create_timer(0.3).timeout
	assert(float(near.health) < ENEMY_HP, "ölen yüklü düşman yıldırımla patlar, yakındakine vurur")
	_end()
