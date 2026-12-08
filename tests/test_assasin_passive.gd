extends Node

## Felix (Assasin, roster 5) pasifi "Gölge İkizi" + E hamle duruşu (madde 1038): canı %30'un altına düşünce 1 sn görünmezlik + bağımsız kopya;
## kopya ölünce ya da 12 sn sonra bıçak saçar (%300 SG, tek vuruş) ve 3 sn korkutur; 60 sn bekleme.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const DecoyScene: PackedScene = preload("res://scenes/assasin_decoy.tscn")
const AbilitiesScript: GDScript = preload("res://scripts/enemy_abilities.gd")
const ASSASIN := 5


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var contact_damage: float = 10.0
	var hits: Array = []
	var fears: Array = []

	func take_damage(amount: float, _is_crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		hits.append(amount)

	func apply_fear(source_pos: Vector2, duration: float = 2.0) -> void:
		fears.append([source_pos, duration])


class FakeRemote extends Node2D:
	var peer_id: int = 7


var _spawned: Array[Node] = []
var _prev_scene: Node = null
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player(char_id: int = ASSASIN) -> Node:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = char_id
	GameManager.selected_character = int(Characters.DEFS[char_id]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(1000.0, 1000.0)
	p.item_shield_max = 0.0
	p.item_shield_hp = 0.0
	p.dodge_chance = 0.0
	p.max_health = 200.0
	p.health = 200.0
	p.crit_chance_bonus = -p.ABILITY_BASE_CRIT_CHANCE
	return p


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	_spawned.append(e)
	e.global_position = pos
	return e


func _hurt(p: Node, to_health: float) -> void:
	p._last_damage_taken_at_msec = -100000
	p.health = to_health + 5.0
	p.take_damage(5.0)


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in get_tree().get_nodes_in_group("player_decoys"):
		n.free()
	for n: Node in get_children():
		if n.get("kind") == "assasin_blades":
			n.free()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func _decoys() -> Array:
	return get_tree().get_nodes_in_group("player_decoys").filter(func(d: Node) -> bool: return d.get("is_dead") != true)


func _run_blades(steps: int = 60) -> void:
	for n: Node in get_children():
		if n.get("kind") == "assasin_blades":
			for i in range(steps):
				if not n.is_queued_for_deletion():
					n._process(1.0 / 60.0)


func test_low_health_hit_makes_him_vanish_and_split() -> void:
	var p := _make_player()
	_hurt(p, 70.0)
	assert(_decoys().is_empty() and not p.is_invisible_now(), "canı %%30 üstündeyken pasif çalışmaz (can %s)" % p.health)
	_hurt(p, 50.0)
	assert(p.health > 0.0 and p.health < 60.0, "vuruş canı %%30 altına indirmeli: %s" % p.health)
	assert(_decoys().size() == 1 and p.assasin_decoy_alive(), "tek kopya çıkmalı: %d" % _decoys().size())
	assert(p.is_invisible_now() and p.is_ghost_now() and p.assasin_vanish_active(), "1 sn görünmez + birimlerden geçer")
	assert(is_equal_approx(p.modulate.a, p.SKILL_INVIS_ALPHA), "yarı saydam çizilir")
	var hp: float = p.health
	p._last_damage_taken_at_msec = -100000
	p.take_damage(20.0)
	assert(is_equal_approx(p.health, hp), "görünmezken hasar almaz")
	p._process_assasin_vanish(0.9)
	assert(p.is_invisible_now(), "0,9 sn'de hâlâ görünmez")
	p._process_assasin_vanish(0.2)
	assert(not p.is_invisible_now() and is_equal_approx(p.modulate.a, 1.0), "1 sn sonra görünür")
	_cleanup()


func test_cooldown_is_sixty_seconds() -> void:
	var p := _make_player()
	_hurt(p, 50.0)
	assert(is_equal_approx(p._assasin_decoy_cd, 60.0) and is_equal_approx(p.get_assasin_decoy_cooldown()[1], 60.0), "60 sn bekleme")
	p._process_assasin_vanish(1.1)
	_hurt(p, 40.0)
	assert(_decoys().size() == 1 and not p.is_invisible_now(), "beklemede ikinci kez çalışmaz")
	p._process_assasin_dash2_charges(59.0)
	_hurt(p, 40.0)
	assert(_decoys().size() == 1, "59 sn'de hâlâ beklemede")
	p._process_assasin_dash2_charges(1.1)
	_hurt(p, 40.0)
	assert(_decoys().size() == 2 and p.is_invisible_now(), "60 sn dolunca yeniden çalışır")
	_cleanup()


func test_other_characters_never_split() -> void:
	var p := _make_player(2)
	_hurt(p, 40.0)
	assert(_decoys().is_empty() and not p.assasin_vanish_active(), "pasif yalnız Felix'te")
	_cleanup()


func test_decoy_walks_to_creatures_takes_half_damage_and_never_attacks() -> void:
	var p := _make_player()
	var e := _enemy(Vector2(1300.0, 1000.0))
	_hurt(p, 50.0)
	var d: Node2D = _decoys()[0]
	assert(is_equal_approx(d.max_health, 200.0) and is_equal_approx(d.health, 200.0), "kopya tam canla başlar: %s" % d.health)
	assert(d.is_in_group("player_allies"), "yaratık hedef listesinde (köprü player_allies okur)")
	assert(AbilitiesScript.shot_targets(get_tree()).has(d), "yaratık atışları kopyaya isabet eder")
	assert(not AbilitiesScript.damageable_players(get_tree()).has(d), "oyuncu listesine karışmaz")
	d.take_damage(40.0)
	assert(is_equal_approx(d.health, 180.0), "%%50 az hasar: %s" % d.health)
	var x0: float = d.global_position.x
	for i in range(60):
		d._physics_process(1.0 / 60.0)
	assert(d.global_position.x > x0 + 20.0, "yaratığa doğru yürür: %s -> %s" % [x0, d.global_position.x])
	assert(d.facing == "right" and String(d.sprite.animation).ends_with("_right"), "yürüdüğü yöne bakar: %s" % d.sprite.animation)
	d.global_position = e.global_position + Vector2(-20.0, 0.0)
	var hp: float = d.health
	for i in range(70):
		d._physics_process(1.0 / 60.0)
	assert(e.hits.is_empty(), "kopya saldırmaz")
	assert(d.health < hp, "temas eden yaratık kopyaya hasar verir")
	_cleanup()


func test_killed_decoy_scatters_blades_once_per_creature_and_frightens() -> void:
	var p := _make_player()
	p.damage_bonus = 20.0
	_hurt(p, 50.0)
	var d: Node2D = _decoys()[0]
	var near := _enemy(d.global_position + Vector2(40.0, 0.0))
	var edge := _enemy(d.global_position + Vector2(0.0, -170.0))
	var far := _enemy(d.global_position + Vector2(0.0, 320.0))
	d.take_damage(5000.0)
	assert(d.is_dead and not p.assasin_decoy_alive(), "kopya öldü")
	_run_blades()
	for e: FakeEnemy in [near, edge]:
		assert(e.hits.size() == 1 and is_equal_approx(e.hits[0], 60.0), "%%300 SG tek vuruş: %s" % str(e.hits))
		assert(e.fears.size() == 1 and is_equal_approx(e.fears[0][1], 3.0), "3 sn korku: %s" % str(e.fears))
	assert((near.fears[0][0] as Vector2).x < near.global_position.x, "kopyadan uzağa kaçar")
	assert(far.hits.is_empty() and far.fears.is_empty(), "alan dışı etkilenmez")
	_cleanup()


func test_decoy_bursts_by_itself_after_twelve_seconds() -> void:
	var p := _make_player()
	p.damage_bonus = 20.0
	_hurt(p, 50.0)
	var d: Node2D = _decoys()[0]
	d._physics_process(11.9)
	assert(not d.is_dead, "11,9 sn'de yaşıyor")
	var e := _enemy(d.global_position + Vector2(60.0, 0.0))
	d.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	d._physics_process(0.2)
	assert(d.is_dead, "12 sn dolunca yok olur")
	_run_blades()
	assert(e.hits.size() == 1 and e.fears.size() == 1, "süre dolunca da bıçak saçar")
	_cleanup()


func test_remote_copy_follows_the_network_state_and_never_bursts() -> void:
	var p := _make_player()
	_hurt(p, 50.0)
	var d: Node2D = _decoys()[0]
	d.facing = "left"
	d._moving = true
	var r: Node2D = DecoyScene.instantiate()
	add_child(r)
	_spawned.append(r)
	var rp := FakeRemote.new()
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = p.anim.sprite_frames
	rp.add_child(spr)
	add_child(rp)
	_spawned.append(rp)
	r.setup_from_remote(rp, "x1")
	assert(r.owner_peer == 7, "sahibin eş kimliği")
	r.update_network_golem_state(Vector2(700.0, 800.0), false, 0.4, 0.0, d.net_code())
	assert(r.global_position == Vector2(700.0, 800.0) and r.facing == "left" and r._moving, "konum + yön + yürüyüş ağdan gelir")
	assert(String(r.sprite.animation).ends_with("_left") and is_equal_approx(r.health / r.max_health, 0.4), "klip + can çubuğu")
	r.take_damage(9999.0)
	r._physics_process(20.0)
	assert(not r.is_dead, "uzak kopya kendi kendine ölmez")
	r.begin_out()
	assert(r.is_dead and get_children().filter(func(n: Node) -> bool: return n.get("kind") == "assasin_blades").is_empty(), "bıçakları sahibi yayınlar")
	_cleanup()


func test_e_plays_the_dash_pose_in_the_dash_direction() -> void:
	var p := _make_player()
	p.facing = "right"
	p._try_assasin_dash2()
	assert(p.anim.animation == &"dash_right", "E'de hamle duruşu: %s" % p.anim.animation)
	p._update_animation(true)
	assert(p.anim.animation == &"dash_right", "hamle sürerken yürüme klibine dönmez: %s" % p.anim.animation)
	p._assasin_dash2_moving_until_msec = 0
	p._update_animation(false)
	assert(p.anim.animation == &"idle_right", "hamle bitince normal duruş: %s" % p.anim.animation)
	_cleanup()


func test_skills_no_longer_give_crit_or_speed() -> void:
	var p := _make_player()
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	var speed0: float = p.get_effective_move_speed()
	p._try_assasin_dash2()
	p._activate_skill()
	assert(not p.assasin_mastery_active() and p.assasin_mastery_crit_bonus() == 0.0, "eski Bıçak Uzmanlığı kalktı")
	assert(is_equal_approx(p.get_effective_move_speed(), speed0), "yetenek sonrası hız artışı yok")
	assert(p.get_node_or_null("AssasinPassiveFx") == null, "eski pasif görseli yok")
	_cleanup()


func test_e_hamle_recharge_is_eight_seconds_per_charge() -> void:
	var p := _make_player()
	assert(is_equal_approx(p.ASSASIN_DASH2_RECHARGE_TIME, 8.0), "yük başı 8 sn")
	p._try_assasin_dash2()
	assert(p.assasin_dash2_charges == 1 and is_equal_approx(p._assasin_dash2_recharge_timer, 8.0), "yük harcanınca 8 sn'lik dolum başlar")
	p._process_assasin_dash2_charges(7.9)
	assert(p.assasin_dash2_charges == 1, "7,9 sn'de yük gelmez")
	p._process_assasin_dash2_charges(0.2)
	assert(p.assasin_dash2_charges == 2, "8 sn'de yük geri gelir")
	assert(String(Characters.DEFS[ASSASIN]["skill2_desc"]).contains("8sn"), "açıklama 8sn demeli (Şahin Hamlesi E'de)")
	_cleanup()
