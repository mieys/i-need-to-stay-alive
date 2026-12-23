extends Node

## ZEHİRLİ GONCA (madde 682, 2026-11-14, Kara Bataklık K5) + harita boss dağıtımı. Kapsam: sayfa/sahne/tablo sözleşmesi, harita profillerinin boss tabloları,
## yuva statları, tohum saçma -> filizlenme, tohumun düştüğü yerdeki oyuncuya hasar (filizlenmez), yerdeki tohumu ezme, Filiz tavanı, Filiz ölümünde
## bossun can + kalkan kesintisi (Kök Göçü'nde içine çekilen Filiz kesmez), Filiz ısırığı + zehir, Diken Halkası, Kök Göçü, boss ölünce Filizlerin dağılması.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const AbilitiesScript: GDScript = preload("res://scripts/enemy_abilities.gd")
const BossKitScript: GDScript = preload("res://scripts/gonca_boss.gd")
const FilizKitScript: GDScript = preload("res://scripts/gonca_filiz.gd")
const BossBarArtScript: GDScript = preload("res://scripts/boss_bar_art.gd")
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")

var _made: Array[Node] = []


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var hits: Array = []

	func take_special_damage(amount: float, _source: Node2D, kind: String) -> void:
		hits.append([amount, kind])

	func take_damage(amount: float, _source: Node2D = null) -> void:
		hits.append([amount, "plain"])


func _cleanup() -> void:
	for g: String in ["enemies", "summons", "guards"]:
		for e: Node in get_tree().get_nodes_in_group(g):
			if is_instance_valid(e):
				e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for c: Node in get_children():
		if is_instance_valid(c) and c.get_script() != null and str(c.get_script().resource_path).get_file().begins_with("gonca_") or str(c.get_script().resource_path).get_file() == "bitki_spit.gd":
			c.free()
	GameManager.game_time = 0.0
	NetworkManager.is_multiplayer_active = false


