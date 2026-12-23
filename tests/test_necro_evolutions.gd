extends Node

## Morgana (Necromancer) kiti 2026-11-16 (kullanıcı onayı): Q = Kemik Savaşçısı, E = Kemik Okçusu, R = Ölüler Ordusu.
## Statlar Morgana'nın gücünden (NecroArmyMath), görünüm alınan evrim sayısından (rütbe), evrimler skill_evolutions.gd DEFS[11].
## Birlik kareleri: test_necro_units.gd.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const NecroMath := preload("res://scripts/necro_army_math.gd")
const NecroRaise := preload("res://scripts/necro_raise.gd")
const WallLayerFactory := preload("res://tests/wall_layer_factory.gd")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var hits: Array = []
	var stuns: Array = []

	func take_damage(amount: float, _is_crit: bool = false, _pen: float = 0.0, _area: bool = false) -> void:
		hits.append(amount)

	func apply_stun(d: float) -> void:
		stuns.append(d)


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 11
	GameManager.selected_character = int(Characters.DEFS[11]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(1000.0, 1000.0)
	player.item_shield_hp = 0.0
	player.item_shield_max = 0.0
	player.damage_bonus = 20.0
	player.crit_chance_bonus = -1.0 ## yetenek kritiği kapalı: hasar sayıları kesin
	return player


func _fake_enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	add_child(e)
	e.global_position = pos
	e.add_to_group("enemies")
	_spawned.append(e)
	return e


## Doğuş animi bitmiş gibi (yerden kalkarken hasar almaz / vurmaz).
func _ready_unit(u: Node) -> Node:
	u._stop_rise()
	u.set("_action", "")
	return u


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for pet in get_tree().get_nodes_in_group("player_allies"):
		if is_instance_valid(pet):
			pet.free()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


# ------------------------------------------------------------------ kit / metin

func test_kit_ids_and_texts_match_the_new_kit() -> void:
	var d: Dictionary = Characters.DEFS[11]
	assert(int(d["skill"]) == 19 and int(d["skill2"]) == 20 and int(d["skill3"]) == 44, "id'ler aynı kaldı")
	assert(str(d["skill_name"]) == "Kemik Savaşçısı" and str(d["skill2_name"]) == "Kemik Okçusu" and str(d["skill3_name"]) == "Ölüler Ordusu")
	var src: String = (load("res://scripts/player.gd") as GDScript).source_code
	assert(src.contains("20: _skill_necro_archers()"), "E match'i okçu")
	assert(src.contains("44: _skill_necro_army()"), "R match'i ordu")
	assert(not src.contains("_skill_necro_skull") and not src.contains("_skill_necro_summon_golem"), "eski kit kalmadı")


# ------------------------------------------------------------------ bedel / sınır

func test_costs_and_caps_with_evolutions() -> void:
	var p: Node = _make_player()
	assert(p.necro_soul_cost("warrior") == 10 and p.necro_soul_cost("archer") == 6)
	assert(p.necro_unit_cap("warrior") == 3 and p.necro_unit_cap("archer") == 3)
	p.apply_skill_evolution("necro_q1", true)
	p.apply_skill_evolution("necro_q2", true)
	p.apply_skill_evolution("necro_e1", true)
	p.apply_skill_evolution("necro_e2", true)
	assert(p.necro_unit_cap("warrior") == 5 and p.necro_soul_cost("warrior") == 7, "Q1/Q2")
	assert(p.necro_unit_cap("archer") == 5 and p.necro_soul_cost("archer") == 4, "E1/E2")
	_cleanup()


func _reveal_all(p: Node) -> void:
	for u in p._necro_active_pets:
		u._stop_rise()
		if u._aura != null:
			u._aura._process(1.0)
		u.set("_action", "")


func test_one_press_summons_the_whole_squad_in_the_facing_direction() -> void:
	var p: Node = _make_player()
	p.facing = "left"
	_fake_enemy(p.global_position + Vector2(90.0, 0.0))
	p.necro_souls = 34
	p._necro_try_warriors()
	assert(p.necro_souls == 4 and p.necro_unit_count("warrior") == 3, "34 ruh -> 3 savaşçı, 4 ruh kalır (%d, %d)" % [p.necro_unit_count("warrior"), p.necro_souls])
	for u in p._necro_active_pets:
		assert(u.global_position.x < p.global_position.x - 30.0, "baktığı yöne (sol), yaratığın olduğu yöne değil: %s" % u.global_position)
		assert(u.lifespan == INF, "süresi yok, ölene kadar yaşar")
	assert(str(p.anim.animation) == "raise_left" and p.is_necro_raising(), "iki kolunu kaldırır: %s" % p.anim.animation)
	for u in p._necro_active_pets:
		assert(u.is_rising() and u.visible and u.can_take_order() == false, "basar basmaz topraktan yükselmeye başlar")
	assert(p.skill_state == "cooldown" and p.skill_timer <= 2.01, "çağırma beklemesi kısa (%.1f)" % p.skill_timer)
	p.necro_souls = 500
	p.skill2_state = "ready"
	p._skill_necro_archers()
	assert(p.necro_unit_count("archer") == 3 and p.necro_souls == 482, "en fazla 3 okçu, sınırlar ayrı (%d)" % p.necro_unit_count("archer"))
	_cleanup()


func test_no_souls_no_squad() -> void:
	var p: Node = _make_player()
	p.necro_souls = 9
	p._necro_try_warriors()
	assert(p.necro_unit_count("warrior") == 0 and p.necro_souls == 9 and p.skill_state == "ready")
	_cleanup()


func test_squad_slots_do_not_overlap() -> void:
	for count in [1, 3, 5, 8]:
		for dir in [Vector2.RIGHT, Vector2.UP, Vector2(1, 1).normalized()]:
			var pts: Array = []
			for i in count:
				var s: Vector2 = NecroMath.squad_slot(i, count, dir)
				assert(s.normalized().dot(dir) > 0.5, "önünde")
				for q in pts:
					assert(s.distance_to(q) > 30.0, "%d kişilik mangada üst üste binen yok (%.1f)" % [count, s.distance_to(q)])
				pts.append(s)


func test_missing_units_do_not_come_back_on_their_own() -> void:
	var p: Node = _make_player()
	p.level = 20
	p.necro_souls = 30
	p._necro_try_warriors()
	_reveal_all(p)
	assert(p.necro_unit_count("warrior") == 3 and p.necro_souls == 0)
	p._necro_active_pets[0]._die()
	p.necro_souls = 200
	for i in 40:
		p._process_necro(0.25)
	assert(p.necro_unit_count("warrior") == 2 and p.necro_souls == 200, "ruh olsa da kendiliğinden çağırmaz (%d, %d)" % [p.necro_unit_count("warrior"), p.necro_souls])
	_cleanup()


func test_charge_order_pose_then_sweeps_the_line_once() -> void:
	var p: Node = _make_player()
	p.necro_souls = 20
	p.facing = "right"
	p._necro_try_warriors()
	_reveal_all(p)
	var near: FakeEnemy = _fake_enemy(p.global_position + Vector2(170.0, 0.0))
	var behind: FakeEnemy = _fake_enemy(p.global_position + Vector2(-120.0, 0.0))
	p._cast_root_left = 0.0
	p.skill_state = "ready"
	p.velocity = Vector2(80.0, 0.0)
	p._necro_try_warriors()
	assert(p.necro_souls == 0, "emir ruh harcamaz")
	assert(p.is_necro_commanding() and p.velocity == Vector2.ZERO and str(p.anim.animation) == "command_right", "yerinde durup eliyle yönetir: %s" % p.anim.animation)
	assert(p._skill_keys_blocked(), "emir verirken başka yetenek basılmaz")
	assert(p.skill_timer > 9.0, "emir 10 sn (%.1f)" % p.skill_timer)
	var fx: Node2D = p._necro_order["fx"]
	assert(is_instance_valid(fx) and fx.dir == Vector2.RIGHT and fx.get_child_count() == 1, "elinde yalnız alev, iskelete bağ yok")
	for u in p._necro_active_pets:
		assert(u._order == "hold" and u._aura._on and u._aura._held, "iskeletler emri bekler, ruh alevi sarar")
		u._aura._process(0.2)
		assert(u._aura.visible and u._aura.is_lit() and is_equal_approx(u.sprite.position.y, -4.0), "elini kaldırınca havalanırlar: %s" % u.sprite.position)
	p._process_necro_order(0.1)
	assert(near.hits.is_empty() and not p._necro_order.is_empty(), "kolunu savurana kadar saldırmazlar")
	p._process_necro_order(0.2)
	assert(p._necro_order.is_empty() and fx.released)
	var starts: Array = p._necro_active_pets.map(func(u): return u.global_position)
	for i in 40:
		for u in p._necro_active_pets:
			if not u._order.is_empty():
				u._process_order(1.0 / 60.0)
	for i in starts.size():
		var moved: Vector2 = p._necro_active_pets[i].global_position - starts[i]
		assert(is_equal_approx(moved.x, 200.0) and absf(moved.y) < 0.1, "200 birim sağa atılır: %s" % moved)
		assert(p._necro_active_pets[i]._order.is_empty() and p._necro_active_pets[i].sprite.self_modulate == Color.WHITE, "emir bitti")
		p._necro_active_pets[i]._aura._process(0.5)
		assert(not p._necro_active_pets[i]._aura.visible and p._necro_active_pets[i].sprite.position.y == 0.0, "alev söner, yere basarlar")
	assert(near.hits.size() == 1 and is_equal_approx(float(near.hits[0]), 20.0 * 1.6), "iki savaşçı geçse de bir kez, gücünün %%160'ı: %s" % str(near.hits))
	assert(behind.hits.is_empty())
	_cleanup()


func test_barrage_order_shoots_three_piercing_arrows_each() -> void:
	var p: Node = _make_player()
	p.necro_souls = 12
	p.facing = "right"
	p._necro_use("archer")
	_reveal_all(p)
	p._cast_root_left = 0.0
	p._necro_use("archer")
	assert(str(p.anim.animation) == "command_right" and p.skill2_state == "cooldown" and p.skill2_timer > 9.0)
	p._process_necro_order(0.3)
	var before: int = _arrows().size()
	for i in 40:
		for u in p._necro_active_pets:
			if not u._order.is_empty():
				u._process_order(1.0 / 60.0)
	var arrows: Array = _arrows()
	assert(arrows.size() - before == 6, "2 okçu x 3 ok (%d)" % (arrows.size() - before))
	for a in arrows:
		assert(a._dir.x > 0.95 and a._pierce_left == 2 and is_equal_approx(a._damage, 8.0), "öne, 2 düşman deler, normal ok hasarı")
		a.queue_free()
	_cleanup()


func _arrows() -> Array:
	return get_tree().current_scene.get_children().filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("necro_arrow.gd") and not n.is_queued_for_deletion())


