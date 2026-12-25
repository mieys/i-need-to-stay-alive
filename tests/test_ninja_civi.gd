extends Node

const CiviMath := preload("res://scripts/ninja_civi_math.gd")
const Field: GDScript = preload("res://scripts/ninja_civi_field.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const ProjScene: PackedScene = preload("res://scenes/ninja_civi_projectile.tscn")
const AT := Vector2(4000.0, 4000.0)

var _prev: Node = null
var _saved: Array = []


func _foe(pos: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.set("max_health", 600000.0)
	e.set("health", 600000.0)
	return e


func _begin() -> void:
	_prev = get_tree().current_scene
	get_tree().current_scene = self
	_saved = GameManager.owned_weapons.duplicate(true)


func _end() -> void:
	for c in get_children():
		c.free()
	GameManager.owned_weapons = _saved
	get_tree().current_scene = _prev


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"damage": 100.0, "crit": false, "pen": 0.0, "weapon": null, "life": 12.0, "uses": 1, "slow": 0.35,
		"slow_dur": 2.0, "wait_bonus": 0.0, "tint": Color.WHITE, "seed": 7}
	d.merge(extra, true)
	return d


func _field(owner_node: Node2D, puppet: bool = false) -> Node2D:
	return Field.field_for(get_tree(), owner_node, puppet)


func _anchor() -> Node2D:
	var a := Node2D.new()
	add_child(a)
	a.global_position = AT
	return a


func test_wired_everywhere() -> void:
	assert(WeaponCatalog.KEYS.has("civi") and not WeaponCatalog.MELEE_KEYS.has("civi"))
	assert(WeaponCatalog.display_name("civi") == "Ninja Çivisi" and WeaponCatalog.icon("civi").get_size() == Vector2(32, 32))
	assert(WeaponCatalog.base_ap_pct("civi") == 55)
	assert(WeaponTraits.trait_of("civi") == "civi_tuzagi")
	assert(WeaponTierArt.key_from_scene("res://scenes/weapon_civi.tscn") == "civi")
	var w: Node2D = (load("res://scenes/weapon_civi.tscn") as PackedScene).instantiate()
	add_child(w)
	assert(is_equal_approx(float(w.get("card_damage_bonus_ratio")), 0.55))
	assert(absf(float(w.call("_effective_fire_wait")) - 2.4) < 0.01, "2,4 sn'de bir atış")
	assert(absf(float(w.get("attack_range")) - 175.0) < 0.5, "menzil 175")
	w.free()
	var texts: String = str(WeaponTraits.DEFS["civi_tuzagi"])
	assert(not texts.contains("ölen") and not texts.contains("sıçra"), "ölen yaratıktan çivi saçılmaz (kullanıcı)")


func test_layout_is_shared_by_seed() -> void:
	var a: PackedVector2Array = CiviMath.band(AT, AT + Vector2(120, 0), 14, 99)
	assert(a.size() == 14 and a == CiviMath.band(AT, AT + Vector2(120, 0), 14, 99), "aynı tohum = aynı dizilim (çok oyunculu)")
	assert(a != CiviMath.band(AT, AT + Vector2(120, 0), 14, 100), "her avuç rastgele")
	for p in a:
		assert(absf(p.x - AT.x - 120.0) <= CiviMath.BAND_HALF_DEPTH + 0.1 and absf(p.y - AT.y) <= CiviMath.BAND_HALF_WIDTH + 0.1)
	for p in CiviMath.ring(AT, 20, 5):
		assert(p.distance_to(AT) >= CiviMath.RING_IN * CiviMath.GROUND_Y - 0.1 and p.distance_to(AT) <= CiviMath.RING_OUT + 0.1)


func test_nail_waits_then_hits_once_and_slows() -> void:
	_begin()
	var o: Node2D = _anchor()
	var f: Node2D = _field(o)
	f.call("throw_nails", AT, PackedVector2Array([AT + Vector2(100, 0)]), _shot())
	await _wait(1.2)
	assert((f.get("nails") as Array).size() == 1 and int(f.get("steps")) == 0, "basılmadıkça yerde bekler")
	var e: Node2D = _foe(AT + Vector2(100, 0))
	await _wait(0.4)
	assert(is_equal_approx(600000.0 - float(e.get("health")), 100.0), "tek çivi tek hasar: %s" % (600000.0 - float(e.get("health"))))
	assert(float(e.get("_slow_percent")) >= 0.35, "yavaşlar")
	assert((f.get("nails") as Array).is_empty(), "ilk basana batıp biter")
	_end()


func test_two_uses_need_two_creatures() -> void:
	_begin()
	var f: Node2D = _field(_anchor())
	var a: Node2D = _foe(AT + Vector2(100, 0))
	f.call("throw_nails", AT, PackedVector2Array([AT + Vector2(100, 0)]), _shot({"uses": 2}))
	await _wait(1.0)
	assert(is_equal_approx(600000.0 - float(a.get("health")), 100.0), "aynı yaratığa bir kez batar")
	assert((f.get("nails") as Array).size() == 1)
	var b: Node2D = _foe(AT + Vector2(104, 0))
	await _wait(0.4)
	assert(is_equal_approx(600000.0 - float(b.get("health")), 100.0) and (f.get("nails") as Array).is_empty())
	_end()


func test_wait_bonus_and_puppet() -> void:
	_begin()
	var f: Node2D = _field(_anchor())
	f.call("throw_nails", AT, PackedVector2Array([AT + Vector2(100, 0)]), _shot({"wait_bonus": 0.5}))
	await _wait(0.8)
	for n in f.get("nails"):
		n.age = 3.1
	var e: Node2D = _foe(AT + Vector2(100, 0))
	await _wait(0.4)
	assert(is_equal_approx(600000.0 - float(e.get("health")), 150.0), "Pusu: %50 fazla")
	var before: float = float(e.get("health"))
	var other := Node2D.new()
	add_child(other)
	other.global_position = AT
	var p: Node2D = _field(other, true)
	assert(p != f, "her oyuncunun kendi çivi yöneticisi")
	p.call("throw_nails", AT, PackedVector2Array([AT + Vector2(100, 0)]), _shot())
	await _wait(0.9)
	assert(is_equal_approx(float(e.get("health")), before), "uzak kopya hasar vermez")
	assert((p.get("nails") as Array).is_empty() and int(p.get("steps")) == 1, "uzakta da basılınca kaybolur")
	_end()


func test_ground_cap_drops_farthest() -> void:
	_begin()
	var o: Node2D = _anchor()
	var f: Node2D = _field(o)
	for k in 5:
		f.call("throw_nails", AT, CiviMath.band(AT, AT + Vector2(60.0 + 70.0 * float(4 - k), 0), 14, k + 1), _shot({"seed": k + 1}))
		await _wait(0.75)
	await _wait(1.0)
	var nails: Array = f.get("nails")
	assert(nails.size() <= CiviMath.MAX_ON_GROUND and nails.size() >= 20, "yerde en çok 26: %d" % nails.size())
	var far: float = 0.0
	for n in nails:
		far = maxf(far, n.at.distance_to(AT))
	assert(far < 300.0, "önce en uzaktakiler kaybolur: %s" % far)
	assert(f.get_child_count() <= 6, "çiviler ayrı düğüm değil: %d" % f.get_child_count())
	_end()


func test_real_weapon_throws_and_ring() -> void:
	_begin()
	GameManager.owned_weapons = [{"key": "civi", "level": 1}]
	EnchantDefs.ensure_trait(GameManager.owned_weapons[0])
	var p: Node2D = PlayerScene.instantiate()
	p.scale = Vector2(0.5, 0.5)
	add_child(p)
	p.global_position = AT
	await get_tree().process_frame
	for i in range((p.get("owned_weapon_nodes") as Array).size() - 1, -1, -1):
		p.call("remove_owned_weapon", i)
	assert(p.call("buy_weapon_copy", "civi", 1), "silah verilemedi")
	var w: Node = (p.get("owned_weapon_nodes") as Array).back()
	assert(is_instance_valid(w.get("enchant_behavior")), "özellik bağlı")
	var foes: Array = []
	for i in 6:
		foes.append(_foe(AT + Vector2(110.0 + 12.0 * float(i % 3), -14.0 + 14.0 * float(i / 3))))
	await _wait(0.2)
	w.call("_fire_at", foes[0])
	await _wait(1.0)
	var f: Node2D = get_node_or_null("NinjaCivi_%d" % p.get_instance_id())
	assert(f != null, "çivi yöneticisi oyuncuya bağlı")
	assert((f.get("nails") as Array).size() + int(f.get("steps")) >= CiviMath.COUNT, "9 çivi")
	var b: Node = w.get("enchant_behavior")
	assert(int(b.get("throws")) >= 1 and int(b.get("rings")) == 0)
	var stats: Dictionary = b.get("stats")
	stats["ring_every"] = 6.0
	var had: int = (f.get("nails") as Array).size() + int(f.get("steps"))
	w.call("_fire_at", foes[0])
	await _wait(1.0)
	assert(int(b.get("rings")) == 1, "Demir Çember")
	assert((f.get("nails") as Array).size() + int(f.get("steps")) >= maxi(had, CiviMath.MAX_ON_GROUND - 2), "avuç + halka, yerde 26 sınırı")
	_end()


func test_network_copy_spawns_same_nails() -> void:
	_begin()
	var o: Node2D = _anchor()
	var proj: Node2D = ProjScene.instantiate()
	add_child(proj)
	proj.global_position = AT
	proj.set("target_position", AT + Vector2(100, 0))
	proj.set_meta("network_spawned", true)
	preload("res://scripts/enchant_fx.gd").apply_projectile_look(proj, {"props": {"nail_seed": 55, "nail_count": 20, "nail_life": 9.0}})
	proj.set("player_node", o)
	await _wait(0.1)
	var f: Node2D = _field(o)
	assert(bool(f.get("puppet")) and (f.get("nails") as Array).size() == 20)
	var want: PackedVector2Array = CiviMath.band(AT, AT + Vector2(100, 0), 20, 55)
	for i in 20:
		assert((f.get("nails") as Array)[i].at.is_equal_approx(want[i]))
	_end()


func test_hand_throws_toward_the_creature() -> void:
	var toss: GDScript = preload("res://scripts/ninja_civi_toss.gd")
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(1, 1).normalized()]:
		assert((toss.offset(toss.PULL, d) as Vector2).dot(d) < -8.0, "önce geri çekilir")
		assert((toss.offset(toss.RELEASE, d) as Vector2).dot(d) > 20.0, "yaratığa doğru savrulur")
		assert((toss.fingers(toss.RELEASE, d) as Vector2).is_equal_approx(d), "parmaklar hedefi gösterir")
		assert((toss.offset(toss.TOTAL, d) as Vector2).length() < 0.01, "yerine döner")
	_begin()
	var host := Node2D.new()
	add_child(host)
	var icon := Sprite2D.new()
	host.add_child(icon)
	for crit: bool in [false, true]:
		var tw: Tween = WeaponCritAnim.play_ranged(host, icon, "civi", Vector2.LEFT, Vector2.ZERO, Vector2.ONE, 10.0) if crit \
			else WeaponJuice.ranged_recoil(host, icon, "civi", Vector2.LEFT, Vector2.ZERO, Vector2.ONE, 10.0)
		var low: float = 0.0
		while tw.is_valid():
			low = minf(low, icon.position.x)
			await get_tree().process_frame
		assert(low < -20.0, "normal ve kritik atış aynı hareketi yapar: %s" % low)
		assert(icon.position.length() < 0.01 and icon.scale.is_equal_approx(Vector2.ONE), "sonunda yerinde")
	_end()


