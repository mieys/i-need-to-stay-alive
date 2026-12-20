extends Node


const SpiritHand := preload("res://scripts/spirit_hand.gd")
const WeaponFollowMath := preload("res://scripts/weapon_follow_math.gd")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const PlayerScript := preload("res://scripts/player.gd")

var _spawned: Array[Node] = []


class FakeOwner extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var _talon_weapon_salvo_active: bool = false


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


func _cleanup() -> void:
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _weapon(scene: String, at: Vector2) -> Node2D:
	var o := FakeOwner.new()
	o.scale = Vector2(0.5, 0.5)
	add_child(_track(o))
	o.global_position = Vector2(4000.0, 4000.0)
	var w: Node2D = (load(scene) as PackedScene).instantiate()
	o.add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	w.global_position = o.global_position + at
	return w


func _show(w: Node2D, state: int = WeaponFollowMath.SHOWN, ago: float = 0.0) -> Node2D:
	var st: Dictionary = w.get("_wf_vis")
	st["s"] = state
	st["t"] = Time.get_ticks_msec() / 1000.0 - ago
	var h: Node2D = w.get("_spirit_hand")
	h.call("refresh")
	return h


func test_every_weapon_has_a_grip_and_both_sides_share_the_slots() -> void:
	for key: String in WeaponTierArt.ART:
		assert(SpiritHand.supports(key), "tutuş noktası yok: %s" % key)
	var puppet: Node = _track(RemotePlayerScene.instantiate())
	assert(puppet.get("WEAPON_ICON_SLOTS") == PlayerScript.WEAPON_ICON_SLOTS, "yerel ve kukla yuvaları aynı")
	assert(PlayerScript.WEAPON_ICON_SLOTS.size() >= 5, "yuva sayısı")
	_cleanup()


func test_hand_fades_with_the_weapon_going_to_the_back() -> void:
	var w: Node2D = _weapon("res://scenes/weapon_tabanca.tscn", Vector2(30.0, -17.0))
	var h: Node2D = _show(w)
	assert(h.visible and h.modulate.a > 0.99, "silah yuvadayken el görünür")
	h = _show(w, WeaponFollowMath.RETRACT, WeaponFollowMath.RETRACT_T * 2.0)
	assert(not h.visible, "kına girişin sonunda el yok")
	h = _show(w, WeaponFollowMath.HIDDEN)
	assert(not h.visible, "silah sırttayken el yok")
	h = _show(w, WeaponFollowMath.REVEAL, 0.0)
	assert(not h.visible, "çekişin ilk anında el yok")
	_cleanup()


func test_gun_hand_stays_upright_when_aiming_left() -> void:
	for scene: String in ["res://scenes/weapon_tabanca.tscn", "res://scenes/weapon_yay.tscn", "res://scenes/weapon_crossbow.tscn"]:
		for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
			var w: Node2D = _weapon(scene, Vector2(30.0, -17.0))
			w.call("_face_dir", dir, 1.0)
			var h: Node2D = _show(w)
			var xf: Transform2D = (h.get("hand") as Node2D).global_transform
			assert(xf.y.normalized().y > 0.9, "%s el dik durmalı (%s)" % [scene, str(dir)])
			assert(xf.x.normalized().dot(dir) > 0.9, "%s parmaklar nişan yönünde (%s)" % [scene, str(dir)])
	_cleanup()


func test_stick_wrist_is_on_the_body_side() -> void:
	for at: Vector2 in [Vector2(30.0, -17.0), Vector2(-30.0, -17.0)]:
		for deg: float in [60.0, 90.0, -90.0, 120.0]:
			var w: Node2D = _weapon("res://scenes/weapon_fire.tscn", at)
			w.call("_face_dir", Vector2.from_angle(deg_to_rad(deg)), 1.0)
			var h: Node2D = _show(w)
			var hand: Node2D = h.get("hand")
			var to_body: Vector2 = (w.get_parent() as Node2D).global_position + Vector2(0.0, -4.0) - hand.global_position
			assert((-hand.global_transform.x).dot(to_body) > 0.0, "bilek gövde tarafında (%s, %d)" % [str(at), int(deg)])
	_cleanup()