func _add(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


func _spawner() -> Node:
	_cleanup()
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	sp.name = "EnemySpawner" ## gonca_seed.gd sahnede bu adla arar
	_add(sp)
	sp.max_concurrent_enemies = 100000
	sp.tier_duration = 100.0
	return sp


func _player(pos: Vector2) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	p.global_position = pos
	return p


func _boss(sp: Node, pos: Vector2 = Vector2(500, 500)) -> Node:
	var b: Node = sp._spawn_creature("gonca1", pos, 778001)
	b.add_to_group("boss")
	sp._setup_boss_enemy(b, "gonca1", 5, 1)
	b._init_abilities()
	return b


func _fx(name_prefix: String) -> Array:
	var out: Array = []
	for c: Node in get_children():
		if is_instance_valid(c) and not c.is_queued_for_deletion() and c.get_script() != null and str(c.get_script().resource_path).get_file().begins_with(name_prefix):
			out.append(c)
	return out


func _filizler(boss: Node) -> Array:
	var out: Array = []
	for m: Node in get_tree().get_nodes_in_group("summons"):
		if is_instance_valid(m) and m.get("is_dead") != true and str(m.get_meta("creature_id", "")) == "filiz1" and m.get_meta("summoner", null) == boss:
			out.append(m)
	return out


## Elle bir tohum (yetkili): `to`ya düşer.
func _seed(boss: Node, from: Vector2, to: Vector2) -> Node2D:
	var node := Node2D.new()
	node.set_script(load("res://scripts/gonca_seed.gd"))
	node.set("data", {"to": to, "flight": 0.5, "sprout": 0.5, "arc": 40.0, "sid": BossKitScript.next_seed_id()})
	node.set("authoritative", true)
	node.set("source", boss)
	node.set("damage", 60.0)
	node.position = from
	add_child(node)
	node.global_position = from
	return node


func _step(node: Node, seconds: float) -> void:
	var n: int = int(ceil(seconds * 60.0))
	for i in n:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			return
		node._physics_process(1.0 / 60.0)


func test_sheets_scenes_tables_and_map_boss_assignment() -> void:
	var sheets: Dictionary = {"gonca_idle": 4, "gonca_walk": 4, "gonca_attack": 7, "gonca_spit": 8, "gonca_grow": 4, "gonca_hurt": 2, "gonca_death": 4}
	for k: String in sheets.keys():
		var tex: Texture2D = load("res://assets/enemies/gonca/%s.png" % k) as Texture2D
		assert(tex != null and tex.get_height() == 512 and tex.get_width() == 128 * int(sheets[k]), "sayfa %s" % k)
	var seed_script: GDScript = load("res://scripts/gonca_seed.gd")
	assert(seed_script.LOOP_TEX.get_size() == Vector2(20 * int(seed_script.FRAMES), 20), "tohum sayfası: %s" % seed_script.LOOP_TEX.get_size())
	assert(seed_script.END_TEX.get_size() == Vector2(28 * int(seed_script.END_FRAMES), 28), "kabuk sayfası: %s" % seed_script.END_TEX.get_size())
	assert([0.0, 0.5, 0.99].map(func(g: float) -> int: return seed_script.ground_frame(g)) == [8, 9, 10], "yerde tohum -> çatlar -> filiz verir")
	for id: String in ["gonca1", "filiz1"]:
		assert(SpawnerScript.SCENES.has(id) and SpawnerScript.ID_FAMILY.has(id), "doğuş tablolarında: " + id)
		assert(AbilitiesScript.family_has_ability(SpawnerScript.ID_FAMILY[id]), "yeteneği var: " + id)
	assert(SpawnerScript.FIXED_BOSS_STATS.has("gonca1") and SpawnerScript.BOSS_HOME_TIER["gonca1"] == 5, "nihai statlı boss, kendi yuvası K5")
	assert(SpawnerScript.SUMMON_STATS.has("filiz1") and float(SpawnerScript.SUMMON_STATS["filiz1"]["speed"]) == 0.0, "Filiz minyon, kıpırdamaz")
	for tier: int in SpawnerScript.TIER_ROSTER.keys():
		assert(not SpawnerScript.TIER_ROSTER[tier].has("filiz1"), "Filiz sıradan doğuşta çıkmaz")
	assert(BossBarArtScript.display_name("gonca1") == "ZEHİRLİ GONCA" and BossBarArtScript.display_name("filiz1") == "FİLİZ", "boss barı adları")
	## Harita boss dağıtımı (kullanıcı 2026-11-14)
	## madde 1333: Gonca bataklıktan kalktı, K5 Uçan Şeytan; Gonca şimdilik boşta (test_map_pools IDLE_BOSSES)
	assert(SpawnerScript.boss_tiers_for_map("bataklik_ada") == {5: ["ucansetan1"], 10: ["banshee1"]}, "Bataklık: K5 Uçan Şeytan, K10 Banshee")
	assert(SpawnerScript.boss_tiers_for_map("col_ada") == {5: ["underground1"], 10: ["medusa1"]}, "Çöl: K5 Yeraltı, K10 (son) Medusa")
	assert(SpawnerScript.boss_tiers_for_map("ana") == SpawnerScript.NEW_BOSS_TIERS and SpawnerScript.boss_tiers_for_map("yok_boyle_harita") == SpawnerScript.boss_tiers_for_map(MapProfilesScript.DEFAULT_ID), "bilinmeyen kimlik = varsayılan ada")
	for map_id: String in MapProfilesScript.selectable_ids():
		for tier in SpawnerScript.boss_tiers_for_map(map_id).keys():
			for id in SpawnerScript.boss_tiers_for_map(map_id)[tier]:
				assert(SpawnerScript.SCENES.has(id) and SpawnerScript.FIXED_BOSS_STATS.has(id), "%s K%d bossu tanımlı: %s" % [map_id, tier, id])
	## Yuvası değişen bossların özel saldırısı yuvaya göre küçülür
	assert(SpawnerScript.boss_slot_damage_mult("balkabagi1", 5) < 1.0 and SpawnerScript.boss_slot_damage_mult("ucansetan1", 10) < 1.0, "Balkabağı / Uçan Şeytan çarpanı < 1")
	assert(is_equal_approx(SpawnerScript.boss_slot_damage_mult("gonca1", 5), 1.0), "Gonca kendi yuvasında x1")
	_cleanup()


func test_boss_stats_are_the_k5_slot_and_it_never_moves() -> void:
	var sp: Node = _spawner()
	var b: Node = _boss(sp)
	assert(is_equal_approx(b.max_health, 50000.0 * SpawnerScript.BOSS_SOLO_HEALTH_MULT * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13) and is_equal_approx(b.item_shield_max, 60000.0 * SpawnerScript.BOSS_SOLO_HEALTH_MULT * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13), "K5 yuvası x solo (madde 934): %.0f / %.0f" % [b.max_health, b.item_shield_max])
	assert(is_equal_approx(b.shield_protection, 0.92) and is_equal_approx(b.contact_damage, 90.0 * SpawnerScript.BOSS_SOLO_DAMAGE_MULT), "soğurma %92, ısırık 90 x solo (madde 934)")
	assert(b.speed == 0.0, "yerinden kıpırdamaz")
	assert(b.special_textures.has("spit") and b.special_textures.has("grow") and b.special_textures.has("ring"), "özel klipler")
	b.play_special_anim("spit", 0.9)
	assert(b.frame_sprite.hframes == 8, "tükürme klibi 8 kare")
	_cleanup()


func test_seed_volley_throws_seed_count_seeds() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp)
	var player: FakePlayer = _player(Vector2(500, 760))
	var kit: RefCounted = boss._abilities._boss_kit
	assert(kit != null and kit.get_script() == BossKitScript, "boss kiti")
	kit._ring_cd = 999.0
	kit._migrate_cd = 999.0
	kit._seed_cd = 0.0
	kit.process(0.05, player, 260.0)
	assert(kit._busy > 0.0 and boss._special_tex != null, "tükürme klibi başladı")
	for i in range(60):
		kit.process(0.02, player, 260.0)
	assert(_fx("gonca_seed").size() == BossKitScript.SEED_COUNT, "%d tohum: %d" % [BossKitScript.SEED_COUNT, _fx("gonca_seed").size()])
	_cleanup()


