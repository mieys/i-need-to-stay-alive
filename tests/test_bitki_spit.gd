extends Node

## Madde 1067: bitki ailesi "Zehir Tükürüğü" (enemy_abilities.gd _process_bitki + bitki_spit.gd).
## Durur, 0,6 sn hazırlık (yerde koni), kilitli yöne bulut püskürtür; isabet = temas hasarı + "bitki_spit" zehri, yakın dövüş yok.

const Abilities := preload("res://scripts/enemy_abilities.gd")
const SpitScript := preload("res://scripts/bitki_spit.gd")


class StubEnemy extends Node2D:
	var contact_damage: float = 27.0
	var ability_move_lock: float = 0.0
	var is_dead: bool = false
	var incapacitated: bool = false
	var sight: bool = true
	var attack_anim_calls: int = 0
	var facing: Array = []

	func _has_line_of_sight(_p: Node) -> bool:
		return sight

	func _update_facing(d: Vector2) -> void:
		facing.append(d)

	func _play_ability_attack_anim() -> void:
		attack_anim_calls += 1

	func is_incapacitated_now() -> bool:
		return incapacitated


class StubPlayer extends Node2D:
	var is_dead: bool = false
	var hits: Array = []

	func take_special_damage(amount: float, _src: Node2D, kind: String) -> void:
		hits.append([amount, kind])


var _prev_scene: Node = null


func _enter() -> void:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false


func _leave() -> void:
	for c: Node in get_children():
		if is_instance_valid(c):
			c.free()
	get_tree().current_scene = _prev_scene


func _make(id: String) -> Array:
	var stub := StubEnemy.new()
	stub.set_meta("creature_id", id)
	add_child(stub)
	var ab = Abilities.new()
	ab.setup(stub, "bitki")
	return [stub, ab]


func _spits() -> Array:
	var out: Array = []
	for n: Node in get_children():
		if n.get_script() == SpitScript and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _spit_fx(auth: bool, src: Node2D, pos: Vector2, dir: Vector2) -> Node2D:
	var fx := Node2D.new()
	fx.set_script(SpitScript)
	fx.set("data", {"dir": dir, "warn": 0.6, "range": 96.0, "half": deg_to_rad(26.0), "mouth": Vector2(5, -11), "feet": 9.4, "src": 0})
	fx.set("authoritative", auth)
	fx.set("source", src)
	fx.set("damage", 27.0)
	add_child(fx)
	fx.global_position = pos
	return fx


func test_all_plants_have_the_spit_and_no_melee() -> void:
	assert(Abilities.family_has_ability("bitki"), "bitki ailesinin yeteneği olmalı")
	for id in ["bitki1", "bitki2", "bitki3"]:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % id) as PackedScene).instantiate()
		e.set_meta("creature_id", id)
		add_child(e)
		e.call("_init_abilities")
		var ab: Variant = e.get("_abilities")
		assert(ab != null, "%s yetenek nesnesi olmalı" % id)
		assert(bool(ab.call("melee_blocked")), "%s yakın dövüş yapmamalı (tek saldırısı tükürük)" % id)
		e.free()


func test_windup_then_clip_then_cooldown() -> void:
	_enter()
	var pair: Array = _make("bitki2")
	var stub: StubEnemy = pair[0]
	var ab = pair[1]
	var player := StubPlayer.new()
	add_child(player)
	stub.global_position = Vector2(300, 300)
	player.global_position = Vector2(360, 300)
	ab._cd = 0.0
	ab.process(0.016, player, 60.0)
	var warn: float = float(Abilities.BITKI["warn"])
	assert(ab._pending > 0.0 and ab._pending <= warn, "hazırlık başlamalı: %s" % ab._pending)
	assert(stub.ability_move_lock >= warn + float(Abilities.BITKI["rec"]), "hazırlık + toparlanma boyunca kıpırdamaz: %s" % stub.ability_move_lock)
	assert(stub.attack_anim_calls == 0, "klip hazırlığın başında oynamaz (ağız açılışı tükürüğe denk gelsin)")
	assert(not ab.process_fast(0.016) and ab.quiet_remaining() < 0.0, "hazırlıkta hızlı yol kapalı, uyutulmaz")
	var fx: Array = _spits()
	assert(fx.size() == 1, "tek tükürük efekti: %d" % fx.size())
	var d: Dictionary = fx[0].get("data")
	assert(Vector2(d["dir"]).dot(Vector2.RIGHT) > 0.99, "yön oyuncuya kilitli: %s" % d["dir"])
	assert(Vector2(d["mouth"]).x > 3.0 and Vector2(d["mouth"]).y < 0.0, "sağa bakarken ağız önde ve yukarıda: %s" % d["mouth"])
	assert(is_equal_approx(float(fx[0].get("damage")), 27.0), "hasar = temas hasarı x 1")
	ab.process(0.25, player, 60.0)
	assert(stub.attack_anim_calls == 1, "son 0,4 sn'ye girince saldırı klibi bir kez")
	ab.process(0.4, player, 60.0)
	assert(ab._pending < 0.0, "hazırlık bitti")
	assert(ab._cd >= float(Abilities.BITKI["cd_min"]) and ab._cd <= float(Abilities.BITKI["cd_max"]), "bekleme: %s" % ab._cd)
	assert(ab.process_fast(0.016), "beklemede hızlı yol açık")
	ab.fast_forward(1.0)
	assert(ab._cd < float(Abilities.BITKI["cd_max"]) - 0.9, "uyku atlaması sayacı düşürür")
	_leave()


