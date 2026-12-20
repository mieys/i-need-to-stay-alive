extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const Combos: GDScript = preload("res://scripts/weapon_combos.gd")
const Runtime: GDScript = preload("res://scripts/weapon_combo_runtime.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const ENEMY_HP := 60000.0
const EVENTS := ["swing", "thrust", "bash", "reload", "apex", "return", "rico", "explode", "balista", "cirit", "cirit_hit",
	"pulse", "wave", "wave_hit", "dazzle", "fan", "burst", "volley", "yin_shield"]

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


var _proj_script: GDScript = null


func _proj() -> Node2D:
	if _proj_script == null:
		_proj_script = GDScript.new()
		_proj_script.source_code = "extends Node2D\nvar pierce_count: int = 0\nvar pierce_damage_percent: float = 1.0\nvar damage: float = 10.0\nvar speed: float = 300.0\nvar knockback_force: float = 0.0\nvar direction: Vector2 = Vector2.RIGHT\n"
		_proj_script.reload()
	var pr := Node2D.new()
	pr.set_script(_proj_script)
	add_child(pr)
	_spawned.append(pr)
	return pr


func _util_sum(n: int) -> float:
	var s: float = 0.0
	var d: Dictionary = BalanceLogScript.util_snapshot().get("c:%d" % n, {})
	for k in d:
		s += float(d[k])
	return s


func _tags(sp: Variant, out: Array) -> void:
	if sp is Dictionary:
		for k in sp:
			if str(k) == "need" or str(k) == "need_any":
				var v: String = str(sp[k])
				if v.begins_with("tag:") and not out.has(v.substr(4)):
					out.append(v.substr(4))
			_tags(sp[k], out)
	elif sp is Array:
		for x in sp:
			_tags(x, out)


func _exercise(n: int) -> void:
	var r: Dictionary = Combos.row(n)
	var a: String = str(r["a"])
	var b: String = str(r["b"])
	var p: Node2D = _begin([a, b])
	var base: Vector2 = Vector2(4000.0 + float(n % 15) * 2500.0, 4000.0 + float(n / 15) * 2500.0)
	p.global_position = base
	p.set("item_shield_max", 100000.0)
	var ba: Node = _beh(p, a)
	var bb: Node = _beh(p, b)
	assert(ba != null and bb != null, "#%d davranış yok" % n)
	assert((ba.get("combos") as Array).size() == 1 and int(ba.get("combos")[0]["n"]) == n, "#%d %s komboyu taşımıyor" % [n, a])
	assert((bb.get("combos") as Array).size() == 1 and int(bb.get("combos")[0]["n"]) == n, "#%d %s komboyu taşımıyor" % [n, b])
	var ec: Node2D = _enemy(base + Vector2(40.0, 0.0))
	var es: Node2D = _enemy(base + Vector2(70.0, 10.0))
	var e3: Node2D = _enemy(base + Vector2(55.0, -25.0))
	var ef: Node2D = _enemy(base + Vector2(150.0, 0.0))
	await get_tree().physics_frame
	var st: RefCounted = Runtime.state(ba)
	var now: int = Time.get_ticks_msec()
	ba.call("el", es, "burn", ba.call("elem", {"tick": 1.0, "dur": 20.0, "max_stacks": 1}))
	ba.call("el", es, "poison", ba.call("elem", {"dps": 1.0, "cap": 1.0, "dur": 20.0, "stacks": 1}))
	for beh in [ba, bb]:
		beh.call("dot_add", es, 1.0, 20.0, 1)
	st.mark(es, "dz", now + 20000)
	if n == 2:
		for e in [ec, es]:
			e.call("apply_element", "slow", {"pct": 0.3, "dur": 60.0, "chill": true})
		e3.call("apply_element", "freeze", {"dur": 60.0})
	var tags: Array = []
	_tags(Combos.spec(n), tags)
	for tg in tags:
		for e in [ec, es, e3]:
			st.mark(e, tg, now + 20000)
	var before: float = _util_sum(n)
	seed(1000 + n)
	for beh in [ba, bb]:
		Runtime.process(beh, 16.0)
	for i in range(30):
		for e in [ec, es]:
			for beh in [ba, bb]:
				beh.call("on_hit", e, 100.0, true, null)
			for beh in [ba, bb]:
				beh.call("on_hit", e, 100.0, false, null)
	for beh in [ba, bb]:
		var solo: Node2D = _enemy(base + Vector2(-60.0, 40.0 if beh == ba else -40.0))
		beh.call("on_hit", solo, 100.0, true, null)
		beh.call("on_hit", solo, 100.0, false, null)
	for beh in [ba, bb]:
		for extra in [false, true]:
			var pr: Node2D = _proj()
			beh.call("configure_projectile", pr, es, extra)
			beh.call("projectile_look", pr)
			beh.call("on_hit", es, 100.0, true, pr)
	var ctx: Dictionary = {"t": es, "victims": [ec, es, e3], "pos": es.global_position, "dir": Vector2.RIGHT, "dmg": 100.0,
		"end": es.global_position, "r": 60.0, "rcp": p, "amount": 10.0, "on": true, "dur": 1.0}
	for beh in [ba, bb]:
		for i in range(10):
			for ev in EVENTS:
				Runtime.emit(beh, ev, ctx)
		for i in range(15):
			Runtime.after_fire(beh, es, false)
	for w in [_weapon(p, a), _weapon(p, b)]:
		if int(w.get("max_ammo")) > 0:
			w.set("is_reloading", true)
	for beh in [ba, bb]:
		beh.combo_mem["lf"] = Time.get_ticks_msec()
		Runtime.speed(beh)
		for i in range(20):
			Runtime.owner_damaged(beh, 10.0, ec)
			Runtime.owner_damaged(beh, 10.0, ef)
		Runtime.on_event(beh, "combo_death", {"pos": es.global_position, "ns": [n]})
		for m in Combos.spec(n).get("tm", []):
			Runtime.trait_dmg(beh, str(m["kind"]), es, 100.0)
		for m in Combos.spec(n).get("add", []):
			Runtime.trait_add(beh, str(m["key"]), es)
		Runtime.modify(beh, 100.0, ec)
		Runtime.modify(beh, 100.0, es)
	for w in [_weapon(p, a), _weapon(p, b)]:
		w.set("is_reloading", false)
	assert(_util_sum(n) > before, "#%d %s çalışmadı (BU OYUNDA sayacı boş)" % [n, str(r["name"])])
	_end()
	await get_tree().process_frame


func _sweep(lo: int, hi: int) -> void:
	for n in range(lo, hi + 1):
		await _exercise(n)


func test_combos_001_035_all_trigger() -> void:
	await _sweep(1, 35)


func test_combos_036_070_all_trigger() -> void:
	await _sweep(36, 70)


func test_combos_071_105_all_trigger() -> void:
	await _sweep(71, 105)


func test_combos_106_140_all_trigger() -> void:
	await _sweep(106, 140)


func test_combos_141_175_all_trigger() -> void:
	await _sweep(141, 175)


func test_combos_176_210_all_trigger() -> void:
	await _sweep(176, 210)


func test_real_swing_fires_rifle_and_next_bonus_is_single_use() -> void:
	var p: Node2D = _begin(["uzunkilic", "tufek"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var es: Array = []
	for off in [Vector2(30.0, 0.0), Vector2(34.0, 12.0), Vector2(36.0, -12.0)]:
		es.append(_enemy(base + off))
	await get_tree().physics_frame
	var before: float = _util_sum(113)
	_weapon(p, "uzunkilic").call("_melee_strike", es[0], (es[0] as Node2D).global_position, true, 100.0, false, 0.0)
	assert(_util_sum(113) > before, "Düello: 3 düşmana değen savuruş Tüfek'i ateşletir")
	_end()
	var p2: Node2D = _begin(["dagger", "boomerang"])
	var e: Node2D = _enemy(Vector2(3000.0, 3000.0))
	await get_tree().physics_frame
	Runtime.emit(_beh(p2, "dagger"), "burst", {"t": e, "pos": e.global_position})
	var bb: Node = _beh(p2, "boomerang")
	assert(is_equal_approx(float(Runtime.modify(bb, 100.0, e)), 150.0), "sonraki atış +%50")
	assert(is_equal_approx(float(Runtime.modify(bb, 100.0, e)), 100.0), "bonus tek seferlik")
	_end()


func _projectiles() -> Array:
	return get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and "direction" in c and "source_weapon" in c)


func _areas(kind: String) -> Array:
	return get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.has_method("_process_blade") and str(c.get("kind")) == kind)


func _lost(list: Array) -> int:
	return list.filter(func(e: Node) -> bool: return float(e.get("health")) < ENEMY_HP).size()


func test_ring_fire_covers_all_directions() -> void:
	var p: Node2D = _begin(["yinyang", "makineli"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e: Node2D = _enemy(base + Vector2(120.0, 0.0))
	await get_tree().physics_frame
	for w in p.owned_weapon_nodes:
		w.set_process(false)
		w.set_physics_process(false)
	var quads: Dictionary = {}
	Runtime.emit(_beh(p, "yinyang"), "yin_shield", {"rcp": p, "amount": 10.0})
	for i in range(40):
		await get_tree().physics_frame
		for pr in _projectiles():
			var d: Vector2 = Vector2(pr.get("direction"))
			quads[int(round(d.angle() / (TAU / 10.0)))] = true
	assert(quads.size() >= 8, "Sakin Tetik: mermiler her yöne çıkar: %s" % str(quads.keys()))
	assert(is_instance_valid(e))
	_end()


func test_combo_shotgun_fires_full_volley() -> void:
	var p: Node2D = _begin(["boomerang", "pompali"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	_enemy(base + Vector2(90.0, 0.0))
	await get_tree().physics_frame
	for w in p.owned_weapon_nodes:
		w.set_process(false)
		w.set_physics_process(false)
	var before: int = _projectiles().size()
	_weapon(p, "boomerang").call("enchant_on_boomerang_caught", _proj())
	assert(_projectiles().size() - before >= 6, "Pompalı tek saçma değil bütün atışı yapar: %d" % (_projectiles().size() - before))
	_end()


func test_domino_knocks_several_enemies() -> void:
	var p: Node2D = _begin(["tabanca", "topuz"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var es: Array = []
	for i in range(6):
		es.append(_enemy(base + Vector2(60.0 + 45.0 * float(i), 0.0)))
	await get_tree().physics_frame
	for w in p.owned_weapon_nodes:
		w.set_process(false)
		w.set_physics_process(false)
	_beh(p, "tabanca").call("on_hit", es[0], 1.0, true, null)
	_beh(p, "topuz").call("on_hit", es[0], 1.0, true, null)
	await get_tree().create_timer(0.9).timeout
	assert(_lost(es) >= 4, "Ezik Zırh: bilardo zinciri en az 4 düşmana değer: %d" % _lost(es))
	_end()


func test_weak_spot_bomb_stores_damage_and_explodes() -> void:
	var p: Node2D = _begin(["dagger", "tufek"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e: Node2D = _enemy(base + Vector2(40.0, 0.0))
	var near: Node2D = _enemy(base + Vector2(80.0, 0.0))
	await get_tree().physics_frame
	for w in p.owned_weapon_nodes:
		w.set_process(false)
		w.set_physics_process(false)
	_beh(p, "tufek").call("on_hit", e, 1.0, true, null)
	_beh(p, "dagger").call("on_hit", e, 1.0, true, null)
	assert((Runtime.state(_beh(p, "dagger")).get("bombs") as Dictionary).size() == 1)
	_beh(p, "tufek").call("on_hit", e, 10.0, true, null)
	assert(is_equal_approx(float(near.health), ENEMY_HP), "henüz patlamadı")
	await get_tree().create_timer(1.2).timeout
	var ap: float = float(_beh(p, "tufek").call("ap"))
	assert(ENEMY_HP - float(near.health) > ap * 0.5, "Zayıf Nokta 1 sn sonra çevresine patlar: %s" % (ENEMY_HP - float(near.health)))
	assert((Runtime.state(_beh(p, "dagger")).get("bombs") as Dictionary).is_empty())
	_end()


func test_thrown_weapon_icons_fly_and_hit_once() -> void:
	var p: Node2D = _begin(["mizrak", "kalkan"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e: Node2D = _enemy(base + Vector2(60.0, 0.0))
	await get_tree().physics_frame
	for w in p.owned_weapon_nodes:
		w.set_process(false)
		w.set_physics_process(false)
	Runtime.emit(_beh(p, "kalkan"), "bash", {"t": e, "pos": e.global_position, "dir": Vector2.RIGHT, "victims": []})
	var bl: Array = _areas("blade")
	assert(bl.size() == 3, "Falanks 3 mızrak: %d" % bl.size())
	assert(bl[0].get("_icon") is Sprite2D, "mızraklar gerçek mızrak görseliyle uçar")
	await get_tree().create_timer(0.7).timeout
	var ap: float = float(_beh(p, "kalkan").call("ap"))
	var lost: float = ENEMY_HP - float(e.health)
	assert(lost > 0.0 and lost <= ap * 0.5 * 2.0, "üç mızrak aynı düşmana bir kez vurur: %s" % lost)
	_end()


func test_orbit_chakrams_and_falling_spears() -> void:
	var p: Node2D = _begin(["boomerang", "yinyang"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	await get_tree().physics_frame
	Runtime.emit(_beh(p, "yinyang"), "yin_shield", {"rcp": p, "amount": 10.0})
	assert(_areas("orbit_blade").size() == 2, "Dönen Denge 2 çakram")
	assert(_areas("orbit_blade")[0].get("_icon") is Sprite2D)
	for a in _areas("orbit_blade"):
		a.queue_free()
	_end()
	var p2: Node2D = _begin(["mizrak", "yinyang"])
	p2.global_position = base
	var e: Node2D = _enemy(base + Vector2(100.0, 0.0))
	await get_tree().physics_frame
	for w in p2.owned_weapon_nodes:
		w.set_process(false)
		w.set_physics_process(false)
	Runtime.emit(_beh(p2, "yinyang"), "yin_shield", {"rcp": p2, "amount": 10.0})
	await get_tree().create_timer(0.5).timeout
	assert(float(e.health) < ENEMY_HP, "Kutsal Mızrak düştüğü yere vurur")
	_end()


func test_bone_arrows_match_real_arrow_size() -> void:
	var p: Node2D = _begin(["yay", "topuz"])
	p.global_position = Vector2(3000.0, 3000.0)
	var e: Node2D = _enemy(p.global_position + Vector2(120.0, 0.0))
	await get_tree().physics_frame
	var w: Node = _weapon(p, "yay")
	w.call("fire_enchant_shot", e, 0.0, 1.0)
	var real: float = 0.0
	for pr in _projectiles():
		real = absf((pr.get_node("Bullet") as Node2D).global_scale.x)
	var look: Dictionary = Runtime.icon_look(_beh(p, "topuz"), "yay")
	assert(real > 0.0 and absf(float(look["icon_scale"]) - real) < real * 0.05, "ok boyu gerçek okla aynı: %s / %s" % [look["icon_scale"], real])
	_end()


func test_no_combo_is_only_invisible_numbers() -> void:
	var silent := ["next", "haste", "counter", "ammo", "wave_sure", "tag", "mark", "shield", "fragile", "push", "slow", "extend", "amp", "heal"]
	for n in Combos.FX:
		var kinds: Array = []
		_kinds(Combos.FX[n], kinds)
		var loud: Array = kinds.filter(func(k: String) -> bool: return not silent.has(k) and not ["need", "near", "far", "still", "flat", "guard", "touch", "arm"].has(k))
		assert(not loud.is_empty(), "#%d %s yalnız görünmez sayı: %s" % [n, str(Combos.row(int(n))["name"]), str(kinds)])


func _kinds(v: Variant, out: Array) -> void:
	if v is Dictionary:
		if v.has("k"):
			out.append(str(v["k"]))
		for k in v:
			_kinds(v[k], out)
	elif v is Array:
		for x in v:
			_kinds(x, out)


func test_real_boomerang_return_refills_pistol() -> void:
	var p: Node2D = _begin(["boomerang", "tabanca"])
	var tw: Node = _weapon(p, "tabanca")
	tw.set("current_ammo", 0)
	_weapon(p, "boomerang").call("enchant_on_boomerang_caught", _proj())
	assert(int(tw.get("current_ammo")) == 3, "Sekmeli Kurşun: Çakram dönünce Tabanca'ya 3 mermi: %d" % int(tw.get("current_ammo")))
	_weapon(p, "boomerang").call("enchant_on_boomerang_caught", _proj())
	assert(int(tw.get("current_ammo")) == 3, "2 sn bekleme")
	_end()


func test_real_explosion_refills_pistol() -> void:
	var p: Node2D = _begin(["fisek", "tabanca"])
	var tw: Node = _weapon(p, "tabanca")
	tw.set("current_ammo", 0)
	_weapon(p, "fisek").call("enchant_on_explode", _proj(), Vector2(3000.0, 3000.0))
	assert(int(tw.get("current_ammo")) == int(tw.get("max_ammo")), "Barut Kokusu: patlama Tabanca'yı doldurur")
	_end()


func test_real_reload_guard_and_speed() -> void:
	var p: Node2D = _begin(["kalkan", "tabanca"])
	var tw: Node = _weapon(p, "tabanca")
	var kb: Node = _beh(p, "kalkan")
	assert(is_equal_approx(float(Runtime.owner_damaged(kb, 100.0, null)), 100.0), "doldurmuyorken siper yok")
	tw.set("current_ammo", 0)
	tw.call("_start_reload")
	assert(bool(tw.get("is_reloading")))
	assert(is_equal_approx(float(Runtime.owner_damaged(kb, 100.0, null)), 65.0), "Siper: Tabanca doldururken %35 az hasar")
	_end()
	var p2: Node2D = _begin(["tabanca", "yay"])
	var yw: Node = _weapon(p2, "yay")
	var t2: Node = _weapon(p2, "tabanca")
	var normal: float = float(yw.call("_effective_fire_wait"))
	t2.set("is_reloading", true)
	var fast: float = float(yw.call("_effective_fire_wait"))
	assert(is_equal_approx(fast, normal / 1.4), "Kovboy ve Avcı: Tabanca doldururken Yay %%40 hızlı: %s / %s" % [fast, normal])
	_end()


func test_real_seismic_pulse_bleeds_and_tags() -> void:
	var p: Node2D = _begin(["topuz", "pence"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e: Node2D = _enemy(base + Vector2(40.0, 0.0))
	await get_tree().physics_frame
	var tb: Node = _beh(p, "topuz")
	tb.call("_pulse", e.global_position)
	assert(bool(tb.call("status", e, "bleeding")), "Vahşi Kombo: sismik dalga kanatır")
	assert(Runtime.trait_add(tb, "seis_chance", e) > 0.05, "kanayana dalga ihtimali artar")
	_end()


func test_ammo_add_during_reload_advances_progress() -> void:
	var p: Node2D = _begin(["boomerang", "tabanca"])
	var pw: Node = _weapon(p, "tabanca")
	pw.set("current_ammo", 0)
	pw.call("_start_reload")
	var before: float = float(pw.get("_reload_progress"))
	_weapon(p, "boomerang").call("enchant_on_boomerang_caught", _proj())
	assert(float(pw.get("_reload_progress")) > before, "Sekmeli Kurşun: doldururken gelen mermi doldurmayı ilerletir")
	_end()


func test_combo_upgrade_card_raises_level_to_three() -> void:
	var Market: GDScript = load("res://scripts/level_market.gd")
	var p: Node2D = _begin(["tabanca", "yay"])
	GameManager.combo_levels = {}
	var saved_shards: int = GameManager.weapon_shards
	GameManager.weapon_shards = 20
	var offers: Array = Market.candidates(p)["combo"]
	assert(offers.size() == 1 and int(offers[0]["n"]) == 78, "etkin kombo için kart: %s" % str(offers))
	var e: Dictionary = offers[0]
	assert(Market.section_of(e) == "upgrades")
	assert(str(Market.describe(e, p)["name"]) == "Kovboy ve Avcı")
	assert(Market.block_reason(p, e) == "")
	var w: Node = _weapon(p, "yay")
	_weapon(p, "tabanca").set("is_reloading", true)
	var normal: float = float(w.call("_effective_fire_wait")) * 1.4
	assert(Market.buy(p, e))
	assert(GameManager.weapon_shards == 20 - 8, "Sv2 8 parçacık (madde 1231): %d" % GameManager.weapon_shards)
	assert(int(GameManager.combo_levels["78"]) == 2)
	assert(str(w.get_meta("combo_sig", "")) == "78:2", "silah yeni seviyeyle kurulur: %s" % str(w.get_meta("combo_sig", "")))
	var w2: float = float(w.call("_effective_fire_wait"))
	assert(is_equal_approx(w2, normal / 1.6), "Sv2: hız %%40 -> %%60: %s / %s" % [w2, normal])
	assert(Market.shards(e) == 12 and Market.buy(p, e) and GameManager.weapon_shards == 0, "Sv3 12 parçacık")
	assert(int(GameManager.combo_levels["78"]) == 3)
	assert(Market.block_reason(p, e) != "" and not Market.still_valid(e), "Sv3'ten sonra kart yok")
	assert((Market.candidates(p)["combo"] as Array).is_empty())
	var st: Dictionary = GameManager.capture_run_state()
	GameManager.combo_levels = {}
	GameManager.restore_run_state(st)
	assert(int(GameManager.combo_levels.get("78", 0)) == 3, "seviye kayda girer")
	GameManager.combo_levels = {}
	GameManager.weapon_shards = saved_shards
	_end()


func test_combo_level_scales_values_and_count_at_three() -> void:
	assert(is_equal_approx(Combos.param(2, {"ap": 0.6}, "ap", 3), 1.2), "Sv3 = 2 kat")
	assert(is_equal_approx(Combos.param(2, {"cd": 3.0}, "cd", 3), 3.0), "bekleme sabit")
	assert(is_equal_approx(Combos.param(2, {"count": 2}, "count", 3), 2.0), "adet sabit")
	assert(is_equal_approx(Combos.param(76, {"count": 2}, "count", 3), 3.0), "adet kombosunda Sv3 +1")
	assert(is_equal_approx(Combos.stat_delta(76, "mag_add", 1.0, 3), 2.0))
	assert(is_equal_approx(Combos.stat_delta(76, "mag_add", 1.0, 2), 1.0))
	var rows: Array = Combos.rows_for("tabanca", ["tabanca", "tufek"], {"76": 3})
	assert(int(rows[0]["lvl"]) == 3, "seviye metin anahtarla da okunur")


func test_cascade_death_chain_explodes_neighbours() -> void:
	var p: Node2D = _begin(["dagger", "lightning_staff"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e1: Node2D = _enemy(base + Vector2(40.0, 0.0), 50.0)
	var e2: Node2D = _enemy(base + Vector2(80.0, 0.0), 1.0)
	var e3: Node2D = _enemy(base + Vector2(130.0, 0.0))
	await get_tree().physics_frame
	var before: float = _util_sum(22)
	_beh(p, "lightning_staff").call("on_hit", e1, 1.0, true, null)
	_beh(p, "dagger").call("on_hit", e1, 1.0, true, null)
	var hp3: float = float(e3.health)
	e1.call("take_damage_host", 100000.0, false, 0.0, 0)
	await get_tree().create_timer(0.6).timeout
	assert(e2.get("is_dead") == true, "Statik Yük: ölen düşmanın patlaması komşuyu öldürür")
	assert(float(e3.health) < hp3, "patlamada ölen komşu da patlar: %s / %s" % [e3.health, hp3])
	assert(_util_sum(22) > before, "zincir BU OYUNDA sayacına yazar")
	_end()


func test_ice_staff_combos_all_slow_or_freeze() -> void:
	for n in range(1, 21):
		var r: Dictionary = Combos.row(n)
		assert(str(r["a"]) == "buz_asasi", "#%d buz asası kombosu" % n)
		var txt: String = str(Combos.spec(n))
		if n == 2:
			assert(str(Combos.row(2)["name"]) == "Uyumsuzluk" and str(Combos.spec(2)["pair"]["k"]) == "discord", "#2 Uyumsuzluk: buzu yok edip vurur")
			continue
		assert(txt.contains("freeze"), "#%d %s dondurma içermeli" % [n, str(r["name"])])


func test_ice_combo_freeze_area_freezes_group_once_and_spares_far() -> void:
	var p: Node2D = _begin(["buz_asasi", "topuz"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e1: Node2D = _enemy(base + Vector2(60.0, 0.0))
	var e2: Node2D = _enemy(base + Vector2(100.0, 20.0))
	var far: Node2D = _enemy(base + Vector2(400.0, 0.0))
	await get_tree().physics_frame
	var tb: Node = _beh(p, "topuz")
	var pair: Dictionary = Combos.spec(13)["pair"]
	assert(str(pair["k"]) == "freeze_area")
	var ctx: Dictionary = {"t": e1, "pos": e1.global_position}
	var st: RefCounted = Runtime.state(tb)
	Runtime._act_one(tb, st, 13, 1, pair, ctx, Time.get_ticks_msec())
	assert(bool(e1.get("is_frozen")) and bool(e2.get("is_frozen")), "alandaki herkes donar")
	assert(is_equal_approx(float(e1.get("_freeze_timer")), 1.2), "Sv1 donma 1,2 sn")
	assert(not bool(far.get("is_frozen")), "uzaktaki donmaz")
	assert(is_equal_approx(float(e1.get("_slow_percent")), 0.3), "donmayla birlikte %30 yavaşlatır")
	e1.set("_freeze_timer", 0.5)
	Runtime._act_one(tb, st, 13, 1, pair, ctx, Time.get_ticks_msec())
	assert(is_equal_approx(float(e1.get("_freeze_timer")), 0.5), "donukken süre yenilenmez (kilit)")
	_end()


func test_ice_combo_pellet_freeze_chance_and_chain_modifier() -> void:
	var p: Node2D = _begin(["buz_asasi", "pompali"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e1: Node2D = _enemy(base + Vector2(60.0, 0.0))
	await get_tree().physics_frame
	var pb: Node = _beh(p, "pompali")
	var st: RefCounted = Runtime.state(pb)
	var fz: Dictionary = {}
	for h in Combos.spec(19)["hit"]:
		if str(h["k"]) == "freeze":
			fz = h
	assert(not fz.is_empty() and float(fz["dur"]) > 0.0)
	Runtime._act_one(pb, st, 19, 1, fz, {"t": e1, "pos": e1.global_position}, Time.get_ticks_msec())
	assert(bool(e1.get("is_frozen")), "saçma dondurur")
	_end()


func test_discord_removes_ice_and_hits_only_ice_affected() -> void:
	var p: Node2D = _begin(["buz_asasi", "fire_staff"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var slowed: Node2D = _enemy(base + Vector2(60.0, 0.0))
	var frozen: Node2D = _enemy(base + Vector2(90.0, 20.0))
	var plain: Node2D = _enemy(base + Vector2(70.0, -30.0))
	await get_tree().physics_frame
	var fb: Node = _beh(p, "fire_staff")
	slowed.call("apply_element", "slow", {"pct": 0.3, "dur": 5.0, "chill": true})
	frozen.call("apply_element", "freeze", {"dur": 5.0})
	assert(bool(frozen.call("is_frozen_now")) and bool(slowed.call("_frost_chill_active")))
	var pair: Dictionary = Combos.spec(2)["pair"]
	Runtime._act_one(fb, Runtime.state(fb), 2, 1, pair, {"t": slowed, "pos": slowed.global_position}, Time.get_ticks_msec())
	assert(not bool(frozen.call("is_frozen_now")) and not bool(slowed.call("_frost_chill_active")), "buz etkileri yok oldu")
	assert(is_equal_approx(float(slowed.get("_slow_percent")), 0.0) and is_equal_approx(float(frozen.get("_slow_percent")), 0.0), "yavaşlatma silindi")
	var lost_slow: float = ENEMY_HP - float(slowed.health)
	var lost_frozen: float = ENEMY_HP - float(frozen.health)
	assert(lost_slow > 0.0 and lost_frozen > lost_slow * 1.4, "donmuş daha çok hasar alır: %f / %f" % [lost_frozen, lost_slow])
	assert(is_equal_approx(float(plain.health), ENEMY_HP), "buzdan etkilenmeyen vurulmaz")
	_end()


func test_second_burn_strengthens_instead_of_reapplying() -> void:
	var p: Node2D = _begin(["fire_staff", "dagger"])
	var base: Vector2 = Vector2(3000.0, 3000.0)
	p.global_position = base
	var e: Node2D = _enemy(base + Vector2(60.0, 0.0))
	await get_tree().physics_frame
	var db: Node = _beh(p, "dagger")
	Runtime.burn_or_boost(db, 21, 1, e)
	assert(bool(db.call("status", e, "burning")) and int(e.get("_burn_boost_n")) == 0, "ilk yakma normal")
	var tick0: float = float(e.get("burn_tick_damage"))
	assert(tick0 > 0.0)
	Runtime.burn_or_boost(db, 21, 1, e)
	assert(int(e.get("_burn_boost_n")) == 1 and float(e.get("burn_tick_damage")) > tick0, "yanan düşmanda yanma güçlenir")
	var tick1: float = float(e.get("burn_tick_damage"))
	Runtime.burn_or_boost(db, 21, 1, e)
	assert(int(e.get("_burn_boost_n")) == 1 and is_equal_approx(float(e.get("burn_tick_damage")), tick1), "aralık dolmadan tekrar güçlenmez")
	for i in range(8):
		e.set("_burn_boost_msec", 0)
		Runtime.burn_or_boost(db, 21, 1, e)
	assert(int(e.get("_burn_boost_n")) == Runtime.BURN_BOOST_CAP, "güçlenme sınırı")
	assert(float(e.get("burn_tick_damage")) <= tick0 * (1.0 + Runtime.BURN_BOOST_PCT * float(Runtime.BURN_BOOST_CAP)) + 0.001, "yanma gücü sınırlı")
	_end()

func test_boom_sheets_fit_the_area_and_exist() -> void:
	var boom: GDScript = load("res://scripts/combo_boom.gd")
	var runtime: GDScript = load("res://scripts/weapon_combo_runtime.gd")
	assert(is_equal_approx(boom.area_r(30.0), 30.0) and is_equal_approx(boom.area_r(65.0), 65.0) and is_equal_approx(boom.area_r(400.0), 80.0), "alan tavani")
	for sheet: String in boom.VIS:
		assert(ResourceLoader.exists("res://assets/fx/enchant/%s_frames.tres" % sheet), "sayfa yok: " + sheet)
		for r: float in [26.0, 43.0, 52.0, 64.0, 80.0]:
			var d: Dictionary = boom.data(boom.sheet_for(sheet, r), r)
			var vis: float = float(boom.VIS[str(d["sheet"])]) * (d["scale"] as Vector2).x
			assert(vis <= maxf(r * 1.12, 28.0) or not sheet.begins_with("kb_"), "gorsel alandan buyuk: %s r%d" % [sheet, int(r)])
	for pair: Array in [[runtime.FIRE, "kb_ates"], [runtime.ARC, "kb_mor"], [runtime.VOLT, "kb_volt"], [runtime.LIGHT, "kb_isik"]]:
		assert(boom.color_sheet(pair[0]) == pair[1], "renk eslesmesi: " + str(pair[1]))


func test_combos_do_not_use_the_old_line_blasts() -> void:
	var re := RegEx.create_from_string("\"(kinetic_blast|fault_blast|mini_pop|cosmic_blast|air_ring|charged_shock|void_collapse|zeus_burst)\"")
	for path: String in ["res://scripts/weapon_combos.gd", "res://scripts/weapon_combo_runtime.gd"]:
		assert(re.search(FileAccess.get_file_as_string(path)) == null, "eski cizgili patlama: " + path)
