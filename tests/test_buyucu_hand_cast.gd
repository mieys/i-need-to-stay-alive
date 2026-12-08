extends Node

## LYRA EL BÜYÜLERİ (madde 1039, 2026-12-07): Arcane Lanet tek elle odaklanıp fırlatma, Hortum iki yana açık avuçlardan büyüyüp çıkma,
## Don Nova göğüste buz toplayıp salma. Zamanlar / el noktaları scripts/buyucu_cast.gd, pozlar tools/gen_lyra_el_pozlari.py.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const TornadoScene: PackedScene = preload("res://scenes/fx_buyucu_tornado.tscn")
const CharAnim := preload("res://scripts/char_anim.gd")
const Cast := preload("res://scripts/buyucu_cast.gd")
const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const VIS_META := preload("res://scripts/vision_fog.gd").VIS_META
const Frames: SpriteFrames = preload("res://assets/characters/buyucu_frames.tres")

var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_scene: Node = null


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var hits: Array = []

	func take_damage(amount: float, _c: bool = false, _s: float = 0.0, _a: bool = false) -> void:
		hits.append(amount)


func _make_player() -> Node:
	if get_tree().current_scene != self:
		_prev_scene = get_tree().current_scene
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 4
	GameManager.selected_character = int(Characters.DEFS[4]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	p.global_position = Vector2(500.0, 500.0)
	p.item_shield_max = 400.0
	p.item_shield_hp = 400.0
	return p


func _fake_enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	e.set_meta(VIS_META, 1.0)
	return e


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for c in get_children():
		if is_instance_valid(c):
			c.free()
	if _prev_scene != null:
		get_tree().current_scene = _prev_scene
		_prev_scene = null


func _hand_fx(p: Node, kind: String) -> Node2D:
	for c in p.get_children():
		if str(c.scene_file_path).ends_with("fx_buyucu_el_%s.tscn" % kind) and not c.is_queued_for_deletion():
			return c
	return null


func _curse_eyes() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c is FxArcaneSkullBounce)


func _clip_time(clip: String) -> float:
	var total: float = 0.0
	for i in Frames.get_frame_count(clip):
		total += Frames.get_frame_duration(clip, i)
	return total / Frames.get_animation_speed(clip)


func test_clips_match_the_cast_times() -> void:
	for d: String in CharAnim.DIRECTIONS:
		for pair: Array in [[Cast.CURSE_PREFIX, Cast.CURSE_TIME, Cast.CURSE_POSE.size()], [Cast.WIND_PREFIX, Cast.WIND_TIME, Cast.WIND_PALM_Y.size()],
				[Cast.NOVA_PREFIX, Cast.NOVA_TIME, Cast.NOVA_PALM_Y.size()]]:
			var clip: String = str(pair[0]) + d
			assert(Frames.has_animation(clip) and not Frames.get_animation_loop(clip), "klip: " + clip)
			assert(is_equal_approx(_clip_time(clip), float(pair[1])), "%s süresi %.3f" % [clip, _clip_time(clip)])
			assert(Frames.get_frame_count(clip) == int(pair[2]), "%s kare sayısı el tablosuyla aynı" % clip)
			assert(CharAnim.is_action_anim(clip) and Cast.is_cast_anim(clip), "aksiyon klibi: " + clip)
	var t: float = 0.0
	for i in 3:
		t += Frames.get_frame_duration("lanet_down", i) / Frames.get_animation_speed("lanet_down")
	assert(is_equal_approx(t, Cast.CURSE_RELEASE), "lanet fırlatma karesinde çıkar: %.3f" % t)
	t = 0.0
	for i in 4:
		t += Frames.get_frame_duration("donnova_down", i) / Frames.get_animation_speed("donnova_down")
	assert(is_equal_approx(t, Cast.NOVA_FOCUS), "kollar dalgayla birlikte açılır: %.3f" % t)