func test_needs_range_and_sight() -> void:
	_enter()
	var pair: Array = _make("bitki1")
	var stub: StubEnemy = pair[0]
	var ab = pair[1]
	var player := StubPlayer.new()
	add_child(player)
	ab._cd = 0.0
	ab.process(0.016, player, float(Abilities.BITKI["trigger"]) + 30.0)
	assert(ab._pending < 0.0 and ab._cd > 0.0 and ab._cd <= 0.26, "menzil dışında kısa yeniden bakma: %s" % ab._cd)
	ab._cd = 0.0
	stub.sight = false
	ab.process(0.016, player, 40.0)
	assert(ab._pending < 0.0 and _spits().is_empty(), "görüş yokken tükürmez")
	_leave()


func test_hits_only_inside_the_cone_and_only_when_authoritative() -> void:
	_enter()
	var stub := StubEnemy.new()
	add_child(stub)
	var inside := StubPlayer.new()
	inside.add_to_group("player")
	add_child(inside)
	var outside := StubPlayer.new()
	outside.add_to_group("remote_players")
	add_child(outside)
	var origin := Vector2(500, 500)
	inside.global_position = origin + Vector2(70, 12)
	outside.global_position = origin + Vector2(0, 75)
	for auth in [true, false]:
		var fx: Node2D = _spit_fx(auth, stub if auth else null, origin, Vector2.RIGHT)
		var before: int = inside.hits.size()
		fx._process(0.3)
		assert(inside.hits.size() == before, "hazırlıkta hasar yok")
		fx._process(0.31)
		assert(float(fx.get("_burst")) >= 0.0, "0,6 sn sonra püskürtür")
		fx._process(0.12)
		fx.free()
	assert(inside.hits.size() == 1, "yalnız yetkili kopya vurur: %s" % [inside.hits])
	assert(is_equal_approx(float(inside.hits[0][0]), 27.0) and str(inside.hits[0][1]) == "bitki_spit", "miktar ve tür: %s" % [inside.hits])
	assert(outside.hits.is_empty(), "koninin dışındaki oyuncuya bir şey olmaz")
	_leave()


func test_cancelled_when_caster_is_stunned() -> void:
	_enter()
	var stub := StubEnemy.new()
	add_child(stub)
	var p := StubPlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = Vector2(560, 500)
	var fx: Node2D = _spit_fx(true, stub, Vector2(500, 500), Vector2.RIGHT)
	stub.incapacitated = true
	fx._process(0.1)
	assert(fx.is_queued_for_deletion(), "sersemleyen bitkinin tükürüğü iptal")
	assert(p.hits.is_empty(), "iptal edilen tükürük vurmaz")
	_leave()


func test_cone_math_and_drawn_area() -> void:
	var half: float = deg_to_rad(26.0)
	assert(SpitScript.in_cone(Vector2(90, 0), Vector2.RIGHT, 96.0, half, 8.0), "eksende menzil içi")
	assert(not SpitScript.in_cone(Vector2(110, 0), Vector2.RIGHT, 96.0, half, 8.0), "menzil + pay dışı")
	assert(SpitScript.in_cone(Vector2(60, 34), Vector2.RIGHT, 96.0, half, 8.0), "kenarda gövde payı içinde")
	assert(not SpitScript.in_cone(Vector2(60, 45), Vector2.RIGHT, 96.0, half, 8.0), "kenarın dışında")
	assert(not SpitScript.in_cone(Vector2(0, 50), Vector2.RIGHT, 96.0, half, 8.0), "yanda değil")
	_enter()
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(1, 1).normalized()]:
		var fx: Node2D = _spit_fx(false, null, Vector2(500, 500), dir)
		var cells: int = 0
		for row: Array in fx.get("_rows"):
			for part: Array in row:
				for r: Vector2i in part:
					cells += r.y - r.x + 1
		var r_fx: float = 96.0 / SpitScript.TEXEL
		var area: float = half * r_fx * r_fx
		assert(absf(float(cells) - area) < area * 0.1, "çizilen koni alanı dilimle uyumlu (%s): %d / %.0f" % [dir, cells, area])
		fx.free()
	_leave()


func test_spit_poisons_the_player() -> void:
	var consts: Dictionary = (load("res://scripts/player.gd") as GDScript).get_script_constant_map()
	var table: Dictionary = consts["ENEMY_POISON_BY_KIND"]
	assert(float(table.get("bitki_spit", 0.0)) > 0.0, "bitki_spit hasarı oyuncuyu zehirlemeli")


func test_mouth_follows_the_real_sprite() -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_bitki2.tscn") as PackedScene).instantiate()
	add_child(e)
	var right: Vector2 = Abilities.bitki_mouth(e, 2, Vector2.RIGHT)
	var left: Vector2 = Abilities.bitki_mouth(e, 2, Vector2.LEFT)
	var feet: float = Abilities.bitki_feet(e)
	assert(right.x > 3.0 and left.x < -3.0, "ağız baktığı yanda: %s / %s" % [right, left])
	assert(right.y < -4.0 and right.y > -20.0, "ağız gövde hizasında: %s" % right)
	assert(feet > 4.0 and feet < 16.0, "ayak gövde merkezinin altında: %s" % feet)
	e.free()
