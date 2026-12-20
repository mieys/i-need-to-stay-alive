extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const CatScript := preload("res://scripts/dovuscu_kedi_pet.gd")
const S := CatScript.S


class Foe extends Node2D:
	var is_dead := false
	var is_boss := false
	var _body_radius := 10.0
	var taken: Array = []
	var pushed := 0

	func take_damage(a: float, _crit: bool = false, _k: float = 0.0, _b: bool = false) -> void:
		taken.append(a)

	func apply_skill_push(d: Vector2, l: float, _u: bool = false) -> void:
		assert(absf(d.y) < 0.001 and l > 0.0, "hep yana iter")
		pushed += 1

	func total() -> float:
		var t: float = 0.0
		for a: float in taken:
			t += a
		return t


class Owner extends Node2D:
	var max_health := 100.0
	var damage_bonus := 100.0
	var is_dead := false
	var peer_id := 7
	var velocity := Vector2.ZERO


var _nodes: Array = []


func _keep(n: Node) -> Node:
	add_child(n)
	_nodes.append(n)
	return n


func _foe(at: Vector2) -> Foe:
	var f := Foe.new()
	f.add_to_group("enemies")
	_keep(f)
	f.global_position = at
	return f


func _cat(puppet: bool = false) -> Array:
	var o: Owner = _keep(Owner.new())
	o.global_position = Vector2(9000, 9000)
	var c: Node2D = CatScript.new()
	_keep(c)
	c.set_process(false)
	c.setup(o, puppet)
	return [o, c]


func _run(c: Node2D, sec: float) -> void:
	for i in range(int(round(sec * 60.0))):
		c._process(1.0 / 60.0)


func _clean() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func test_frames_icon_and_description() -> void:
	var sf: SpriteFrames = PetCatalog.frames("dovuscu")
	assert(sf != null and PetCatalog.icon("dovuscu") != null, "kedi kareleri ve ikonu")
	assert(sf.get_frame_count(&"kare") == 60, "10x6 ızgaranın 60 hücresi")
	for m: String in CatScript.MOVES:
		for f: Array in CatScript.MOVES[m]["fr"]:
			assert(int(f[0]) >= 0 and int(f[0]) < 60, "%s hücresi" % m)
	assert(CatScript.MOVE_NAMES.size() <= 16 and CatScript.MOVES["combo"]["fr"].size() <= 16, "ağ kodundaki 4 bitlik alanlar yeter")
	assert(not PetCatalog.is_simple("dovuscu") and PetCatalog.is_valid("dovuscu"), "kendi betiği olan evcil")
	var d: String = PetCatalog.description("dovuscu")
	var hit: int = int(round(PetCatalog.DOVUSCU_HIT_RATIO * 100.0))
	var pounce: int = int(round((CatScript.BIG_MULT + CatScript.move_total_ratio("combo")) * PetCatalog.DOVUSCU_HIT_RATIO * 100.0))
	assert(d.contains("%%%d'" % hit) and d.contains("%%%d'" % pounce), "açıklamadaki sayılar tabloyla aynı: %d / %d" % [hit, pounce])


func test_every_hit_frame_has_its_own_sound() -> void:
	var used: Dictionary = {"ucan_tekme": true}
	for move: String in CatScript.MOVE_NAMES:
		var fr: Array = CatScript.MOVES[move]["fr"]
		for i in fr.size():
			if (fr[i] as Array).size() < 3:
				continue
			var key: String = CatScript.sound_key(move, i)
			assert(CatScript.SOUNDS.has(key), "ses yok: %s kare %d" % [move, i])
			used[key] = true
	assert(used.size() == CatScript.SOUNDS.size(), "kullanilmayan ses var: %s" % str(used.keys()))


func test_player_spawns_cat_beside_itself() -> void:
	var saved: String = GameManager.selected_pet
	GameManager.selected_pet = "dovuscu"
	var p: Node = _keep(PlayerScene.instantiate())
	await get_tree().process_frame
	await get_tree().process_frame
	var c: Variant = p.get("dovuscu_pet")
	assert(is_instance_valid(c) and (c as Node).get_parent() == self, "kedi oyuncunun yanında doğar")
	assert(not (c as Node).is_in_group("player_allies"), "yaratıklar kediyi hedef almaz")
	assert(p.has_method("on_skill_hit_enemy"), "yetenek isabeti kediye iletilir")
	GameManager.selected_pet = saved
	_clean()
	await get_tree().process_frame
	assert(not is_instance_valid(c), "sahibi gidince kedi de gider")


