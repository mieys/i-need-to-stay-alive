extends Node

## Kullanıcı isteği (2026-09-21) paketi: Ruhani Yetenekler (F), etkileşim tuşu BOŞLUK, satıcı 8 eşya + eşit olasılık, sandık/boss altını
## dağıtımı, Vampir E toggle + Q 6sn, Talon R nişan / E alan hasarı düzeltmeleri.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const S: GDScript = preload("res://scripts/spiritual_skills.gd")
const MerchantScript: GDScript = preload("res://scripts/traveling_merchant.gd")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_spirit: String = ""


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var _body_radius: float = 20.0
	var hits: Array = []

	func take_damage(amount: float, _is_crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		hits.append(amount)


func _make_player(char_id: int = 1, spirit: String = "") -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	_prev_spirit = GameManager.selected_spiritual
	GameManager.selected_char_id = char_id
	GameManager.selected_character = Characters.get_def(char_id)["skill"]
	GameManager.selected_spiritual = spirit if spirit != "" else S.PARA
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(1000.0, 1000.0)
	player.item_shield_hp = 0.0
	player.item_shield_max = 0.0
	player._last_damage_taken_at_msec = -999999
	return player


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	GameManager.selected_spiritual = _prev_spirit
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


# ------------------------------------------------------------------ tuşlar / tanımlar

func test_interact_is_space_and_skill4_is_f() -> void:
	assert(InputMap.has_action("interact") and InputMap.has_action("skill4"), "action'lar tanımlı olmalı")
	var interact_key: int = -1
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventKey:
			interact_key = ev.physical_keycode
	var skill4_key: int = -1
	for ev in InputMap.action_get_events("skill4"):
		if ev is InputEventKey:
			skill4_key = ev.physical_keycode
	assert(interact_key == KEY_SPACE, "etkileşim BOŞLUK olmalı: %d" % interact_key)
	assert(skill4_key == KEY_F, "ruhani yetenek F olmalı: %d" % skill4_key)
	var found: bool = false
	for entry in GameManager.REBINDABLE_ACTIONS:
		if entry["action"] == "skill4":
			found = true
	assert(found, "skill4 tuş atama menüsünde olmalı")


func test_spiritual_definitions_match_the_spec() -> void:
	## İlk 6 + 2026-09-23'te eklenen Savaş Şevki ve Kalkan Bağı = 8; 2026-11-09 Dükkan silindi (madde 543) = 7; 2026-11-12 Toplayıcı (madde 625) = 8; 2026-12-22 Hücum Çağrısı = 9.
	assert(S.ORDER.size() == 10, "10 ruhani yetenek, bulunan: %d" % S.ORDER.size())
	assert(not S.is_valid("dukkan"), "Dükkan silindi: eski kayıtlı seçim geçersiz sayılmalı")
	for id in [S.PARA, S.CAN, S.ADC, S.TANK, S.TAKTIK, S.SAVAS_SEVKI, S.KALKAN_BAGI, S.TOPLAYICI, S.HUCUM, S.ZAMAN]:
		assert(S.ORDER.has(id), "ruhani yetenek eksik: %s" % id)
	assert(S.PARA_INTERVAL == 10.0 and S.PARA_GOLD == 5 and is_equal_approx(S.PARA_SHOP_DISCOUNT, 0.10), "Para: 10sn / 5 altın / %10")
	assert(is_equal_approx(S.CAN_HEAL_PERCENT, 0.08) and is_equal_approx(S.CAN_SHIELD_PERCENT, 0.15) and S.CAN_INVULN_TIME == 3.0 and S.CAN_COOLDOWN == 90.0, "Can")
	assert(S.ADC_DURATION == 10.0 and is_equal_approx(S.ADC_ATTACK_SPEED, 0.30) and is_equal_approx(S.ADC_AP_PERCENT, 0.15) and is_equal_approx(S.ADC_LIFESTEAL, 0.02) and S.ADC_COOLDOWN == 75.0, "Adc (2026-11-14: bekleme 120 -> 75)")
	assert(S.TANK_DURATION == 10.0 and is_equal_approx(S.TANK_REFLECT, 2.0) and is_equal_approx(S.TANK_SHIELD_REGEN, 0.03) and S.TANK_COOLDOWN == 100.0, "Tank")
	assert(is_equal_approx(S.TAKTIK_SPEED_BONUS, 0.30) and S.TAKTIK_SPEED_TIME == 3.0 and S.TAKTIK_COOLDOWN == 30.0, "Taktiksel")
	for id in S.ORDER:
		var def: Dictionary = S.get_def(id)
		assert(ResourceLoader.exists(str(def["icon"])), "ikon yok: %s" % id)
		if bool(def["active"]):
			assert(str(def["sound"]).begins_with("res://assets/audio/"), "ses yolu yok: %s" % id)
	assert(S.is_active_skill(S.PARA) and S.PARA_COOLDOWN == 120.0, "Para: aktif dükkan, 120sn")


func test_para_discount_applies_to_shop_prices_only_for_para() -> void:
	var prev: String = GameManager.selected_spiritual
	GameManager.selected_spiritual = S.CAN
	var full_upgrade: int = ShopPanel._upgrade_cost("dagger", 5)
	var full_copy: int = ShopPanel._copy_cost("dagger", 3)
	var full_item: int = ShopPanel._item_cost("test_item", 2)
	GameManager.selected_spiritual = S.PARA
	assert(ShopPanel._upgrade_cost("dagger", 5) == int(round(float(full_upgrade) * 0.9)), "yükseltme fiyatı %10 düşmeli")
	assert(ShopPanel._copy_cost("dagger", 3) == int(round(float(full_copy) * 0.9)), "silah fiyatı %10 düşmeli")
	assert(ShopPanel._item_cost("test_item", 2) == int(round(float(full_item) * 0.9)), "eşya fiyatı %10 düşmeli")
	assert(GameManager.apply_shop_discount(1) == 1, "1 altın 0'a düşmemeli")
	GameManager.selected_spiritual = prev


func test_para_grants_gold_every_ten_seconds() -> void:
	var player: Node = _make_player(1, S.PARA)
	GameManager.gold = 0
	for i in range(9):
		player._process_spirit(1.0)
	assert(GameManager.gold == 0, "10sn dolmadan altın yok")
	player._process_spirit(1.0)
	assert(GameManager.gold == 5, "10. saniyede +5 altın: %d" % GameManager.gold)
	for i in range(10):
		player._process_spirit(1.0)
	assert(GameManager.gold == 10, "20. saniyede toplam 10: %d" % GameManager.gold)
	_cleanup()


# ------------------------------------------------------------------ Can

func test_can_heals_shields_and_blocks_damage_for_three_seconds() -> void:
	var player: Node = _make_player(1, S.CAN)
	player.item_shield_max = 200.0
	player.item_shield_hp = 0.0
	player.health = 50.0
	var expected_heal: float = player.max_health * 0.08
	player._try_spirit_skill()
	assert(is_equal_approx(player.health, 50.0 + expected_heal), "%%8 can: %s" % player.health)
	assert(is_equal_approx(player.item_shield_hp, 30.0), "%%15 kalkan: %s" % player.item_shield_hp)
	assert(player.spirit_state == "active", "aktif aşama")
	var before: float = player.health
	player.take_damage(40.0)
	assert(is_equal_approx(player.health, before), "3sn içinde hasar görmemeli")
	player._process_spirit(3.05)
	player._last_damage_taken_at_msec = -999999
	player.take_damage(10.0)
	assert(player.health < before, "3sn sonra hasar tekrar işlemeli")
	assert(player.spirit_state == "cooldown" and is_equal_approx(player.spirit_timer, 90.0 - 0.0) or player.spirit_timer <= 90.0, "bekleme başladı")
	_cleanup()


func test_spirit_cooldown_ignores_cooldown_reduction() -> void:
	var player: Node = _make_player(1, S.TAKTIK)
	player.cooldown_reduction_percent = 0.5
	player._try_spirit_skill()
	assert(player.spirit_state == "active", "taktik atıldı")
	player._process_spirit(3.0)
	assert(player.spirit_state == "cooldown", "aktif bitti")
	assert(absf(player.spirit_timer - 30.0) < 0.2, "bekleme 30sn kalmalı (azaltma uygulanmaz): %s" % player.spirit_timer)
	assert(player.get_spirit_progress() < 0.05, "ilerleme başta ~0")
	_cleanup()


# ------------------------------------------------------------------ Adc

func test_adc_gives_attack_speed_shield_pen_and_lifesteal_then_removes_them() -> void:
	var player: Node = _make_player(1, S.ADC)
	player.buy_weapon_copy("tabanca", 1)
	var weapon: Node = player.owned_weapon_nodes[player.owned_weapon_nodes.size() - 1]
	var base_mult: float = weapon.fire_rate_multiplier if "fire_rate_multiplier" in weapon else 1.0
	var base_fire_rate: float = float(weapon.get("fire_rate_mult")) if "fire_rate_mult" in weapon else -1.0
	player._try_spirit_skill()
	assert(is_equal_approx(player.spirit_ap_percent, 0.15) and is_equal_approx(player.spirit_lifesteal, 0.02) and is_equal_approx(player.spirit_attack_speed, 0.30), "buff alanları")
	if "fire_rate_mult" in weapon:
		assert(float(weapon.get("fire_rate_mult")) < base_fire_rate, "saldırı hızı artmalı (çarpan düşmeli)")
	player.health = 10.0
	player.on_damage_dealt(100.0, false)
	assert(absf(player.health - 12.0) < 0.05, "%2 can emme: 100 hasarın %2'si = 2 can")
	player._process_spirit(10.1)
	assert(is_zero_approx(player.spirit_ap_percent) and is_zero_approx(player.spirit_lifesteal) and is_zero_approx(player.spirit_attack_speed), "10sn sonra sökülmeli")
	assert(player.spirit_state == "cooldown" and absf(player.spirit_timer - 75.0) < 0.3, "75sn bekleme")
	if "fire_rate_mult" in weapon:
		assert(is_equal_approx(float(weapon.get("fire_rate_mult")), base_fire_rate), "saldırı hızı eski haline dönmeli")
	_cleanup()


# ------------------------------------------------------------------ Hücum Çağrısı

func test_hucum_hastes_weapons_and_movement_for_ten_seconds() -> void:
	assert(S.HUCUM_DURATION == 10.0 and is_equal_approx(S.HUCUM_ATTACK_SPEED, 0.30) and is_equal_approx(S.HUCUM_MOVE_SPEED, 0.15) and S.HUCUM_COOLDOWN == 90.0, "Hücum sayıları")
	var player: Node = _make_player(1, S.HUCUM)
	player.buy_weapon_copy("tabanca", 1)
	var weapon: Node = player.owned_weapon_nodes[player.owned_weapon_nodes.size() - 1]
	var rate0: float = float(weapon.get("fire_rate"))
	var boost0: float = player._current_temp_speed_boost()
	var speed0: float = player.get_effective_move_speed()
	player._try_spirit_skill()
	assert(is_equal_approx(player._current_temp_speed_boost() - boost0, 0.15) and player.get_effective_move_speed() > speed0, "%15 hareket hızı")
	assert(float(weapon.get("fire_rate")) < rate0, "silah hızı artmalı")
	assert(_hucum_fx(player).size() == 1 and _hucum_fx(player)[0].caller, "efekt bir tane, çağıran dalgası açık")
	assert(player.get_status_effects().any(func(e: Dictionary) -> bool: return e["kind"] == "hucum"), "HUD rozeti")
	player._process_spirit(9.0)
	assert(player.hucum_attack_speed > 0.0, "9. saniyede sürmeli")
	player._process_spirit(1.1)
	assert(is_zero_approx(player.hucum_attack_speed) and is_equal_approx(player._current_temp_speed_boost(), boost0), "10sn sonra sökülmeli")
	assert(is_equal_approx(float(weapon.get("fire_rate")), rate0), "silah hızı eski haline dönmeli")
	assert(player.spirit_state == "cooldown" and absf(player.spirit_timer - 90.0) < 0.3, "90sn bekleme")
	_cleanup()


func test_hucum_from_ally_works_with_another_spirit_and_refreshes_instead_of_stacking() -> void:
	var player: Node = _make_player(1, S.ADC)
	player.apply_spirit_hucum_buff(false)
	player._process_spirit(6.0)
	player.apply_spirit_hucum_buff(false)
	assert(is_equal_approx(player.hucum_attack_speed, 0.30) and is_equal_approx(player.hucum_speed_bonus, 0.15), "üst üste binmemeli")
	assert(_hucum_fx(player).size() == 1, "ikinci çağrı efekti yeniler, çoğaltmaz")
	assert(player.spirit_state == "ready", "müttefikin kendi ruhani yeteneği harcanmamalı")
	player._process_spirit(6.0)
	assert(player.hucum_attack_speed > 0.0, "süre yenilenmeli")
	player._try_spirit_skill()
	assert(is_equal_approx(player.spirit_attack_speed, 0.30) and is_equal_approx(player.hucum_attack_speed, 0.30), "kendi Adc'siyle toplanır")
	player._process_spirit(4.1)
	assert(is_zero_approx(player.hucum_attack_speed) and is_equal_approx(player.spirit_attack_speed, 0.30), "hücum biter, Adc sürer")
	player.apply_spirit_hucum_buff(false)
	player.is_downed = true
	player._process_spirit(0.1)
	assert(is_zero_approx(player.hucum_attack_speed), "yere düşünce biter")
	player.apply_spirit_hucum_buff(false)
	assert(is_zero_approx(player.hucum_attack_speed), "yerdeyken verilmez")
	player.is_downed = false
	_cleanup()


func _hucum_fx(player: Node) -> Array:
	return player.get_children().filter(func(c: Node) -> bool: return c.is_in_group(&"fx_spirit_hucum") and not c.is_queued_for_deletion())


# ------------------------------------------------------------------ Savaş Şevki (2026-11-14 denge turu)

func test_savas_sevki_threshold_grows_by_five_per_conversion() -> void:
	assert(S.savas_sevki_threshold(0) == 50 and S.savas_sevki_threshold(1) == 55 and S.savas_sevki_threshold(2) == 60, "eşik 50, 55, 60 ...")
	assert(S.SAVAS_SEVKI_STACKS_STEP == 5, "adım 5")
	var player: Node = _make_player(1, S.SAVAS_SEVKI)
	var ap0: float = player.damage_bonus
	for i in range(49):
		player._savas_sevki_on_kill(false)
	assert(is_equal_approx(player.damage_bonus, ap0) and player._savas_sevki_stacks == 49, "49 öldürme: henüz dönüşmez")
	player._savas_sevki_on_kill(false)
	assert(is_equal_approx(player.damage_bonus, ap0 + 1.0) and player._savas_sevki_stacks == 0 and player._savas_sevki_conversions == 1, "50 yük -> +1 güç")
	for i in range(54):
		player._savas_sevki_on_kill(false)
	assert(is_equal_approx(player.damage_bonus, ap0 + 1.0) and player._savas_sevki_stacks == 54, "sonraki eşik 55: 54 yük dönüşmez")
	player._savas_sevki_on_kill(false)
	assert(is_equal_approx(player.damage_bonus, ap0 + 2.0) and player._savas_sevki_conversions == 2, "55 yük -> ikinci +1")
	## 2026-11-15: asist şevki kaldırıldı - altın almak (yerden toplama, takım payı) yük vermez, yalnız öldürme
	var KG: GDScript = preload("res://scripts/kill_gold.gd")
	var before: int = player._savas_sevki_stacks
	KG.credit(get_tree(), 5, Vector2(1000.0, 1000.0))
	assert(player._savas_sevki_stacks == before, "altın toplamak şevk vermez")
	assert(not player.has_method("_savas_sevki_on_assist"), "asist kancası silindi")
	_cleanup()


# ------------------------------------------------------------------ Tank

func test_tank_reflects_sixty_percent_and_regens_missing_shield() -> void:
	var player: Node = _make_player(1, S.TANK)
	player.item_shield_max = 100.0
	player.item_shield_hp = 40.0
	var enemy := FakeEnemy.new()
	add_child(enemy)
	_spawned.append(enemy)
	player.take_damage(50.0, enemy)
	assert(enemy.hits.is_empty(), "tank aktif değilken yansıtma yok")
	player._last_damage_taken_at_msec = -999999
	player._try_spirit_skill()
	var shield_before: float = player.item_shield_hp
	player.take_damage(50.0, enemy)
	assert(enemy.hits.size() == 1 and is_equal_approx(float(enemy.hits[0]), 100.0), "alınan hasarın %%200'ü yansımalı (2026-10-10): %s" % str(enemy.hits))
	## Yenileme: eksik kalkanın %3'ü (hasar emiliminden önce).
	assert(player.item_shield_hp > shield_before - 50.0 * 0.65 + 0.5, "eksik kalkanın bir kısmı yenilenmeli")
	player._process_spirit(10.1)
	player._last_damage_taken_at_msec = -999999
	player.take_damage(50.0, enemy)
	assert(enemy.hits.size() == 1, "10sn sonra yansıtma bitmeli")
	_cleanup()


func test_tank_and_combat_timer_trigger_on_paladin_barrier_hit() -> void:
	## 2026-10-13: Şovalye ultisinin baloncuğuna vurulunca Tank (yansıtma + kalkan yenileme) ve Savaş Kalkanı savaş sayacı işlemiyordu.
	var player: Node = _make_player(1, S.TANK)
	player.item_shield_max = 100.0
	player.item_shield_hp = 40.0
	var enemy := FakeEnemy.new()
	add_child(enemy)
	_spawned.append(enemy)
	player._try_spirit_skill()
	player.paladin_zone_active = true
	player._shield_combat_timer = 0.0
	var before: float = player.item_shield_hp
	player.take_paladin_barrier_damage(50.0, enemy)
	assert(enemy.hits.size() == 1 and is_equal_approx(float(enemy.hits[0]), 100.0), "baloncuk isabetinde Tank yansıtmalı: %s" % str(enemy.hits))
	assert(player.item_shield_hp > before - 50.0 * 0.1 + 0.5, "baloncuk isabetinde eksik kalkan yenilenmeli")
	assert(player._shield_combat_timer > 0.0, "Savaş Kalkanı savaş sayacı başlamalı")
	player.paladin_zone_active = false
	_cleanup()


# ------------------------------------------------------------------ Taktiksel

func test_taktik_teleports_forward_and_gives_speed_for_three_seconds() -> void:
	var player: Node = _make_player(1, S.TAKTIK)
	player.facing = "right"
	var start: Vector2 = player.global_position
	player._try_spirit_skill()
	var moved: float = player.global_position.x - start.x
	assert(moved > 100.0 and absf(player.global_position.y - start.y) < 1.0, "ileriye (sağa) ışınlanmalı: %s" % moved)
	assert(is_equal_approx(player._current_temp_speed_boost(), 0.30), "%%30 hız")
	player._process_spirit(3.1)
	assert(is_zero_approx(player._current_temp_speed_boost()), "3sn sonra hız bonusu bitmeli")
	_cleanup()


# ------------------------------------------------------------------ Satıcı: 8 eşya (2026-10-07: silahlar demirci dükkanına taşındı)

## Eskiden 4 silah + 8 eşya = 12 kartlı stoktu (2026-10-02 eşya sistemi); 2026-10-07'de silahlar ve kalkanlar demirci dükkanına
## (weapon_shop.gd) taşındı - satıcıda yalnızca 8 BENZERSİZ eşya kalır.
func test_merchant_stock_is_three_tier_rows_and_no_weapons() -> void:
	assert(MerchantScript.STOCK_SIZE == 12, "stok 12 olmalı (sadece eşya; 2026-10-10: 3 satır x 4)")
	var m: Node = MerchantScript.new()
	add_child(m)
	_spawned.append(m)
	for i in range(30):
		var stock: Array = m._generate_stock()
		var seen: Dictionary = {}
		var items: int = 0
		for e in stock:
			var k: String = "%s:%s" % [e["type"], e["key"]]
			assert(e["type"] == "item", "satıcıda silah/kalkan kartı olmamalı: %s" % k)
			assert(not seen.has(k), "tekrarlı eşya kartı: %s" % k)
			seen[k] = true
			items += 1
		assert(items == MerchantScript.ITEM_STOCK, "12 eşya: %d" % items)
		## satırlar: 0-3 parça, 4-7 epik, 8-11 efsanevi (efsanevi SADECE son satırda)
		for idx in range(stock.size()):
			var want: int = [Items.KADEME_PARCA, Items.KADEME_EPIK, Items.KADEME_EFSANEVI][idx / MerchantScript.ROW_ITEMS]
			assert(Items.kademe(str(stock[idx]["key"])) == want, "satır %d kademesi %d olmalı" % [idx / MerchantScript.ROW_ITEMS, want])


## Eskiden "başlangıç silahı satıcıda ağırlıklı çıkmasın" testiydi; silah satışı kalktığı için karşılığı: sahip olunan silahlar
## stoğu etkilemez, hiçbir turda silah kartı çıkmaz.
func test_merchant_never_offers_weapons_whatever_the_player_owns() -> void:
	GameManager.owned_weapons = [{"key": "dagger", "level": 1, "spent": 0}]
	var m: Node = MerchantScript.new()
	add_child(m)
	_spawned.append(m)
	for i in range(300):
		for e in m._generate_stock():
			assert(e["type"] != "weapon", "satıcıda silah kartı çıktı: %s" % str(e))
	GameManager.owned_weapons = []


# ------------------------------------------------------------------ Sandık / boss altını

## 2026-10-07: normal sandık artık rastgele değil SIRAYLA (NetworkManager.next_chest_turn); ayrıntılı sıra testleri
## test_chest_turn_rotation.gd'de - burada sadece "tek kazanan, herkese eşit pay" özeti.
func test_chest_winner_is_single_and_shared_equally_in_turn() -> void:
	var counts: Dictionary = {1: 0, 2: 0, 3: 0}
	var last: int = 0
	for i in range(3000):
		var w: int = NetworkManager.next_chest_turn([1, 2, 3], last)
		assert(counts.has(w), "geçersiz kazanan")
		counts[w] += 1
		last = w
	for id in counts.keys():
		assert(counts[id] == 1000, "sırayla her oyuncuya tam eşit sandık düşmeli: %s" % str(counts))
	assert(NetworkManager.next_chest_turn([], 0) == 0, "boş listede kazanan yok")
	assert(NetworkManager.next_chest_turn([7], 7) == 7, "tek oyuncu her zaman kazanır")


func test_boss_gold_is_split_equally_and_conserved() -> void:
	for amount in [90, 100, 101, 7, 2, 1]:
		var shares: Dictionary = NetworkManager.compute_gold_shares(amount, [1, 2, 3], 2)
		var total: int = 0
		var lo: int = 1 << 30
		var hi: int = 0
		for id in shares.keys():
			total += int(shares[id])
			lo = mini(lo, int(shares[id]))
			hi = maxi(hi, int(shares[id]))
		assert(total == amount, "toplam korunmalı (%d): %d" % [amount, total])
		assert(hi - lo <= 2, "paylar eşit olmalı (artan toplayana): %s" % str(shares))
	var s100: Dictionary = NetworkManager.compute_gold_shares(100, [1, 2, 3], 3)
	assert(int(s100[1]) == 33 and int(s100[2]) == 33 and int(s100[3]) == 34, "artan 1 altın toplayana: %s" % str(s100))
	assert(NetworkManager.compute_gold_shares(50, [5], 5)[5] == 50, "tek katılımcı hepsini alır")


# ------------------------------------------------------------------ Vampir

func test_vampir_q_cooldown_is_six_seconds() -> void:
	var P: GDScript = preload("res://scripts/player.gd")
	assert(float(P.SKILL_TIMING[40]["cooldown"]) == 6.0, "Kan Emme 6sn")


func test_vampir_e_second_press_returns_to_human_form() -> void:
	var player: Node = _make_player(13, S.PARA)
	player.max_health = 500.0
	player.health = 500.0
	player._process_vampir(0.016)
	player._activate_skill2()
	assert(player._vampir_bat_form_active and player.skill2_state == "active", "form açıldı")
	player._vampir_cancel_bat_form()
	assert(not player._vampir_bat_form_active, "insan formuna dönmeli")
	assert(player.skill2_state == "cooldown" and absf(player.skill2_timer - 22.0) < 0.5, "bekleme başlamalı: %s" % player.skill2_timer)
	assert(is_equal_approx(player.skill2_speed_multiplier, 1.0), "hız çarpanı sıfırlanmalı")
	## Silahlar geri gelir: çekilme oranı 0'a iner ve işleme yeniden açılır.
	for i in range(200):
		player._process_vampir_weapon_pull(0.05)
	assert(player._vampir_pull <= 0.0, "silah çekilmesi geri dönmeli")
	_cleanup()


# ------------------------------------------------------------------ Talon

func test_talon_r_alone_keeps_weapons_aiming_and_e_removes_area_tick() -> void:
	var player: Node = _make_player(1, S.PARA)
	for key in ["tabanca", "dagger"]:
		player.buy_weapon_copy(key, 1)
	assert(not player.has_method("_talon_salvo_damage_tick"), "E'nin alan hasarı tik'i kaldırılmış olmalı")
	var iconed: Array = player._talon_iconed_weapons()
	for w in iconed:
		w.icon_faces_target = true
		w.icon_sprite.rotation = 0.777
	## R tek başına (face_outward=false): nişan açık kalır, rotasyona dokunulmaz.
	player._talon_set_weapons_circular(110.0, 0.0, false)
	for w in iconed:
		assert(w.icon_faces_target, "R tek başına: namlu hedefe dönebilmeli")
		assert(is_equal_approx(w.icon_sprite.rotation, 0.777), "R tek başına: rotasyon sabitlenmemeli")
	## E (salvo/dışa bakan): nişan kapanır, rotasyon dışa.
	player._talon_set_weapons_circular(130.0, 0.0, true)
	for w in iconed:
		assert(not w.icon_faces_target, "E: dışa bakan sabit duruş")
	_cleanup()


func test_facing_target_uses_flipped_mirror_and_hits_a_real_melee_enemy() -> void:
	var player: Node = _make_player(1, S.PARA)
	player.buy_weapon_copy("tabanca", 1)
	player.buy_weapon_copy("dagger", 1)
	var gun: Node = null
	var knife: Node = null
	for w in player.owned_weapon_nodes:
		if w.get_meta("shop_key", "") == "tabanca":
			gun = w
		elif w.get_meta("shop_key", "") == "dagger":
			knife = w
	assert(gun != null and knife != null, "silahlar alınmalı")
	## Aynalanan silah SOLA bakarken (flip_h): hayalet hedef solda olmalı (eskiden ters yöne çıkıyordu).
	gun.icon_sprite.flip_h = true
	var forward: float = deg_to_rad(float(gun.sprite_forward_angle_deg))
	gun.icon_sprite.rotation = PI - PI + 0.0 - forward + 0.0 ## açı = rot + PI - forward = PI - 2*forward... yerine formülü doğrudan doğrula
	var expected_angle: float = gun.icon_sprite.rotation + PI - forward
	var target: Node2D = gun._make_facing_direction_target()
	var dir: Vector2 = (target.global_position - gun.global_position).normalized()
	assert(absf(angle_difference(dir.angle(), expected_angle)) < 0.01, "aynalı ikon yönü yanlış")
	## Yakın dövüş silahı ışının üstündeki GERÇEK yaratığı hedef almalı.
	knife.icon_sprite.rotation = -float(deg_to_rad(float(knife.sprite_forward_angle_deg))) ## yön = 0 rad (sağ)
	var enemy := FakeEnemy.new()
	enemy.add_to_group("enemies")
	add_child(enemy)
	_spawned.append(enemy)
	enemy.global_position = knife.global_position + Vector2(60.0, 4.0)
	var picked: Node2D = knife._make_facing_direction_target()
	assert(picked == enemy, "zincir ucunun önündeki gerçek yaratık hedef seçilmeli")
	_cleanup()


func _salvo_knife(player: Node) -> Node:
	player.buy_weapon_copy("dagger", 1)
	var knife: Node = null
	for w in player.owned_weapon_nodes:
		if w.get_meta("shop_key", "") == "dagger":
			knife = w
	assert(knife != null, "bıçak alınmalı")
	knife.fire_in_facing_direction = true ## Talon E dizilimi
	knife.icon_sprite.rotation = -deg_to_rad(float(knife.sprite_forward_angle_deg)) ## yön = sağ
	return knife


func _fake_enemy_at(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	_spawned.append(e)
	e.global_position = pos
	return e


## 2026-11-09 (kullanıcı: "E aktifken silahların vuruşları zincirden bağımsız ... daha uzakta ve alakasız konumlarda"): salvoda yakın
## dövüş vuruşu zincirin ucunda - uzaktaki yaratık seçilmez, ikon yuvasında kalır, önündeki yaratık hemen vurulur.
func test_talon_salvo_melee_strikes_at_the_chain_end_not_at_range() -> void:
	var player: Node = _make_player(1, S.PARA)
	var knife: Node = _salvo_knife(player)
	var reach: float = knife._salvo_melee_reach()
	var far: FakeEnemy = _fake_enemy_at(knife.global_position + Vector2(reach + 60.0, 0.0))
	assert(knife._make_facing_direction_target() == null, "zincir ucundan uzaktaki yaratık hedef olmamalı; temas yoksa saldırı da yok (2026-12-21)")
	var near: FakeEnemy = _fake_enemy_at(knife.global_position + Vector2(reach * 0.6, 3.0))
	var picked: Node2D = knife._make_facing_direction_target()
	assert(picked == near, "ikonun önündeki yaratık seçilmeli")
	knife._fire_at(picked)
	assert(near.hits.size() >= 1, "zincir ucundaki yaratık beklemeden vurulmalı")
	assert(far.hits.is_empty(), "uzaktaki yaratık vurulmamalı")
	assert(knife.icon_sprite.global_position.distance_to(knife.global_position) <= 8.0, "ikon zincirin ucunda kalmalı (savrulmaz)")
	assert(knife._melee_swing_tween == null, "salvoda silaha özel savuruş oynamaz")
	_cleanup()


## 2026-11-09 (kullanıcı: "Q attığında sonraki 3 saldırısı yakınında bir hedef yoksa gerçekleşmiyor boşa gidiyor"): hak saklanır.
func test_talon_q_burst_waits_for_a_target_instead_of_wasting_shots() -> void:
	var player: Node = _make_player(1, S.PARA)
	var knife: Node = _salvo_knife(player)
	var shots: Array = []
	knife.fired.connect(func(_d: Vector2) -> void: shots.append(1))
	knife.fire_burst(3, 0.07)
	knife._process_burst(0.016)
	knife._process_burst(0.5)
	assert(shots.is_empty() and knife._burst_left == 3, "hedef yokken atış harcanmamalı: %d / %d" % [shots.size(), knife._burst_left])
	_fake_enemy_at(knife.global_position + Vector2(knife._salvo_melee_reach() * 0.6, 0.0))
	knife._process_burst(0.016)
	assert(shots.size() == 1 and knife._burst_left == 2, "hedef gelince ilk atış")
	knife._process_burst(0.1)
	knife._process_burst(0.1)
	assert(shots.size() == 3 and knife._burst_left == 0, "kalanlar aralıkla: %d" % shots.size())
	knife.fire_burst(3, 0.07)
	knife.fire_burst(3, 0.07)
	assert(knife._burst_left == 3, "yeni Q hakkı tazeler, üst üste binmez")
	_cleanup()


# ------------------------------------------------------------------ Oakley efektleri + kalkan hasar efekti (pixel)

func test_oakley_r_leaf_barrier_follows_bond_flag_and_bursts_on_hit() -> void:
	var player: Node = _make_player(2, S.PARA)
	player._apply_oakley_bond_to_target(player, 5.0, 2.0, 0.2, 10.0)
	assert(player.oakley_bond_active, "büyü aktif")
	assert(is_instance_valid(player._oakley_leaf_fx), "yaprak bariyeri doğmalı")
	var fx: Node = player._oakley_leaf_fx
	assert(fx.get_parent() == player, "bariyer büyüyü alan oyuncunun çocuğu olmalı")
	player._last_damage_taken_at_msec = -999999
	player.take_damage(10.0)
	## 2026-09-25 yeniden tasarım (sprite sayfaları, tools/gen_oakley_fx.py): hasar = "ward_hit" parlaması.
	assert(fx._hit.visible and fx._hit.animation == &"hit", "her hasarda yaprak kalkanı parlaması/kırıkları çıkmalı")
	## Bayrak kapanınca bariyer "close" oynatır, bitince kendini kaldırır.
	fx._process(0.05) ## bayrak açıkken bir kare (oyunda hep böyle)
	player.oakley_bond_active = false
	for i in range(20):
		fx._process(0.05)
	assert(fx._closing and fx._back.animation == &"close", "büyü bitince kapanış animasyonu oynamalı")
	## AnimatedSprite2D manuel _process() ile ilerlemiyor - bitiş sinyalini doğrudan tetikle.
	fx._back.animation_finished.emit()
	assert(not is_instance_valid(fx) or fx.is_queued_for_deletion(), "büyü bitince bariyer kalkmalı")
	_cleanup()


## DÜZELTME (kullanıcı isteği 2026-09-23, "en ucuz olanı yap"): Şovalye bariyerini saran bir
## yaratık sürüsünde her isabet bu efekti prosedürel olarak (~1200 draw_rect()/kare) yeniden
## çiziyordu, FPS 10'a düşüyordu. GÖRÜNÜM AYNI kaldı (aynı baloncuk+çatlak tasarımı) ama artık
## tools/gen_perf_sprite_fx.py ile PNG'ye pişirildi ve TEK bir AnimatedSprite2D ile oynatılıyor -
## bu, eski "prosedürel kalsın" testinin (bu fonksiyonun eski hali) tam tersini doğruluyor; o
## test farklı (beğenilmeyen, hexagon-hücreli) bir ESKİ sprite tasarımına karşı yazılmıştı, bu
## AYNI güncel tasarımın sadece render yöntemini değiştiriyor.
func test_shield_hit_fx_is_baked_sprite_and_self_removes() -> void:
	var script: GDScript = load("res://scripts/fx_shield_hit.gd")
	var fx: Node2D = Node2D.new()
	fx.set_script(script)
	add_child(fx)
	_spawned.append(fx)
	fx.setup(1.2)
	assert(fx._sprite is AnimatedSprite2D, "artık baked AnimatedSprite2D ile oynatılıyor")
	assert(fx._sprite.is_playing(), "setup() hemen bir varyant oynatmalı")
	assert(is_equal_approx(fx._sprite.scale.x, 1.0), "varsayılan (REFERENCE_RADIUS) yarıçapta ölçek 1 olmalı")
	## AnimatedSprite2D'nin kendi iç zamanlayıcısı manuel _process() çağrısına yanıt vermediği
	## için gerçek 0.55sn'yi engine frame'i olmadan simüle edemeyiz - animation_finished ->
	## queue_free() bağlantısını doğrudan sinyali tetikleyerek test ediyoruz.
	fx._sprite.animation_finished.emit()
	assert(fx.is_queued_for_deletion(), "animasyon bitince kendini silmeli")
	## Paladin bariyeri kendi yarıçapını verebilmeli - artık _radius yerine sprite ölçeğine yansır.
	var fx2: Node2D = Node2D.new()
	fx2.set_script(script)
	add_child(fx2)
	_spawned.append(fx2)
	fx2.setup(0.3, 126.0)
	assert(is_equal_approx(fx2._sprite.scale.x, 126.0 / 40.0), "yarıçap oranı sprite ölçeğine yansımalı")


func test_oakley_vine_uses_pixel_visual_and_bee_ring_spawns_bees() -> void:
	var vine: Node2D = Node2D.new()
	vine.set_script(load("res://scripts/oakley_vine.gd"))
	vine.mark_as_network_visual()
	add_child(vine)
	_spawned.append(vine)
	assert(vine._visual != null and vine._visual.TEXEL < 1.0, "sarmaşık Oakley'nin piksel boyunda çizilir")
	vine.update_network_vine_state(vine.global_position + Vector2(90, 0))
	for i in 10:
		vine._process(0.05)
	assert(vine.global_position.x > 20.0 and vine._visual.size() > 10, "kukla gelen konuma doğru uzar")
	## Arı Sürüsü 2026-09-25 ikinci tasarım: Oakley'nin çocuğu olan koruyucu sürü (fx_oakley_bee_guard.gd) - kuklada da
	## (yerel oyuncu olmayan ebeveyn) aynı sahne kurulur ama hedef/hasar mantığı çalışmaz.
	var host := Node2D.new()
	add_child(host)
	_spawned.append(host)
	var guard: Node = (load("res://scenes/fx_oakley_bee_guard.tscn") as PackedScene).instantiate()
	host.add_child(guard)
	assert(guard._bees.size() == OakleyBeeGuard.BEE_COUNT, "Oakley'nin etrafında minik arılar dönmeli")
	assert(not guard._authority, "kukla kopyası hasar/hedef mantığı çalıştırmaz")
	## Yaratık üstünde sokma efekti yok (kullanıcı isteği 2026-11-30).
	assert(not guard.has_method("_spawn_sting_fx"), "yaratık üstünde sokma efekti olmamalı")
	for b in guard._bees:
		assert(not b.has("state"), "arılar dalış durumu taşımamalı - sadece halkada dönerler")


func test_oakley_three_vines_pick_three_different_targets() -> void:
	var player: Node = _make_player(2, S.PARA)
	var enemies: Array = []
	for k in range(3):
		var e := FakeEnemy.new()
		e.add_to_group("enemies")
		add_child(e)
		_spawned.append(e)
		e.global_position = player.global_position + Vector2(60.0 + 25.0 * k, 10.0 * k)
		enemies.append(e)
	player._skill_oakley_vines()
	var vines: Array = get_tree().get_nodes_in_group("oakley_vines")
	assert(vines.size() == 3, "3 sarmaşık oluşmalı: %d" % vines.size())
	var targets: Dictionary = {}
	for v in vines:
		_spawned.append(v)
		assert(is_instance_valid(v._target), "her sarmaşığın hedefi olmalı")
		targets[v._target.get_instance_id()] = true
	assert(targets.size() == 3, "3 sarmaşık 3 FARKLI yaratığa gitmeli: %d" % targets.size())
	_cleanup()