func test_broken_pose_cancels_the_order_and_returns_the_cooldown() -> void:
	var p: Node = _make_player()
	p.necro_souls = 10
	p._necro_use("warrior")
	_reveal_all(p)
	p._cast_root_left = 0.0
	p._necro_use("warrior")
	p.anim.play("idle_down")
	p._process_necro_order(0.05)
	assert(p._necro_order.is_empty() and p.skill_state == "ready", "sersemleyince emir boşa gitmez (%s)" % p.skill_state)
	assert(p._necro_active_pets[0]._order.is_empty())
	_cleanup()


func test_wiped_squad_shortens_the_order_cooldown() -> void:
	var p: Node = _make_player()
	p.necro_souls = 10
	p._necro_use("warrior")
	p._necro_set_cooldown("warrior", NecroMath.ORDER_COOLDOWN)
	p._necro_active_pets[0]._die()
	assert(p.skill_state == "cooldown" and p.skill_timer <= 2.01, "manga ölünce yeni manga en çok 2 sn sonra (%.1f)" % p.skill_timer)
	_cleanup()


func test_hud_shows_the_order_while_the_squad_lives() -> void:
	var p: Node = _make_player()
	assert(p.get_hud_skill_override("skill").is_empty() and p.get_necro_squad_charge_state("skill").is_empty())
	p.necro_souls = 50
	p._necro_use("warrior")
	var ov: Dictionary = p.get_hud_skill_override("skill")
	assert(str(ov["name"]) == "Hücum" and ResourceLoader.exists(str(ov["icon"])) and int(p.get_necro_squad_charge_state("skill")["charges"]) == 3)
	assert(p.get_hud_skill_override("skill2").is_empty(), "okçu yokken E çağırma olarak kalır")
	_cleanup()


