extends Node

## Kullanıcı bildirimi (2026-12-12): "Kopyanı Öldür'de kopyalar bizim gibi değil NPC gibi davranıyor, silahları hareket etmiyor,
## animasyonları/efektleri yok." Kopya artık gerçek oyuncu kuklasını (RemotePlayer, copy_mode) görsel katman olarak taşır:
## yaylı silah takibi, hedefe dönüş, melee savurma / menzilli tepme, gölge, yürüme/hasar/ölüm klipleri.

const CopyScript: GDScript = preload("res://scripts/mission_player_copy.gd")

class FakePlayer extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var hits: Array = []

	func take_damage(amount: float, _source: Variant = null) -> void:
		hits.append(amount)


var _made: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()


func _fake_player(pos: Vector2) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = pos
	_made.append(p)
	return p


func _make_copy(keys: Array) -> Node2D:
	var c: Node2D = CopyScript.new()
	add_child(c)
	_made.append(c)
	c.call("setup", 1, 0, 1, 500.0, 0.0, 150.0, 100.0, true)
	c.call("set_weapon_keys", keys)
	return c


func test_copy_wears_a_real_player_puppet_without_player_side_effects() -> void:
	_cleanup()
	var c: Node2D = _make_copy(["uzunkilic", "tabanca", "fire_staff"])
	var pup: Node = c.get("_puppet")
	assert(pup != null and pup.get_script() == CopyScript.RemotePlayerScript, "kopyanın görseli RemotePlayer kuklası olmalı")
	for g: String in ["player_ally", "remote_players", "remote_allies"]:
		assert(not pup.is_in_group(g), "kukla '%s' grubunda kalmamalı (yaratıklar/oyuncu sayımı kopyayı oyuncu sanmasın)" % g)
	assert(int(pup.get("collision_layer")) == 0, "kukla çarpışma katmanı 0 olmalı (düşman mermisi iki kez vurmasın)")
	assert(c.get("anim") == pup.get("anim"), "kopyanın anim'i kuklanın sprite'ı olmalı")
	assert((c.get("anim") as AnimatedSprite2D).material != null, "kopya mor gölge tonunu korur")
	var weapons: Array = c.get("_weapons")
	var icons: Array = pup.get("_weapon_icons")
	assert(weapons.size() == 3 and icons.size() == 3, "3 silah ikonu kuklada: %d / %d" % [weapons.size(), icons.size()])
	for w: Dictionary in weapons:
		assert(w["icon"] == icons[int(w["idx"])], "silah kaydı kukla ikonuna bağlı olmalı")
	_cleanup()


func test_puppet_aims_weapons_at_the_copys_player_target() -> void:
	_cleanup()
	var c: Node2D = _make_copy(["tabanca"])
	var p: FakePlayer = _fake_player(Vector2(120.0, 0.0))
	c.global_position = Vector2.ZERO
	c.call("_update_weapon_icons", 0.016)
	var pup: Node = c.get("_puppet")
	assert(pup.get("copy_aim_target") == p, "kuklanın nişan hedefi kopyanın oyuncu hedefi olmalı")
	var picked: Variant = pup.call("_get_target_for_weapon", 0, Vector2.ZERO)
	assert(picked == p, "silah hedefi 'enemies' değil oyuncu: %s" % str(picked))
	var sc: Dictionary = WeaponFollowMath.scan(pup)
	assert(bool(sc["seen"]) and (sc["focus"] as Vector2).is_equal_approx(p.global_position), "silahlar hedef görününce açılır")
	p.global_position = Vector2(5000.0, 0.0)
	c.call("_update_weapon_icons", 0.016)
	assert(pup.get("copy_aim_target") == null, "hedef çok uzaktaysa silahlar toplanır")
	_cleanup()


func test_firing_plays_the_real_weapon_animation_on_every_slot() -> void:
	_cleanup()
	var c: Node2D = _make_copy(["uzunkilic", "dagger", "topuz", "pence", "tabanca"])
	var pup: Node = c.get("_puppet")
	var weapons: Array = c.get("_weapons")
	assert(weapons.size() == 5, "5 silah: %d" % weapons.size())
	for i in range(weapons.size()):
		var w: Dictionary = weapons[i]
		c.call("_puppet_fire", int(w["idx"]), Vector2.RIGHT, bool(w["melee"]), Vector2(90.0, 0.0), i == 1)
		var tweens: Array = pup.get("_weapon_fire_tweens")
		assert(tweens[i] is Tween and (tweens[i] as Tween).is_valid(), "'%s' ateşlenince silah animasyonu (tween) çalmalı" % str(w["key"]))
	_cleanup()


func test_host_attack_moves_the_weapon_and_hurts_the_player() -> void:
	_cleanup()
	var c: Node2D = _make_copy(["uzunkilic"])
	var p: FakePlayer = _fake_player(Vector2(40.0, 0.0))
	c.global_position = Vector2.ZERO
	var w: Dictionary = (c.get("_weapons") as Array)[0]
	w["timer"] = 0.0
	c.call("_process_attacks", 0.016, p, 40.0)
	assert(p.hits.size() == 1, "melee vuruşu oyuncuya hasar yazmalı: %d" % p.hits.size())
	var tweens: Array = (c.get("_puppet") as Node).get("_weapon_fire_tweens")
	assert(tweens[0] is Tween and (tweens[0] as Tween).is_valid(), "kılıç savurma animasyonu çalmalı")
	_cleanup()


func test_walk_idle_hurt_and_death_clips() -> void:
	_cleanup()
	var c: Node2D = _make_copy([])
	var anim: AnimatedSprite2D = c.get("anim")
	assert(anim != null and anim.sprite_frames != null, "kopya karakter kareleri yüklenmeli")
	c.call("_update_move_anim", Vector2(80.0, 0.0), Vector2.ZERO)
	assert(String(anim.animation) == "walk_right", "sağa yürürken yürüme klibi: %s" % String(anim.animation))
	c.call("_update_move_anim", Vector2.ZERO, Vector2(0.0, 1.0))
	assert(String(anim.animation) == "idle_down", "dururken hedefe bakan bekleme klibi: %s" % String(anim.animation))
	c.call("_apply_hit", 5.0)
	assert(String(anim.animation).begins_with("hurt_"), "vurulunca hasar klibi: %s" % String(anim.animation))
	c.call("_update_move_anim", Vector2(80.0, 0.0), Vector2.ZERO)
	assert(String(anim.animation).begins_with("hurt_"), "hasar klibi sürerken yürüme klibi onu kesmez")
	c.call("_apply_hit", 100000.0)
	assert(bool(c.get("is_dead")), "ölmeli")
	assert(not c.is_in_group("enemies") and not c.is_in_group("mission_copies"), "ölen kopya hedef olmaz")
	assert(is_instance_valid(c) and not c.is_queued_for_deletion(), "ölüm klibi için hemen silinmez")
	assert(String(anim.animation).begins_with("death_") or String(anim.animation).begins_with("downed_"), "ölüm klibi: %s" % String(anim.animation))
	_cleanup()