func test_shield_hand_stays_behind_even_past_the_enemy() -> void:
	var w: Node2D = _weapon("res://scenes/weapon_kalkan.tscn", Vector2(0.0, -52.0))
	var icon: Node2D = w.get("icon_sprite")
	for sector: int in range(8):
		icon.set_meta(&"kalkan_sector", sector)
		for shift: Vector2 in [Vector2.ZERO, Vector2(200.0, 0.0), Vector2(-200.0, 0.0)]:
			icon.position = shift
			var h: Node2D = _show(w)
			var off: Vector2 = (h.get("hand") as Node2D).global_position - icon.global_position
			assert(off.x * sin(float(sector) * PI / 4.0) < 0.1, "el düşmanın ters yanında (bakış %d)" % sector)
			assert((h.get_index() > icon.get_index()) == (sector in [3, 4, 5]), "yalnız sırtı görünen kalkanda el önde (bakış %d)" % sector)
	_cleanup()


func test_thrown_weapon_leaves_an_open_hand_other_hidden_icons_do_not() -> void:
	var w: Node2D = _weapon("res://scenes/weapon_boomerang.tscn", Vector2(30.0, -17.0))
	var icon: Node2D = w.get("icon_sprite")
	icon.visible = false
	w.call("_broadcast_weapon_icon_visibility", false)
	var h: Node2D = _show(w)
	assert(h.visible and (h.get("hand") as Sprite2D).texture == SpiritHand.OpenTex, "çakram uçarken el açık bekler")
	icon.set_meta(SpiritHand.META_THROWN, false)
	h = _show(w)
	assert(not h.visible, "fırlatılmadan gizlenen silahın eli de gizli")
	_cleanup()


func test_talon_salvo_chains_replace_the_hands() -> void:
	var w: Node2D = _weapon("res://scenes/weapon_tabanca.tscn", Vector2(30.0, -17.0))
	w.get_parent().set("_talon_weapon_salvo_active", true)
	assert(not _show(w).visible, "salvoda silahı zincir tutar, el yok")
	w.get_parent().set("_talon_weapon_salvo_active", false)
	assert(_show(w).visible, "salvo bitince el döner")
	_cleanup()


func test_puppet_weapons_have_hands_but_stand_puppet_does_not() -> void:
	for stand: bool in [false, true]:
		var p: Node2D = RemotePlayerScene.instantiate() as Node2D
		p.set("copy_mode", true)
		p.set("stand_mode", stand)
		add_child(_track(p))
		p.call("update_weapon_visuals", ["uzunkilic", "kalkan", "yay"], {})
		var n: int = 0
		for pv: Node in p.get("_wf_pivots"):
			var h: Node = pv.get_node_or_null("SpiritHand")
			if h != null:
				n += 1
				assert(is_same(h.get("vis"), (p.get("_wf_vis") as Array)[pv.get_parent().get("_wf_pivots").find(pv)]), "el kuklanın görünürlük durumunu izler")
		assert(n == (0 if stand else 3), "kukla el sayısı %d (stant %s)" % [n, str(stand)])
	_cleanup()


func test_puppet_shadows_stay_off_after_icons_are_hidden_and_shown() -> void:
	var p: Node2D = RemotePlayerScene.instantiate() as Node2D
	p.set("copy_mode", true)
	add_child(_track(p))
	p.call("update_weapon_visuals", ["uzunkilic", "kalkan", "yay"], {})
	p.call("_hadime_set_weapons_visible", false)
	p.call("_hadime_set_weapons_visible", true)
	p.call("_set_weapon_icon_visible", 0, true)
	var shadows: Array = p.get("_weapon_shadows")
	assert(shadows.size() == 3, "kukla gölge sayısı")
	for sh: Node2D in shadows:
		assert(not sh.visible, "kapalı silah gölgesi geri gelmez")
	_cleanup()
