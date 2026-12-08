extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const AyiPetScript := preload("res://scripts/ayi_pet.gd")
const DamageStatsScript: GDScript = preload("res://scripts/damage_stats.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const S := AyiPetScript.S


class Foe extends Node2D:
	var is_dead := false
	var is_boss := false
	var contact_damage := 20.0
	var _body_radius := 10.0
	var _taunt_target: Node2D = null
	var _taunt_timer := 0.0
	var taken: Array = []
	var pushed := 0

	func take_damage(a: float, _crit: bool = false, _k: float = 0.0, _b: bool = false) -> void:
		taken.append(a)

	func apply_taunt(d: float, t: Node2D = null) -> void:
		_taunt_timer = maxf(_taunt_timer, d)
		_taunt_target = t

	func apply_knockback_distance(_d: Vector2, _l: float) -> void:
		pushed += 1


class Owner extends Node2D:
	var max_health := 100.0
	var damage_bonus := 100.0
	var is_dead := false
	var peer_id := 7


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


func _bear(puppet: bool = false) -> Array:
	var o: Owner = _keep(Owner.new())
	o.global_position = Vector2(9000, 9000)
	var b: Node2D = AyiPetScript.new()
	_keep(b)
	b.set_process(false)
	b.setup(o, puppet)
	return [o, b]


func _run(b: Node2D, sec: float) -> void:
	for i in range(int(round(sec * 60.0))):
		b._process(1.0 / 60.0)


func _clean() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func test_frames_icon_and_catalog() -> void:
	var sf: SpriteFrames = PetCatalog.frames("ayi")
	assert(sf != null and PetCatalog.icon("ayi") != null, "ayı kareleri ve ikonu")
	for seq: String in AyiPetScript.SEQ:
		for f: Array in AyiPetScript.SEQ[seq]:
			for d: String in AyiPetScript.DIRS:
				assert(sf.has_animation("%s_%s" % [f[0], d]), "%s_%s eksik" % [f[0], d])
	for k: String in ["walk_", "run_", "korku_"]:
		for d: String in AyiPetScript.DIRS:
			assert(sf.get_frame_count(k + d) == 4, k + d)
	assert(not PetCatalog.is_simple("ayi"), "kendi betiği var")


func test_player_spawns_bear_beside_itself() -> void:
	var saved: String = GameManager.selected_pet
	GameManager.selected_pet = "ayi"
	var p: Node = _keep(PlayerScene.instantiate())
	await get_tree().process_frame
	await get_tree().process_frame
	var b: Variant = p.get("ayi_pet")
	assert(is_instance_valid(b) and (b as Node).get_parent() == self and (b as Node).is_in_group("player_allies"), "ayı oyuncunun yanında doğar")
	assert(is_equal_approx(b.max_health, p.max_health * 4.0), "canı sahibinin 4 katı")
	GameManager.selected_pet = saved
	_clean()
	await get_tree().process_frame
	assert(not is_instance_valid(b), "sahibi gidince ayı da gider")


func test_damage_is_halved_and_capped_per_second() -> void:
	var r: Array = _bear()
	var b: Node2D = r[1]
	b.take_damage(10.0)
	assert(is_equal_approx(b.health, 395.0), "%%50 azaltma: %f" % b.health)
	b.take_damage(100000.0)
	assert(is_equal_approx(b.health, 400.0 - 16.0), "saniyede en fazla %%4: %f" % b.health)
	_clean()


func test_crowd_takes_about_twenty_seconds_to_scare() -> void:
	var r: Array = _bear()
	var b: Node2D = r[1]
	for i in range(12):
		var f: Foe = _foe(b.global_position + Vector2.from_angle(TAU * i / 12.0) * 24.0)
		f.contact_damage = 500.0
	var t: float = 0.0
	while b.state <= S.WAKEUP and t < 60.0:
		b._process(1.0 / 60.0)
		t += 1.0 / 60.0
	assert(b.state == S.PANIC, "canı %20'ye inince korkar")
	assert(t > 18.0 and t < 22.0, "kalabalıkta ~20 sn dayanır: %.1f" % t)
	assert(b.taunt_closed, "korkunca yaratıkları bırakır")
	_clean()


func test_claw_slam_and_short_roar() -> void:
	var r: Array = _bear()
	var o: Owner = r[0]
	var b: Node2D = r[1]
	b.global_position = o.global_position
	var near: Foe = _foe(o.global_position + Vector2(24, 0))
	var near2: Foe = _foe(o.global_position + Vector2(24, 8))
	var far: Foe = _foe(o.global_position + Vector2(-95, 0))
	var boss: Foe = _foe(o.global_position + Vector2(30, -6))
	boss.is_boss = true
	_run(b, 1.0)
	assert(near._taunt_target == b and near2._taunt_target == b, "kükreme yakındakileri çeker")
	assert(is_equal_approx(near._taunt_timer, 5.0), "5 sn")
	assert(far._taunt_target == null, "60'tan uzaktaki yaratık çekilmez")
	_run(b, 4.0)
	assert(not near.taken.is_empty() and is_equal_approx(fmod(near.taken[0], 15.0), 0.0), "pençe %%30: %s" % str(near.taken))
	assert(near.pushed > 0, "üçüncü vuruş yere çakar ve iter")
	assert(boss._taunt_target == null and boss.pushed == 0 and not boss.taken.is_empty(), "boss hasar alır ama çekilmez / itilmez")
	_clean()


func test_does_not_steal_taunt_from_a_player() -> void:
	var r: Array = _bear()
	var knight := Node2D.new()
	knight.add_to_group("remote_players")
	_keep(knight)
	var f: Foe = _foe(Vector2(9000, 9000))
	f.apply_taunt(4.0, knight)
	assert(not AyiPetScript.can_pull(f, r[1]), "Şovalye'nin kışkırtması ezilmez")
	f._taunt_timer = 0.0
	assert(AyiPetScript.can_pull(f, r[1]), "süresi bitince çekilir")
	_clean()


func test_hide_cooldown_and_return() -> void:
	var r: Array = _bear()
	var b: Node2D = r[1]
	b.health = b.max_health * 0.201
	b.take_damage(50.0)
	assert(b.state == S.PANIC, "korktu")
	var hp: float = b.health
	_run(b, 0.7)
	assert(b.state == S.FLEE and String(b.current_clip()).begins_with("korku_"), "çalıya koşar")
	b.take_damage(50.0)
	assert(is_equal_approx(b.health, hp), "kaçarken hasar almaz")
	_run(b, 2.0)
	assert(b.state == S.HIDE and is_instance_valid(b._bush), "çalıda saklanır: %d" % b.state)
	_run(b, 2.2)
	assert(b.state == S.GONE and b.is_dead and not b._sprite.visible, "yok olur")
	assert(b.cooldown_fraction() > 0.9, "HUD bekleme süresi")
	_run(b, 30.0)
	assert(b.state in [S.WAKE, S.JUMP, S.ATK], "30 sn sonra döner: %d" % b.state)
	_run(b, 2.5)
	assert(b.state <= S.WAKEUP and is_equal_approx(b.health, b.max_health) and not b.taunt_closed, "dolu canla savaşa hazır")
	_clean()


func test_sits_sleeps_heals_and_wakes() -> void:
	var r: Array = _bear()
	var o: Owner = r[0]
	var b: Node2D = r[1]
	b.health = b.max_health * 0.5
	_run(b, 6.0)
	assert(b.state == S.SIT, "5 sn durunca oturur: %d" % b.state)
	_run(b, 4.0)
	assert(b.state == S.SLEEP and String(b.current_clip()).begins_with("uyku_"), "sonra uyur")
	var hp: float = b.health
	_run(b, 2.0)
	assert(b.health > hp + b.max_health * 0.09, "uykuda can yeniler")
	for i in range(20):
		o.global_position.x += 1.4
		b._process(1.0 / 60.0)
	assert(b.state == S.WAKEUP, "sahibi yürüyünce uyanır: %d" % b.state)
	for i in range(120):
		o.global_position.x += 1.4
		b._process(1.0 / 60.0)
	assert(b.state == S.MOVE and b.global_position.distance_to(o.global_position) < 70.0, "kalkıp yetişir")
	_clean()


func test_puppet_follows_events() -> void:
	var r: Array = _bear(true)
	var b: Node2D = r[1]
	var at: Vector2 = b.global_position
	b.apply_remote_event(S.ATK, at, 3, 0.8, at, at, 2, 1.0, 0.0)
	b._process(0.016)
	assert(b.state == S.ATK and b._seq == "kukre" and b._face == 3, "kükreme uzakta da oynar")
	b.apply_remote_pos(at + Vector2(20, 0), 3 + 4 + 8, 0.6)
	b.apply_remote_event(S.MOVE, at + Vector2(20, 0), 3 + 4 + 8, 0.6, at, at, 0, 0.0, 0.0)
	_run(b, 0.6)
	assert(String(b.current_clip()) == "run_right" and b.global_position.distance_to(at + Vector2(20, 0)) < 1.0, "konum ve klip")
	b.apply_remote_event(S.HIDE, at, 0, 0.2, at, at, 0, 0.0, 0.0)
	assert(b.taunt_closed and is_instance_valid(b._bush), "çalı uzakta da çıkar")
	b.apply_remote_event(S.GONE, at, 0, 0.2, at, at, 0, 0.0, 0.0)
	b._process(0.016)
	assert(b.is_dead and not b._sprite.visible, "uzakta da kaybolur")
	b.apply_remote_event(99, at, 0, 0.2, at, at, 0, 0.0, 0.0)
	assert(b.state == S.GONE, "geçersiz durum yok sayılır")
	_clean()


func test_counter_lines() -> void:
	BalanceLogScript.reset()
	BalanceLogScript.on_util("s:evcil_ayi", "taunt", 37.0)
	BalanceLogScript.on_prevented("s:evcil_ayi", 91.0)
	var tip: String = DamageStatsScript.pet_tooltip_bbcode("ayi", {})
	BalanceLogScript.reset()
	assert(tip.contains("37") and tip.contains("91"), "BU OYUNDA sayacı: %s" % tip)


func test_prefers_a_map_hide_brush_nearby() -> void:
	var r: Array = _bear()
	var b: Node2D = r[1]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	src.texture_region_size = Vector2i(16, 16)
	src.create_tile(Vector2i.ZERO)
	var sid: int = ts.add_source(src)
	var l := TileMapLayer.new()
	l.tile_set = ts
	_keep(l)
	var near: Vector2i = l.local_to_map(b.global_position + Vector2(90, 0))
	l.set_cell(near, sid, Vector2i.ZERO)
	l.set_cell(l.local_to_map(b.global_position + Vector2(0, 400)), sid, Vector2i.ZERO)
	AyiPetScript.HideBrushScript.set_layer_override(l)
	var spot: Vector2 = b._pick_hide_spot()
	l.clear()
	var alone: Vector2 = b._pick_hide_spot()
	AyiPetScript.HideBrushScript.reset()
	assert(spot.distance_to(l.map_to_local(near)) < 1.0, "yakındaki saklanma çalısına koşar: %s" % spot)
	assert(absf(alone.distance_to(b.global_position) - 75.0) < 1.0, "çalı yoksa kısa mesafe kaçar")
	_clean()