func test_nails_leave_from_the_moving_hand() -> void:
	_begin()
	var o: Node2D = _anchor()
	var f: Node2D = _field(o)
	f.call("throw_nails", AT, PackedVector2Array([AT + Vector2(150, 0)]), _shot({"delay": 0.15}))
	o.global_position = AT + Vector2(12, 0)
	assert((f.get("nails") as Array)[0].t < -0.1, "el savrulana kadar çivi çıkmaz")
	await _wait(0.3)
	assert((f.get("nails") as Array)[0].from.is_equal_approx(AT + Vector2(12, 0)), "yürürken de elden çıkar")
	_end()


func test_creature_flinches_then_limps_and_recovers() -> void:
	_begin()
	var f: Node2D = _field(_anchor())
	var e: Node2D = _foe(AT + Vector2(100, 0))
	var spr: Sprite2D = e.get("frame_sprite")
	var rest: Vector2 = spr.position
	f.call("throw_nails", AT, PackedVector2Array([AT + Vector2(100, 0)]), _shot({"slow_dur": 1.0}))
	var top: float = 0.0
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:
		top = maxf(top, rest.y - spr.position.y)
		await get_tree().process_frame
	assert(top > 2.0, "basınca irkilip sıçrar: %s" % top)
	await _wait(1.0)
	assert(spr.position.is_equal_approx(rest) and is_zero_approx(spr.rotation) and not e.has_meta("civi_limp"), "yavaşlama bitince düzelir")
	f.call("throw_nails", AT, PackedVector2Array([AT + Vector2(100, 0)]), _shot())
	await _wait(0.65)
	assert(e.has_meta("civi_limp"))
	f.free()
	assert(spr.position.is_equal_approx(rest) and not e.has_meta("civi_limp"), "çivi yöneticisi silinirse yaratık eğri kalmaz")
	var walk: Array = []
	for i in 20:
		walk.append(CiviMath.limp_pose(1.0, float(i) / 20.0, 1.0).x)
	assert(walk.max() > 3.5 and walk.min() == 0.0 and CiviMath.limp_pose(1.0, 0.25, 0.0) == Vector2.ZERO, "yürürken seker, dururken sekmez")
	_end()