func test_command_clip_length_and_texts_match_the_constants() -> void:
	var cmd: GDScript = load("res://scripts/necro_command.gd")
	var sf: SpriteFrames = load("res://assets/characters/necromancer_frames.tres")
	for d in ["down", "left", "right", "up"]:
		var n: String = "command_" + d
		var total: float = 0.0
		for i in sf.get_frame_count(n):
			total += sf.get_frame_duration(n, i) / sf.get_animation_speed(n)
		assert(is_equal_approx(total, cmd.TIME), "%s süresi = duruş süresi (%f)" % [n, total])
		assert(sf.get_frame_count(n) == cmd.FRAME_COL.size())
	var def: Dictionary = Characters.DEFS[11]
	assert(str(def["order_skill_desc"]).contains("%160") and str(def["order_skill_desc"]).contains("200 birim") and str(def["order_skill_desc"]).contains("10sn"))
	assert(str(def["order_skill2_desc"]).contains("3 ok") and str(def["order_skill2_desc"]).contains("2 düşman"))
	assert(str(def["skill_desc"]).contains("10 Ruh") and str(def["skill2_desc"]).contains("6 Ruh"))


## Kollar ile iskeletler AYNI eğriden sürülür: her karenin ortasında iskeletin yükselme oranı = o karedeki elin yüksekliği.
func test_raise_clip_and_skeleton_lift_share_one_curve() -> void:
	var sf: SpriteFrames = load("res://assets/characters/necromancer_frames.tres")
	for d in ["down", "left", "right", "up"]:
		var n: String = "raise_" + d
		var frames: int = sf.get_frame_count(n)
		assert(frames == NecroRaise.LIFT_T.size() and (NecroRaise.PALM_PX[d] as Array).size() == frames, "%s kare / avuç sayısı" % n)
		assert(not sf.get_animation_loop(n), "%s tek seferlik" % n)
		var t: float = 0.0
		var prev_y: float = 99.0
		for i in frames:
			var dur: float = sf.get_frame_duration(n, i) / sf.get_animation_speed(n)
			assert(NecroRaise.LIFT_T[i] >= t and NecroRaise.LIFT_T[i] <= t + dur, "%s %d. karenin anahtarı o kare ekrandayken" % [n, i])
			assert(absf(NecroRaise.lift(NecroRaise.LIFT_T[i]) - NecroRaise.hand_lift(i)) < 0.001, "%s %d. kare: iskelet = el" % [n, i])
			var y: float = (NecroRaise.PALM_PX[d][i][0] as Vector2).y
			assert(y < prev_y, "%s: eller hep yukarı gider" % n)
			prev_y = y
			t += dur
		assert(absf(t - NecroRaise.TIME) < 0.001, "%s süresi = duruş süresi (%f)" % [n, t])
	assert(NecroRaise.lift(0.0) == 0.0 and NecroRaise.lift(NecroRaise.RELEASE) == 1.0 and NecroRaise.RELEASE < NecroRaise.TIME)


