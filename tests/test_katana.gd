extends Node

const Slice := preload("res://scripts/katana_slice.gd")
const Tassel := preload("res://scripts/katana_tassel.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_zombie1.tscn")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PuppetScene: PackedScene = preload("res://scenes/remote_player.tscn")
const FAR := Vector2(4000.0, 4000.0)

var _saved: Array = []
var _prev: Node = null


func _begin_scene() -> void:
	_saved = GameManager.owned_weapons.duplicate(true)
	_prev = get_tree().current_scene
	get_tree().current_scene = self


func _end_scene() -> void:
	for c in get_children():
		c.free()
	GameManager.owned_weapons = _saved
	get_tree().current_scene = _prev


func _frames(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await get_tree().process_frame


func _foe(pos: Vector2, hp: float = 10.0) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.set("max_health", hp)
	e.set("health", hp)
	return e


func _player(ench: Dictionary) -> Node2D:
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	p.global_position = FAR
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		w.free()
	(p.get("owned_weapon_nodes") as Array).clear()
	GameManager.owned_weapons = [{"key": "katana", "level": 1, "enchant": ench}]
	assert(p.call("buy_weapon_copy", "katana", 1), "katana alınabilmeli")
	return p


func _cut(e: Node, w: Node, crit: bool) -> void:
	BalanceLogScript.tag_weapon(w)
	e.call("take_damage", 999999.0, crit, 1.0)


func test_wired_everywhere() -> void:
	assert(WeaponCatalog.KEYS.has("katana") and WeaponCatalog.MELEE_KEYS.has("katana"))
	assert(WeaponCatalog.display_name("katana") == "Katana" and WeaponCatalog.base_ap_pct("katana") == 140)
	assert(WeaponCatalog.icon("katana").resource_path.ends_with("katana/ikon.png"))
	assert(WeaponTraits.trait_of("katana") == "sessiz_kesik")
	assert(WeaponTierArt.key_from_scene("res://scenes/weapon_katana.tscn") == "katana")
	var w: Node2D = (load("res://scenes/weapon_katana.tscn") as PackedScene).instantiate()
	add_child(w)
	assert(w.get("_is_katana") == true and w.get("_is_uzunkilic") == false and w.get("melee") == true)
	assert(is_equal_approx(float(w.get("crit_chance")), 0.2) and is_equal_approx(float(w.get("crit_damage")), 2.0))
	assert(is_equal_approx(float(w.get("card_damage_bonus_ratio")), 1.4) and is_equal_approx(float(w.call("damage_stat_mult")), 1.0))
	assert(w.get_node_or_null("KatanaTassel") != null, "ip takılı")
	assert(float(w.call("_melee_busy", 1.0)) > 0.0, "savuruş süresi tanımlı")
	w.free()


func test_tassel_hangs_and_never_stretches() -> void:
	var host := Node2D.new()
	add_child(host)
	var icon := Sprite2D.new()
	icon.texture = WeaponTierArt.texture("katana")
	icon.scale = Vector2.ONE * 0.6
	host.add_child(icon)
	var t: Node2D = Tassel.attach(host, icon)
	for i in 240:
		t.call("_process", 1.0 / 60.0)
	var pts: PackedVector2Array = t.call("points")
	assert(pts[6].y > pts[0].y + 6.0 and absf(pts[6].x - pts[0].x) < 3.0, "durunca aşağı sarkar: %s" % str(pts[6] - pts[0]))
	var trail: float = 0.0
	for i in 60:
		host.position += Vector2(6.0, 0.0)
		icon.rotation += 0.3
		t.call("_process", 1.0 / 60.0)
		pts = t.call("points")
		for k in range(1, pts.size()):
			var d: float = pts[k].distance_to(pts[Tassel.PARENT[k]])
			assert(absf(d - Tassel.SEG * 0.6) < 0.05, "ip uzamamalı: %f" % d)
		trail = minf(trail, pts[6].x - pts[0].x)
	assert(trail < -3.0, "koşarken ip geride kalır: %f" % trail)
	host.free()


func test_kill_freezes_then_splits() -> void:
	_begin_scene()
	var p: Node2D = _player({"id": "sessiz_kesik", "ups": [], "final": false})
	var w: Node = (p.get("owned_weapon_nodes") as Array)[0]
	var e: Node2D = _foe(FAR + Vector2(300.0, 0.0))
	_cut(e, w, false)
	assert(e.get("is_dead") == true and int(e.get("cut_kill")) == 1)
	var fx: Node2D = get_node_or_null("KatanaSlice")
	assert(fx != null, "kesik gövde çıkmalı")
	assert(not (e.get("frame_sprite") as Node2D).visible, "asıl gövde gizlenir")
	assert(fx.get("_side") == 1.0, "üst yarı oyuncudan uzağa kayar")
	assert(float(fx.get("_top")) < float(fx.get("_cut")) and float(fx.get("_cut")) < float(fx.get("_bottom")))
	assert(Slice.upper_pose(Slice.HOLD * 0.9, 1.0, 40.0).is_equal_approx(Transform2D.IDENTITY), "önce sabit durur")
	var mid: Transform2D = Slice.upper_pose(Slice.HOLD + Slice.SLIDE, 1.0, 40.0)
	assert(mid.origin.x > 10.0 and is_zero_approx(mid.origin.y) and is_zero_approx(mid.get_rotation()), "yatay kayar")
	assert(Slice.upper_pose(Slice.TOTAL, 1.0, 40.0).origin.y > 15.0, "sonra yere düşer")
	fx.call("_process", Slice.TOTAL + 0.1)
	assert(fx.is_queued_for_deletion(), "sonunda silinir")
	var other: Node2D = _foe(FAR + Vector2(-300.0, 0.0))
	BalanceLogScript.tag(&"w:dagger")
	other.call("take_damage", 999999.0, true, 1.0)
	assert(int(other.get("cut_kill")) == 0, "başka silah kesmez")
	_end_scene()


func test_dot_after_hit_is_not_a_cut() -> void:
	_begin_scene()
	var p: Node2D = _player({"id": "sessiz_kesik", "ups": [], "final": false})
	var w: Node = (p.get("owned_weapon_nodes") as Array)[0]
	var e: Node2D = _foe(FAR + Vector2(300.0, 0.0), 1000.0)
	BalanceLogScript.tag_weapon(w)
	e.call("take_damage", 5.0, true)
	assert(Enemy.cut_hit_next == 0)
	e.call("_take_dot_damage", 999999.0)
	assert(e.get("is_dead") == true and int(e.get("cut_kill")) == 0)
	_end_scene()


func test_crit_kills_raise_crit_damage() -> void:
	_begin_scene()
	var p: Node2D = _player({"id": "sessiz_kesik", "ups": [], "final": false})
	var w: Node = (p.get("owned_weapon_nodes") as Array)[0]
	var base: float = float(p.get("crit_damage_bonus"))
	var wbase: float = float(w.get("crit_damage"))
	for i in 10:
		_cut(_foe(FAR + Vector2(300.0, 0.0)), w, false)
	assert(int(p.get("katana_crit_kills")) == 0, "kritiksiz öldürme sayılmaz")
	for i in 24:
		_cut(_foe(FAR + Vector2(300.0, 0.0)), w, true)
	assert(int(p.get("katana_crit_kills")) == 24 and is_equal_approx(float(p.get("crit_damage_bonus")), base))
	_cut(_foe(FAR + Vector2(300.0, 0.0)), w, true)
	assert(int(p.get("katana_crit_kills")) == 0 and is_equal_approx(float(p.get("crit_damage_bonus")), base + 0.01), "25. kritik öldürme +%1")
	assert(is_equal_approx(float(w.get("crit_damage")), wbase + 0.01), "silaha yansır")
	p.call("on_enemy_killed_remote", false, FAR, 2)
	assert(int(p.get("katana_crit_kills")) == 1, "istemcinin öldürmesi de sayılır")
	w.call("set_enchant", {"id": "sessiz_kesik", "ups": [3], "final": false})
	assert(int(p.call("katana_need")) == 20, "Usta Eli")
	_end_scene()


func test_upgrades_and_final() -> void:
	_begin_scene()
	var p: Node2D = _player({"id": "sessiz_kesik", "ups": [0, 1, 2, 3], "final": true})
	var w: Node = (p.get("owned_weapon_nodes") as Array)[0]
	var b: Node = w.get("enchant_behavior")
	assert(is_equal_approx(b.call("crit_bonus", null), 0.10) and is_equal_approx(b.call("crit_damage_bonus", null), 0.25))
	assert(is_equal_approx(b.call("aoe_mult"), 1.25))
	var near: Node2D = _foe(FAR + Vector2(330.0, 0.0), 5000.0)
	var weak: Node2D = _foe(FAR + Vector2(300.0, 30.0), 0.5)
	var away: Node2D = _foe(FAR + Vector2(480.0, 0.0), 5000.0)
	_cut(_foe(FAR + Vector2(300.0, 0.0)), w, true)
	assert(float(near.get("health")) == 5000.0, "bölünmeden önce hasar yok")
	await _frames(Slice.HOLD + 0.25)
	assert(int(b.get("bursts")) == 1 and float(near.get("health")) < 5000.0, "bölününce yakındaki hasar alır")
	assert(float(away.get("health")) == 5000.0)
	assert(weak.get("is_dead") == true and int(weak.get("cut_kill")) == 0, "ardıl kesik zincirlenmez")
	assert(Enemy.cut_mute == false)
	_end_scene()


func test_puppet_swings_and_has_tassel() -> void:
	_begin_scene()
	var rp: Node2D = PuppetScene.instantiate()
	add_child(rp)
	rp.call("setup", 77, 5, "Dost")
	rp.global_position = FAR
	rp.call("update_weapon_visuals", ["katana"])
	assert(not rp.find_children("KatanaTassel", "", true, false).is_empty(), "kuklada da ip var")
	assert((rp.get("_weapon_is_sword") as Array)[0] == true)
	rp.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": 1.0, "direction_y": 0.0, "crit": true,
		"target_pos_x": FAR.x + 80.0, "target_pos_y": FAR.y, "sword_side": 1.0, "sword_size": 1.0, "sword_speed": 1.0, "chain_hold": 0.0})
	assert((rp.get("_weapon_fire_tweens") as Array)[0] != null)
	_end_scene()