func test_curse_focuses_then_flies_from_the_hand() -> void:
	var p: Node = _make_player()
	var e: FakeEnemy = _fake_enemy(Vector2(620.0, 500.0))
	p.facing = "down"
	p._buyucu_try_activate_variation()
	assert(String(p.anim.animation) == "lanet_right", "hedefe döner: " + String(p.anim.animation))
	assert(p.is_cast_rooted() and p.is_buyucu_hand_casting() and p._skill_keys_blocked(), "odakta durur, tuşlar kapalı")
	var fx: Node2D = _hand_fx(p, "lanet")
	assert(fx != null, "elde büyü toplanır")
	p._process_buyucu_cast(Cast.CURSE_RELEASE - 0.02)
	assert(_curse_eyes().is_empty() and e.hits.is_empty(), "odakta fırlamaz")
	p._play_hurt_animation()
	p.on_food_picked_up()
	assert(String(p.anim.animation) == "lanet_right", "hasar / yemek pozu bozmaz")
	p._process_buyucu_cast(0.04)
	assert(_curse_eyes().size() == 1, "odak bitince göz fırlar")
	var hand: Vector2 = Cast.art_to_global(p.anim, Cast.curse_launch("right"))
	assert((_curse_eyes()[0].from_pos as Vector2).distance_to(hand) < 0.1 and hand.x > p.global_position.x + 10.0, "göz uzanan elden çıkar")
	p._process_buyucu_cast(1.0)
	assert(p._buyucu_cast_kind == -1, "döküm biter")
	_cleanup()


func test_curse_retargets_or_refunds() -> void:
	var p: Node = _make_player()
	var a: FakeEnemy = _fake_enemy(Vector2(560.0, 500.0))
	var b: FakeEnemy = _fake_enemy(Vector2(500.0, 620.0))
	p._buyucu_try_activate_variation()
	a.is_dead = true
	p._process_buyucu_cast(Cast.CURSE_RELEASE)
	assert(_curse_eyes().size() == 1 and _curse_eyes()[0].to_target == b, "hedef ölürse yakındaki başka yaratığa gider")
	p._process_buyucu_cast(1.0)
	p._cast_root_left = 0.0
	p._buyucu_variation_cooldowns[0] = 0.0
	p._buyucu_try_activate_variation()
	b.is_dead = true
	var eyes: int = _curse_eyes().size()
	p._process_buyucu_cast(Cast.CURSE_RELEASE)
	assert(_curse_eyes().size() == eyes and p._buyucu_variation_cooldowns[0] == 0.0, "hedef kalmazsa bekleme geri gelir")
	_cleanup()


func test_tornadoes_grow_in_the_palms_and_leave_one_by_one() -> void:
	var p: Node = _make_player()
	p.facing = "down"
	p._skill_buyucu_switch_variation()
	p._buyucu_try_activate_variation()
	assert(String(p.anim.animation) == "hortum_down" and p.is_cast_rooted(), "kollar yana açık: " + String(p.anim.animation))
	var fx: Node2D = _hand_fx(p, "hortum")
	assert(fx != null and int(fx.get("count")) == 3, "avuçlarda huni")
	assert(Cast.wind_growth(0, 0.2, 3) > Cast.wind_growth(1, 0.2, 3) and Cast.wind_growth(1, 0.2, 3) > 0.0, "önce sol el büyür")
	p._process_buyucu_cast(Cast.WIND_FIRST - 0.01)
	assert(p._buyucu_active_tornadoes.is_empty(), "büyümeden çıkmaz")
	p._process_buyucu_cast(0.02)
	assert(p._buyucu_active_tornadoes.size() == 1, "ilk hortum sol elden")
	var t: Node2D = p._buyucu_active_tornadoes[0]
	var palm: Vector2 = Cast.art_to_global(p.anim, Cast.wind_palm("hortum_down", p.anim.frame, 0))
	assert(t.is_launching() and absf(t.global_position.x - palm.x) < 0.1 and palm.x < p.global_position.x - 8.0, "sol avuçtan başlar")
	var sh: Sprite2D = t._sheet
	var base_y: float = t.global_position.y + (sh.offset.y - t.SHEET_OFFSET.y) * sh.scale.y
	assert(absf(base_y - palm.y) < 1.0, "huninin dibi avuçta: %.1f / %.1f" % [base_y, palm.y])
	p._process_buyucu_cast(1.0)
	assert(p._buyucu_active_tornadoes.size() == 3 and p._buyucu_cast_kind == -1, "üçü de çıktı")
	assert(p._buyucu_active_tornadoes[1].global_position.x > p.global_position.x, "ikincisi sağ elden")
	var start_x: float = t.global_position.x
	t._process(Cast.WIND_FLIGHT + 0.01)
	assert(not t.is_launching() and sh.texture == BuyucuFxScript.tex("hortum_loop") and sh.offset == t.SHEET_OFFSET, "yere inince normal hortum")
	assert(t.global_position.x < start_x - 30.0 and t._elapsed == 0.0, "dışa doğru iner, 15 sn inince başlar")
	_cleanup()


