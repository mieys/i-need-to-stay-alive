extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemoteScene: PackedScene = preload("res://scenes/remote_player.tscn")
const TalonMath := preload("res://scripts/talon_formation_math.gd")
const ShatterFx := preload("res://scripts/fx_talon_shatter.gd")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")

var _saved_weapons: Array = []
var _prev_scene: Node = null
var _spawned: Array[Node] = []
var _landed: Array = []


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var _body_radius: float = 20.0
	var hits: Array = []

	func take_damage(amount: float, _is_crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		hits.append(amount)


func _begin(evos: Array) -> Node2D:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = []
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(1000.0, 1000.0)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	for k in ["fire_staff", "yay", "dagger"]:
		GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(k, 1, 0))
		assert(p.buy_weapon_copy(k, 1))
	for id in evos:
		p.apply_skill_evolution(id, true)
	return p


func _enemy_at(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	_spawned.append(e)
	return e


func _shatter_nodes() -> Array:
	return get_children().filter(func(n: Node) -> bool: return n.get_script() == ShatterFx and not n.is_queued_for_deletion())


func _end() -> void:
	for n in _shatter_nodes():
		n.free()
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	GameManager.owned_weapons = _saved_weapons
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func test_counter_ring_math() -> void:
	var a: float = 0.4
	for i in range(3):
		var inner: Dictionary = TalonMath.salvo_slot(i, 6, 3, a)
		assert(is_equal_approx((inner["offset"] as Vector2).length(), TalonMath.SALVO_RADIUS))
		var outer: Dictionary = TalonMath.salvo_slot(i + 3, 6, 3, a)
		assert(is_equal_approx((outer["offset"] as Vector2).length(), TalonMath.SALVO_OUTER_RADIUS))
		assert(is_equal_approx(float(TalonMath.salvo_slot(i, 6, 3, a + 0.1)["angle"]) - float(inner["angle"]), 0.1))
		assert(is_equal_approx(float(TalonMath.salvo_slot(i + 3, 6, 3, a + 0.1)["angle"]) - float(outer["angle"]), -0.1), "dış çember ters döner")
	assert(TalonMath.salvo_slot(1, 3, 0, a) == TalonMath.compute_slot(1, 3, TalonMath.SALVO_RADIUS, a), "kopya yoksa eski çember")


func test_counter_ring_needs_the_upgrade_and_matches_the_remote_puppet() -> void:
	var p: Node2D = _begin([])
	p.call("_skill_talon_mirror_form")
	assert(p.talon_counter_copies() == 0, "geliştirme yokken tek çember")
	p.apply_skill_evolution("talon_r1", true)
	assert(p.talon_counter_copies() == 3)
	p.call("_skill_talon_weapon_salvo")
	p.call("_process_talon_weapon_salvo", 0.25)
	var rp: Node2D = RemoteScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.update_weapon_visuals(["fire_staff", "yay", "dagger", "fire_staff", "yay", "dagger"], {})
	rp._talon_formation = "salvo"
	rp._talon_form_active = true
	rp._talon_copies = 3
	rp._evolutions = {"talon_r1": true}
	rp.call("_update_talon_formation", 0.25)
	for i in range(6):
		var want: float = TalonMath.SALVO_RADIUS if i < 3 else TalonMath.SALVO_OUTER_RADIUS
		var off: Vector2 = p.owned_weapon_nodes[i]._target_local_offset
		assert(is_equal_approx(off.length(), want), "%d. silah yarıçapı %s" % [i, off.length()])
		assert(off.distance_to(rp._weapon_icons[i].position) < 0.1, "kukla aynı yerde çizmeli: %d" % i)
	p.call("_end_talon_mirror_form")
	assert(p.talon_counter_copies() == 0)
	p.call("_process_talon_weapon_salvo", 0.1)
	assert(is_equal_approx(p.owned_weapon_nodes[0]._target_local_offset.length(), TalonMath.SALVO_RADIUS))
	_end()


func test_form_readies_q_on_cooldown_and_during_a_running_salvo() -> void:
	var p: Node2D = _begin(["talon_r1"])
	p.skill_state = "cooldown"
	p.skill_timer = 15.0
	p.call("_skill_talon_mirror_form")
	p.call("_process_skill", 0.05)
	p.call("_process_skill", 0.05)
	assert(p.skill_state == "ready", "beklemedeki Q hazır olur")
	p.call("_end_talon_mirror_form")
	p.skill_state = "active"
	p._skill_duration = 3.0
	p._skill_cooldown = 20.0
	p.skill_timer = 0.02
	p.call("_skill_talon_weapon_salvo")
	p.call("_skill_talon_mirror_form")
	assert(p.skill_state == "active", "süren salvo kesilmez")
	for _i in range(4):
		p.call("_process_skill", 0.05)
	assert(p.skill_state == "ready", "salvo bitince Q hemen hazır: %s" % p.skill_state)
	p.call("_end_talon_mirror_form")
	_end()


func test_copies_shatter_onto_enemies_when_the_form_ends() -> void:
	var p: Node2D = _begin(["talon_r2"])
	assert(is_equal_approx(float(p._skill3_timing_for(37)["duration"]), 15.0), "form süresi artık uzamaz")
	p.damage_bonus = 40.0
	var near: FakeEnemy = _enemy_at(p.global_position + Vector2(120.0, 0.0))
	var far: FakeEnemy = _enemy_at(p.global_position + Vector2(900.0, 0.0))
	await get_tree().process_frame
	p.call("_skill_talon_mirror_form")
	p.call("_process_talon_mirror_form", 0.1)
	p.call("_end_talon_mirror_form")
	assert(p.owned_weapon_nodes.size() == 3)
	var fx: Array = _shatter_nodes()
	assert(fx.size() == 1, "tek kırılma efekti: %d" % fx.size())
	assert(fx[0]._shards.size() == 3, "3 kopya fırlar: %s" % str(fx[0]._shards))
	for s in fx[0]._shards:
		assert(ShatterFx.valid_shard(s), str(s))
	assert(fx[0]._shards.map(func(s: Array) -> String: return s[0]) == ["fire_staff", "yay", "dagger"])
	for spr in fx[0]._sprites:
		assert(spr.texture != null, "her kopyanın görseli olmalı")
	near.hits.clear()
	far.hits.clear()
	fx[0].call("_process", 1.0)
	assert(near.hits.size() == 3, "tek yaratığa 3 patlama: %s" % str(near.hits))
	assert(far.hits.is_empty())
	assert(fx[0]._booms.size() == 3 and fx[0]._booms[0].is_playing(), "her iniş kendi patlamasını çizer")
	assert(float(near.hits[0]) >= 40.0 * 1.5 - 0.01, "gücün %%150'si: %s" % str(near.hits))
	_end()


func test_no_shatter_without_upgrade_or_when_dead() -> void:
	var p: Node2D = _begin([])
	p.call("_skill_talon_mirror_form")
	p.call("_end_talon_mirror_form")
	assert(_shatter_nodes().is_empty())
	p.apply_skill_evolution("talon_r2", true)
	p.call("_skill_talon_mirror_form")
	p.is_dead = true
	p.call("_end_talon_mirror_form")
	assert(_shatter_nodes().is_empty(), "ölünce patlama yok")
	p.is_dead = false
	_end()


func test_bad_shards_from_the_network_are_ignored() -> void:
	get_tree().current_scene = self
	var good: Array = ["olmayan_silah", Vector2.ZERO, Vector2.ONE, 0.0, 1.0, false]
	var n: Node = ShatterFx.spawn(get_tree(), [3, ["x"], ["a", 1, 2, 3, 4, 5], good])
	assert(n._shards.size() == 1)
	n.free()
	for key in WeaponTierArt.SCENE_KEYS.values():
		assert(WeaponTierArt.texture(key) != null, "kırılan kopyanın görseli yok: %s" % key)


func test_blood_mirror_extends_the_form_with_kills_up_to_the_cap() -> void:
	var p: Node2D = _begin([])
	p.skill3_state = "active"
	p._skill3_duration = 15.0
	p.skill3_timer = 15.0
	p.call("_skill_talon_mirror_form")
	for _i in range(8):
		p.call("_talon_blood_on_kill")
	assert(is_equal_approx(p.skill3_timer, 15.0), "final yokken uzamaz")
	p.apply_skill_evolution("talon_rf", true)
	for _i in range(7):
		p.call("on_enemy_killed", null)
	assert(is_equal_approx(p.skill3_timer, 15.0))
	p.call("on_enemy_killed_remote", false, Vector2.ZERO)
	assert(is_equal_approx(p.skill3_timer, 16.0) and is_equal_approx(p._skill3_duration, 16.0), "8 öldürme = +1 sn: %s" % p.skill3_timer)
	for _i in range(200):
		p.call("_talon_blood_on_kill")
	assert(is_equal_approx(p.skill3_timer, 25.0), "en fazla +10 sn: %s" % p.skill3_timer)
	p.call("_end_talon_mirror_form")
	p.call("_skill_talon_mirror_form")
	assert(p._talon_blood_added == 0.0 and p._talon_blood_kills == 0, "yeni formda sayaç sıfırlanır")
	p.call("_end_talon_mirror_form")
	_end()