func test_master_swing_strikes_through_the_target_and_hits_on_the_sound() -> void:
	var swing: GDScript = load("res://scripts/katana_swing.gd")
	assert(absf(float(swing.call("contact_delay", 1.0)) - 0.196) < 0.01, "vuruş anı sesin tepe anına denk gelir")
	var target := Vector2(200.0, 100.0)
	for crit in [false, true]:
		for side in [1.0, -1.0]:
			var plan: Dictionary = swing.call("make_plan", Vector2.RIGHT, target, side, 1.0, 0.5, crit)
			var near: float = INF
			for i in range(41):
				var p: Vector3 = swing.call("pose", plan, float(i) / 40.0)
				var hilt := Vector2(p.x, p.y)
				var tip: Vector2 = hilt + Vector2.from_angle(p.z) * 48.0
				near = minf(near, Geometry2D.get_closest_point_to_segment(target, hilt, tip).distance_to(target))
			assert(near < 4.0, "namlu hedefin içinden geçer (kritik %s yan %s): %.1f" % [crit, side, near])
	var frames: SpriteFrames = load("res://assets/fx/katana/kesik_frames.tres")
	for a in ["savurus", "itto", "yara"]:
		assert(frames.has_animation(a) and frames.get_frame_count(a) >= 7 and not frames.get_animation_loop(a), "efekt: %s" % a)
	var tex: Texture2D = WeaponTierArt.texture("katana")
	assert(tex.get_width() == 46 and WeaponTierArt.size_mult("katana") >= 1.4, "katana büyük çizilir")
