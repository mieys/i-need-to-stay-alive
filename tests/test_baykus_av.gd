extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const GoblinScene: PackedScene = preload("res://scenes/creatures/enemy_goblin1.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const Av := preload("res://scripts/baykus_av.gd")
const Mark := preload("res://scripts/baykus_isareti.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")

const AT := Vector2(52000, 31000)
var _saved: String = ""


func _player() -> Node:
	_saved = GameManager.selected_pet
	GameManager.selected_pet = "baykus"
	var p: Node = PlayerScene.instantiate()
	p.position = AT
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	p.set_process(false)
	p.set_physics_process(false)
	_pet(p).set_process(false)
	return p


func _pet(p: Node) -> Node2D:
	return p.get_node(SimplePetScript.NODE_NAME)


func _foe(off: Vector2, hp: float) -> Node2D:
	var e: Node2D = GoblinScene.instantiate()
	e.position = AT + off
	add_child(e)
	e.max_health = hp
	e.health = hp
	return e


func _drop(p: Node, foes: Array) -> void:
	GameManager.selected_pet = _saved
	for e: Variant in foes:
		if is_instance_valid(e):
			e.queue_free()
	p.queue_free()
	await get_tree().process_frame


func _fly(sp: Node2D, sec: float) -> void:
	for i in int(sec / 0.05):
		sp._process(0.05)


func test_numbers_text_and_clips() -> void:
	assert(is_equal_approx(float(PetCatalog.stats("baykus")["crit_chance_bonus"]), 0.10), "+%10 kritik şansı")
	assert(PetCatalog.BAYKUS_EVERY == 12.0 and PetCatalog.BAYKUS_MARK_TIME == 10.0 and PetCatalog.BAYKUS_CRIT_DAMAGE == 0.30, "12 sn, 10 sn, %30")
	var d: String = PetCatalog.description("baykus")
	assert(d.contains("%10") and d.contains("12 saniyede") and d.contains("10 saniye") and d.contains("%30"), "metin sayıları")
	assert(DamageStatsScript.PET_SOURCES["baykus"] == [Av.SRC], "sayaç kaynağı")
	var sf: SpriteFrames = PetCatalog.frames("baykus")
	for c in ["idle_", "walk_", "glide_"]:
		for dir in ["down", "left", "right", "up"]:
			assert(sf.has_animation(StringName(c + dir)), c + dir)


func test_marks_strongest_after_flight() -> void:
	var p: Node = await _player()
	var weak: Node2D = _foe(Vector2(40, 0), 50.0)
	var strong: Node2D = _foe(Vector2(120, 20), 900.0)
	var far: Node2D = _foe(Vector2(900, 0), 90000.0)
	await get_tree().process_frame
	var sp: Node2D = _pet(p)
	sp.act.timer = 0.0
	var before: float = float(BalanceLogScript.util_snapshot().get(Av.SRC, {}).get("mark", 0.0))
	sp._process(0.02)
	assert(sp.act.state == Av.S.OUT and sp.act.target == strong, "menzildeki en güçlüyü seçer")
	assert(strong.owl_mark == null, "varmadan işaretlemez")
	_fly(sp, 1.3)
	assert(is_instance_valid(strong.owl_mark) and strong.owl_mark.own, "varınca işaretler")
	assert(weak.owl_mark == null and far.owl_mark == null, "yalnız biri")
	assert(float(BalanceLogScript.util_snapshot()[Av.SRC]["mark"]) == before + 1.0, "sayaç")
	_fly(sp, 2.0)
	assert(sp.act.state == Av.S.IDLE and sp.clip == "", "geri döner")
	assert(sp.global_position.distance_to(p.global_position) < 60.0, "yanına konar")
	assert(sp.act.timer > 8.0, "bekleme işler")
	await _drop(p, [weak, strong, far])


func test_elite_beats_health() -> void:
	var p: Node = await _player()
	var big: Node2D = _foe(Vector2(60, 0), 5000.0)
	var elite: Node2D = _foe(Vector2(-60, 0), 50.0)
	elite.make_elite()
	await get_tree().process_frame
	assert(_pet(p).act.pick() == elite, "elit önce gelir")
	elite.is_dead = true
	assert(_pet(p).act.pick() == big, "ölü seçilmez")
	elite.is_dead = false
	await _drop(p, [big, elite])


func test_crit_bonus_only_on_marked_and_only_crits() -> void:
	var p: Node = await _player()
	p.crit_damage_bonus = 0.5
	p.all_damage_percent = 0.0
	var e: Node2D = _foe(Vector2(60, 0), 100000.0)
	await get_tree().process_frame
	e.item_shield_hp = 0.0
	var hit := func(crit: bool) -> float:
		var h: float = e.health
		BalanceLogScript.tag(&"w:test_baykus")
		e.take_damage(200.0, crit)
		return h - e.health
	var plain: float = hit.call(true)
	var plain_normal: float = hit.call(false)
	Mark.put(e, true)
	var s0: float = float(BalanceLogScript.dealt_snapshot().get(Av.SRC, [0.0])[0])
	var w0: float = float(BalanceLogScript.dealt_snapshot()["w:test_baykus"][0])
	var marked: float = hit.call(true)
	assert(is_equal_approx(marked, plain * 2.3 / 2.0), "x2,0 kritik x2,3 olur: %f / %f" % [marked, plain])
	assert(is_equal_approx(hit.call(false), plain_normal), "kritik olmayan değişmez")
	var snap: Dictionary = BalanceLogScript.dealt_snapshot()
	assert(is_equal_approx(float(snap[Av.SRC][0]) - s0, 30.0), "yalnız fazlası baykuşa yazılır")
	assert(is_equal_approx(float(snap["w:test_baykus"][0]) - w0, 400.0), "silahın payı değişmez")
	await _drop(p, [e])


func test_ally_mark_boosts_but_not_credited() -> void:
	var p: Node = await _player()
	var e: Node2D = _foe(Vector2(60, 0), 100000.0)
	await get_tree().process_frame
	Mark.put(e, false)
	var s0: float = float(BalanceLogScript.dealt_snapshot().get(Av.SRC, [0.0])[0])
	var h: float = e.health
	e.take_damage(150.0, true)
	assert(h - e.health > 150.0, "arkadaşın işareti de çalışır")
	assert(is_equal_approx(float(BalanceLogScript.dealt_snapshot().get(Av.SRC, [0.0])[0]), s0), "kendi baykuşuna yazılmaz")
	await _drop(p, [e])


func test_mark_expires_and_blinks() -> void:
	var p: Node = await _player()
	var e: Node2D = _foe(Vector2(60, 0), 1000.0)
	var m: Node2D = Mark.put(e, true)
	m._process(5.0)
	assert(e.owl_mark == m and Mark.put(e, true) == m and m.t < 1.0, "yeniden işaret süreyi yeniler, ikinci göz çıkmaz")
	m._process(9.0)
	assert(e.owl_mark == m, "10 sn dolmadan bitmez")
	m._process(1.5)
	assert(e.owl_mark == null and m.is_queued_for_deletion(), "süre bitince gider")
	assert(Mark.frame_at(0.0, 0.0) == Mark.SHUT and Mark.frame_at(0.3, 0.0) == Mark.OPEN and Mark.frame_at(0.3, 0.1) == Mark.BRIGHT, "göz kareleri")
	assert(Mark.frame_at(Mark.BLINK_EVERY * 0.5, 0.0) == Mark.SHUT, "kırpar")
	await _drop(p, [e])


func test_dead_target_retries_soon() -> void:
	var p: Node = await _player()
	var e: Node2D = _foe(Vector2(120, 0), 900.0)
	await get_tree().process_frame
	var sp: Node2D = _pet(p)
	sp.act.timer = 0.0
	sp._process(0.02)
	assert(sp.act.state == Av.S.OUT, "kalktı")
	e.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_fly(sp, 3.0)
	assert(sp.act.state == Av.S.IDLE and sp.act.timer < 1.1, "hedef ölünce kısa sürede yeniden dener")
	await _drop(p, [])


func test_remote_player_marks_same_creature() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	rp.global_position = AT + Vector2(0, 4000)
	var e: Node2D = _foe(Vector2(80, 4000), 500.0)
	await get_tree().process_frame
	rp.simple_pet_act("baykus", Av.ACT_HUNT, e.global_position, 0.0)
	var sp: Node2D = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.is_puppet and sp.act.state == Av.S.OUT, "kukla da uçar")
	sp.set_process(false)
	_fly(sp, 1.3)
	assert(is_instance_valid(e.owl_mark) and not e.owl_mark.own, "diğer ekranda da göz çıkar")
	rp.queue_free()
	e.queue_free()
	await get_tree().process_frame