func test_skeleton_climbs_out_of_the_ground_then_lands() -> void:
	var p: Node = _make_player()
	p.necro_souls = 10
	p._necro_use("warrior")
	var w: Node = p._necro_active_pets[0]
	var mat: ShaderMaterial = w.sprite.material
	var depth: float = float(mat.get_shader_parameter("sink"))
	assert(depth >= 40.0 and not w.get_node("Shadow").visible, "başta tamamen toprağın altında: %.1f" % depth)
	w.take_damage(5.0)
	assert(w.health == w.max_health, "yükselirken vurulmaz")
	var last: float = depth
	while w.is_rising():
		w._physics_process(1.0 / 60.0)
		if w.is_rising():
			var s: float = float(mat.get_shader_parameter("sink"))
			assert(s <= last, "geri batmaz")
			last = s
	assert(last == 0.0, "eller tepedeyken bütünüyle dışarıda: %.1f" % last)
	assert(w.sprite.material == null and w.get_node("Shadow").visible and w._aura.sink == 0.0, "çıkınca düz çizim")
	assert(str(w.sprite.animation).begins_with("rise") and w.sprite.frame == 3 and w._action == "rise", "sonra yere iner: %s %d" % [w.sprite.animation, w.sprite.frame])
	_cleanup()


func test_army_and_remote_copies_rise_with_the_arms() -> void:
	var p: Node = _make_player()
	p.apply_skill_evolution("necro_r2", true)
	p._skill_necro_army()
	assert(p.is_necro_raising() and str(p.anim.animation).begins_with("raise_"), "R de kol kaldırır")
	for u in p._necro_army:
		assert(u.is_rising(), "%s ordu askeri topraktan çıkar" % u.kind)
		if u.kind == "army_mage":
			while u.is_rising():
				u._physics_process(1.0 / 60.0)
			assert(u._action == "cast", "büyücü çıkınca asasını kaldırır: %s" % u._action)
	var copy: Node2D = (load("res://scenes/necro_warrior.tscn") as PackedScene).instantiate()
	add_child(copy)
	_spawned.append(copy)
	copy.mark_as_network_visual()
	copy.update_network_pet_state(Vector2(50, 60), false, p._necro_army[0]._net_code())
	assert(copy.is_rising() and copy.visible and copy.global_position == Vector2(50, 60), "kopya da aynı anda yükselir")
	copy.begin_hold(Vector2.RIGHT)
	assert(not copy.is_rising() and copy.sprite.material == null, "emir gelirse yarım kalmaz")
	_cleanup()


func test_skeletons_rise_in_front_of_a_wall_not_behind_it() -> void:
	var cells: Array[Vector2i] = []
	for x in range(-20, 21):
		for y in range(-6, 0):
			cells.append(Vector2i(x, y))
	var layer: TileMapLayer = WallLayerFactory.make_layer(self, cells)
	GameManager._terrain_forest_layer = layer
	GameManager._terrain_layers_searched = true
	var base: float = 0.0
	while GameManager.is_position_blocked_by_walls(Vector2(0.0, base)):
		base += 1.0
	var p: Node = _make_player()
	p.global_position = Vector2(0.0, base + 30.0)
	p.facing = "up"
	p.necro_souls = 80
	p._necro_use("warrior")
	p._skill_necro_army()
	var units: Array = p._necro_active_pets + p._necro_army
	assert(units.size() >= 6, "birlik ve ordu geldi: %d" % units.size())
	for u in units:
		var y: float = (u as Node2D).global_position.y
		u.sprite.position.y -= 4.0
		var sorted_y: float = (u.get_meta("_foot_visual") as Node2D).global_position.y + float(u.get_meta("_foot_local"))
		assert(sorted_y == y, "%s havada süzülürken de yerdeki noktasına göre sıralanır" % u.kind)
		assert(y < base - 90.0 or y >= base + HouseSiege.PLAYER_FEET - 2.0, "%s ayağı duvar tabanının önünde: %.1f (taban %.1f)" % [u.kind, y, base])
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false
	layer.free()
	_cleanup()