func test_a_landed_seed_sprouts_into_a_rooted_filiz() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	_player(Vector2(100, 100))
	var s: Node2D = _seed(boss, Vector2(400, 400), Vector2(600, 400))
	_step(s, 0.6)
	assert(s.global_position.distance_to(Vector2(600, 400)) < 1.0, "tohum hedefe düştü")
	assert(_filizler(boss).is_empty(), "henüz filizlenmedi")
	_step(s, 0.6)
	var f: Array = _filizler(boss)
	assert(f.size() == 1, "tohum Filiz oldu: %d" % f.size())
	assert((f[0] as Node2D).global_position.distance_to(Vector2(600, 400)) < 1.0 and float(f[0].speed) == 0.0, "yerinde, kıpırdamaz")
	assert(f[0].is_in_group("summons") and not f[0].has_meta("spawn_tier"), "minyon: kademe kapısını tutmaz")
	_cleanup()


func test_a_seed_landing_on_a_player_hits_and_does_not_sprout() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	var p: FakePlayer = _player(Vector2(600, 400))
	var s: Node2D = _seed(boss, Vector2(400, 400), Vector2(605, 400))
	_step(s, 1.5)
	assert(p.hits.size() == 1 and p.hits[0][1] == "gonca_seed" and p.hits[0][0] == 60.0, "düştüğü yerdeki oyuncuya 60 + zehir: %s" % str(p.hits))
	assert(_filizler(boss).is_empty(), "isabet eden tohum filizlenmez")
	_cleanup()


func test_stepping_on_a_landed_seed_crushes_it() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	var p: FakePlayer = _player(Vector2(100, 100))
	var s: Node2D = _seed(boss, Vector2(400, 400), Vector2(600, 400))
	_step(s, 0.6) ## yere düştü (oyuncu uzakta: isabet yok)
	p.global_position = Vector2(605, 402) ## üstüne bas
	_step(s, 1.0)
	assert(p.hits.is_empty(), "ezmek hasar vermez")
	assert(_filizler(boss).is_empty(), "ezilen tohum filizlenmez")
	_cleanup()