func _side_checks(c: Node2D, sec: float) -> Array:
	var strike_frames: int = 0
	var flies: int = 0
	var was: int = c.state
	for i in range(int(sec * 60.0)):
		c._process(1.0 / 60.0)
		if c.state == S.FLY and was != S.FLY:
			flies += 1
		was = c.state
		if c.state == S.STRIKE and c.target() != null:
			strike_frames += 1
			var t: Node2D = c.target()
			assert(absf(c.global_position.y - t.global_position.y) < 2.0, "aynı hizada vurur, dy=%.1f" % (c.global_position.y - t.global_position.y))
			assert(absf(c.global_position.x - t.global_position.x) > CatScript.REACH - 2.0, "yanında durur")
			assert(signf(t.global_position.x - c.global_position.x) == c.facing(), "hedefe döner")
	return [strike_frames, flies]


func _hit_foes(foes: Array) -> Array:
	return foes.filter(func(f: Foe) -> bool: return f.total() > 0.0)


func test_focuses_one_target_until_it_dies() -> void:
	var r: Array = _cat()
	var c: Node2D = r[1]
	var o: Node2D = r[0]
	var foes: Array = [_foe(o.global_position + Vector2(0, 40)), _foe(o.global_position + Vector2(-30, -35)),
			_foe(o.global_position + Vector2(45, 10))]
	var s: Array = _side_checks(c, 3.0)
	assert(s[0] > 60, "saldırıyor")
	var hit: Array = _hit_foes(foes)
	assert(hit.size() == 1, "tek hedefe odaklanır: %d yaratık vuruldu" % hit.size())
	var first: Foe = hit[0]
	assert(c.focus() == first, "odak ilk hedefte kalır")
	assert(s[1] == 1, "aynı hedefte atlamadan vurmayı sürdürür: %d atlayış" % s[1])
	assert(first.pushed >= 6, "her vuruşta iter: %d" % first.pushed)
	first.is_dead = true
	s = _side_checks(c, 2.0)
	hit = _hit_foes(foes)
	assert(hit.size() == 2 and c.focus() != null and c.focus() != first, "hedef ölünce sıradakine geçer")
	_clean()


func test_follow_is_smooth() -> void:
	var r: Array = _cat()
	var o: Node2D = r[0]
	var c: Node2D = r[1]
	var dt: float = 1.0 / 60.0
	o.velocity = Vector2(82.0, 0.0)
	var prev: Vector2 = c.global_position
	var prev_v: float = 0.0
	var stops: int = 0
	var max_jump: float = 0.0
	for i in range(240):
		o.global_position += o.velocity * dt
		c._process(dt)
		var v: float = prev.distance_to(c.global_position) / dt
		if i > 60 and v < 20.0:
			stops += 1
		max_jump = maxf(max_jump, absf(v - prev_v))
		prev = c.global_position
		prev_v = v
	assert(stops == 0, "yürüyen sahibin peşinden durmadan gider: %d duruş" % stops)
	assert(max_jump <= CatScript.FOLLOW_ACCEL * dt + 1.0, "hız birden sıçramaz: %.1f" % max_jump)
	var gap: float = c.global_position.distance_to(o.global_position)
	assert(gap > 15.0 and gap < 45.0 and c.global_position.x < o.global_position.x, "arkadan makul mesafede gelir: %.1f" % gap)
	assert(c.facing() > 0.0, "yürüdüğü yöne bakar")
	o.velocity = Vector2.ZERO
	_run(c, 1.5)
	assert(c.state == S.FOLLOW and not c._moving and not c._following, "sahibi durunca yavaşlayıp durur")
	assert(c.global_position.distance_to(o.global_position) < 25.0, "yanında durur")
	_clean()


func test_one_pounce_per_skill_use() -> void:
	var r: Array = _cat()
	var c: Node2D = r[1]
	var o: Node2D = r[0]
	var a: Foe = _foe(o.global_position + Vector2(60, 0))
	var b: Foe = _foe(o.global_position + Vector2(-60, 20))
	assert(not c.on_skill_hit(a, "q"), "yetenek kullanılmadan atlamaz")
	c.arm("q")
	assert(c.on_skill_hit(a, "q") and c.pounces == 1 and c.state == S.FLY, "yetenek isabetinde atlar")
	assert(not c.on_skill_hit(b, "q"), "aynı yeteneğin ikinci isabeti atlatmaz")
	c.arm("e")
	assert(c.on_skill_hit(b, "e") and c.pounces == 1, "atlarken gelen isabet kuyruğa girer")
	var t: float = 0.0
	while c.pounces < 2 and t < 5.0:
		c._process(1.0 / 60.0)
		t += 1.0 / 60.0
	assert(c.pounces == 2 and c.target() == b, "kombodan sonra sıradakine atlar")
	assert(a.total() > 0.0 and a.pushed > 0, "ilk hedef tekme + kombo yedi")
	_clean()