func test_living_units_follow_growing_attack_power() -> void:
	var p: Node = _make_player()
	var w: Node = _ready_unit(p._spawn_necro_unit("warrior", Vector2(1000, 1000)))
	w.health = w.max_health * 0.5
	p.damage_bonus = 40.0
	w._poll_rank(1.0)
	assert(is_equal_approx(w.attack_power, 20.8) and is_equal_approx(w.max_health, 400.0) and is_equal_approx(w.health, 200.0), "yaşayan iskelet Morgana ile güçlenir")
	_cleanup()


func test_q4_charge_heals() -> void:
	var p: Node = _make_player()
	p.apply_skill_evolution("necro_q4", true)
	p.necro_souls = 10
	p._necro_use("warrior")
	_reveal_all(p)
	var w: Node = p._necro_active_pets[0]
	w.health = w.max_health * 0.5
	p._cast_root_left = 0.0
	p._necro_use("warrior")
	p._process_necro_order(0.3)
	assert(is_equal_approx(w.health, w.max_health * 0.75), "Hücum canın %%25'ini geri verir (%f)" % (w.health / w.max_health))
	_cleanup()


# ------------------------------------------------------------------ AP'den statlar

func test_stats_come_from_attack_power_and_attack_speed() -> void:
	var p: Node = _make_player()
	var w: Node = p._spawn_necro_unit("warrior", Vector2(1000, 1000))
	var a: Node = p._spawn_necro_unit("archer", Vector2(1000, 1000))
	assert(is_equal_approx(w.max_health, 80.0 + 20.0 * 8.0) and is_equal_approx(w.max_shield, 48.0), "savaşçı can/kalkan (AP 20)")
	assert(is_equal_approx(w.attack_power, 10.4), "savaşçı vuruşu AP'nin %52'si")
	assert(is_equal_approx(a.max_health, 40.0 + 20.0 * 4.0) and is_equal_approx(a.max_shield, 32.0) and is_equal_approx(a.attack_power, 8.0))
	var as_pct: float = p.get_attack_speed_bonus_percent()
	assert(is_equal_approx(w.attack_interval, 0.75 / (1.0 + minf(as_pct * 0.5, 200.0) / 100.0)), "saldırı hızının yarısı")
	assert(is_equal_approx(NecroMath.attack_interval("warrior", 1000.0), 0.75 / 3.0), "bonus üst sınırı +%200")
	_cleanup()


func test_hit_cap_and_shield_absorb() -> void:
	var p: Node = _make_player()
	var w: Node = _ready_unit(p._spawn_necro_unit("warrior", Vector2(1000, 1000)))
	var hp: float = w.health
	var cap: float = w.max_health * 0.11
	w.take_damage(100000.0)
	assert(is_equal_approx(w.health, hp) and is_equal_approx(w.shield, 48.0 - cap), "tek vuruş %%11 tavanı, önce kalkan")
	w.take_damage(100000.0)
	w.take_damage(100000.0)
	assert(is_equal_approx(w.shield, 0.0) and is_equal_approx(w.health, hp - (cap * 3.0 - 48.0)), "kalkan bitince cana (%f)" % w.health)
	_cleanup()


# ------------------------------------------------------------------ rütbe (görünüm)

func test_rank_follows_evolution_count() -> void:
	var p: Node = _make_player()
	## 2026-11-16: final görünümü değiştirmez (Kemik Şövalyesi / Kemik Büyücüsü yalnız R ordusunda).
	var seq_q: Array = [["necro_q1", "common"], ["necro_q2", "common"], ["necro_q3", "common"], ["necro_q4", "common"], ["necro_qf", "armored"]]
	assert(p.necro_unit_key("warrior") == "common")
	for step in seq_q:
		p.apply_skill_evolution(step[0], true)
		assert(p.necro_unit_key("warrior") == step[1], "%s -> %s (%s)" % [step[0], step[1], p.necro_unit_key("warrior")])
	var seq_e: Array = [["necro_e3", "archer"], ["necro_e1", "archer"], ["necro_e4", "archer"], ["necro_ef", "archer"]]
	assert(p.necro_unit_key("archer") == "archer")
	for step in seq_e:
		p.apply_skill_evolution(step[0], true)
		assert(p.necro_unit_key("archer") == step[1], "%s -> %s" % [step[0], step[1]])
	_cleanup()


func test_living_units_reskin_and_get_evolution_stats() -> void:
	var p: Node = _make_player()
	var w: Node = _ready_unit(p._spawn_necro_unit("warrior", Vector2(1000, 1000)))
	var base_hp: float = w.max_health
	p.apply_skill_evolution("necro_q3", true)
	w._poll_rank(1.0)
	assert(w.unit_key == "common" and w.rank_key == "armored", "1 evrim: engelleme gelir, görünüm Er")
	assert(is_equal_approx(w.max_health, base_hp * 1.3), "Sert Kemikler +%30 yaşayana da")
	var a: Node = p._spawn_necro_unit("archer", Vector2(1000, 1000))
	assert(a.pierce == 0)
	p.apply_skill_evolution("necro_e1", true)
	p.apply_skill_evolution("necro_e4", true)
	a._poll_rank(1.0)
	assert(a.unit_key == "archer" and a.pierce == 1, "2. E evriminde ok deler, görünüm aynı")
	assert(is_equal_approx(a.attack_range, 280.0 * 1.25) and is_equal_approx(a.dmg_mult, 1.15), "Kartal Gözü")
	_cleanup()


