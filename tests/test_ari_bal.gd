extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const AriBal := preload("res://scripts/ari_bal.gd")
const HoneyFx := preload("res://scripts/ari_bal_fx.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")
const Badge := preload("res://scripts/status_effect_badge.gd")

var _saved: String = ""


func _player() -> Node:
	_saved = GameManager.selected_pet
	GameManager.selected_pet = "ari"
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	p.set_process(false)
	p.set_physics_process(false)
	return p


func _drop(p: Node) -> void:
	GameManager.selected_pet = _saved
	p.queue_free()


func _snap(p: Node) -> Dictionary:
	var out: Dictionary = {}
	for prop: String in p.HONEY_CAPPED + p.HONEY_FREE + ["health", "damage_bonus", "item_shield_max", "shield_protection", "knockback_force"]:
		out[prop] = float(p.get(prop))
	return out


func _same(a: Dictionary, b: Dictionary, skip: Array = []) -> String:
	for k: String in a:
		if not skip.has(k) and absf(float(a[k]) - float(b[k])) > 0.001:
			return "%s: %f -> %f" % [k, a[k], b[k]]
	return ""


func test_numbers_text_clips_and_icon() -> void:
	assert(is_equal_approx(float(PetCatalog.stats("ari")["all_damage_percent"]), 0.05), "+%5 hasar")
	assert(PetCatalog.ARI_HONEY_EVERY == 30.0 and PetCatalog.ARI_HONEY_TIME == 8.0 and PetCatalog.ARI_HONEY_PERCENT == 0.08, "30 sn, 8 sn, %8")
	var d: String = PetCatalog.description("ari")
	assert(d.contains("+%5") and d.contains("30 saniye") and d.contains("8 saniye") and d.contains("%8"), "metin sayıları")
	assert(DamageStatsScript.PET_SOURCES["ari"] == [AriBal.SRC], "sayaç kaynağı")
	assert(PetCatalog.is_flying("ari") and Badge.INFO.has("ari_bal"), "uçar, rozeti var")
	assert(ResourceLoader.exists("res://assets/ui/status/ari_bal.png"), "rozet simgesi")
	var codes: Array = []
	for k: String in SimplePetScript.ACT_SCRIPTS:
		if k != "ari":
			codes.append_array((SimplePetScript.ACT_SCRIPTS[k] as GDScript).get_script_constant_map().values())
	assert(not codes.has(AriBal.ACT_HONEY), "olay kodu başka evcille çakışmaz")


func test_honey_raises_every_stat_by_eight_percent_and_returns() -> void:
	var p: Node = await _player()
	p.crit_chance_bonus = 0.25
	p.crit_damage_bonus = 0.5
	p.dodge_chance = 0.2
	p.shield_pen_percent = 0.3
	p.cooldown_reduction_percent = 0.2
	p.lifesteal_percent = 0.05
	p.heal_shield_power = 0.1
	p.luck = 10.0
	p.exp_gain_percent = 0.2
	p.item_ap_percent = 0.5
	p._refresh_item_ap_percent()
	p.refresh_shield_stats()
	p.health = p.max_health
	var before: Dictionary = _snap(p)
	var speed0: float = p.get_base_move_speed()
	var rate0: float = p._item_attack_interval_mult()
	var pick0: float = p.get_pickup_range()
	var regen0: float = p._stat_regen_amount()
	var uses: float = float((BalanceLogScript.util_snapshot().get(AriBal.SRC, {}) as Dictionary).get("honey", 0.0))
	p.apply_honey_buff()
	assert(p.honey_active(), "bal etkin")
	assert(is_equal_approx(p.max_health, before["max_health"] * 1.08) and is_equal_approx(p.health, p.max_health), "can x1,08")
	assert(absf(p.damage_bonus - before["damage_bonus"] * 1.08) < 0.05, "güç x1,08: %f / %f" % [p.damage_bonus, before["damage_bonus"]])
	assert(is_equal_approx(p._item_attack_interval_mult(), rate0 / 1.08), "silah hızı x1,08")
	assert(is_equal_approx(p.get_base_move_speed(), speed0 * 1.08), "hareket hızı x1,08")
	assert(is_equal_approx(p.get_pickup_range(), pick0 * 1.08), "toplama x1,08")
	assert(is_equal_approx(p._stat_regen_amount(), regen0 * 1.08), "yenilenme x1,08")
	assert(is_equal_approx(1.0 + p.weapon_range_bonus, (1.0 + before["weapon_range_bonus"]) * 1.08), "menzil x1,08")
	assert(is_equal_approx(p.crit_chance_bonus + 0.05, 0.30 * 1.08), "kritik şansı x1,08")
	assert(is_equal_approx(p.crit_damage_bonus + 1.5, 2.0 * 1.08), "kritik hasar x1,08")
	for prop: String in ["dodge_chance", "shield_pen_percent", "cooldown_reduction_percent", "lifesteal_percent", "heal_shield_power", "luck", "exp_gain_percent"]:
		assert(is_equal_approx(float(p.get(prop)), before[prop] * 1.08), "%s x1,08: %f / %f" % [prop, p.get(prop), before[prop]])
	if before["item_shield_max"] > 0.0:
		assert(is_equal_approx(p.item_shield_max, before["item_shield_max"] * 1.08), "kalkan x1,08")
	assert(float((BalanceLogScript.util_snapshot()[AriBal.SRC] as Dictionary)["honey"]) == uses + 1.0, "BU OYUNDA sayacı")
	var once: Dictionary = _snap(p)
	p._process_pet_buffs(4.0)
	p.apply_honey_buff()
	assert(_same(once, _snap(p)) == "", "ikinci bal üst üste binmez: " + _same(once, _snap(p)))
	p._process_pet_buffs(7.9)
	assert(p.honey_active(), "süre yenilendi")
	p._process_pet_buffs(0.2)
	assert(not p.honey_active() and _same(before, _snap(p)) == "", "bitince her şey eski hâline döner: " + _same(before, _snap(p)))
	_drop(p)


