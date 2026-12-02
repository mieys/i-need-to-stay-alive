extends Node

## Madde 438 (2026-11-07): RUH HÂLİ - level/pazar/sandık menüsündeki oyuncu donar (aktif süreler dahil), dokunulmazdır, mavi ruh görünür;
## dünyaya bıraktığı (sahibi alanından ya da açık etiketten bulunan) düğümler de donar. Menüden dönünce hepsi kaldığı yerden devam eder.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const LimboScript := preload("res://scripts/limbo.gd")
const LimboFxScript := preload("res://scripts/limbo_fx.gd")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player(char_id: int = 1) -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = char_id
	GameManager.selected_character = Characters.get_def(char_id)["skill"]
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	var player: Node = PlayerScene.instantiate()
	get_tree().current_scene.add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(1000.0, 1000.0)
	player._last_damage_taken_at_msec = -999999
	return player


func _owned_node(field: StringName, value: Variant) -> Node2D:
	var scr := GDScript.new()
	scr.source_code = "extends Node2D\nvar %s\n" % String(field)
	scr.reload()
	var n := Node2D.new()
	n.set_script(scr)
	n.set(field, value)
	get_tree().current_scene.add_child(n)
	_spawned.append(n)
	return n


func _cleanup() -> void:
	LimboScript.reset()
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_limbo_freezes_player_and_makes_it_untouchable() -> void:
	var player: Node = _make_player()
	var hp0: float = player.health
	var shadow: CanvasItem = player.get_node("Shadow") as CanvasItem
	var shadow_vis0: bool = shadow.visible
	player.set_limbo(true)
	assert(player.process_mode == Node.PROCESS_MODE_DISABLED, "ruh hâlinde oyuncu düğümü durur (aktif süreler dahil)")
	assert(player.is_safe_zone_frozen(), "evcil/totem/kafatası is_safe_zone_frozen'dan donar")
	assert(player.anim.process_mode == Node.PROCESS_MODE_ALWAYS, "okuma klibi oynasın diye sprite ALWAYS")
	player.take_damage(50.0)
	assert(is_equal_approx(player.health, hp0), "ruh hâlinde hasar yok: %s" % player.health)
	player.apply_stun(2.0)
	assert(not player.is_stunned, "ruh hâlinde sersemletme yok")
	player.apply_knockback_force(Vector2.RIGHT, 500.0)
	assert(player._knockback_velocity == Vector2.ZERO, "ruh hâlinde itme yok")
	player.health = hp0 - 20.0
	player.heal(10.0, false)
	assert(is_equal_approx(player.health, hp0 - 20.0), "ruh hâlinde can basılmaz")
	for w in player.owned_weapon_nodes:
		assert(not w.visible, "silahlar gizli")
	var fx: Node = player.get_node_or_null(LimboFxScript.NODE_NAME)
	assert(fx != null, "mavi ruh görseli kuruldu")
	assert(not shadow.visible, "ruh hâlinde ayak gölgesi yok (kullanıcı: hayalet olsun ama gölge olmamalı)")
	player.set_limbo(false)
	assert(player.process_mode == Node.PROCESS_MODE_INHERIT, "dönünce oyuncu yeniden işler")
	assert(not player.is_safe_zone_frozen(), "dönünce zaman akar")
	assert(player.anim.process_mode == Node.PROCESS_MODE_INHERIT, "sprite eski moduna döner")
	assert(player.anim.visible, "asıl sprite yeniden görünür")
	assert(shadow.visible == shadow_vis0, "dönünce gölge eski hâline döner")
	for w in player.owned_weapon_nodes:
		assert(w.visible, "silahlar geri gelir")
	player.take_damage(10.0)
	assert(player.health < hp0 - 20.0 + 0.001, "dönünce yeniden hasar alır")
	_cleanup()