func test_q3_extra_health_also_counts_against_hard_hits() -> void:
	var p: Node = _make_player()
	p.apply_skill_evolution("necro_q3", true)
	var w: Node = p._spawn_necro_unit("warrior", Vector2(1000, 1000))
	w.set_unit("common")
	_ready_unit(w)
	w.shield = 0.0
	var hp: float = w.health
	assert(is_equal_approx(hp, 312.0), "evrimli can (%f)" % hp)
	## İskeletin rastgele bloğu (karşı vuruş evrimi %40) bu ölçümü yutmasın: zarın blok şansının üstünde kaldığı tohum.
	for s in range(1, 1000):
		seed(s)
		if randf() >= NecroMath.EVO_RIPOSTE_BLOCK_CHANCE:
			seed(s)
			break
	w.take_damage(100000.0)
	randomize()
	assert(is_equal_approx(hp - w.health, 26.4), "tek vuruş tavanı evrimsiz candan (%f)" % (hp - w.health))
	_cleanup()


func test_third_q_evolution_grants_captain_power_without_the_look() -> void:
	var p: Node = _make_player()
	var w: Node = _ready_unit(p._spawn_necro_unit("warrior", Vector2(1000, 1000)))
	p.apply_skill_evolution("necro_q1", true)
	p.apply_skill_evolution("necro_q2", true)
	w._poll_rank(1.0)
	assert(w.rank_key == "armored", "2 evrimde Yüzbaşı gücü yok")
	p.apply_skill_evolution("necro_q3", true)
	w._poll_rank(1.0)
	assert(w.rank_key == "captain" and w.unit_key == "common", "3. evrim: güç gelir, görünüm Er kalır")
	var front_a: FakeEnemy = _fake_enemy(Vector2(1040, 1000))
	var front_b: FakeEnemy = _fake_enemy(Vector2(1035, 1018))
	w._strike_target = front_a
	w._strike_anim = "attack"
	w._do_strike()
	assert(front_a.hits.size() == 1 and front_b.hits.size() == 1, "yaydaki ikisine de vurur")
	_cleanup()


# ------------------------------------------------------------------ vuruşlar

func test_captain_cleaves_the_arc_and_knight_super_stuns_around() -> void:
	var p: Node = _make_player()
	var w: Node = _ready_unit(p._spawn_necro_unit("warrior", Vector2(1000, 1000)))
	var front_a: FakeEnemy = _fake_enemy(Vector2(1040, 1000))
	var front_b: FakeEnemy = _fake_enemy(Vector2(1035, 1018))
	var behind: FakeEnemy = _fake_enemy(Vector2(960, 1000))
	w.set_unit("captain")
	w.rank_key = "captain"
	w._strike_target = front_a
	w._strike_anim = "attack"
	w._do_strike()
	assert(front_a.hits.size() == 1 and front_b.hits.size() == 1, "Yüzbaşı yaydaki ikisine de vurur")
	assert(behind.hits.is_empty(), "arkadakine vurmaz")
	w.set_unit("knight")
	w._strike_anim = "attack3"
	w._do_strike()
	assert(behind.hits.size() == 1 and behind.stuns.size() == 1, "Super çevresindeki herkese + sersemletme")
	assert(is_equal_approx(float(behind.hits[0]), 20.0 * 0.64), "Super AP'nin %64'ü")
	_cleanup()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Uçtan uca (gerçek kareler): doğuş animi -> saldırı animi -> vuruş karesi -> hasar; okçuda ok gerçekten uçup vurur.
func test_warrior_and_archer_really_hit_over_frames() -> void:
	var p: Node = _make_player()
	var near: FakeEnemy = _fake_enemy(Vector2(1030, 1000))
	p._spawn_necro_unit("warrior", Vector2(1000, 1000))
	await _frames(150)
	assert(near.hits.size() >= 1, "savaşçı vuruyor (%d)" % near.hits.size())
	_cleanup()
	p = _make_player()
	var far: FakeEnemy = _fake_enemy(Vector2(1180, 1000))
	p._spawn_necro_unit("archer", Vector2(1000, 1000))
	await _frames(150)
	assert(far.hits.size() >= 1, "okçunun oku vuruyor (%d)" % far.hits.size())
	assert(is_equal_approx(float(far.hits[0]), 20.0 * 0.4), "ok AP'nin %40'ı")
	_cleanup()


# ------------------------------------------------------------------ R ordusu