func test_five_tornadoes_fit_in_the_same_pose() -> void:
	for n: int in [3, 5]:
		for i in n:
			var at: float = Cast.wind_release_at(i, n)
			assert(at >= Cast.WIND_FIRST - 0.001 and at <= Cast.WIND_LAST + 0.001 and at < Cast.WIND_TIME, "%d hortumda %d: %.2f" % [n, i, at])


func test_remote_tornado_starts_at_the_puppets_palm() -> void:
	var p: Node = _make_player()
	p.anim.sprite_frames = Frames
	p.anim.play("hortum_left")
	var t: Node2D = TornadoScene.instantiate()
	add_child(t)
	t.mark_as_network_visual()
	t.setup_from_remote(p, "123_e1")
	assert(t.is_launching() and t.global_position.x > p.global_position.x, "uzak kopya sağ avuçtan")
	p.anim.play("idle_left")
	var late: Node2D = TornadoScene.instantiate()
	add_child(late)
	late.mark_as_network_visual()
	late.setup_from_remote(p, "124_e0")
	assert(not late.is_launching(), "poz yoksa (geç gelen) doğrudan hortum")
	t.begin_out()
	assert(not t.is_launching() and (t._sheet as Sprite2D).texture == BuyucuFxScript.tex("hortum_out"), "havadayken de çözülebilir")
	_cleanup()


func test_nova_gathers_ice_then_releases() -> void:
	var p: Node = _make_player()
	p.facing = "left"
	p._buyucu_try_activate_variation_r()
	assert(String(p.anim.animation) == "donnova_left" and p.is_buyucu_nova_focusing(), "buz toplama pozu: " + String(p.anim.animation))
	var fx: Node2D = _hand_fx(p, "buz")
	fx.set_process(false)
	fx._process(Cast.NOVA_FOCUS - 0.05)
	assert(not fx._released and fx._parts[0].frame >= 8, "küre odak boyunca büyür")
	p._process_buyucu_nova(Cast.NOVA_FOCUS + 0.01)
	fx._process(0.06)
	assert(fx._released and not p._buyucu_nova_wave.is_empty(), "küre dalgayla aynı anda salınır")
	var names: Array = []
	for c in fx._hands.get_children():
		if c is BuyucuFxScript.Sheet:
			names.append((c as Sprite2D).texture.resource_path.get_file())
	assert(names.count("buz_avuc.png") == 2 and names.has("buz_salma.png"), "iki el + küre patlaması: %s" % str(names))
	_cleanup()


func test_going_down_cancels_and_refunds() -> void:
	var p: Node = _make_player()
	p._skill_buyucu_switch_variation()
	p._buyucu_try_activate_variation()
	p._buyucu_cancel_cast()
	assert(p._buyucu_cast_kind == -1 and p._buyucu_variation_cooldowns[2] == 0.0, "hiç hortum çıkmadıysa bekleme geri gelir")
	p._process_buyucu_cast(1.0)
	assert(p._buyucu_active_tornadoes.is_empty(), "düşünce hortum çıkmaz")
	_cleanup()


func test_riding_the_broom_casts_without_the_pose() -> void:
	var p: Node = _make_player()
	p.cadi_ride_host_peer = 7
	p._skill_buyucu_switch_variation()
	p._buyucu_try_activate_variation()
	assert(p._buyucu_active_tornadoes.size() == 3 and p._buyucu_cast_kind == -1, "süpürgede poz yok, hortumlar hemen çıkar")
	p.cadi_ride_host_peer = 0
	_cleanup()