func test_killing_a_filiz_cuts_the_boss_health_and_shield() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	var f: Node = sp.spawn_summon("filiz1", Vector2(600, 400), boss)
	f._init_abilities()
	var h0: float = boss.health
	var s0: float = boss.item_shield_hp
	f.die()
	var cut: float = BossKitScript.DRAIN_FRACTION
	assert(is_equal_approx(boss.health, h0 - boss.max_health * cut), "can %%%d azaldı: %.0f -> %.0f" % [int(cut * 100.0), h0, boss.health])
	assert(is_equal_approx(boss.item_shield_hp, s0 - boss.item_shield_max * cut), "kalkan da azaldı: %.0f -> %.0f" % [s0, boss.item_shield_hp])
	## Boss canı bitince kan bağı onu öldürür
	boss.health = boss.max_health * cut * 0.5
	var f2: Node = sp.spawn_summon("filiz1", Vector2(620, 400), boss)
	f2._init_abilities()
	f2.die()
	assert(boss.is_dead, "son kesinti bossu öldürür")
	_cleanup()


func test_filiz_bite_is_a_poison_hit_and_filizler_vanish_with_the_boss() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	var p: FakePlayer = _player(Vector2(500, 500))
	var f: Node = sp.spawn_summon("filiz1", Vector2(520, 500), boss)
	f._init_abilities()
	assert(f._abilities.handle_melee_hit(p), "ısırık özel işlenir")
	assert(p.hits.size() == 1 and p.hits[0][1] == "gonca_bite" and p.hits[0][0] == f.contact_damage, "gonca_bite: %s" % str(p.hits))
	boss.is_dead = true
	f._abilities._boss_kit._grown = true
	f._abilities._boss_kit._owner_t = 1.0
	f._abilities.process(0.1, null, INF)
	assert(f.is_dead, "boss ölünce Filiz ödülsüz dağılır")
	_cleanup()


func test_the_filiz_cap_stops_sprouting() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	_player(Vector2(100, 100))
	var kit: RefCounted = boss._abilities._boss_kit
	var cap: int = kit.filiz_cap()
	assert(cap == BossKitScript.FILIZ_MAX_ALIVE, "tek oyuncu tavanı %d" % cap)
	for i in cap:
		sp.spawn_summon("filiz1", Vector2(300 + i * 30, 300), boss)
	var s: Node2D = _seed(boss, Vector2(400, 400), Vector2(600, 600))
	_step(s, 1.5)
	assert(_filizler(boss).size() == cap, "tavan dolu: yeni Filiz yok (%d)" % _filizler(boss).size())
	_cleanup()


func test_thorn_ring_hits_players_close_to_the_boss() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(500, 500))
	var near: FakePlayer = _player(Vector2(600, 500))
	var far: FakePlayer = _player(Vector2(800, 500))
	far.remove_from_group("player")
	far.add_to_group("remote_players")
	var kit: RefCounted = boss._abilities._boss_kit
	kit._seed_cd = 999.0
	kit._migrate_cd = 999.0
	kit._ring_cd = 0.0
	kit.process(0.05, near, 100.0)
	var rings: Array = _fx("gonca_ring")
	assert(rings.size() == 1, "Diken Halkası uyarısı")
	_step(rings[0], 1.0)
	assert(near.hits.size() == 1 and near.hits[0][1] == "gonca_ring", "yakındaki oyuncu: %s" % str(near.hits))
	assert(far.hits.is_empty(), "halka dışı etkilenmez")
	_cleanup()


func test_root_migration_moves_the_boss_onto_its_farthest_filiz() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(500, 500))
	var p: FakePlayer = _player(Vector2(560, 500))
	var near_f: Node = sp.spawn_summon("filiz1", Vector2(650, 500), boss)
	var far_f: Node = sp.spawn_summon("filiz1", Vector2(760, 640), boss) ## ~300 px içinde: göç menzili
	var too_far: Node = sp.spawn_summon("filiz1", Vector2(1400, 900), boss) ## menzil dışı: ekran dışına kaçış yok
	near_f._init_abilities()
	far_f._init_abilities()
	too_far._init_abilities()
	var kit: RefCounted = boss._abilities._boss_kit
	kit._seed_cd = 999.0
	kit._ring_cd = 999.0
	kit._migrate_cd = 0.0
	kit._count_t = 0.0
	var h0: float = boss.health
	kit.process(0.05, p, 60.0)
	assert(kit._busy > 0.0, "göç başladı")
	for i in range(60):
		kit.process(0.02, p, 60.0)
	assert((boss as Node2D).global_position.distance_to(Vector2(760, 640)) < 2.0, "boss menzildeki en uzak Filiz'in yerinde: %s" % str((boss as Node2D).global_position))
	assert(far_f.is_dead and not near_f.is_dead and not too_far.is_dead, "içine çekilen Filiz kayboldu, menzil dışındakine dokunulmadı")
	assert(boss.health >= h0, "içine çekilen Filiz kan bağı kesintisi yapmaz")
	_cleanup()


