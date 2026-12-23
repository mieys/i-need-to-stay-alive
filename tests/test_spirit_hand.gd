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
	assert(h.visible and (h.get("hand") as Sprite2D).texture == (h.get("_tex") as Array)[2], "çakram uçarken el açık bekler")
	icon.set_meta(SpiritHand.META_THROWN, false)
	h = _show(w)
	assert(not h.visible, "fırlatılmadan gizlenen silahın eli de gizli")
	_cleanup()


func _trail_box(h: Node2D, which: String = "trail") -> Rect2:
	var xf: Transform2D = (h.get(which) as Node2D).global_transform
	return Rect2(xf.origin, Vector2(xf.x.length(), xf.y.length()))


func test_talon_salvo_hands_spin_and_leave_an_orbit_trail() -> void:
	var w: Node2D = _weapon("res://scenes/weapon_tabanca.tscn", Vector2(130.0, 0.0))
	var o: Node2D = w.get_parent()
	o.set("_talon_weapon_salvo_active", true)
	var h: Node2D = _show(w)
	assert(h.visible, "salvoda silahı ruh eli tutar")
	var first: Vector2 = (h.get("hand") as Node2D).global_position
	for k in range(1, 7):
		await get_tree().create_timer(0.05).timeout
		w.global_position = o.global_position + Vector2(130.0, 0.0).rotated(-0.25 * float(k))
		h.call("refresh")
	var hand_at: Vector2 = (h.get("hand") as Node2D).global_position
	var arm: Rect2 = _trail_box(h)
	assert((h.get("trail") as CanvasItem).visible and arm.size.length() < 60.0, "salvoda da kol izi kısa: %s" % str(arm.size))
	var to_body: Vector2 = o.global_position - hand_at
	assert((arm.get_center() - hand_at).dot(to_body) > 0.0, "kol Talon'a doğru döner")
	var box: Rect2 = _trail_box(h, "spin")
	assert((h.get("spin") as CanvasItem).visible, "dönerken arkada iz var")
	assert((h.get("spin") as CanvasItem).self_modulate.a < (h.get("trail") as CanvasItem).self_modulate.a, "dönüş izi koldan hafif")
	assert(box.grow(1.0).has_point(hand_at), "iz elden başlar")
	assert(box.size.length() > 80.0, "iz yörüngede geride kalan yolu izler: %s" % str(box.size))
	assert(not box.grow(1.0).has_point(first), "iz kısa ömürlü, başlangıca kadar uzanmaz")
	var tips: PackedVector2Array = h.get("_hist_tip")
	assert(tips.size() == (h.get("_hist_p") as PackedVector2Array).size(), "kol ucunun geçmişi elinkiyle eş gider")
	assert(tips[0].distance_to(tips[tips.size() - 1]) > 20.0, "kol ucu da yol alır")
	assert(tips[tips.size() - 1].length() < (hand_at - o.global_position).length(), "kol ucu Talon'a elden yakın")
	assert(box.grow(1.0).has_point(o.global_position + SpiritHand.spin_hist_at(h.get("_hist_t"), tips, Time.get_ticks_msec() / 1000.0 - SpiritHand.SPIN_TRAIL_T)) and box.grow(1.0).has_point(o.global_position + tips[tips.size() - 1]), "iz kolun tamamının süpürdüğü alanı kaplar")
	assert(float((h.get("_spin_mat") as ShaderMaterial).get_shader_parameter("sweep")) > 0.0, "kolun geçiş izi açık")
	o.set("_talon_weapon_salvo_active", false)
	w.global_position = o.global_position + Vector2(30.0, -17.0)
	h = _show(w)
	assert(h.visible and not (h.get("spin") as CanvasItem).visible, "salvo bitince dönüş izi söner")
	assert((h.get("_hist_p") as PackedVector2Array).is_empty() and (h.get("_hist_tip") as PackedVector2Array).is_empty(), "yörünge geçmişi silinir")
	_cleanup()


func test_spin_history_interpolates_by_time() -> void:
	var ts := PackedFloat64Array([1.0, 1.1, 1.2])
	var ps := PackedVector2Array([Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(10.0, 10.0)])
	assert(SpiritHand.spin_hist_at(ts, ps, 0.5) == ps[0], "en eski noktadan geriye gitmez")
	assert(SpiritHand.spin_hist_at(ts, ps, 1.05).is_equal_approx(Vector2(5.0, 0.0)), "iki nokta arası")
	assert(SpiritHand.spin_hist_at(ts, ps, 1.15).is_equal_approx(Vector2(10.0, 5.0)), "iki nokta arası")
	assert(SpiritHand.spin_hist_at(ts, ps, 2.0) == ps[2], "en yeni nokta")