func test_skill_source_filter() -> void:
	var r: Array = _cat()
	var c: Node2D = r[1]
	var a: Foe = _foe(r[0].global_position + Vector2(40, 0))
	c.arm("q")
	assert(not c.on_skill_source(a, "w:tufek"), "silah vuruşu sayılmaz")
	assert(not c.on_skill_source(a, String(CatScript.SRC)), "kendi vuruşu kendini tetiklemez")
	assert(c.is_armed("q"), "yanlış kaynak hakkı yemez")
	assert(c.on_skill_source(a, "s:talon_spin"), "Q kaynağı Q hakkını kullanır")
	_clean()


func test_pounce_damage_matches_table() -> void:
	var r: Array = _cat()
	var c: Node2D = r[1]
	var a: Foe = _foe(r[0].global_position + Vector2(50, 0))
	c.arm("r")
	c.on_skill_hit(a, "r")
	var t: float = 0.0
	while (c.state == S.FLY or c.state == S.STRIKE) and t < 4.0:
		c._process(1.0 / 60.0)
		t += 1.0 / 60.0
	var want: float = 100.0 * PetCatalog.DOVUSCU_HIT_RATIO * (CatScript.BIG_MULT + CatScript.move_total_ratio("combo"))
	assert(absf(a.total() - want) < 0.5, "atlama toplamı %.1f, beklenen %.1f" % [a.total(), want])
	var hits: int = 1
	for f: Array in CatScript.MOVES["combo"]["fr"]:
		if f.size() > 2:
			hits += 1
	assert(a.pushed == hits, "iniş tekmesi ve her kombo vuruşu iter: %d/%d" % [a.pushed, hits])
	_clean()


func test_combo_continues_on_neighbour() -> void:
	var r: Array = _cat()
	var c: Node2D = r[1]
	var a: Foe = _foe(r[0].global_position + Vector2(50, 0))
	var b: Foe = _foe(r[0].global_position + Vector2(50, 30))
	c.arm("q")
	c.on_skill_hit(a, "q")
	var t: float = 0.0
	while not (c.state == S.STRIKE and c._mi >= 3) and t < 3.0:
		c._process(1.0 / 60.0)
		t += 1.0 / 60.0
	a.is_dead = true
	_run(c, 0.05)
	assert(c.chains == 1 and c.target() == b and c.pounces == 1, "hedef ölünce kombo yanındakinde sürer")
	_run(c, 1.2)
	assert(b.total() > 0.0, "komboyu yeni hedefte bitirir")
	_clean()


func test_puppet_replays_without_damage() -> void:
	var r: Array = _cat()
	var c: Node2D = r[1]
	var p: Node2D = CatScript.new()
	_keep(p)
	p.set_process(false)
	p.setup(r[0], true)
	var a: Foe = _foe(r[0].global_position + Vector2(60, 0))
	c.arm("q")
	c.on_skill_hit(a, "q")
	p.apply_remote_event(c.state, c.global_position, c._to, c._net_code(), c._dur, c._speed)
	assert(p.state == S.FLY and p.is_pouncing(), "kukla atlamayı oynatır")
	_run(p, 0.6)
	assert(p.state == S.STRIKE and p._mv == "combo", "kukla da komboya geçer")
	assert(p.global_position.distance_to(c._to) < 2.0, "kukla aynı yere iner")
	assert(a.taken.is_empty(), "kukla hasar vermez")
	p.apply_remote_event(S.STRIKE, p.global_position, p.global_position, CatScript.MOVE_NAMES.find("side") << 4, 0.0, 1.0)
	assert(p.state == S.STRIKE and p._mv == "side" and p._mi == 0, "aynı hedefe sonraki hamleyi kukla da oynatır")
	_run(p, 0.1)
	assert(a.taken.is_empty(), "kukla hasar vermez")
	p.apply_remote_event(S.FOLLOW, r[0].global_position, r[0].global_position, 0, 0.0, 1.0)
	assert(p.state == S.FOLLOW, "sahip beklemeye dönünce kukla da döner")
	_clean()