## Şovalye R kubbesi sahibi level/pazar menüsündeyken (ruh hâli) YERİNDE kalır (2026-12-02): köprü kubbe yarıçapını sıfırlamaz, sahibi hayalet
## yapmaz (yoksa hayalet hedefin kendi kubbesi atlanır -> kubbe odağı sahibe kilitlenen yaratık içeri girer); kubbesiz limbo hâlâ hayalet.
func test_limbo_paladin_dome_stays_a_hard_wall_in_enemy_bridge() -> void:
	var player: Node = _make_player()
	var bridge: Node = load("res://scripts/enemy_world/enemy_world_bridge.gd").new()
	add_child(bridge)
	player.paladin_zone_active = true
	player.paladin_zone_radius = 280.0
	player.set_limbo(true)
	var pos := PackedVector2Array()
	var kind := PackedInt32Array()
	var targetable := PackedByteArray()
	var ghost := PackedByteArray()
	var body := PackedFloat32Array()
	var zone := PackedFloat32Array()
	var ids := PackedInt64Array()
	bridge._add_target(player, bridge.T_PLAYER, false, pos, kind, targetable, ghost, body, zone, ids)
	assert(is_equal_approx(zone[0], 280.0), "limbo'daki Şovalye'nin kubbesi sönmez: %s" % zone[0])
	assert(ghost[0] == 0, "kubbeli limbo sahibi hayalet değil (kendi kubbesi atlanmasın)")
	player.paladin_zone_active = false
	player.paladin_zone_radius = 0.0
	var zone2 := PackedFloat32Array()
	var ghost2 := PackedByteArray()
	bridge._add_target(player, bridge.T_PLAYER, false, PackedVector2Array(), PackedInt32Array(), PackedByteArray(), ghost2, PackedFloat32Array(), zone2, PackedInt64Array())
	assert(zone2[0] == 0.0 and ghost2[0] == 1, "kubbesiz limbo hâlâ hayalet, bölge yok")
	player.set_limbo(false)
	bridge.free()
	_cleanup()


## Menüdeki Şovalye'nin kubbesi hasarsız DEĞİL (2026-12-02): menüde bekleyerek kubbeyi sonsuza kadar tutamaz - vuruşlar kalkana işler,
## kalkan bitince kubbe kırılır (sahip donuk, kalkan yenilenmez), sahibin canı yine dokunulmaz.
func test_limbo_paladin_dome_takes_damage_and_breaks() -> void:
	var cid: int = -1
	for i in range(0, 60):
		var d: Variant = Characters.get_def(i)
		if d is Dictionary and int(d.get("skill3", -1)) == 11:
			cid = i
			break
	assert(cid >= 0, "Şovalye karakteri bulunamadı")
	var player: Node = _make_player(cid)
	player.paladin_zone_active = true
	player.paladin_zone_radius = 280.0
	player.skill3_state = "active"
	player.item_shield_max = 100.0
	player.item_shield_hp = 100.0
	var hp0: float = player.health
	player.set_limbo(true)
	## İçeride oynayan (menüde olmayan) bir dost yok: kubbe hasar almaz
	player.take_paladin_barrier_damage(100.0)
	assert(is_equal_approx(player.item_shield_hp, 100.0), "içeride aktif kimse yokken kubbe hasar almaz: %s" % player.item_shield_hp)
	## İçerideki dost da menüdeyse (in_limbo) hâlâ hasar yok
	var ally: Node2D = _owned_node(&"in_limbo", true)
	ally.add_to_group("remote_players")
	ally.global_position = player.global_position + Vector2(50.0, 0.0)
	player.take_paladin_barrier_damage(100.0)
	assert(is_equal_approx(player.item_shield_hp, 100.0), "içerideki dost da menüdeyse kubbe hasar almaz: %s" % player.item_shield_hp)
	## Dost oyuna dönünce (menüde değil) hasar işler
	ally.set("in_limbo", false)
	player.take_paladin_barrier_damage(100.0)
	assert(player.item_shield_hp < 100.0 and player.item_shield_hp > 0.0, "içeride aktif dost varken menüdeki kubbe hasar alır: %s" % player.item_shield_hp)
	assert(player.paladin_zone_active, "kalkan bitmeden kubbe durur")
	for _i in 20:
		player.take_paladin_barrier_damage(100.0)
	assert(not player.paladin_zone_active, "kalkan tükenince menüdeyken de kubbe kırılır")
	assert(is_equal_approx(player.health, hp0), "sahibin canı dokunulmaz kalır")
	ally.remove_from_group("remote_players")
	player.set_limbo(false)
	_cleanup()