func test_army_size_composition_and_commander_refund() -> void:
	var p: Node = _make_player()
	p._skill_necro_army()
	var keys: Array = p._necro_army.map(func(u): return u.unit_key)
	assert(keys.size() == 6, "6 asker (%d)" % keys.size())
	assert(keys.count("captain") == 1 and keys.count("armored") == 2 and keys.count("common") == 3, str(keys)) ## 2026-11-16: hayalet kostüm yok
	assert(p.necro_unit_count("warrior") == 0, "ordu sınıra sayılmaz")
	p._necro_end_army(true)
	assert(p._necro_army.is_empty())
	## 2026-11-16: R1 = 8 asker + 25 sn, R2 = 2 Kemik Büyücüsü, RF = Kemik Komutanı (Kemik Şövalyesi).
	p.apply_skill_evolution("necro_r1", true)
	p._skill_necro_army()
	assert(p._necro_army.size() == 8 and is_equal_approx(p._necro_army_timer, 25.0), "R1 8 asker, 25 sn (%d)" % p._necro_army.size())
	assert(p._necro_army.all(func(u): return u.kind == "soldier"), "R2 yokken büyücü yok")
	p.apply_skill_evolution("necro_r2", true)
	p.apply_skill_evolution("necro_rf", true)
	p.necro_souls = 0
	p._skill_necro_army()
	assert(p._necro_army.size() == 11, "8 asker + 2 büyücü + komutan (%d)" % p._necro_army.size())
	var mages: Array = p._necro_army.filter(func(u): return u.kind == "army_mage")
	assert(mages.size() == 2 and mages.all(func(u): return u.unit_key == "mage" and u.is_ranged()), "R2 büyücüleri menzilli")
	assert(is_equal_approx(mages[0].attack_range, 260.0) and is_equal_approx(mages[0].attack_power, 20.0 * 0.28))
	assert(p.necro_commander_alive() and p._necro_commander.unit_key == "knight" and is_equal_approx(p._necro_army_timer, 25.0))
	p._process_necro_army(26.0)
	assert(p.necro_souls == 8, "hayatta kalan her asker 1 ruh, büyücüler sayılmaz (%d)" % p.necro_souls)
	_cleanup()


## R2 büyücüsünün ateş sütunu: hedef + 40 birim çevresi, komutan yaşarken %25 fazla.
func test_army_mage_fire_hits_area_and_gets_commander_aura() -> void:
	var p: Node = _make_player()
	p.apply_skill_evolution("necro_r1", true)
	p.apply_skill_evolution("necro_r2", true)
	p._skill_necro_army()
	var m: Node = _ready_unit(p._necro_army.filter(func(u): return u.kind == "army_mage")[0])
	var t: FakeEnemy = _fake_enemy(Vector2(1200, 1000))
	var side: FakeEnemy = _fake_enemy(Vector2(1230, 1000))
	var far: FakeEnemy = _fake_enemy(Vector2(1300, 1000))
	m._strike_target = t
	m._do_strike()
	assert(t.hits.size() == 1 and side.hits.size() == 1 and far.hits.is_empty(), "sütun hedef + çevresi")
	assert(is_equal_approx(float(t.hits[0]), 20.0 * 0.28), "AP'nin %%28'i (%f)" % float(t.hits[0]))
	p.apply_skill_evolution("necro_rf", true)
	p._skill_necro_army()
	m = _ready_unit(p._necro_army.filter(func(u): return u.kind == "army_mage")[0])
	m._strike_target = t
	m._do_strike()
	assert(is_equal_approx(float(t.hits[1]), 20.0 * 0.28 * 1.25), "komutan aurası büyücüye de")
	_cleanup()


# ------------------------------------------------------------------ R2 Kemik Büyücüleri diriltmesi

func test_army_mage_reborn_raises_killed_soldiers_once() -> void:
	var p: Node = _make_player()
	p._skill_necro_army()
	p._necro_army[0]._die()
	assert(p._necro_fallen.is_empty(), "R2 yokken kayıt tutulmaz")
	p.apply_skill_evolution("necro_r1", true)
	p.apply_skill_evolution("necro_r2", true)
	p._skill_necro_army()
	var size0: int = p._necro_army.size()
	p._necro_army[1]._expire()
	assert(p._necro_fallen.is_empty(), "ömrü dolan diriltilmez")
	var s: Node = p._necro_army[2]
	var key: String = s.unit_key
	s._die()
	assert(p._necro_fallen.size() == 1)
	assert(p.necro_take_fallen(s.global_position + Vector2(2000, 0), 100.0).is_empty(), "uzaktaki kayıt alınmaz")
	var rec: Dictionary = p.necro_take_fallen(s.global_position, 320.0)
	assert(str(rec.get("key", "")) == key and p._necro_fallen.is_empty())
	p._necro_army_timer = 10.0
	p.necro_reborn(rec)
	var back: Node = p._necro_army[p._necro_army.size() - 1]
	assert(p._necro_army.size() == size0 + 1 and back.kind == "soldier" and back.unit_key == key, "aynı rütbede orduya döner")
	assert(back.temporary and is_equal_approx(back.lifespan, 11.0), "ordunun kalan süresiyle (%f)" % back.lifespan)
	back._die()
	assert(p._necro_fallen.is_empty(), "diriltilen asker ikinci kez kaydedilmez")
	p._necro_end_army(false)
	assert(p.necro_take_fallen(Vector2(1000, 1000), 9999.0).is_empty(), "ordu yokken diriltme yok")
	_cleanup()


