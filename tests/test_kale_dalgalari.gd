extends Node

## Kale Kuşatması dalgaları (kullanıcı 2026-12-18): 2 dakikalık, tek türden, zayıftan güçlüye dalgalar; her 5. dalga boss
## (minotaur -> yeraltı canavarı -> wendigo -> balkabağı ...); Normal = diğer haritaların eğrisi; zorluk kule + üs canını ölçekler;
## orman kutuları saçılan altın; Uçan Şeytan adasından çıkmaz, kitelenince / ada boşalınca dolup yerine döner, ölünce takım güçlenir.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Spawner: GDScript = preload("res://scripts/enemy_spawner.gd")
const Waves: GDScript = preload("res://scripts/castle_waves.gd")
const DemonBoss: GDScript = preload("res://scripts/demon_boss.gd")
const CastleCore: GDScript = preload("res://scripts/castle_core.gd")
const BaseTower: GDScript = preload("res://scripts/base_tower.gd")
const Crate: GDScript = preload("res://scripts/forest_crate.gd")
const GoldDrop: GDScript = preload("res://scripts/gold_drop.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")

var _made: Array[Node] = []
var _map_before: String = ""
var _heard: Array = []
var _boons: Array = []


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var velocity: Vector2 = Vector2.ZERO
	var hits: Array = []

	func take_special_damage(amount: float, _source: Node2D, kind: String) -> void:
		hits.append([amount, kind])


func _on_wave(w: int, quiet: bool) -> void:
	_heard.append([w, quiet])


func _on_boon(id: String, tier: int, times: int, _source: String) -> void:
	_boons.append([id, tier, times])


func _begin() -> Node:
	_map_before = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	GameManager.game_time = 0.0
	NetworkManager.is_multiplayer_active = false
	_heard.clear()
	_boons.clear()
	if not NetworkManager.castle_wave_changed.is_connected(_on_wave):
		NetworkManager.castle_wave_changed.connect(_on_wave)
		NetworkManager.team_boon_granted.connect(_on_boon)
	get_tree().current_scene = self
	var sp: Node = Spawner.new()
	sp.name = "EnemySpawner"
	_add(sp)
	sp.max_concurrent_enemies = 100000
	return sp


