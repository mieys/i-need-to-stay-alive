extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const Kabuk := preload("res://scripts/kaplumbaga_kabuk.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")

var _saved: String = ""


func _player() -> Node:
	_saved = GameManager.selected_pet
	GameManager.selected_pet = "kaplumbaga"
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	p.set_process(false)
	p.set_physics_process(false)
	p.item_shield_max = 200.0
	p.item_shield_hp = 200.0
	p.shield_protection = 0.8
	p.dodge_chance = 0.0
	p._last_stand_armed = false
	p.max_health = 10000.0
	p.health = 10000.0
	p.mana_shield_on = true
	return p


func _drop(p: Node) -> void:
	GameManager.selected_pet = _saved
	p.queue_free()


func _hit(p: Node, amount: float) -> void:
	p._skip_early_softening = true
	p._last_damage_taken_at_msec = -999999
	p.take_damage(amount)


func test_numbers_text_and_clips() -> void:
	assert(is_equal_approx(float(PetCatalog.stats("kaplumbaga")["shielded_damage_reduction"]), 0.08), "%8 daha az hasar")
	assert(PetCatalog.KAPLUMBAGA_SHIELD_RATIO == 0.10 and PetCatalog.KAPLUMBAGA_COOLDOWN == 30.0, "%10, 30 sn")
	var d: String = PetCatalog.description("kaplumbaga")
	assert(d.contains("%8") and d.contains("%10") and d.contains("30 sn"), "metin sayıları")
	assert(DamageStatsScript.PET_SOURCES["kaplumbaga"] == [Kabuk.SRC], "sayaç kaynağı")
	var sf: SpriteFrames = PetCatalog.frames("kaplumbaga")
	for c in ["idle_", "walk_", "tuck_", "shell_"]:
		for dir in ["down", "left", "right", "up"]:
			assert(sf.has_animation(StringName(c + dir)), c + dir)


func test_less_damage_only_with_shield() -> void:
	var p: Node = await _player()
	assert(is_equal_approx(p.shielded_damage_reduction, 0.08), "pasif uygulandı")
	var with_shield: float = p._pet_shielded_cut(100.0, true)
	assert(is_equal_approx(with_shield, 92.0), "kalkan varken %f" % with_shield)
	assert(p._pet_shielded_cut(100.0, false) == 100.0, "kalkan kapalıyken tam hasar")
	p.item_shield_hp = 0.0
	assert(p._pet_shielded_cut(100.0, true) == 100.0, "kalkan bitikken tam hasar")
	p.item_shield_hp = 200.0
	var before: float = float(BalanceLogScript.prevented_snapshot().get(Kabuk.SRC, 0.0))
	_hit(p, 100.0)
	var pet_on: float = (200.0 - p.item_shield_hp) + (10000.0 - p.health)
	assert(float(BalanceLogScript.prevented_snapshot().get(Kabuk.SRC, 0.0)) > before, "BU OYUNDA önlenen hasar")
	p.item_shield_hp = 200.0
	p.health = 10000.0
	p.shielded_damage_reduction = 0.0
	_hit(p, 100.0)
	var pet_off: float = (200.0 - p.item_shield_hp) + (10000.0 - p.health)
	assert(pet_off > 0.0 and is_equal_approx(pet_on, pet_off * 0.92), "gerçek vuruş %f / %f" % [pet_on, pet_off])
	_drop(p)


func test_break_restores_once_per_cooldown() -> void:
	var p: Node = await _player()
	var sp: Node2D = p.get_node(SimplePetScript.NODE_NAME)
	assert(sp.act is Kabuk and sp.act.ready_to_act(), "ilk kırılmaya hazır")
	p.item_shield_hp = 5.0
	_hit(p, 100.0)
	assert(is_equal_approx(p.item_shield_hp, 20.0), "%%10 geri gelir: %f" % p.item_shield_hp)
	assert(is_equal_approx(sp.act.timer, 30.0), "30 sn bekleme")
	assert(p.shield_visual.visible and p.shield_visual.is_shelled() and p.shield_visual.bubble.material != null, "kabuk kalkan açılır")
	sp._process(0.03)
	assert(String(sp.current_clip()).begins_with("tuck_"), "çekilir: %s" % sp.current_clip())
	sp._process(0.1)
	assert(String(sp.current_clip()).begins_with("shell_"), "kabukta: %s" % sp.current_clip())
	p.item_shield_hp = 5.0
	_hit(p, 100.0)
	assert(p.item_shield_hp == 0.0, "beklemede ikinci kez yenilemez")
	for i in 20:
		sp._process(0.1)
		p.shield_visual._process(0.1)
	assert(sp.clip == "" and not String(sp.current_clip()).begins_with("shell_"), "kabuktan çıkar")
	assert(not p.shield_visual.is_shelled() and p.shield_visual.bubble.material == null, "normal kalkana döner")
	for i in 300:
		sp.act.drive(0.1)
	assert(sp.act.ready_to_act(), "30 sn sonra yine hazır")
	p.item_shield_hp = 5.0
	_hit(p, 100.0)
	assert(is_equal_approx(p.item_shield_hp, 20.0), "yeniden çalışır")
	_drop(p)


func test_other_pet_does_nothing() -> void:
	var p: Node = await _player()
	GameManager.selected_pet = "damla"
	var sp: Node2D = p.get_node(SimplePetScript.NODE_NAME)
	p.remove_child(sp)
	sp.queue_free()
	p.item_shield_hp = 5.0
	_hit(p, 100.0)
	assert(p.item_shield_hp == 0.0 and not p.shield_visual.is_shelled(), "kaplumbağa yoksa yenilenmez")
	_drop(p)


func test_remote_player_shows_shell() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	rp.global_position = Vector2(47000, 30000)
	rp.simple_pet_act("kaplumbaga", Kabuk.ACT_SHELL, rp.global_position, 0.0)
	var sp: Node2D = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.is_puppet and sp.act.state_t >= 0.0, "kukla kabuğuna çekilir")
	assert(rp.shield_visual.visible and rp.shield_visual.is_shelled(), "uzak oyuncuda kabuk kalkan")
	rp._synced_bubble_visible = false
	rp._apply_bubble_visibility()
	assert(rp.shield_visual.visible, "gecikmeli durum paketi efekti kesmez")
	rp.shield_visual._process(2.0)
	rp._apply_bubble_visibility()
	assert(not rp.shield_visual.visible and rp.shield_visual.bubble.material == null, "sonunda kapanır")
	rp.queue_free()


func test_every_shield_type_and_hide_clears() -> void:
	var p: Node = await _player()
	for t in ["", "shield_enerji", "shield_kale", "shield_savas"]:
		p.shield_visual.set_shield_type(t)
		p.shield_visual.open_shell(false)
		assert(p.shield_visual.is_shelled() and p.shield_visual.bubble.is_playing(), "kabuk: %s" % t)
	p.shield_visual._hide_now()
	assert(not p.shield_visual.is_shelled() and p.shield_visual.bubble.material == null, "gizlenince temizlenir")
	_drop(p)
