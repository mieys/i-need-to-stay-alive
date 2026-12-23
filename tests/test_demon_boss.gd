extends Node

## Uçan Şeytan (FİNAL bossu, 2026-10-09): masaüstü `uçan şeytan` paketi + "boss ve yetenekleri.txt" (can 1.000.000, kalkan 1.200.000, soğurma %90, 4x boy + parıltı; seri ateş topları 200 + yanma 50/sn;
## kozmik ışın 100/0,5 sn; uçarak saldırı 150; %50 canda faz 2: kırmızı gözler, daha sık, iyileşme büyüsü %1/sn) + kullanıcı: "final bossu öldürdükten sonra sonsuz mod açılacak".
## Kapsam: sayfa/sahne/tablo/stat/boyut/parıltı, Final akışı (tüm kademeler -> Uçan Şeytan -> ölünce zafer -> Sonsuza Devam -> sonsuz mod), ateş topu salvosu + isabet + yanma, ışın dönüşü/hasar ticki,
## uçarak saldırı, faz 2 geçişi + iyileşme.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const AbilitiesScript: GDScript = preload("res://scripts/enemy_abilities.gd")
const KitScript: GDScript = preload("res://scripts/demon_boss.gd")
const BossBarArtScript: GDScript = preload("res://scripts/boss_bar_art.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const WallLayerFactory: GDScript = preload("res://tests/wall_layer_factory.gd")

var _made: Array[Node] = []


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var hits: Array = []

	func take_special_damage(amount: float, _source: Node2D, kind: String) -> void:
		hits.append([amount, kind])


func _cleanup() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for c: Node in get_children():
		if is_instance_valid(c) and c.get_script() != null and (str(c.get_script().resource_path).contains("demon_fireball") or str(c.get_script().resource_path).contains("cosmic_beam")):
			c.free()
	GameManager.bosses_enabled = false
	GameManager.game_time = 0.0
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false
	NetworkManager.is_multiplayer_active = false


func _walls(cells: Array[Vector2i]) -> void:
	var layer: TileMapLayer = WallLayerFactory.make_layer(self, cells)
	_made.append(layer)
	GameManager._terrain_forest_layer = layer
	GameManager._terrain_layers_searched = true


func _fireball_run(from: Vector2, dir: Vector2) -> Array:
	var data: Dictionary = {"dir": dir, "speed": KitScript.FIRE_SPEED, "life": KitScript.FIRE_RANGE / KitScript.FIRE_SPEED + 0.2, "range": KitScript.FIRE_RANGE, "radius": 9.0, "blast": 44.0}
	var ball: Node2D = AbilitiesScript.spawn_world_fx(get_tree(), "demon_fire", from, data, true, null, 200.0)
	var far: float = 0.0
	var last: Vector2 = from
	for i in range(60 * 4):
		if not is_instance_valid(ball) or ball.is_queued_for_deletion() or bool(ball.get("_done")):
			break
		ball._physics_process(1.0 / 60.0)
		last = ball.global_position
		far = maxf(far, from.distance_to(last))
	var exploded: bool = is_instance_valid(ball) and bool(ball.get("_done"))
	return [far, exploded, last]


func _add(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


func _spawner() -> Node:
	_cleanup()
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	sp.name = "EnemySpawner"
	_add(sp)
	sp.max_concurrent_enemies = 100000
	sp.tier_duration = 100.0 ## testler 100 sn'lik kademelere göre yazıldı (varsayılan 2026-10-10'da 150 oldu; kademe süresi bu testlerin konusu değil)
	return sp


func _player(pos: Vector2) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	p.global_position = pos
	return p


func _boss(sp: Node, pos: Vector2) -> Node:
	var b: Node = sp._spawn_creature("ucansetan1", pos, 555001)
	b.add_to_group("boss")
	sp._setup_boss_enemy(b, "ucansetan1", 11, 1) ## ölçek kademesi 11 = sonsuz Kat 1 (dalga çarpanı yok; 16 artık Kat 6 = boss dalgası, madde 597)
	b._init_abilities()
	return b


func _fx(script_part: String) -> Array:
	var out: Array = []
	for c: Node in get_children():
		if is_instance_valid(c) and c.get_script() != null and str(c.get_script().resource_path).contains(script_part):
			out.append(c)
	return out


func test_sheets_scene_tables_stats_size_and_glow() -> void:
	var sheets: Dictionary = {"fly": 4, "attack": 5, "cast": 6, "death": 6, "hurt": 2}
	for k: String in sheets.keys():
		var tex: Texture2D = load("res://assets/enemies/demon/demon_%s.png" % k) as Texture2D
		assert(tex != null and tex.get_height() == 320 and tex.get_width() == 80 * int(sheets[k]), "sayfa %s" % k)
	var shot: Texture2D = load("res://assets/fx/demon/fire_shot.png") as Texture2D
	assert(shot != null and shot.get_width() == 128 and shot.get_height() == 24, "ateş topu şeridi")
	assert(SpawnerScript.SCENES.has("ucansetan1") and SpawnerScript.ID_FAMILY["ucansetan1"] == "ucansetan" and AbilitiesScript.family_has_ability("ucansetan"), "tablolar")
	assert(SpawnerScript.FIXED_BOSS_STATS.has("ucansetan1") and SpawnerScript.BOSS_HOME_TIER["ucansetan1"] == 16, "nihai statlı boss (madde 597: ayrı Final kademesi kalktı; çöl haritası K10 bossu olacak, Aşama 3; zafer akışı test_map_content_phase1)")
	assert(BossBarArtScript.display_name("ucansetan1") == "UÇAN ŞEYTAN", "boss barı adı")
	var sp: Node = _spawner()
	var b: Node = _boss(sp, Vector2(500, 500))
	assert(b.max_health == 1000000.0 * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13 and b.item_shield_max == 1200000.0 * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13, "can/kalkan: %.0f / %.0f" % [b.max_health, b.item_shield_max])
	assert(is_equal_approx(b.shield_protection, 0.9) and is_equal_approx(b.contact_damage, 150.0 * SpawnerScript.CREATURE_DAMAGE_CUT), "soğurma %90, saldırı 150 x0,8 (2026-10-11)")
	assert(absf(b.frame_sprite.scale.x - 1.6 * EntityScale.SIZE * EntityScale.BOSS_EXTRA * 1.9) < 0.001, "1,9x boyut (2026-12-23: 2,5x fazla büyüktü)")
	assert(b.get_node_or_null("BossGlow") != null and b.no_body_block, "dışa parıltı + içinden geçilebilir")
	_cleanup()


func test_fireball_salvo_hits_for_200_and_the_player_burns_for_50_per_second() -> void:
	var sp: Node = _spawner()
	var player: FakePlayer = _player(Vector2(330, 0))
	var boss: Node = _boss(sp, Vector2(0, 0))
	await get_tree().process_frame
	var kit: RefCounted = boss._abilities._boss_kit
	assert(kit != null and kit.get_script() == KitScript and kit.blocks_melee(), "kit")
	kit._fire_cd = 0.0
	kit._beam_cd = 999.0
	kit._melee_cd = 999.0
	kit._t = 1.0
	for i in range(8):
		kit.process(0.1, null, INF)
	assert(kit._state == KitScript.S.FIRE or kit._fired > 0, "ateş topu salvosu başladı")
	for i in range(80):
		kit.process(0.02, null, INF)
	var balls: int = _fx("demon_fireball").size()
	assert(balls + 0 >= 1 and kit._fired == KitScript.FIRE_COUNT, "salvoda %d top atıldı (%d)" % [KitScript.FIRE_COUNT, kit._fired])
	## Toplar oyuncuya uçar, isabette 200 "demonfire"
	for i in range(60 * 3):
		for b: Node in _fx("demon_fireball"):
			if is_instance_valid(b) and not b.is_queued_for_deletion():
				b._physics_process(1.0 / 60.0)
	var hits200: int = 0
	for h: Array in player.hits:
		if h[1] == "demonfire" and h[0] == KitScript.FIREBALL_DAMAGE:
			hits200 += 1
	assert(hits200 >= 1, "ateş topu FIREBALL_DAMAGE (160) hasar: %s" % str(player.hits))
	## Yanma: gerçek oyuncuda "demonfire" isabeti 50/sn yakar
	var real: Node = PlayerScene.instantiate()
	_add(real)
	await get_tree().process_frame
	real.is_indoors = false
	real.max_health = 5000.0
	real.health = 5000.0
	real.take_special_damage(200.0, null, "demonfire")
	assert(real._enemy_burn_timer > 0.0 and is_equal_approx(real._enemy_burn_dps, 50.0), "yanma 50/sn (x0,8 iptal): %.1f" % real._enemy_burn_dps)
	assert(real._enemy_burn_fx.is_in_group(&"demon_burn_fx"), "ateş asasının vücut alevi")
	real.take_special_damage(200.0, null, "demonfire")
	await get_tree().process_frame
	var flames: int = 0
	for c: Node in real.get_children():
		if c.is_in_group(&"demon_burn_fx") or c.is_in_group(&"enemy_burn_fx"):
			flames += 1
	assert(flames == 1, "tekrar yakınca tek alev: %d" % flames)
	_cleanup()


func test_cosmic_beam_rotates_a_full_turn_and_ticks_100_every_half_second() -> void:
	_spawner()
	var player: FakePlayer = _player(Vector2(300, 0))
	var far: FakePlayer = _player(Vector2(-300, 0))
	far.remove_from_group("player")
	far.add_to_group("remote_players")
	var src := Node2D.new()
	_add(src)
	var beam := Node2D.new()
	beam.set_script(load("res://scripts/cosmic_beam.gd"))
	beam.set("data", {"angle": 0.0, "sign": 1.0, "half_angle": 0.35, "length": 820.0, "warn": 1.2, "spin_time": 10.0, "tick": 0.5, "boss": 0})
	beam.set("authoritative", true)
	beam.set("damage", 100.0)
	beam.set("source", src)
	_add(beam)
	beam.global_position = Vector2.ZERO
	## Uyarı süresince hasar yok
	for i in range(int(1.1 * 60.0)):
		beam._physics_process(1.0 / 60.0)
	assert(player.hits.is_empty(), "uyarıda hasar yok")
	assert(is_equal_approx(beam.current_angle(), 0.0), "uyarıda yön sabit")
	## Işın başlayınca oyuncu dilimin içinde: ilk tikte vurur; dilim döndükçe dışarıda kalır
	for i in range(int(1.5 * 60.0)):
		beam._physics_process(1.0 / 60.0)
	assert(player.hits.size() >= 1 and player.hits[0][0] == 100.0 and player.hits[0][1] == "cosmic", "ışın tiki 100: %s" % str(player.hits))
	assert(player.hits.size() <= 3, "dilim döndü, oyuncu içinde kalmadı: %d" % player.hits.size())
	var before: int = player.hits.size()
	## Yarım tur sonra ışın ters tarafta: oyuncu(300,0) dışarıda, uzak oyuncu(-300,0) içinde
	for i in range(int(3.0 * 60.0)):
		beam._physics_process(1.0 / 60.0)
	assert(absf(absf(beam.current_angle()) - PI) < 1.0, "yarım tur civarı: %.2f" % beam.current_angle())
	assert(player.hits.size() == before or player.hits.size() <= before + 1, "oyuncu ışının önünden geçip gitti")
	assert(far.hits.size() >= 1 and far.hits[0][1] == "cosmic", "dilim uzak oyuncuya ulaştı: %s" % str(far.hits))
	assert(beam._in_beam(Vector2(-300, 0)) == (absf(angle_difference((Vector2(-300, 0)).angle(), beam.current_angle())) <= 0.35 + 0.09), "isabet kuralı tutarlı")
	_cleanup()


func test_flying_melee_hits_once_for_150_then_retreats() -> void:
	var sp: Node = _spawner()
	var player: FakePlayer = _player(Vector2(200, 0))
	var boss: Node = _boss(sp, Vector2(0, 0))
	await get_tree().process_frame
	var kit: RefCounted = boss._abilities._boss_kit
	kit._fire_cd = 999.0
	kit._beam_cd = 999.0
	kit._melee_cd = 0.0
	kit._t = 1.0
	var seen: Dictionary = {}
	for i in range(60 * 6):
		kit.process(1.0 / 60.0, null, INF)
		seen[kit._state] = true
	assert(seen.has(KitScript.S.DASH_IN) and seen.has(KitScript.S.STRIKE) and seen.has(KitScript.S.DASH_OUT), "uçarak saldırı döngüsü: %s" % str(seen.keys()))
	var slashes: int = 0
	for h: Array in player.hits:
		if h[1] == "demonslash" and h[0] == KitScript.MELEE_DAMAGE:
			slashes += 1
	assert(slashes == 1, "uçarak saldırı TEK vuruş MELEE_DAMAGE (120): %s" % str(player.hits))
	assert(boss.global_position.distance_to(player.global_position) > 150.0, "saldırıdan sonra geri çekildi: %.0f" % boss.global_position.distance_to(player.global_position))
	_cleanup()


func test_phase_two_below_half_health_turns_red_attacks_faster_and_heals_one_percent_per_second() -> void:
	var sp: Node = _spawner()
	var player: FakePlayer = _player(Vector2(330, 0))
	var boss: Node = _boss(sp, Vector2(0, 0))
	await get_tree().process_frame
	var kit: RefCounted = boss._abilities._boss_kit
	assert(not kit._phase2, "başta faz 1")
	kit.process(0.02, null, INF)
	assert(not kit._phase2, "can tam: faz 1")
	boss.health = boss.max_health * 0.49
	kit.process(0.02, null, INF)
	assert(kit._phase2, "%50 altı: faz 2")
	assert(boss.frame_sprite.self_modulate.g < 0.9 and boss.frame_sprite.self_modulate.b < 0.9, "gözler kırmızılaştı")
	assert(is_equal_approx(kit._cd_mult(), KitScript.CD_MULT_P2), "özellikler daha sık")
	## İyileşme büyüsü: saldırmaz, saniyede %1
	kit._heal_cd = 0.0
	kit._beam_cd = 999.0
	kit._melee_cd = 999.0
	kit._fire_cd = 0.0 ## hazır olsa bile iyileşme önceliği
	kit._go(KitScript.S.HOVER)
	kit._t = 1.0
	kit.process(0.02, null, INF)
	assert(kit._state == KitScript.S.HEAL, "iyileşme büyüsü başladı: %d" % kit._state)
	var hp0: float = boss.health
	for i in range(100):
		kit.process(0.02, null, INF)
	var gained: float = boss.health - hp0
	assert(absf(gained - boss.max_health * KitScript.HEAL_PER_SEC * 2.0) < boss.max_health * 0.002, "2 sn'de %%2 can: +%.0f" % gained)
	assert(_fx("demon_fireball").is_empty() and _fx("cosmic_beam").is_empty(), "iyileşirken saldırmaz")
	assert(player.hits.is_empty())
	_cleanup()


func test_fireball_reaches_far_but_still_stops_at_walls() -> void:
	_spawner()
	var open: Array = _fireball_run(Vector2.ZERO, Vector2.UP)
	assert(float(open[0]) >= KitScript.FIRE_RANGE - 20.0 and not bool(open[1]), "açıkta görüş elipsinde (250) kesilmez, FIRE_RANGE kadar gider: %.0f" % float(open[0]))
	_walls(WallLayerFactory.rect_cells(-4, -20, 4, -19))
	var hit: Array = _fireball_run(Vector2.ZERO, Vector2.UP)
	assert(bool(hit[1]) and Vector2(hit[2]).y > -330.0 and Vector2(hit[2]).y < -280.0, "duvarda patlar: %s" % str(hit))
	_cleanup()
	_spawner()
	_walls(WallLayerFactory.rect_cells(-2, -2, 2, 1))
	var cover: Array = _fireball_run(Vector2.ZERO, Vector2.UP)
	assert(float(cover[0]) >= KitScript.FIRE_RANGE - 20.0 and not bool(cover[1]), "boss ağacın üstündeyken top çıkışta patlamaz: %s" % str(cover))
	_cleanup()


func test_cosmic_beam_is_cut_by_walls_and_lights_the_night() -> void:
	_spawner()
	var behind: FakePlayer = _player(Vector2(300, 0))
	_walls(WallLayerFactory.rect_cells(10, -12, 11, 12) + WallLayerFactory.rect_cells(0, -1, 2, 0))
	var src := Node2D.new()
	_add(src)
	var beam := Node2D.new()
	beam.set_script(load("res://scripts/cosmic_beam.gd"))
	beam.set("data", {"angle": 0.0, "sign": 1.0, "half_angle": 0.35, "length": 820.0, "warn": 1.2, "spin_time": 10.0, "tick": 0.5, "boss": 0})
	beam.set("authoritative", true)
	beam.set("damage", 100.0)
	beam.set("source", src)
	_add(beam)
	beam.global_position = Vector2.ZERO
	for i in range(int(1.6 * 60.0)):
		beam._physics_process(1.0 / 60.0)
	var reach: float = beam.reach_at(0.0)
	assert(reach > 140.0 and reach < 200.0, "ışın duvarda kesilir (boss'un altındaki örtü saymaz): %.0f" % reach)
	assert(beam._in_beam(Vector2(120, 0)) and not beam._in_beam(Vector2(300, 0)), "duvarın önü vurulur, arkası vurulmaz")
	assert(behind.hits.is_empty(), "duvar arkasındaki oyuncu hasar almadı: %s" % str(behind.hits))
	var lights: Array = beam.get_night_lights()
	assert(lights.size() >= 4, "gece ışın boyunca ışık: %d" % lights.size())
	for l: Array in lights:
		assert(Vector2(l[0]).x < 200.0, "ışık duvarı geçmez: %s" % str(l[0]))
	_cleanup()


func test_cosmic_beam_passes_over_lone_trees() -> void:
	_spawner()
	_walls(WallLayerFactory.rect_cells(6, -2, 9, 1) + WallLayerFactory.rect_cells(20, -12, 21, 12))
	var beam := Node2D.new()
	beam.set_script(load("res://scripts/cosmic_beam.gd"))
	beam.set("data", {"angle": 0.0, "length": 820.0})
	_add(beam)
	beam.global_position = Vector2.ZERO
	var reach: float = beam.reach_at(0.0)
	assert(reach > 300.0 and reach < 360.0, "tek ağacın üstünden geçer, orman duvarında durur: %.0f" % reach)
	assert(beam.z_index == beam.CreatureDepthScript.ABOVE_CREATURES_Z and not beam.z_as_relative, "yaratık ve kubbelerin üstünde çizilir")
	_cleanup()


func test_boss_does_not_hover_over_unreachable_ground() -> void:
	var sp: Node = _spawner()
	_walls(WallLayerFactory.rect_cells(20, -40, 60, 40))
	var player: FakePlayer = _player(Vector2(250, 0))
	var boss: Node = _boss(sp, Vector2(300, 0))
	await get_tree().process_frame
	var kit: RefCounted = boss._abilities._boss_kit
	kit._fire_cd = 999.0
	kit._beam_cd = 999.0
	kit._melee_cd = 999.0
	kit._t = 1.0
	var worst: float = 0.0
	for i in range(60 * 6):
		kit.process(1.0 / 60.0, null, INF)
		worst = maxf(worst, boss.global_position.x - 320.0)
	assert(worst <= KitScript.LAND_SLACK + 6.0, "ulaşılamayan bölgeye en çok %.0f px taşar: %.0f" % [KitScript.LAND_SLACK, worst])
	var d: float = KitScript.hover_metric(boss.global_position - player.global_position)
	assert(d >= KitScript.HOVER_DIST - 60.0, "oyuncudan yine de uzaklaştı (karaya doğru): %.0f" % d)
	_cleanup()


func test_beam_comes_from_the_forehead_and_the_demon_does_not_turn() -> void:
	var sp: Node = _spawner()
	_player(Vector2(-250, 0))
	var boss: Node = _boss(sp, Vector2(0, 0))
	await get_tree().process_frame
	var kit: RefCounted = boss._abilities._boss_kit
	kit._fire_cd = 999.0
	kit._melee_cd = 999.0
	kit._beam_cd = 0.0
	kit._t = 1.0
	kit.process(0.02, null, INF)
	assert(kit._state == KitScript.S.BEAM, "ışın başladı: %d" % kit._state)
	var beams: Array = _fx("cosmic_beam")
	assert(beams.size() == 1, "ışın düğümü")
	var beam: Node2D = beams[0]
	beam._physics_process(0.02)
	assert(boss._ew_world.get_facing_row(boss._ew_slot) == 2, "ışın başlarken oyuncuya (sola) döndü")
	var off: Vector2 = beam.global_position - boss.global_position
	assert(off.y < -45.0 and absf(off.x) < 40.0, "alından çıkar (gövde altından değil): %s" % str(off))
	for i in range(int(6.0 / 0.05)):
		beam._physics_process(0.05)
		kit.process(0.05, null, INF)
	assert(absf(angle_difference(beam.current_angle(), beam._angle0)) > 1.0, "ışın döndü")
	assert(boss._ew_world.get_facing_row(boss._ew_slot) == 2, "şeytan ışınla birlikte dönmedi")
	var off2: Vector2 = beam.global_position - boss.global_position
	assert(off2.distance_to(off) < 12.0, "kök alında kaldı: %s -> %s" % [str(off), str(off2)])
	_cleanup()