func test_upgrades_taken_during_honey_are_kept_exactly() -> void:
	var a: Node = await _player()
	var b: Node = PlayerScene.instantiate()
	add_child(b)
	await get_tree().process_frame
	await get_tree().process_frame
	b.set_process(false)
	b.set_physics_process(false)
	for p: Node in [a, b]:
		p.crit_chance_bonus = 0.95
		p.cooldown_reduction_percent = 0.58
		p.shield_pen_percent = 0.97
		p.dodge_chance = 0.3
	a.apply_honey_buff()
	assert(a.crit_chance_bonus <= 1.0 and a.shield_pen_percent <= 1.0, "tavanı aşmaz")
	for p: Node in [a, b]:
		for id: String in ["crit_chance", "cooldown_reduction", "shield_pen_percent", "dodge", "shield_protection", "damage", "max_health", "range", "fire_rate", "speed"]:
			p.apply_upgrade(id, 2)
	assert(a.honey_active(), "bal sürüyor")
	a._process_pet_buffs(9.0)
	a._refresh_item_ap_percent()
	b._refresh_item_ap_percent()
	var diff: String = _same(_snap(b), _snap(a), ["health"])
	assert(diff == "", "bal sırasında alınan geliştirme aynen kalır: " + diff)
	b.queue_free()
	_drop(a)


func test_bee_circles_then_gives_honey_every_thirty_seconds() -> void:
	var p: Node = await _player()
	p.global_position = Vector2(45000, 30000)
	var sp: Node2D = p.get_node(SimplePetScript.NODE_NAME)
	assert(sp.act is AriBal, "arı davranışı")
	sp.global_position = p.global_position + Vector2(-20, 5)
	sp.act.timer = 0.01
	sp._process(0.02)
	assert(sp.act.state_t >= 0.0 and not p.honey_active(), "önce döner")
	var behind: bool = false
	var front: bool = false
	var far: float = 0.0
	for i in 34:
		sp._process(1.0 / 30.0)
		if sp.act.state_t > AriBal.APPROACH and sp.act.state_t < AriBal.APPROACH + HoneyFx.BEE_END:
			assert(sp.visible and sp._sprite.visible, "dönerken kaybolmaz")
			behind = behind or sp.global_position.y < p.global_position.y + AriBal.FEET - 3.0
			front = front or sp.global_position.y > p.global_position.y + AriBal.FEET + 3.0
			far = maxf(far, sp.global_position.distance_to(p.global_position))
	assert(behind and front, "karakterin hem arkasından hem önünden geçer")
	assert(far < 45.0, "yanında kalır: %f" % far)
	assert(p.has_node(HoneyFx.NODE_NAME), "kurdele çizilir")
	for i in 20:
		sp._process(1.0 / 30.0)
	assert(p.honey_active(), "bal verildi")
	assert(sp.act.state_t < 0.0 and sp.lift == 0.0, "arı yerine döner")
	assert(sp.act.timer > 28.0 and sp.act.timer <= 30.0, "30 sn bekleme: %f" % sp.act.timer)
	var fx: Node2D = p.get_node(HoneyFx.NODE_NAME)
	fx._process(HoneyFx.ABSORB + 1.0)
	assert(fx._rim != null and fx._rim.visible and not fx._front.visible, "altın kenar")
	assert(fx._rim.sprite_frames == p.anim.sprite_frames and fx._rim.animation == p.anim.animation, "karakterin karesini izler")
	fx._process(HoneyFx.ABSORB + 8.0)
	assert(fx.is_queued_for_deletion(), "8 saniye sonra biter")
	_drop(p)


func test_no_honey_when_dead_or_frozen() -> void:
	var p: Node = await _player()
	var sp: Node2D = p.get_node(SimplePetScript.NODE_NAME)
	p.is_dead = true
	sp.act.timer = 0.01
	sp._process(0.1)
	assert(sp.act.state_t < 0.0 and sp.act.timer == 0.01, "ölüyken bal yok")
	p.is_dead = false
	sp._process(0.1)
	assert(sp.act.state_t >= 0.0, "canlıyken başlar")
	p.is_dead = true
	sp._process(0.1)
	assert(sp.act.state_t < 0.0 and sp.lift == 0.0 and not p.honey_active(), "dönüşte ölürse yarıda kalır")
	p.is_dead = false
	_drop(p)


func test_remote_player_sees_ribbon_and_rim() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	rp.global_position = Vector2(47000, 30000)
	rp.simple_pet_act("ari", AriBal.ACT_HONEY, rp.global_position, 0.0)
	var sp: Node2D = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.is_puppet and sp.act.state_t >= 0.0, "kukla arı döner")
	for i in 12:
		sp._process(1.0 / 30.0)
	var fx: Node2D = rp.get_node_or_null(HoneyFx.NODE_NAME)
	assert(fx != null and fx._front.visible, "uzak oyuncuda kurdele")
	fx._process(HoneyFx.ABSORB + 0.5)
	assert(fx._rim != null and fx._rim.visible, "uzak oyuncuda altın kenar")
	rp.queue_free()
