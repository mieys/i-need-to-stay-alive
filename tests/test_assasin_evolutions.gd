extends Node

## Kullanıcı isteği (2026-09-30): Assasin Çocuk evrimleri (bkz. scripts/skill_evolutions.gd DEFS[5], player.gd EVRİMLER bloğu
## "Assasin Çocuk" bölümü, evo_area.gd "assasin_*" türleri). Temel kesintiler: Gölge Adımı güç vermez, Şahin Hamlesi
## 2 yük, Gölge Hücumu'nun temposu saldırı hızından bağımsız. Bu test GERÇEK Player + sahte yaratıklarla sayıları, ışınlanmayı,
## kunaileri ve gölge izini doğrular.
## 2026-11-12: DASH yetenekleri E'ye taşındı (kullanıcı kararı, KALICI): E = Şahin Hamlesi (id 5, yük tabanlı, yük başı 8 sn),
## Q = Gölge Adımı (id 30, standart skill makinesi). Evrim id'leri yuvaya göre (assasin_e* hamle, assasin_q* görünmezlik).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EvoArea: GDScript = preload("res://scripts/evo_area.gd")
const ASSASIN := 5


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var damage_taken: float = 0.0
	var hits: int = 0

	func take_damage(amount: float, _crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		damage_taken += amount
		hits += 1


var _spawned: Array[Node] = []
var _prev_scene: Node = null
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self ## kopya / kunai / iz / efektler current_scene'e eklenir
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = ASSASIN
	GameManager.selected_character = int(Characters.DEFS[ASSASIN]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(1000.0, 1000.0)
	p.item_shield_max = 1000.0 ## yetenek kalkan bedeli
	p.item_shield_hp = 1000.0
	return p


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	_spawned.append(e)
	return e


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	for c in get_children():
		if c.get_script() == EvoArea and is_instance_valid(c):
			c.free()
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


## Q'nun (Gölge Adımı) süresini gerçek zamanlayıcı yolundan (_process_skill -> _end_skill_effects) bitirir.
func _expire_q(p: Node) -> void:
	p.skill_timer = 0.001
	p._process_skill(0.01)


## Gerçek tuş basışı: aksiyonu bas, bir fizik karesi bekle (oyuncunun _physics_process'i is_action_just_pressed görür), bırak.
func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame


func _evo_areas(area_kind: String) -> Array:
	var out: Array = []
	for c in get_children():
		if c.get_script() == EvoArea and str(c.get("kind")) == area_kind and not c.is_queued_for_deletion():
			out.append(c)
	return out


# ------------------------------------------------------------------ temel kesintiler + Q/E yerleşimi

func test_slots_swapped_and_base_nerfs() -> void:
	assert(int(Characters.DEFS[ASSASIN]["skill"]) == 30 and int(Characters.DEFS[ASSASIN]["skill2"]) == 5,
		"Q = Gölge Adımı (30), E = Şahin Hamlesi (5) - dash yetenekleri E'de")
	var p := _make_player()
	assert(is_equal_approx(p.ASSASIN_DASH2_RECHARGE_TIME, 8.0), "hamle yük başı bekleme 8 sn")
	assert(p.get_assasin_dash2_max_charges() == 2 and p.assasin_dash2_charges == 2, "Şahin Hamlesi temel 2 yük")
	assert(not p.get_assasin_dash_charge_state().is_empty(), "HUD'un E ikonu hamle yüklerini göstermeli")
	var ap0: float = p.damage_bonus
	p._activate_skill()
	assert(p.skill_state == "active" and p.is_invisible and is_equal_approx(p.skill_timer, 6.0), "Q basınca hemen görünmez, 6 sn: %s" % p.skill_timer)
	assert(is_equal_approx(p.modulate.a, p.SKILL_INVIS_ALPHA) and is_equal_approx(p.stealth_vision_amount(), 1.0), "görünmez: tam soluk + tam karartma")
	assert(p.skill2_state == "ready", "Q (Gölge Adımı), E yuvasını (hamle) etkilememeli")
	assert(is_equal_approx(p.damage_bonus, ap0), "Gölge Adımı güç vermemeli (%s -> %s)" % [ap0, p.damage_bonus])
	p.item_shield_hp = p.item_shield_max * 0.5
	var sh0: float = p.item_shield_hp
	p.heal_shield(50.0)
	assert(p.item_shield_hp > sh0, "görünmezken kalkan dolabilir")
	assert(is_equal_approx(float(p._skill_timing_for(30)["duration"]), 6.0), "görünmezlik temel 6 sn")
	assert(is_equal_approx(float(p._skill_timing_for(30)["cooldown"]), 22.0), "görünmezlik bekleme 22 sn")
	_expire_q(p)
	assert(not p.is_invisible and p.skill_state == "cooldown", "Q süresi dolunca görünmezlik kapanmalı, bekleme başlamalı")
	assert(is_equal_approx(p.modulate.a, 1.0) and p.stealth_vision_amount() == 0.0, "bitince tam görünür, karartma kapalı")
	## BUG DÜZELTMESİ: bitişteki eski "collision_mask |= 4" oyuncuyu yaratıklarla kalıcı çarpıştırıyordu.
	assert(p.collision_mask == 0, "Gölge Adımı yaratık fizik katmanını açmamalı: mask=%d" % p.collision_mask)
	_cleanup()


## Gerçek tuşlarla: E hamle atar (yük düşer, standart E makinesi ÇALIŞMAZ), Q görünmezlik açar,
## görünmezlikte Q (1 sn spam korumasından sonra) kopyaya ışınlar.
func test_real_key_presses() -> void:
	var p := _make_player()
	p.level = 10 ## E (hamle) 5., R 10. seviyede açılır
	p.apply_skill_evolution("assasin_qf", true)
	var start: Vector2 = p.global_position
	p.facing = "right"
	await _press("skill2")
	assert(p.assasin_dash2_charges == 1, "E hamle atmalı (yük 2 -> 1): %d" % p.assasin_dash2_charges)
	assert(p.skill2_state == "ready", "E (hamle) standart bekleme makinesine girmemeli")
	for _i in range(20):
		await get_tree().physics_frame
	var after_dash: Vector2 = p.global_position
	assert(after_dash.x > start.x + 60.0, "hamle sağa ilerletmeli: %s" % str(after_dash))
	await _press("skill")
	assert(p.skill_state == "active" and p.is_invisible, "Q görünmezlik açmalı")
	assert(p._assasin_clone_ready(), "Q finali: kopya bırakılmalı")
	await _press("skill")
	assert(p._assasin_clone_ready(), "spam koruması: hemen ikinci Q ışınlamamalı")
	p._toggle_opened_msec["skill"] = Time.get_ticks_msec() - 2000 ## 1 sn'lik korumanın geçtiğini simüle et
	p.global_position = after_dash + Vector2(0.0, 120.0)
	await _press("skill")
	assert(p.global_position.distance_to(after_dash) < 1.0, "görünmezlikte Q kopyaya ışınlamalı: %s" % str(p.global_position))
	assert(p.is_invisible, "ışınlanma görünmezliği bitirmemeli")
	_cleanup()


# ------------------------------------------------------------------ Q (Gölge Adımı)

func test_q_cuts_what_he_walks_through() -> void:
	var p := _make_player()
	p.crit_chance_bonus = -p.ABILITY_BASE_CRIT_CHANCE
	var o: Vector2 = p.global_position
	var speed0: float = p.get_effective_move_speed()
	var near := _enemy(o + Vector2(100.0, 20.0))
	var far := _enemy(o + Vector2(100.0, 160.0))
	await get_tree().physics_frame
	p.set_physics_process(false)
	p._activate_skill()
	assert(p.get_effective_move_speed() > speed0 * 1.05, "görünmezken hızlı: %s -> %s" % [speed0, p.get_effective_move_speed()])
	p._process_assasin_step(0.11)
	assert(near.hits == 0, "uzaktaki yaratık kesilmez")
	p.global_position = o + Vector2(200.0, 0.0)
	p._process_assasin_step(0.11)
	assert(near.hits == 1 and far.hits == 0, "içinden geçilen kesilir, yandaki kesilmez: %d / %d" % [near.hits, far.hits])
	assert(is_equal_approx(near.damage_taken, p.damage_bonus * 1.5), "kesik gücün %%150'si: %s" % near.damage_taken)
	p.global_position = o
	p._process_assasin_step(0.11)
	assert(near.hits == 1, "aynı yaratık hemen yeniden kesilmez")
	p._process_assasin_step(1.5)
	p.global_position = o + Vector2(200.0, 0.0)
	p._process_assasin_step(0.11)
	assert(near.hits == 2, "1,5 sn sonra yeniden kesilir: %d" % near.hits)
	assert(not p.assasin_ambush_active(), "kritik penceresi görünmezken açılmaz")
	_expire_q(p)
	assert(p.assasin_ambush_active() and is_equal_approx(p.assasin_ambush_crit_bonus(), 1.0), "çıkınca silahlar hep kritik")
	assert(p.get_node_or_null("AssasinPassiveFx") != null, "kritik penceresinin görseli açık")
	p._process_assasin_step(3.9)
	assert(p.assasin_ambush_active(), "3,9 sn'de hâlâ açık")
	p._process_assasin_step(0.2)
	assert(not p.assasin_ambush_active() and near.hits == 2, "4 sn sonra kapanır, görünürken kesik yok")
	_cleanup()


func test_q_evolutions() -> void:
	var p := _make_player()
	p.crit_chance_bonus = -p.ABILITY_BASE_CRIT_CHANCE
	p._activate_skill()
	var speed_base: float = p.get_effective_move_speed()
	_expire_q(p)
	p.skill_state = "ready"
	p._assasin_ambush_timer = 0.0
	for id in ["assasin_q1", "assasin_q2", "assasin_q3", "assasin_q4"]:
		p.apply_skill_evolution(id, true)
	assert(is_equal_approx(float(p._skill_timing_for(30)["duration"]), 8.0), "Uzun Gölge: 6 + 2 sn")
	assert(is_equal_approx(float(p._skill_timing_for(30)["cooldown"]), 22.0), "Uzun Gölge bekleme süresine dokunmaz")
	var e := _enemy(p.global_position + Vector2(10.0, 0.0))
	await get_tree().physics_frame
	p.set_physics_process(false)
	p._activate_skill()
	assert(p.get_effective_move_speed() > speed_base, "Sessiz Adımlar: daha hızlı")
	p._process_assasin_step(0.11)
	assert(e.hits == 1 and is_equal_approx(e.damage_taken, p.damage_bonus * 2.25), "Keskin Gölge: %%225 (%s)" % e.damage_taken)
	_expire_q(p)
	assert(is_equal_approx(p._assasin_ambush_timer, 7.0), "Pusu: 7 sn kritik: %s" % p._assasin_ambush_timer)
	_cleanup()


func test_q_final_clone_teleport() -> void:
	var p := _make_player()
	p.apply_skill_evolution("assasin_qf", true)
	var start: Vector2 = p.global_position
	p._activate_skill()
	assert(p._assasin_clone_ready(), "Gölge Kopyası bırakılmalı")
	assert(_evo_areas("assasin_clone").size() == 1, "dünyada tek kopya olmalı")
	assert((p._assasin_clone as Node2D).global_position.distance_to(start) < 0.5, "kopya başlangıç noktasında")
	assert(not p._toggle_close_allowed("skill"), "spam koruması: açılıştan hemen sonraki basış ışınlamamalı")
	var mid := _enemy(start + Vector2(150.0, 20.0))
	await get_tree().physics_frame
	p.global_position = start + Vector2(300.0, 40.0)
	p._assasin_step_from = p.global_position
	p._assasin_teleport_to_clone()
	assert(mid.hits == 1, "ışınlanma aradaki yaratığı keser: %d" % mid.hits)
	assert(p.global_position.distance_to(start) < 0.5, "kopyaya ışınlanmalı: %s" % str(p.global_position))
	assert(p.is_invisible and p.skill_state == "active", "ışınlanma görünmezliği bitirmemeli")
	assert(not p._assasin_clone_ready(), "kopya tek kullanımlık")
	## Görünmezlik bitince (ışınlanmadan) kopya da söner.
	_expire_q(p)
	p.skill_state = "ready"
	p._activate_skill()
	assert(p._assasin_clone_ready(), "ikinci kullanımda yeni kopya")
	var clone: Node = p._assasin_clone
	_expire_q(p)
	assert(not p._assasin_clone_ready() and clone.is_queued_for_deletion(), "görünmezlik bitince kopya sönmeli")
	_cleanup()


# ------------------------------------------------------------------ E (Şahin Hamlesi)

func test_e_charges_refund_damage_dodge() -> void:
	var p := _make_player()
	p.assasin_dash2_charges = 2
	p._assasin_dash2_recharge_timer = 0.0
	p.apply_skill_evolution("assasin_e1", true)
	assert(p.get_assasin_dash2_max_charges() == 3, "Üçüncü Hamle: 3 yük")
	assert(is_equal_approx(p._assasin_dash2_recharge_timer, p.ASSASIN_DASH2_RECHARGE_TIME), "yeni yük hemen dolmaya başlamalı")
	p._assasin_dash2_recharge_timer = 5.0
	p.on_enchant_event("assasin_dash_kill", {})
	assert(is_equal_approx(p._assasin_dash2_recharge_timer, 5.0), "hamle atılmadan öldürme süreyi değiştirmez")
	p._assasin_dash2_refund_left = 8.0
	p.on_enchant_event("assasin_dash_kill", {})
	assert(is_equal_approx(p._assasin_dash2_recharge_timer, 4.0), "öldürme yükü 1 sn kısaltır (%s)" % p._assasin_dash2_recharge_timer)
	for _i in range(20):
		p._assasin_dash2_recharge_timer = 8.0
		p.on_enchant_event("assasin_dash_kill", {})
	assert(is_equal_approx(p._assasin_dash2_refund_left, 0.0) and is_equal_approx(p._assasin_dash2_recharge_timer, 8.0), "hamle başına en fazla bir yük")
	p.max_health = 200.0
	p.health = 100.0
	p.apply_skill_evolution("assasin_e2", true)
	p._assasin_dash2_heals_left = 5
	for _i in range(8):
		p.on_enchant_event("assasin_dash_kill", {})
	assert(p.health >= 119.9 and p._assasin_dash2_heals_left == 0, "Av Payı: 5 yaratık x %%2: %s" % p.health)
	## Rüzgar Gibi: hamle anında %100 sıvışma penceresi.
	assert(p._assasin_evade_dodge() == 0.0, "pencere yokken ek sıvışma yok")
	p.apply_skill_evolution("assasin_e4", true)
	p.apply_skill_evolution("assasin_e3", true)
	var e := _enemy(p.global_position + Vector2(60.0, 0.0))
	p.facing = "right"
	p._try_assasin_dash2()
	assert(p._assasin_evade_dodge() == 1.0, "Rüzgar Gibi: hamleden sonra %100 sıvışma")
	var hp0: float = p.health
	p._last_damage_taken_at_msec = -100000
	p.take_damage(20.0)
	assert(is_equal_approx(p.health, hp0), "hamle sürerken hasar almaz")
	for _i in range(30):
		await get_tree().physics_frame
	var total: float = 0.0
	for w in p.owned_weapon_nodes:
		if is_instance_valid(w) and "damage" in w:
			total += float(w.get("damage"))
	if total <= 0.0:
		total = 10.0
	var expected: float = total * p.ASSASIN_DASH2_DAMAGE_MULT * 1.3
	assert(e.hits == 1, "hamle yolundaki yaratığa bir kez vurmalı: %d" % e.hits)
	assert(e.damage_taken >= expected - 0.01, "Keskin Pençe: hasar x1.3 (%s < %s)" % [e.damage_taken, expected])
	_cleanup()


func test_e_final_kunai_pierce() -> void:
	var p := _make_player()
	p.apply_skill_evolution("assasin_ef", true)
	var o: Vector2 = p.global_position
	## Sağa giden kunainin yolunda arka arkaya iki yaratık (delip geçer), yukarıda biri, menzil dışında biri.
	var a := _enemy(o + Vector2(80.0, 0.0))
	var b := _enemy(o + Vector2(150.0, 0.0))
	var far := _enemy(o + Vector2(600.0, 0.0))
	await get_tree().physics_frame ## yaratık ızgarası bir sonraki fizik karesinde kurulur
	p._assasin_throw_kunai(Vector2.RIGHT)
	var fan: Array = _evo_areas("assasin_kunai")
	assert(fan.size() == 1 and (fan[0]._kunai as Array).size() == 6, "tek yayında 6 kunai")
	for _i in range(60):
		await get_tree().physics_frame
	var per_hit: float = p.damage_bonus
	assert(a.hits == 1 and b.hits == 1, "kunai iki yaratığı da delip geçmeli (bir kez): %d / %d" % [a.hits, b.hits])
	assert(a.damage_taken >= per_hit - 0.01, "kunai hasarı gücünün %%100'ü: %s" % a.damage_taken)
	assert(far.hits == 0, "menzil dışındaki yaratığa değmemeli")
	assert(_evo_areas("assasin_kunai").is_empty(), "kunailer menzil sonunda kaybolmalı")
	_cleanup()


# ------------------------------------------------------------------ R

func test_r_cooldown() -> void:
	var p := _make_player()
	var cd0: float = float(p._skill3_timing_for(16)["cooldown"])
	p.apply_skill_evolution("assasin_r2", true)
	assert(is_equal_approx(float(p._skill3_timing_for(16)["cooldown"]), cd0 * 0.75), "Çabuk Gölge: bekleme -%25")
	_cleanup()