func _add(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


func _player(pos: Vector2) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	p.global_position = pos
	return p


func _end() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for g: String in ["gold_drops", "weapon_shard_drops"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			n.free()
	if NetworkManager.castle_wave_changed.is_connected(_on_wave):
		NetworkManager.castle_wave_changed.disconnect(_on_wave)
		NetworkManager.team_boon_granted.disconnect(_on_boon)
	GameManager.game_time = 0.0
	GameManager.victory_reached = false
	GameManager.endless_active = false
	GameManager.castle_wave = 1
	GameManager.castle_wave_ends_at = -1.0
	GameManager.selected_map = _map_before


func _bosses() -> Array:
	return get_tree().get_nodes_in_group("boss").filter(func(b: Node) -> bool: return b.get("is_dead") != true)


# ---------------------------------------------------------------- tablo
func test_wave_table() -> void:
	assert(Waves.WAVE_SECONDS == 180.0 and Waves.BOSS_EVERY == 5)
	var first: Array = []
	for w in [5, 10, 15, 20]:
		first.append_array(Waves.boss_ids(w))
	assert(first == ["minotaur1", "underground1", "wendigo1", "balkabagi1"], "boss sırası: %s" % str(first))
	var bosses: Dictionary = Spawner.boss_options_for_map(MapProfiles.KALE_ID)
	for w in range(1, Waves.LAST_WAVE + 1):
		assert(bosses.has(w) == (w % 5 == 0), "boss yalnız her 5. dalgada: %d" % w)
		var ids: Array = Waves.roster(w)
		assert(not ids.is_empty() and str(Waves.info(w)["ad"]) != "")
		for id: String in ids + [str(Waves.info(w)["elit"])] + (Waves.back_line(w).get("ids", []) as Array):
			assert(Spawner.SCENES.has(id), "dalga %d: %s sahnesi var" % [w, id])
			assert(Spawner.FAMILY_MULT.has(Spawner.ID_FAMILY[id]), "%s güç eğrisine girer" % id)
		for id in Waves.boss_ids(w):
			assert(Spawner.FIXED_BOSS_STATS.has(id) and not Waves.is_forest_boss(id), "Uçan Şeytan yalnız ormanda")
	var fam: Dictionary = {}
	for w in [1, 2, 3, 6, 7, 8, 9, 16, 17, 18]:
		fam.clear()
		for id in Waves.roster(w):
			fam[Spawner.ID_FAMILY[id]] = true
		assert(fam.size() == 1, "dalga %d tek tür: %s" % [w, str(fam.keys())])


func test_boss_power_grows() -> void:
	var last := Vector2.ZERO
	for w in range(5, 101, 5):
		var p: Vector2 = Waves.power_between(w)
		assert(p.x > last.x and p.y > last.y, "boss %d öncekinden güçlü" % w)
		last = p
	assert(Waves.power_between(8).x > Waves.power_between(5).x and Waves.power_between(8).x < Waves.power_between(10).x)


# ---------------------------------------------------------------- denge
func test_normal_creatures_match_other_maps() -> void:
	var sp: Node = _begin()
	var avg := func(map_id: String, w: int) -> Vector2:
		GameManager.selected_map = map_id
		var ids: Array = Spawner.roster_for_map(map_id)[w]
		var out := Vector2.ZERO
		for id in ids:
			var e: Node = sp._spawn_regular_at(id, Vector2(900, 900), w, w, false)
			out += Vector2(e.max_health + e.item_shield_max, e.contact_damage)
			e.free()
		return out / float(ids.size())
	var prev := 0.0
	for w in [1, 2, 3, 4, 6, 7, 8, 9]:
		var dk: Vector2 = avg.call("dort_kose", w)
		var kale: Vector2 = avg.call(MapProfiles.KALE_ID, w)
		var hp_ratio: float = kale.x / dk.x / Waves.road_health_mult(w)
		var dmg_ratio: float = kale.y / dk.y / Waves.ROAD_DAMAGE_MULT
		assert(absf(hp_ratio - 1.0) < 0.15, "dalga %d canı Dört Köşe eğrisi x koridor çarpanı: %.2f" % [w, hp_ratio])
		assert(absf(dmg_ratio - 1.0) < 0.08, "dalga %d hasarı: %.2f" % [w, dmg_ratio])
		assert(kale.x > prev, "dalga %d öncekinden güçlü" % w)
		prev = kale.x
	_end()


func test_difficulty_scales_towers_and_core() -> void:
	assert(CastleCore.scaled_health(2) == CastleCore.MAX_HEALTH and BaseTower.scaled_health(2) == BaseTower.MAX_HEALTH, "Normal değişmedi")
	for lv in range(1, 6):
		assert(CastleCore.scaled_health(lv) > CastleCore.scaled_health(lv - 1) and BaseTower.scaled_health(lv) > BaseTower.scaled_health(lv - 1))
	var before: int = GameManager.difficulty
	_begin()
	MapProfiles.set(&"legacy_siege", true)
	for c: Node in get_tree().get_nodes_in_group("castle_core"):
		c.free()
	GameManager.difficulty = 4
	var core: Node = _add_made(CastleCore.spawn_for_map(get_tree(), true))
	assert(is_equal_approx(float(core.get("max_health")), CastleCore.scaled_health(4)), "üs canı zorlukla")
	for t: Node in BaseTower.spawn_for_map(get_tree(), true):
		_made.append(t)
		assert(is_equal_approx(float(t.get("max_health")), BaseTower.scaled_health(4)), "kule canı zorlukla")
	MapProfiles.set(&"legacy_siege", false)
	GameManager.difficulty = before
	_end()


func _add_made(n: Node) -> Node:
	_made.append(n)
	return n


# ---------------------------------------------------------------- akış
func test_tiers_advance_every_three_minutes_without_hold() -> void:
	var sp: Node = _begin()
	_player(Meta.SPAWN)
	assert(sp.tier_duration == 180.0)
	sp._check_tier_announcement()
	assert(_heard == [[1, false]], "ilk kademe duyurulur: %s" % str(_heard))
	assert(is_equal_approx(GameManager.castle_wave_ends_at, 180.0))
	var old: Node = sp._spawn_regular_at("slime1", Meta.SPAWN + Vector2(200, 0), 1, 1, false)
	GameManager.game_time = 181.0
	sp._announce_poll_msec = -1000
	sp._check_tier_announcement()
	assert(sp._spawn_tier == 2 and GameManager.castle_wave == 2, "kademe süreyle açılır, eskilerin ölmesi beklenmez")
	old.free()
	GameManager.game_time = 721.0
	sp._announce_poll_msec = -1000
	sp._check_tier_announcement()
	assert(sp._spawn_tier == 5 and GameManager.castle_wave_ends_at > 0.0, "boss kademesi de süreli")
	sp._check_boss_tiers()
	var b: Array = _bosses()
	assert(b.size() == 1 and str(b[0].get_meta("creature_id")) == "minotaur1", "5. kademe Minotaur")
	assert(not sp.is_boss_tier_quiet() and not sp.is_boss_retreat_active(), "boss dalgaları durdurmaz")
	GameManager.game_time = 901.0
	assert(sp._current_tier() == 6, "boss yaşasa da kademe sürer")
	_end()


func test_waves_go_past_ten_without_final() -> void:
	var sp: Node = _begin()
	_player(Meta.SPAWN)
	for w in [5, 10, 15]:
		sp._boss_tiers_spawned[w] = true
	GameManager.game_time = 17.0 * 180.0 + 5.0
	assert(sp._current_tier() == 18, "10'dan sonra da dalga dalga sürer")
	sp._check_auto_endless()
	assert(sp.get_run_phase() == 0, "sonsuz mod devreye girmez")
	var e: Node = sp._spawn_regular_at("golem1", Meta.SPAWN + Vector2(300, 0), 18, 18, false)
	var e10: Node = sp._spawn_regular_at("ork2", Meta.SPAWN + Vector2(300, 0), 10, 10, false)
	assert(e.max_health > e10.max_health * 2.0, "18. dalga 10.'dan çok güçlü")
	_end()


func test_castle_fall_then_waves_resume() -> void:
	var sp: Node = _begin()
	_player(Meta.SPAWN)
	GameManager.game_time = 370.0
	sp._check_tier_announcement()
	assert(sp._spawn_tier == 3)
	sp.castle_destroyed()
	assert(sp.get_run_phase() == 0 and not GameManager.victory_reached, "madde 1415: çekirdek/kale düşmesi zafer saymaz")
	## Zafer artık final Minotor ölünce (_check_victory -> _begin_victory); ekran ve sonsuza devam akışı aynı.
	sp._final_spawned = true
	var boss := Node.new()
	_add(boss)
	sp._final_bosses = [boss]
	sp._check_victory()
	assert(sp.get_run_phase() == 0, "final boss sağken zafer yok")
	sp._final_bosses = [null]
	sp._check_victory()
	assert(sp.get_run_phase() == 1 and GameManager.victory_reached)
	GameManager.game_time = 900.0
	assert(sp._current_tier() == 3, "zafer ekranı dalga süresinden yemez")
	assert(sp.begin_endless())
	assert(sp.get_run_phase() == 0 and sp._current_tier() == 3, "kaldığı dalgadan sürer")
	sp._check_victory()
	assert(sp.get_run_phase() == 0, "devam dedikten sonra ölü final boss zaferi yeniden açmaz")
	assert(is_equal_approx(GameManager.castle_wave_ends_at, 900.0 + 170.0), "%f" % GameManager.castle_wave_ends_at)
	_end()


func test_handover_keeps_wave_state() -> void:
	var sp: Node = _begin()
	sp._forest_next_at = 777.0
	sp._spawn_tier = 12
	sp._announced_tier = 12
	var d: Dictionary = sp.export_handover()
	var sp2: Node = Spawner.new()
	_add(sp2)
	sp2.import_handover(d)
	assert(sp2._forest_next_at == 777.0 and sp2._spawn_tier == 12 and sp2._announced_tier == 12)
	_end()


# ---------------------------------------------------------------- kutular
func test_crates_scatter_gold() -> void:
	_begin()
	var split: Array = Crate.coin_split(47, 9)
	var sum: int = 0
	for n in split:
		sum += int(n)
		assert(int(n) >= 1)
	assert(split.size() == 9 and sum == 47, "altın paralara tam bölünür")
	var c: Node2D = Crate.new()
	c.set("big", true)
	add_child(c)
	c.global_position = Vector2(40000, 40000)
	c.call("setup", Crate.MISSION_ID, 0, 40.0, 0.0, true)
	c.call("take_damage", 100.0)
	assert(GoldDrop.burst_origin(Vector2(40030, 40000)) == Vector2(40000, 40000), "paralar kutudan fırlar (her istemcide)")
	await get_tree().process_frame
	await get_tree().process_frame
	var golds: Array = get_tree().get_nodes_in_group("gold_drops")
	var total: int = 0
	for g: Node in golds:
		total += int(g.get("amount"))
	assert(golds.size() >= Crate.COINS[1][0], "çok sayıda para: %d" % golds.size())
	assert(total >= int(Crate.GOLD[1][0]), "toplam %d" % total)
	_end()


# ---------------------------------------------------------------- orman bossu
func _lair(sp: Node) -> Node:
	var b: Node = sp.spawn_forest_boss()
	b._init_abilities()
	return b


func _tick(b: Node, seconds: float, each: Callable = Callable()) -> void:
	var kit: Object = b._abilities._boss_kit
	for i in range(int(seconds * 30.0)):
		if each.is_valid():
			each.call()
		kit.call("process", 1.0 / 30.0, null, 0.0)
		var away: float = (b as Node2D).global_position.distance_to(Meta.ORMAN_BOSS_ALANLARI[0])
		assert(away <= DemonBoss.LAIR_BOSS_RANGE + 1.0, "boss inden en çok %.0f uzaklaşır: %.0f" % [DemonBoss.LAIR_BOSS_RANGE, away])


func test_island_polygon() -> void:
	for p: Vector2 in Meta.ORMAN_BOSS_ALANLARI:
		assert(Waves.on_forest_island(p), "in içinde: %s" % p)
	for p: Vector2 in Meta.ORMAN_KUTULARI + [Meta.SPAWN, Meta.KALE.get_center(), Meta.KULELER[0], Vector2(2128, 960), Vector2(1500, 1100)]:
		assert(not Waves.on_forest_island(p), "in dışında: %s" % p)
	for lane: Array in Meta.YOLLAR:
		for p: Vector2 in lane:
			assert(not Waves.on_forest_island(p), "üst yoldan geçen bossu uyandırmaz: %s" % p)


func test_forest_boss_idles_engages_and_resets() -> void:
	var sp: Node = _begin()
	var home: Vector2 = Meta.ORMAN_BOSS_ALANLARI[0]
	var p: FakePlayer = _player(home + Vector2(-600, 60))
	sp._check_forest_boss()
	var b: Node = sp._living_forest_boss()
	assert(b != null and str(b.get_meta("creature_id")) == "ucansetan1", "orman bossu doğdu")
	b._init_abilities()
	var count: int = sp._regular_enemy_count()
	assert(count == 0, "dalga sayımına girmez: %d" % count)
	_tick(b, 2.0)
	assert(not b.is_in_group("boss") and (b as Node2D).global_position.distance_to(home) < 2.0, "uzaktaki oyuncuya bakmaz")
	p.global_position = home + Vector2(-150, 60)
	_tick(b, 0.2)
	assert(b.is_in_group("boss"), "yaklaşınca savaşa girer")
	b.health = b.max_health * 0.3
	b.item_shield_hp = 0.0
	p.global_position = home + Vector2(0, 900)
	_tick(b, DemonBoss.LAIR_GONE_TIME - 1.0)
	assert(b.is_in_group("boss") and b.health < b.max_health * 0.5, "kısa süre uzaklaşınca savaş sürer")
	_tick(b, 1.2)
	assert(not b.is_in_group("boss") and is_equal_approx(b.health, b.max_health) and is_equal_approx(b.item_shield_hp, b.item_shield_max), "iyice uzaklaşılınca canı dolar, agrosu sıfırlanır")
	_tick(b, 3.0)
	assert((b as Node2D).global_position.distance_to(home) < 2.0, "yerine döner")
	_end()


func test_forest_boss_keeps_fighting_when_pulled_out() -> void:
	var sp: Node = _begin()
	var home: Vector2 = Meta.ORMAN_BOSS_ALANLARI[0]
	var p: FakePlayer = _player(home + Vector2(150, 40))
	var b: Node = _lair(sp)
	_tick(b, 0.2)
	assert(b.is_in_group("boss"))
	b.health = b.max_health * 0.6
	p.global_position = home + Vector2(-150, 110)
	_tick(b, 3.0)
	assert(b.is_in_group("boss"), "inin köşesindeki oyuncuyla savaş sürer")
	p.global_position = home + Vector2(-420, 200)
	_tick(b, 12.0, func() -> void: assert(b.is_in_group("boss"), "inden çekilince agrosu bozulmaz"))
	assert(b.health < b.max_health * 0.9, "canı dolmaz: %.2f" % (b.health / b.max_health))
	_end()


func test_forest_boss_grows_with_waves_and_grants_boon() -> void:
	var sp: Node = _begin()
	_player(Meta.SPAWN)
	var b: Node = _lair(sp)
	var hp: float = b.max_health
	var dm: float = float(b.get_meta("boss_damage_mult"))
	_tick(b, 0.1)
	sp._spawn_tier = 16
	sp._check_forest_boss()
	assert(int(b._current_tier) == 16 and b.max_health > hp * 2.0 and float(b.get_meta("boss_damage_mult")) > dm, "beklerken dalgayla güçlenir")
	var fresh: Node = sp._spawn_creature("ucansetan1", Meta.ORMAN_BOSS_ALANLARI[0], 0)
	sp._setup_boss_enemy(fresh, "ucansetan1", 16, 1)
	assert(absf(b.max_health / fresh.max_health - 1.0) < 0.01, "sonradan katılan aynı canı kurar")
	assert(absf(float(b.get_meta("boss_damage_mult")) / float(fresh.get_meta("boss_damage_mult")) - 1.0) < 0.01)
	fresh.free()
	GameManager.game_time = 100.0
	b.die()
	assert(_boons.size() == 1 and Waves.BOONS.has(_boons[0][0]), "ölünce takım güçlenir: %s" % str(_boons))
	assert(sp._forest_next_at == 100.0 + Waves.FOREST_RESPAWN)
	b.free()
	sp._check_forest_boss()
	assert(sp._living_forest_boss() == null, "hemen geri gelmez")
	GameManager.game_time = 100.0 + Waves.FOREST_RESPAWN + 1.0
	sp._check_forest_boss()
	var b2: Node = sp._living_forest_boss()
	assert(b2 != null, "bir süre sonra geri gelir")
	b2.dismiss_without_reward()
	assert(_boons.size() == 1, "kale düşünce dağılması ödül vermez")
	_end()


func test_forest_boss_is_weak_early_and_unchanged_late() -> void:
	var early: Vector2 = Waves.forest_power(1)
	assert(is_equal_approx(early.x, Waves.FOREST_EARLY_POWER.x), "1. dalga canı: %s" % early)
	for w in range(2, Waves.FOREST_FULL_WAVE + 3):
		assert(Waves.forest_power(w).x > Waves.forest_power(w - 1).x and Waves.forest_power(w).y > Waves.forest_power(w - 1).y, "dalgayla artar: %d" % w)
	assert(Waves.forest_power(16).is_equal_approx(Waves.power_between(16) * Waves.FOREST_POWER), "geç oyun aynı")


func test_forest_boss_hits_soft_early() -> void:
	assert(is_equal_approx(Waves.boss_damage_mult(Waves.FOREST_BOSS_ID, 1, 16), 5.2 / 38.2), "1. dalga hasarı dalgaya göre")
	for w in range(2, 17):
		assert(Waves.boss_damage_mult(Waves.FOREST_BOSS_ID, w, 16) > Waves.boss_damage_mult(Waves.FOREST_BOSS_ID, w - 1, 16), "artar: %d" % w)
	assert(is_equal_approx(Waves.FOREST_BURN_FULL_HIT, 200.0 * Waves.boss_damage_mult(Waves.FOREST_BOSS_ID, 8, 16)), "8. dalgadan itibaren yanma tam")
	_begin()
	var p: Node = PlayerScene.instantiate()
	_add(p)
	p.is_indoors = false
	p.max_health = 5000.0
	p.health = 5000.0
	var hit: float = 200.0 * Waves.boss_damage_mult(Waves.FOREST_BOSS_ID, 1, 16)
	p.take_special_damage(hit, null, "demonfire")
	assert(is_equal_approx(p._enemy_burn_dps, 50.0 * hit / Waves.FOREST_BURN_FULL_HIT), "erken yanma zayıf: %.1f" % p._enemy_burn_dps)
	_end()


func test_boon_shows_in_status_effects() -> void:
	_begin()
	var p: Node = PlayerScene.instantiate()
	_add(p)
	p.note_team_boon("damage", Waves.BOON_TIMES)
	p.note_team_boon("damage", Waves.BOON_TIMES)
	var found: Array = p.get_status_effects().filter(func(e: Dictionary) -> bool: return str(e["id"]) == "team_boon_damage")
	assert(found.size() == 1 and bool(found[0]["is_buff"]) and int(found[0]["stacks"]) == 2 and is_equal_approx(float(found[0]["gain"]), Waves.boon_value("damage") * 2.0), str(found))
	assert(ResourceLoader.exists(str(found[0]["icon_path"])))
	assert(int(((p.get_rejoin_snapshot()["boons"] as Dictionary)["damage"] as Array)[0]) == 2, "yeniden katılınca kalır")
	_end()


func test_boon_text_matches_real_gain() -> void:
	_begin()
	var p: Node = PlayerScene.instantiate()
	_add(p)
	var read: Dictionary = {
		"damage": func() -> float: return p.damage_bonus, "max_health": func() -> float: return p.max_health,
		"crit_damage": func() -> float: return p.crit_damage_bonus * 100.0, "cooldown_reduction": func() -> float: return p.cooldown_reduction_percent * 100.0,
		"shield_amount": func() -> float: return p.shield_max_percent * 100.0, "speed": func() -> float: return p.speed_card_percent * 100.0,
		"lifesteal": func() -> float: return p.lifesteal_percent * 100.0, "health_regen": func() -> float: return p.heal_regen_card_bonus,
	}
	for id: String in Waves.BOONS:
		if not read.has(id):
			assert(id == "fire_rate")
			continue
		var before: float = (read[id] as Callable).call()
		for i in range(Waves.BOON_TIMES):
			p.apply_upgrade(id, Waves.BOON_TIER)
		var gain: float = (read[id] as Callable).call() - before
		assert(absf(gain - Waves.boon_value(id)) < 0.06, "%s: yazı %.2f, gerçek %.2f" % [id, Waves.boon_value(id), gain])
	_end()


## Afiş 360 px'lik küçük levha: hiçbir dalganın adı "..." ile kesilmemeli (oyunda "SLIME S..." görünüyordu).
func test_wave_banner_fits_the_small_notice() -> void:
	var notice: GDScript = load("res://scripts/game_notice.gd")
	var main: Node = (load("res://scripts/main.gd") as GDScript).new()
	var was: bool = notice.get("compact")
	notice.call("set_compact", true)
	for wave in range(1, 40):
		var text: String = main.call("castle_wave_banner", wave)
		var n: Control = notice.call("banner", "tier", text)
		assert(not str(n.get("_c_title")).ends_with("..."), "dalga %d afişi sığmıyor: %s" % [wave, text])
		n.free()
	notice.call("set_compact", was)
	main.free()


func test_new_host_after_continue_does_not_raise_victory_again() -> void:
	var sp: Node = _begin()
	_player(Meta.SPAWN)
	GameManager.victory_reached = true
	GameManager.endless_active = true
	GameManager.game_time = 100000.0
	sp._check_final_minotaur()
	assert(not sp._final_spawned and _bosses().is_empty(), "zafer alınmış koşuda final boss yeniden doğmaz: %d" % _bosses().size())
	_end()