func test_world_nodes_of_limbo_owner_freeze_and_resume() -> void:
	var player: Node = _make_player()
	var me: int = LimboScript.local_peer()
	var totem: Node2D = _owned_node(&"caster", player)
	var pet: Node2D = _owned_node(&"owner_body", player)
	var tagged := Node2D.new()
	LimboScript.own(tagged, me)
	get_tree().current_scene.add_child(tagged)
	_spawned.append(tagged)
	var stranger := Node2D.new()
	_spawned.append(stranger)
	var other: Node2D = _owned_node(&"caster", stranger) ## oyuncu olmayan sahip (yaratık mermisi gibi) donmaz
	var foe: Node2D = _owned_node(&"owner_player", player)
	foe.add_to_group("enemies") ## Kopyanı Öldür kopyası gibi düşmanlar sahip alanı taşısa da donmaz
	var prev_totem: int = totem.process_mode
	LimboScript.apply(get_tree(), {me: true})
	assert(totem.process_mode == Node.PROCESS_MODE_DISABLED, "sahibi ruh hâlindeki totem donar")
	assert(pet.process_mode == Node.PROCESS_MODE_DISABLED, "evcil (owner_body) donar")
	assert(tagged.process_mode == Node.PROCESS_MODE_DISABLED, "açık etiketli düğüm donar")
	assert(other.process_mode != Node.PROCESS_MODE_DISABLED, "sahibi oyuncu olmayan düğüm donmaz")
	assert(foe.process_mode != Node.PROCESS_MODE_DISABLED, "düşman grubundakiler donmaz")
	assert(player.process_mode != Node.PROCESS_MODE_DISABLED, "oyuncunun kendisi limbo.gd'de değil set_limbo'da yönetilir")
	LimboScript.apply(get_tree(), {})
	assert(totem.process_mode == prev_totem, "sahip dönünce totem eski moduna döner")
	assert(not LimboScript.is_frozen(pet) and not LimboScript.is_frozen(tagged), "hepsi çözülür")
	_cleanup()


func test_node_spawned_while_owner_in_limbo_freezes_next_frame() -> void:
	var player: Node = _make_player()
	var me: int = LimboScript.local_peer()
	get_tree().current_scene.child_entered_tree.connect(LimboScript.on_child_added)
	LimboScript.apply(get_tree(), {me: true})
	var bomb: Node2D = _owned_node(&"owner_player", player)
	await get_tree().process_frame
	assert(bomb.process_mode == Node.PROCESS_MODE_DISABLED, "ruh hâlindeyken doğan düğüm de donar (alan add_child'dan sonra yazılsa bile)")
	get_tree().current_scene.child_entered_tree.disconnect(LimboScript.on_child_added)
	_cleanup()



## Kullanıcı 2026-11-07: "level atladıktan sonra oyun devam edince karakter görünmez oldu" - LimboFx silinmeden önceki son karesinde
## (queue_free kare sonunda) _process asıl sprite'ı / gölgeyi yeniden gizliyordu; geri yükleme kilidi _exit_tree'deki düzeltmeyi de engelliyordu.
func test_character_visible_after_frames_once_limbo_ends() -> void:
	var player: Node = _make_player()
	var shadow: CanvasItem = player.get_node("Shadow") as CanvasItem
	var shadow_vis0: bool = shadow.visible
	player.set_limbo(true)
	await get_tree().process_frame
	await get_tree().process_frame
	player.set_limbo(false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(player.anim.visible, "ruh hâli bittikten kareler sonra karakter görünür olmalı")
	assert(shadow.visible == shadow_vis0, "ruh hâli bittikten kareler sonra gölge eski hâlinde olmalı")
	assert(player.get_node_or_null("LimboFx") == null, "ruh görseli silinmiş olmalı")
	## art arda ikinci seviye (aynı karede bitip yeniden başlama) da düzgün: yeniden ruh, sonra yine görünür
	player.set_limbo(true)
	player.set_limbo(false)
	player.set_limbo(true)
	await get_tree().process_frame
	player.set_limbo(false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(player.anim.visible, "art arda ruh hâlinden sonra da karakter görünür")
	_cleanup()
