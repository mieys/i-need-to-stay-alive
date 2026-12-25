extends Node

## 2026-11-12 (kullanıcı: "Talon'un E'si çoğu silahta doğru çalışmıyor: yakın dövüşte zincire bağlı saldırı animasyonu + spam gerekiyor;
## Gökkuşağı/Yıldırım asası dümdüz saldırı spamlamalı ama menzile yaratık girince aktifleşiyor"):
##  - 2026-12-21 (kullanıcı: "Q'da yakın dövüş silahları vuruş spamlıyor"): yakın dövüş salvoda animasyonsuz durur, yalnız bıçağa temas eden
##    yaratığa saldırı hızında hasar verir (eski SalvoStrikeMath vuruş animasyonu silindi);
##  - ışın asaları salvoda yaratığa kilitlenmez: ikonun baktığı yönde DÜZ açılır, dönerken peşinden gelir, yolundaki ilk yaratığa vurur.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemoteScene: PackedScene = preload("res://scenes/remote_player.tscn")
const S: GDScript = preload("res://scripts/spiritual_skills.gd")
const Smooth := preload("res://scripts/beam_net_smooth.gd")
const Catalog := preload("res://scripts/weapon_catalog.gd")

const MELEE := ["dagger", "pence", "topuz", "uzunkilic", "katana", "mizrak", "kalkan", "mincika"]

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_spirit: String = ""


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var _body_radius: float = 20.0
	var hits: Array = []

	func take_damage(amount: float, _is_crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		hits.append(amount)


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	_prev_spirit = GameManager.selected_spiritual
	GameManager.selected_char_id = 1
	GameManager.selected_character = Characters.get_def(1)["skill"]
	GameManager.selected_spiritual = S.PARA
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(1000.0, 1000.0)
	player.item_shield_hp = 0.0
	player.item_shield_max = 0.0
	player._last_damage_taken_at_msec = -999999
	return player


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	GameManager.selected_spiritual = _prev_spirit
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	Enemy._separation_grid_frame = -1 ## aynı karede koşan testler eski yakınlık ızgarasını görmesin


func _weapon(player: Node, key: String) -> Node:
	player.buy_weapon_copy(key, 1)
	for w in player.owned_weapon_nodes:
		if w.get_meta("shop_key", "") == key:
			return w
	return null


## Talon E dizilimi: silah dışa (açı) bakar - ikon dönüşü = açı - forward (player.gd _talon_set_weapons_circular ile aynı).
func _salvo_face(w: Node, angle: float) -> void:
	w.fire_in_facing_direction = true
	w.icon_faces_target = false
	w.icon_sprite.rotation = angle - deg_to_rad(float(w.sprite_forward_angle_deg))


func _enemy_at(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	_spawned.append(e)
	e.global_position = pos
	return e


# ------------------------------------------------------------------ yakın dövüş salvo: animasyonsuz temas hasarı

func test_salvo_melee_does_not_attack_without_contact() -> void:
	for key in MELEE:
		var player: Node = _make_player() ## oyuncu başına silah sınırı: her silah kendi oyuncusunda
		var w: Node = _weapon(player, key)
		assert(w != null, "silah alınmalı: %s" % key)
		_salvo_face(w, 0.0)
		assert(w._make_facing_direction_target() == null, "%s: temas eden yaratık yokken salvoda saldırı olmaz" % key)
		_cleanup()


func test_salvo_melee_hits_touching_enemy_without_animation() -> void:
	for key in MELEE:
		var player: Node = _make_player()
		var w: Node = _weapon(player, key)
		_salvo_face(w, 0.0)
		var e: FakeEnemy = _enemy_at(w.global_position + Vector2(20.0, 0.0))
		var target: Node2D = w._make_facing_direction_target()
		assert(target == e, "%s: bıçağa temas eden yaratık hedef olmalı" % key)
		var pos0: Vector2 = w.icon_sprite.position
		var rot0: float = w.icon_sprite.rotation
		w._fire_at(target)
		assert(e.hits.size() > 0, "%s: temas eden yaratık hemen hasar almalı" % key)
		assert(w._melee_swing_tween == null or not w._melee_swing_tween.is_valid(), "%s: salvoda vuruş animasyonu yok" % key)
		for i in range(10):
			w._process(0.03)
		assert(w.icon_sprite.position.distance_to(pos0) < 0.01, "%s: ikon yerinde durur" % key)
		assert(absf(angle_difference(w.icon_sprite.rotation, rot0)) < 0.001, "%s: ikon dönmez" % key)
		_cleanup()


func test_salvo_end_turns_contact_mode_off() -> void:
	var player: Node = _make_player()
	var hammer: Node = _weapon(player, "topuz")
	player._skill_talon_weapon_salvo()
	assert(hammer.fire_in_facing_direction)
	player._end_talon_weapon_salvo()
	assert(not hammer.fire_in_facing_direction, "salvo bitince dizilim kapanmalı")
	_cleanup()


# ------------------------------------------------------------------ kukla (diğer oyuncunun ekranı)

func test_puppet_melee_icon_stays_still_in_salvo() -> void:
	var puppet: Node2D = RemoteScene.instantiate() as Node2D
	add_child(puppet)
	_spawned.append(puppet)
	puppet.setup(77, 5, "Dost")
	puppet.call("snap_to_network_position", Vector2(22000.0, 22000.0))
	puppet.call("update_weapon_visuals", ["uzunkilic", "dagger", "fire_staff"])
	puppet.set("_talon_formation", "salvo")
	var icons: Array = puppet.get("_weapon_icons")
	assert(icons.size() == 3, "üç ikon")
	puppet.call("_update_talon_formation", 0.016)
	puppet.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": 1.0, "direction_y": 0.0})
	for i in range(8):
		puppet.call("_update_talon_formation", 0.02)
		var icon: Node2D = icons[0]
		assert(absf(icon.position.length() - TalonFormationMath.SALVO_RADIUS) < 0.01, "kukla yakın dövüş ikonu salvoda yuvasında durur: %f" % icon.position.length())
	_cleanup()


func test_puppet_icons_return_to_their_slots_when_the_salvo_ends() -> void:
	## 2026-12-02 (kullanıcı: "Talon Q diğer oyuncularda farklı görünüyor, kullandıktan sonra silahlar hareketsiz kalıyor"):
	## ağdan "talon_formation" boşalınca kukla ikonları çember konumunda bırakıyordu (kasterde _reposition_weapon_icons var).
	var puppet: Node2D = RemoteScene.instantiate() as Node2D
	add_child(puppet)
	_spawned.append(puppet)
	puppet.setup(78, 5, "Dost")
	puppet.call("snap_to_network_position", Vector2(22000.0, 22000.0))
	var keys: Array = ["uzunkilic", "tabanca", "fire_staff"]
	puppet.call("update_weapon_visuals", keys)
	puppet.call("update_extra_state_from_net", 100.0, 100.0, 0.0, 0.0, false, false, keys, {"talon_formation": "salvo"})
	assert(str(puppet.get("_talon_formation")) == "salvo")
	for i in range(20):
		puppet.call("_update_talon_formation", 0.03)
	puppet.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": 1.0, "direction_y": 0.0, })
	puppet.call("_animate_weapon_recoil", 1)
	assert((puppet.call("_formation_kick_offset", 1) as Vector2).is_zero_approx(), "salvoda kukla silahı geri tepmez")
	var icons: Array = puppet.get("_weapon_icons")
	var slots: Array = puppet.get("WEAPON_ICON_SLOTS")
	assert((icons[1] as Node2D).position.distance_to(slots[1]) > 5.0, "salvoda ikon çemberde olmalı")
	puppet.call("update_extra_state_from_net", 100.0, 100.0, 0.0, 0.0, false, false, keys, {})
	assert(str(puppet.get("_talon_formation")) == "")
	for i in range(icons.size()):
		assert((icons[i] as Node2D).position.distance_to(slots[i]) < 0.01,
			"salvo bitince ikon %d yuvasına dönmeli: %s" % [i, str((icons[i] as Node2D).position)])
	assert((puppet.get("_formation_kick") as Array).is_empty(), "salvo dürtmesi bitişte temizlenir")
	var rest: float = deg_to_rad(float((puppet.get("_weapon_rest_rotation_deg") as Array)[0]))
	assert(absf(angle_difference((icons[0] as Node2D).rotation, rest)) < 0.01, "yakın dövüş ikonu dinlenme açısına döner")


# ------------------------------------------------------------------ ışın asaları: dümdüz spam

func _beam_weapon(player: Node, key: String) -> Node:
	var w: Node = _weapon(player, key)
	assert(w != null and w.continuous_beam, "%s sürekli ışın silahı olmalı" % key)
	return w


func test_beam_staffs_fire_straight_in_salvo_without_any_enemy() -> void:
	for key in ["lightning_staff", "gokkusagi"]:
		var player: Node = _make_player()
		var w: Node = _beam_weapon(player, key)
		_salvo_face(w, 0.0)
		w._process_continuous_beam(0.016)
		assert(w._beam_fx != null and is_instance_valid(w._beam_fx), "%s: yaratık yokken de ışın açılmalı (menzile yaratık girmesini beklemez)" % key)
		assert(w._beam_hit == null, "%s: boşa giden ışın hiçbir şeye kilitli değil" % key)
		var origin: Vector2 = (w.muzzle if w.muzzle else w.icon_sprite).global_position
		assert(origin.distance_to(w._beam_end) > w.attack_range * 0.5, "%s: ışın menzil boyunca uzanmalı: %f" % [key, origin.distance_to(w._beam_end)])
		assert(((w._beam_end - origin).normalized()).distance_to(Vector2.RIGHT) < 0.02, "%s: ışın ikonun baktığı yöne düz" % key)
		## Silah dönerken ışın peşinden gelir (3 sn'de 2 tur).
		_salvo_face(w, PI * 0.5)
		w._process_continuous_beam(0.016)
		var origin2: Vector2 = (w.muzzle if w.muzzle else w.icon_sprite).global_position
		assert(((w._beam_end - origin2).normalized()).distance_to(Vector2.DOWN) < 0.02, "%s: ışın dönen ikonu izlemeli" % key)
		w._end_beam()
		_cleanup()


func test_beam_hits_only_what_is_on_its_ray_in_salvo() -> void:
	for key in ["lightning_staff", "gokkusagi"]:
		var player: Node = _make_player()
		var w: Node = _beam_weapon(player, key)
		_salvo_face(w, 0.0)
		var origin: Vector2 = (w.muzzle if w.muzzle else w.icon_sprite).global_position
		## Menzilde ama ışının YANINDA duran yaratığa kilitlenmemeli (eski kural: en yakın yaratığa dönüp kilitlenirdi).
		var off_ray: FakeEnemy = _enemy_at(origin + Vector2(30.0, 120.0))
		w._process_continuous_beam(0.016)
		assert(w._beam_hit == null and off_ray.hits.is_empty(), "%s: ışının yanındaki yaratığa kilitlenmemeli" % key)
		## Işının yolundaki yaratık tik anında vurulur.
		var on_ray: FakeEnemy = _enemy_at(origin + Vector2(150.0, 4.0))
		w._process_continuous_beam(0.016)
		assert(w._beam_hit == on_ray, "%s: ışının yolundaki yaratığa değmeli" % key)
		assert(origin.distance_to(w._beam_end) < 200.0, "%s: ışın ilk değdiği yaratıkta biter (temel ışın): %f" % [key, origin.distance_to(w._beam_end)])
		w._beam_tick_timer = 0.0
		w._process_continuous_beam(0.016)
		assert(on_ray.hits.size() >= 1 and off_ray.hits.is_empty(), "%s: tik yalnız ışının değdiği yaratığa" % key)
		w._end_beam()
		_cleanup()


func test_fire_staff_sprays_straight_in_salvo_instead_of_waiting_for_a_target() -> void:
	## Ateş Asası'nın alev püskürtmesi (ates_nefesi: normal atış kapalı, koni en yakın yaratığa) da salvoda ikonun baktığı yöne düz sürer.
	var player: Node = _make_player()
	var w: Node = _weapon(player, "fire_staff")
	var entry: Dictionary = {"key": "fire_staff"}
	EnchantDefs.ensure_trait(entry) ## doğuştan özellik (player.gd _apply_enchant_to_weapon ile aynı)
	w.set_enchant(entry.get("enchant", {}))
	assert(w != null and is_instance_valid(w.enchant_behavior), "Ateş Asası özelliği (ates_nefesi) yüklü olmalı")
	var ench: Node = w.enchant_behavior
	_salvo_face(w, 0.0)
	var origin: Vector2 = w.global_position
	## Konide ve menzilde: ışının yönünde. Menzilde ama konide DEĞİL: yanda (eski kural en yakın yaratığa dönerdi).
	var in_cone: FakeEnemy = _enemy_at(origin + Vector2(70.0, 6.0))
	var beside: FakeEnemy = _enemy_at(origin + Vector2(10.0, 90.0))
	var hit_log: Array = []
	var hits_before: int = in_cone.hits.size()
	## Madde 639: alan alevle birlikte uzar ("start" animasyonu) - püskürtme sürüyormuş gibi (alev tam boyda) başlat.
	ench.set("_last_tick_ms", Time.get_ticks_msec())
	ench.set("_spray_start_ms", Time.get_ticks_msec() - 2000)
	ench.set("_tick_t", 0.0)
	ench.process_extra(0.016)
	assert(ench.aim_target() == null, "salvoda püskürtme yaratığa kilitlenmez (ikon formasyonda kalır)")
	assert(in_cone.hits.size() > hits_before, "ikonun baktığı yöndeki alevde yaratık hasar almalı")
	assert(beside.hits.is_empty(), "konide olmayan (yandaki) yaratığa dönülmemeli")
	hit_log.append(1)
	## Normal modda (salvo dışı) davranış aynı: en yakın yaratığa döner.
	w.fire_in_facing_direction = false
	ench.set("_tick_t", 0.0)
	ench.process_extra(0.016)
	assert(ench.aim_target() != null, "salvo dışında püskürtme en yakın yaratığı hedefler")
	_cleanup()


func test_beam_icon_is_left_to_the_formation_in_salvo() -> void:
	## Eski hata: ışın dalı _update_aim çağırıp ikonu en yakın yaratığa çeviriyordu (formasyon duruşunu bozup ışını yaratığa kilitliyordu).
	var player: Node = _make_player()
	var w: Node = _beam_weapon(player, "lightning_staff")
	_salvo_face(w, 0.0)
	var origin: Vector2 = w.icon_sprite.global_position
	_enemy_at(origin + Vector2(0.0, 150.0)) ## menzilde, ışının tam yanında
	var rot_before: float = w.icon_sprite.rotation
	w._process(0.016)
	assert(absf(w.icon_sprite.rotation - rot_before) < 0.0001, "salvoda ışın silahının ikonu yaratığa çevrilmemeli: %f -> %f" % [rot_before, w.icon_sprite.rotation])
	w._end_beam()
	_cleanup()


func test_ranged_weapon_does_not_recoil_in_salvo() -> void:
	## 2026-12-21 kullanıcı: "Talon Q animasyonlarında silahlar geri tepmemeli, çok göz yorucu".
	var player: Node = _make_player()
	var w: Node = _weapon(player, "tabanca")
	_salvo_face(w, 0.0)
	w.icon_sprite.position = Vector2.ZERO
	w._do_recoil(Vector2.RIGHT, false)
	w._do_recoil(Vector2.RIGHT, true)
	assert(w._punch_tween == null or not w._punch_tween.is_valid(), "salvoda geri tepme tween'i başlamaz")
	assert(w.icon_sprite.position.is_zero_approx())
	w.fire_in_facing_direction = false
	w._do_recoil(Vector2.RIGHT, false)
	assert(w._punch_tween != null and w._punch_tween.is_valid(), "salvo dışında geri tepme sürer")
	_cleanup()


func test_beam_without_salvo_still_locks_on_the_enemy() -> void:
	## Normal (salvo dışı) davranış değişmedi: menzildeki yaratığa kilitlenir, yaratık yoksa ışın kapanır.
	var player: Node = _make_player()
	var w: Node = _beam_weapon(player, "lightning_staff")
	w._process_continuous_beam(0.016)
	assert(w._beam_fx == null, "hedef yokken ışın açılmaz")
	var e: FakeEnemy = _enemy_at(w.icon_sprite.global_position + Vector2(80.0, 0.0))
	w._process_continuous_beam(0.016)
	assert(w._beam_fx != null and w._beam_target == e, "menzildeki yaratığa kilitlenir")
	w._end_beam()
	_cleanup()


# ------------------------------------------------------------------ uzak ışın yumuşatma

func test_remote_beam_smoothing_follows_a_spinning_beam() -> void:
	var s = Smooth.new()
	var origin := Vector2(100.0, 100.0)
	var r: float = 300.0
	var spin: float = 4.2 ## rad/sn (Talon E: 3 sn'de 2 tur)
	var worst: float = 0.0
	var prev: Vector2 = Vector2.ZERO
	var t_net: float = 0.0
	s.push(origin, origin + Vector2.from_angle(0.0) * r)
	## 20 Hz ağ güncellemesi, 60 Hz çizim
	for frame in range(1, 90):
		var now: float = float(frame) / 60.0
		if now - t_net >= 0.05 - 0.0001:
			t_net = now
			s.push(origin, origin + Vector2.from_angle(spin * now) * r)
		s.step(1.0 / 60.0)
		var to: Vector2 = s.to_pos()
		if frame > 12:
			worst = maxf(worst, to.distance_to(prev))
		prev = to
	## Ham 20 Hz örnekte çizilen uç 50 ms'de 4,2 x 0,05 x 300 = 63 px sıçrar; yumuşatılmışta kare başına ~21 px (60 Hz'de akıcı).
	assert(worst < 30.0, "uzak ışın ucu kare başına akıcı ilerlemeli: en büyük adım %f px" % worst)