func test_player_poison_ticks_for_four_seconds() -> void:
	_spawner()
	var real: Node = PlayerScene.instantiate()
	_add(real)
	await get_tree().process_frame
	var hp0: float = real.health + real.item_shield_hp
	real.apply_enemy_poison(10.0)
	assert(real.get_status_effects().any(func(d: Dictionary) -> bool: return d["kind"] == "poison"), "zehir rozeti")
	for i in range(60 * 5):
		real._process_enemy_poison(1.0 / 60.0)
	var lost: float = hp0 - (real.health + real.item_shield_hp)
	assert(absf(lost - 40.0) < 7.0, "4 sn x 10 = ~40 zehir hasarı: %.1f" % lost)
	assert(real._enemy_poison_timer <= 0.0, "zehir 4 sn sonra biter")
	_cleanup()


func _quiet_kit(boss: Node) -> RefCounted:
	var kit: RefCounted = boss._abilities._boss_kit
	kit._seed_cd = 999.0
	kit._ring_cd = 999.0
	kit._migrate_cd = 999.0
	kit._spray_cd = 999.0
	kit._bite_cd = 999.0
	return kit


func test_poison_spray_warns_then_hits_far_inside_its_cone() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(500, 500))
	var target: FakePlayer = _player(Vector2(760, 520))
	var aside: FakePlayer = _player(Vector2(500, 760))
	aside.remove_from_group("player")
	aside.add_to_group("remote_players")
	var kit: RefCounted = _quiet_kit(boss)
	kit._spray_cd = 0.0
	kit.process(0.05, target, 260.0)
	var fx: Array = _fx("bitki_spit")
	assert(fx.size() == 1, "uzun tükürük uyarısı: %d" % fx.size())
	var d: Dictionary = fx[0].get("data")
	assert(str(d["kind"]) == "gonca_spray" and is_equal_approx(float(d["range"]), BossKitScript.SPRAY_RANGE) and float(d["warn"]) >= 0.9, "boss ölçeği: %s" % d)
	assert(Vector2(d["dir"]).dot((Vector2(760, 520) - Vector2(500, 500)).normalized()) > 0.99, "hedefe kilitli")
	assert(kit._busy >= BossKitScript.SPRAY_WARN and boss.ability_move_lock >= BossKitScript.SPRAY_WARN, "uyarı boyunca durur")
	for i in range(15):
		kit.process(0.02, target, 260.0)
	assert(boss._special_tex == boss.special_textures["spit"], "püskürtme anına tükürme klibi")
	fx[0]._process(0.5)
	assert(target.hits.is_empty(), "uyarıda hasar yok")
	fx[0]._process(0.55)
	fx[0]._process(0.25)
	assert(target.hits.size() == 1 and target.hits[0][1] == "gonca_spray" and float(target.hits[0][0]) > 0.0, "konideki uzak oyuncu: %s" % str(target.hits))
	assert(aside.hits.is_empty(), "koni dışı etkilenmez")
	_cleanup()


func test_spray_needs_range_and_close_players_get_the_bite_instead() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(500, 500))
	var far: FakePlayer = _player(Vector2(500 + BossKitScript.SPRAY_RANGE + 60.0, 500))
	var kit: RefCounted = _quiet_kit(boss)
	kit._spray_cd = 0.0
	kit.process(0.05, far, 400.0)
	assert(_fx("bitki_spit").is_empty() and is_equal_approx(kit._spray_cd, BossKitScript.SPRAY_RETRY), "menzil dışında püskürtmez, kısa süre sonra yeniden bakar")
	far.global_position = Vector2(560, 500)
	kit._spray_cd = 0.0
	kit._bite_cd = 0.0
	kit.process(0.05, far, 60.0)
	assert(_fx("bitki_spit").is_empty() and kit._busy > 0.0 and boss._special_tex == boss.special_textures["ring"], "dipteki oyuncuya tükürmez, ısırır")
	_cleanup()