# ------------------------------------------------------------------ Q / E finalleri (2026-11-16)

func test_q_final_riposte_blocks_more_and_strikes_back() -> void:
	var p: Node = _make_player()
	var w: Node = _ready_unit(p._spawn_necro_unit("warrior", Vector2(1000, 1000)))
	assert(not w.riposte)
	for id in ["necro_q1", "necro_q2", "necro_q3", "necro_q4", "necro_qf"]:
		p.apply_skill_evolution(id, true)
	w._poll_rank(1.0)
	assert(w.riposte and w.unit_key == "armored" and w.rank_key == "captain", "final: Karşı Darbe, görünüm Zırhlı, güç Yüzbaşı")
	var e: FakeEnemy = _fake_enemy(Vector2(1030, 1000))
	w._riposte(e)
	assert(e.hits.size() == 1 and is_equal_approx(float(e.hits[0]), 20.0 * 0.8), "karşılık AP'nin %80'i")
	w._riposte(e)
	assert(e.hits.size() == 1, "savaşçı başına 1 sn'de bir")
	w._riposte_cd = 0.0
	var far: FakeEnemy = _fake_enemy(Vector2(1300, 1000))
	w._riposte(far)
	assert(far.hits.is_empty(), "uzaktaki saldırgana vurmaz")
	## Engelleme şansı en az %40 (Yüzbaşı %30): çok denemede hasarsız geçen oran ~0,4.
	seed(7)
	var blocked: int = 0
	for i in 400:
		var before: float = w.health + w.shield
		w._riposte_cd = 1.0
		w.take_damage(1.0, e)
		if is_equal_approx(w.health + w.shield, before):
			blocked += 1
		w.health = w.max_health
		w.shield = w.max_shield
	assert(blocked > 130 and blocked < 190, "engelleme ~%%40 (%d/400)" % blocked)
	_cleanup()


func test_e_final_triple_shot_every_third_arrow() -> void:
	var p: Node = _make_player()
	for id in ["necro_e1", "necro_e2", "necro_e3", "necro_e4", "necro_ef"]:
		p.apply_skill_evolution(id, true)
	var a: Node = _ready_unit(p._spawn_necro_unit("archer", Vector2(1000, 1000)))
	assert(a.volley and a.unit_key == "archer" and a.pierce == 1, "final: Üçlü Atış, görünüm Okçu")
	var t: FakeEnemy = _fake_enemy(Vector2(1200, 1000))
	a._strike_target = t
	var counts: Array = []
	for i in 3:
		var before: int = get_tree().current_scene.get_children().size()
		a._shoot_arrow()
		counts.append(get_tree().current_scene.get_children().size() - before)
	assert(counts == [1, 1, 3], "3. atış 3 ok (%s)" % str(counts))
	_cleanup()


# ------------------------------------------------------------------ E / R tekrar kullanılabilir (2026-11-16)

## Kullanıcı: "Necromancerın E sinde ve R sinde sorun var bikere kullanınca bidaha kullanılamıyor". E (20) ve R (44) aktif süresi 0:
## standart makine "active"te sayaç 0 iken hiç ilerlemiyordu -> bekleme/hazır olmuyordu.
func test_e_and_r_become_ready_again() -> void:
	var p: Node = _make_player()
	p.necro_souls = 100
	p.item_shield_max = 500.0
	p.item_shield_hp = 500.0
	p._activate_skill2()
	assert(p.necro_unit_count("archer") == 3, "okçu mangası (id %d, durum %s)" % [p.get_skill2_id(), p.skill2_state])
	for i in 45:
		p._process_skill2(0.05)
	assert(p.skill2_state == "ready", "E çağırma sonrası hazır olmalı (%s, %.2f)" % [p.skill2_state, p.skill2_timer])
	_reveal_all(p)
	p._cast_root_left = 0.0
	p._activate_skill2()
	assert(p.necro_unit_count("archer") == 3 and not p._necro_order.is_empty(), "ikinci basış emir")
	for i in 205:
		p._process_skill2(0.05)
	assert(p.skill2_state == "ready", "emir 10 sn sonra hazır (%s, %.2f)" % [p.skill2_state, p.skill2_timer])
	p._necro_cancel_order()
	p._activate_skill3()
	assert(not p._necro_army.is_empty(), "ordu çağrıldı")
	assert(p.skill3_state == "cooldown", "R hemen beklemeye girmeli (%s)" % p.skill3_state)
	for i in 61:
		p._process_skill3(1.0)
	assert(p.skill3_state == "ready", "R 60 sn sonra hazır (%s, %.2f)" % [p.skill3_state, p.skill3_timer])
	_cleanup()