class FakeTalon extends Node2D:
	var char_id: int = 1
	var _talon_mirror_form_active: bool = false
	var _talon_form_active: bool = false


func test_talon_form_turns_hands_arms_and_spin_trail_burgundy() -> void:
	var o := FakeTalon.new()
	assert(SpiritHand.look_of(o) == 1, "formsuz Talon kendi renginde")
	o.set("_talon_mirror_form_active", true)
	assert(SpiritHand.look_of(o) == SpiritHand.FORM_CID, "yerel ult açık: form rengi")
	o.set("_talon_mirror_form_active", false)
	o.set("_talon_form_active", true)
	assert(SpiritHand.look_of(o) == SpiritHand.FORM_CID, "kuklada ult açık: form rengi")
	o.free()
	for k: StringName in SpiritHand.TRAIL_BASE:
		var c: Color = SpiritHand.tint(SpiritHand.TRAIL_BASE[k], SpiritHand.FORM_CID)
		assert(c.r > c.b and c.r > c.g and c.s < 0.75, "form izi sakin bordo tonda (%s: %s)" % [k, c])
	var tex: Array = SpiritHand.textures_for(SpiritHand.FORM_CID)
	assert(tex[0] != SpiritHand.FistTex and tex[0] != SpiritHand.textures_for(1)[0], "form eli ayrı boyanmış doku")
	var fresh: Node2D = (load("res://scripts/spirit_hand.gd") as GDScript).new()
	assert(int(fresh.get("_cid")) != SpiritHand.FORM_CID, "yeni el (ult sırasında doğan ayna kopyası) form rengini ilk karede alır")
	fresh.free()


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


func test_tint_shifts_hue_keeps_brightness_and_skips_unknown_characters() -> void:
	var base: Color = SpiritHand.TRAIL_BASE[&"mid"]
	assert(SpiritHand.tint(base, 999) == base, "bilinmeyen karakter eski mavide kalır")
	for cid: int in SpiritHand.HUE:
		var c: Color = SpiritHand.tint(base, cid)
		var hue_err: float = absf(fposmod(c.h * 360.0 - float(SpiritHand.HUE[cid]) + 180.0, 360.0) - 180.0)
		assert(hue_err < 4.0, "karakter %d tonu %.1f" % [cid, c.h * 360.0])
		var l0: float = base.r * 0.299 + base.g * 0.587 + base.b * 0.114
		var l1: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
		assert(absf(l0 - l1) < 0.03, "karakter %d parlaklığı korunur (%.3f / %.3f)" % [cid, l0, l1])
	assert(SpiritHand.HUE.size() == 16, "16 karakterin hepsinin rengi var")


func test_puppet_hand_and_trail_take_the_puppet_character_colour() -> void:
	var p: Node2D = RemotePlayerScene.instantiate() as Node2D
	p.set("copy_mode", true)
	add_child(_track(p))
	p.set("char_id", 17)
	p.call("update_weapon_visuals", ["uzunkilic"], {})
	var h: Node2D = null
	for pv: Node in p.get("_wf_pivots"):
		h = pv.get_node_or_null("SpiritHand")
	assert(h != null, "kuklada el var")
	h.call("refresh")
	var tex: Texture2D = (h.get("_tex") as Array)[0]
	assert(tex != SpiritHand.FistTex, "Bram eli boyanmış doku kullanır")
	var img: Image = tex.get_image()
	var best: Color = Color(0, 0, 0, 0)
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5 and c.s > best.s:
				best = c
	assert(absf(best.h * 360.0 - 28.0) < 5.0, "el turuncu (%.1f)" % (best.h * 360.0))
	var mat: ShaderMaterial = (h.get("trail") as Sprite2D).material
	var deep: Color = mat.get_shader_parameter(&"deep")
	assert(absf(deep.h * 360.0 - 28.0) < 5.0, "iz turuncu (%.1f)" % (deep.h * 360.0))
	p.set("char_id", 13)
	h.call("refresh")
	assert(int(h.get("_cid")) == 13, "karakter değişince renk yenilenir")
	_cleanup()