func test_close_player_gets_bitten_automatically() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(500, 500))
	var near: FakePlayer = _player(Vector2(575, 500))
	var out: FakePlayer = _player(Vector2(500 + BossKitScript.BITE_RADIUS + 40.0, 520))
	out.remove_from_group("player")
	out.add_to_group("remote_players")
	assert(boss._abilities.melee_blocked(), "dokunma ısırığı kapalı: tek yakın saldırı kitin")
	var kit: RefCounted = _quiet_kit(boss)
	kit._bite_cd = 0.0
	kit.process(0.05, near, 75.0)
	assert(kit._busy > 0.0 and boss._special_tex == boss.special_textures["ring"], "saldırı klibi")
	var rings: Array = _fx("gonca_ring")
	assert(rings.size() == 1 and is_equal_approx(float(rings[0].get("data")["radius"]), BossKitScript.BITE_RADIUS), "küçük diken halkası uyarısı")
	_step(rings[0], BossKitScript.BITE_HIT * 0.5)
	assert(near.hits.is_empty(), "isabet klibin vuruş karesinde")
	_step(rings[0], 1.0)
	assert(near.hits.size() == 1 and near.hits[0][1] == "gonca_bite" and is_equal_approx(float(near.hits[0][0]), boss.contact_damage), "ısırık + zehir: %s" % str(near.hits))
	assert(out.hits.is_empty(), "uzaktaki ısırılmaz")
	for i in range(int(BossKitScript.BITE_CD / 0.02) + 40):
		kit.process(0.02, near, 75.0)
	for r: Node in _fx("gonca_ring"):
		_step(r, 1.0)
	assert(near.hits.size() >= 2, "yakında kaldıkça yeniden ısırır: %d" % near.hits.size())
	_cleanup()


func test_rooted_plants_are_anchored_and_ignore_pushes() -> void:
	var sp: Node = _spawner()
	var boss: Node = _boss(sp, Vector2(2000, 2000))
	var f: Node = sp.spawn_summon("filiz1", Vector2(520, 500), boss)
	assert(f.anchored and boss.anchored, "Filiz ve Gonca sabit")
	var plain: Node = sp._spawn_creature("bitki2", Vector2(900, 900), 778002)
	assert(not plain.anchored, "sıradan yaratık sabit değil")
	_cleanup()
	var w: Object = ClassDB.instantiate("EnemyWorld")
	var gw: int = 64
	var b := PackedByteArray()
	b.resize(gw * gw)
	w.call("set_grid", b, Vector2i.ZERO, Vector2i(gw, gw), 16.0, Vector2.ZERO)
	w.call("set_seed", 7)
	w.call("set_targets", PackedVector2Array([Vector2(505, 500)]), PackedInt32Array([0]), PackedByteArray([1]), PackedByteArray([0]),
		PackedFloat32Array([12.0]), PackedFloat32Array([0.0]), PackedInt64Array([1]))
	var anchored_flag: int = int(ClassDB.class_get_integer_constant("EnemyWorld", "F_ANCHORED"))
	assert(anchored_flag == 1 << 14, "C++ bayrağı: %d" % anchored_flag)
	var a: int = int(w.call("add_enemy", null, null, Vector2(500, 500), {"radius": 14.0, "speed": 0.0, "contact_interval": 1.0}))
	var n: int = int(w.call("add_enemy", null, null, Vector2(500, 540), {"radius": 14.0, "speed": 0.0, "contact_interval": 1.0}))
	w.call("add_enemy", null, null, Vector2(502, 545), {"radius": 14.0, "speed": 0.0, "contact_interval": 1.0})
	w.call("set_flags", a, anchored_flag)
	w.call("set_flags", n, 0)
	w.call("apply_knockback_force", a, Vector2.LEFT, 400.0)
	w.call("apply_knockback_force", n, Vector2.LEFT, 400.0)
	w.call("apply_skill_push", a, Vector2.UP, 80.0)
	for i in 60:
		w.call("step", 1.0 / 60.0)
	assert((w.call("get_position", a) as Vector2).distance_to(Vector2(500, 500)) < 0.01, "sabit: itme / geri tepme / oyuncu teması kıpırdatmaz: %s" % w.call("get_position", a))
	assert((w.call("get_position", n) as Vector2).distance_to(Vector2(500, 540)) > 20.0, "sabit olmayan itilir: %s" % w.call("get_position", n))
	w.free()
