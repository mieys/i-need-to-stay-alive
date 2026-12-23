extends Node

## YETENEK DURUŞU + ELDEN ÇIKIŞ (madde 976, 2026-12-05). Kullanıcı: "yerinde durup büyü yaptığı sihirli atışları ellerinden
## çıkarması gerekiyor", "kısa süreliğine sabit durmalı", "fırlatacağı yöne doğru dönüp". player.gd _begin_cast_root /
## _cast_hand_pos + CharAnim.HAND_ART_PX / facing_of; Oakley sarmaşığı: basılı tutma (madde 1344).
## Klip eşlemesi (kullanıcı onayı): shrug_ = Lyra E-1, Morgana Q/E/R 2026-12-22: raise_ (test_necro_evolutions.gd), Oakley sarmaşık, Damian Q; pickup_ = Flint bombası, Ulric
## totemleri, Oakley R; throw_ = Hazel iksiri; drain_ = Damian Q (2026-12-07, eskiden shrug_); ritual_ = Hadime E (2026-12-07).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const CharAnim := preload("res://scripts/char_anim.gd")
const VampirMath := preload("res://scripts/vampir_math.gd")
const HadimeMath := preload("res://scripts/hadime_math.gd")
const VineScript: GDScript = preload("res://scripts/oakley_vine.gd")
const VIS_META := preload("res://scripts/vision_fog.gd").VIS_META

const OAKLEY := 2
const FLINT := 9
const ULRIC := 12
const DAMIAN := 13
const HADIME := 14

var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_scene: Node = null


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var damage: float = 0.0

	func take_damage(amount: float, _c: bool = false, _s: float = 0.0, _a: bool = false) -> void:
		damage += amount

	func apply_root(_duration: float, _style: int = 0) -> void:
		pass


func _make_player(roster_id: int) -> Node:
	if get_tree().current_scene != self:
		_prev_scene = get_tree().current_scene
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = roster_id
	GameManager.selected_character = int(Characters.DEFS[roster_id]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	return p


func _fake_enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	e.set_meta(VIS_META, 1.0)
	return e


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for c in get_children():
		if is_instance_valid(c):
			c.free()
	if _prev_scene != null:
		get_tree().current_scene = _prev_scene
		_prev_scene = null


func test_facing_and_hand_side_helpers() -> void:
	assert(CharAnim.facing_of(Vector2(10, 3)) == "right" and CharAnim.facing_of(Vector2(-10, 3)) == "left")
	assert(CharAnim.facing_of(Vector2(2, 9)) == "down" and CharAnim.facing_of(Vector2(2, -9)) == "up")
	## Aşağı/yukarı bakarken hedefin olduğu yandaki el; yana bakarken öndeki el.
	assert(CharAnim.hand_art_px("down", -5.0).x < 24.0 and CharAnim.hand_art_px("down", 5.0).x > 24.0)
	assert(CharAnim.hand_art_px("right", -50.0).x > 24.0 and CharAnim.hand_art_px("left", 50.0).x < 24.0)
	assert(CharAnim.is_action_anim("pickup_down") and CharAnim.is_action_anim("throw_left"), "yürüme bu klipleri ezmemeli")


func test_clips_exist_on_the_characters_that_use_them() -> void:
	var cadi: SpriteFrames = load("res://assets/characters/cadi_frames.tres")
	for d in CharAnim.DIRECTIONS:
		assert(cadi.has_animation("throw_" + d), "Hazel throw_%s (kol savurma) klibi" % d)
		assert(cadi.get_frame_count("throw_" + d) == 4 and not cadi.get_animation_loop("throw_" + d), "throw_ 4 kare, tek seferlik")
	for f in ["korsan", "shaman", "melek", "oyku", "necromancer", "buyucu", "vampir"]:
		var sf: SpriteFrames = load("res://assets/characters/%s_frames.tres" % f)
		for d in CharAnim.DIRECTIONS:
			assert(sf.has_animation("pickup_" + d) and sf.has_animation("shrug_" + d), "%s: pickup_/shrug_ %s" % [f, d])


func test_flint_bomb_bends_down_and_roots() -> void:
	var p: Node = _make_player(FLINT)
	p.velocity = Vector2(80.0, 0.0)
	p._korsan_try_place_bomb()
	assert(p.is_cast_rooted(), "bomba koyarken kısa süre sabit")
	assert(p.velocity == Vector2.ZERO)
	assert(str(p.anim.animation).begins_with("place_"), "elindeki bombayı indirip yere koyar: %s" % p.anim.animation)
	_cleanup()


func test_ulric_totem_bends_down_and_roots() -> void:
	var p: Node = _make_player(ULRIC)
	p._skill_shaman_shield_totem()
	assert(p.is_cast_rooted(), "totem koyarken sabit")
	assert(str(p.anim.animation).begins_with("pickup_"), "totemi yere eğilip koyar: %s" % p.anim.animation)
	_cleanup()


func test_damian_drain_faces_targets_and_roots() -> void:
	var p: Node = _make_player(DAMIAN)
	p.facing = "right"
	_fake_enemy(p.global_position + Vector2(-60.0, 10.0))
	p._skill_vampir_blood_drain()
	assert(p.is_cast_rooted(), "kan emerken sabit")
	assert(p.facing == "left", "emilen yaratığa döner: %s" % p.facing)
	assert(str(p.anim.animation) == "drain_left", "el ileri kan çekme pozu: %s" % p.anim.animation)
	_cleanup()


## Damian Q (2026-12-07): kanı eliyle çeker - kan bitene kadar yerinde durur, el saldırı pozunda kalır, vurulmak pozu bozmaz,
## diğer yetenek tuşları kapalıdır.
func test_damian_stands_still_with_hand_out_until_the_blood_is_pulled() -> void:
	var p: Node = _make_player(DAMIAN)
	_fake_enemy(p.global_position + Vector2(90.0, 0.0))
	p._skill_vampir_blood_drain()
	assert(is_equal_approx(p._cast_root_left, VampirMath.DRAIN_TIME), "çekiş boyunca kilitli: %s" % p._cast_root_left)
	assert(p.is_vampir_draining() and p._skill_keys_blocked(), "çekerken diğer yetenekler kapalı")
	p._last_hurt_anim_msec = -100000
	p._play_hurt_animation()
	p._update_animation(true)
	assert(str(p.anim.animation) == "drain_right", "vurulma / yürüme pozu bozmaz: %s" % p.anim.animation)
	var sf: SpriteFrames = p.anim.sprite_frames
	for d in CharAnim.DIRECTIONS:
		var clip: String = VampirMath.DRAIN_PREFIX + d
		assert(sf.has_animation(clip) and not sf.get_animation_loop(clip), "%s klibi" % clip)
		assert(is_equal_approx(sf.get_frame_count(clip) / sf.get_animation_speed(clip), VampirMath.DRAIN_TIME), "klip süresi = kilit süresi")
	p._cast_root_left = 0.0
	assert(not p.is_vampir_draining() and not p._skill_keys_blocked(), "kan bitince serbest")
	_cleanup()


## Kan parçaları ele akar (gövdeye değil), yaşayan yaratığı izler, poz kırılınca (sersemleme) erken biter.
func test_damian_blood_flies_to_the_hand_and_follows_the_enemy() -> void:
	var p: Node = _make_player(DAMIAN)
	var e: FakeEnemy = _fake_enemy(p.global_position + Vector2(90.0, 0.0))
	p._skill_vampir_blood_drain()
	var fx: Node2D = null
	for c in get_children():
		if c.get("kind") == "drain":
			fx = c
	assert(fx != null and fx.face == "right")
	fx._process(0.016)
	assert(fx._hand_pos.x > p.global_position.x + 5.0, "kan öndeki elde toplanır: %s" % (fx._hand_pos - p.global_position))
	e.global_position += Vector2(0.0, 40.0)
	fx._process(0.016)
	assert(fx.points[0].is_equal_approx(e.global_position), "akış yürüyen yaratıktan çıkar")
	p.anim.play("idle_right")
	fx._process(0.016)
	assert(fx._drain_end < 0.1 and fx._life < 0.5, "poz kırılınca akış kesilir: %s / %s" % [fx._drain_end, fx._life])
	var last: float = fx.DRAIN_WAVES[-1] + fx.DRAIN_GAP * (fx.DRAIN_SIZES.size() - 1) + fx.DRAIN_STAGGER * 6.0 + fx.DRAIN_TRAVEL
	assert(last <= fx.DRAIN_PULL_TIME + 0.001 and fx.DRAIN_PULL_TIME < VampirMath.DRAIN_TIME, "7 hedefte de son parça kilit bitmeden ele ulaşır: %s" % last)
	_cleanup()


func _hadime_holes() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c.is_in_group("hadime_black_holes"))


## Hadime E (2026-12-07): durup kara büyü yapar, büyüyü yere bırakır, çukur ORADAN açılır (basıldığı an değil).
func test_hadime_stands_still_and_the_pit_grows_from_the_laid_magic() -> void:
	var p: Node = _make_player(HADIME)
	p.facing = "right"
	var feet: Vector2 = p.to_global(HadimeMath.HOLE_FEET_LOCAL)
	p._skill_hadime_black_hole()
	assert(p.is_cast_rooted() and p.is_hadime_ritual() and p._skill_keys_blocked(), "ritüelde sabit, diğer yetenekler kapalı")
	assert(str(p.anim.animation) == "ritual_right", "kara büyü pozu: %s" % p.anim.animation)
	assert(_hadime_holes().is_empty(), "çukur basıldığı an açılmaz")
	p._last_hurt_anim_msec = -100000
	p._play_hurt_animation()
	p._update_animation(true)
	assert(str(p.anim.animation) == "ritual_right", "vurulma / yürüme pozu bozmaz: %s" % p.anim.animation)
	p._process_hadime(HadimeMath.RITUAL_OPEN - 0.02)
	assert(_hadime_holes().is_empty(), "büyü yere değmeden çukur yok")
	p._process_hadime(0.04)
	assert(_hadime_holes().size() == 1, "çukur açıldı")
	assert((_hadime_holes()[0] as Node2D).global_position.x > feet.x + 10.0, "çukur önünde açılır")
	assert(p.is_hadime_ritual(), "elleri bir an yerde kalır")
	p._process_hadime(HadimeMath.RITUAL_TIME)
	assert(not p.is_hadime_ritual() and _hadime_holes().size() == 1, "ritüel biter, ikinci çukur açılmaz")
	_cleanup()


func test_hadime_ritual_clip_matches_the_timing() -> void:
	assert(HadimeMath.RITUAL_CHARGE < HadimeMath.RITUAL_TOUCH and HadimeMath.RITUAL_TOUCH < HadimeMath.RITUAL_OPEN and HadimeMath.RITUAL_OPEN < HadimeMath.RITUAL_TIME)
	assert(CharAnim.is_action_anim("ritual_down"), "yürüme bu klibi ezmemeli")
	var sf: SpriteFrames = load("res://assets/characters/hadime_frames.tres")
	for d in CharAnim.DIRECTIONS:
		var clip: String = HadimeMath.RITUAL_PREFIX + d
		assert(sf.has_animation(clip) and not sf.get_animation_loop(clip), "%s klibi" % clip)
		var total: float = 0.0
		for i in sf.get_frame_count(clip):
			total += sf.get_frame_duration(clip, i)
		assert(is_equal_approx(total / sf.get_animation_speed(clip), HadimeMath.RITUAL_TIME), "klip süresi = kilit süresi: %s" % total)
		assert(HadimeMath.PIT_OFFSETS.has(d))


## Büyü yere değince leke çukurun yerine yayılır; ritüel yarıda kalırsa (düşerse) çukur açılmaz ve yetenek geri gelir.
func test_hadime_magic_lands_as_a_blot_and_going_down_refunds() -> void:
	var p: Node = _make_player(HADIME)
	p.facing = "down"
	p._skill_hadime_black_hole()
	var fx: Node = p.get_node("FxHadimeRitual")
	fx._process(HadimeMath.RITUAL_TOUCH + 0.01)
	var blots: Array = get_children().filter(func(c: Node) -> bool: return c.is_in_group("hadime_ritual_blots"))
	assert(blots.size() == 1 and (blots[0].to as Vector2).is_equal_approx(p._hadime_pit_pos), "leke çukurun açılacağı yere yayılır")
	blots[0]._process(0.2)
	assert((blots[0].global_position as Vector2).is_equal_approx(p._hadime_pit_pos))
	p.skill2_state = "active"
	p.skill2_timer = 5.0
	p._hadime_on_go_down()
	assert(not p.is_hadime_ritual() and p.skill2_state == "ready", "yarım kalan ritüel bekleme süresine girmez")
	p._process_hadime(1.0)
	assert(_hadime_holes().is_empty(), "yarım kalan ritüel çukur açmaz")
	_cleanup()


## Hayaletken (Ruh Göçü) de aynı ritüel; süpürgede poz olmadığı için çukur hemen açılır.
func test_hadime_ritual_as_ghost_and_on_the_broom() -> void:
	var p: Node = _make_player(HADIME)
	p.is_dead = true
	p.is_downed = true
	p._hadime_ghost_active = true
	p._skill_hadime_black_hole()
	assert(p.is_hadime_ritual() and str(p.anim.animation).begins_with("ritual_"), "hayalet de ritüel yapar: %s" % p.anim.animation)
	p._process_hadime(HadimeMath.RITUAL_OPEN + 0.01)
	assert(_hadime_holes().size() == 1, "hayaletin çukuru da açılır")
	_cleanup()
	var q: Node = _make_player(HADIME)
	q.cadi_ride_host_peer = 7
	q._skill_hadime_black_hole()
	assert(not q.is_hadime_ritual() and _hadime_holes().size() == 1, "süpürgede çukur hemen açılır")
	_cleanup()


func test_oakley_hold_keeps_vines_alive_until_release() -> void:
	var p: Node = _make_player(OAKLEY)
	p.facing = "left"
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	p.skill2_state = "ready"
	_fake_enemy(p.global_position + Vector2(200.0, 0.0))
	Input.action_press("skill2")
	p._activate_skill2()
	assert(p.oakley_channeling() and not p._skill_keys_blocked(), "basılıyken yerinde, Q/R/ruhani yine kullanılabilir (madde 1444)")
	assert(p.facing == "right" and str(p.anim.animation) == "kokhold_right", "yaratığa dönük, eller yerde: %s" % str(p.anim.animation))
	var vines: Array = get_tree().get_nodes_in_group("oakley_vines")
	assert(vines.size() == 3, "3 sarmaşık")
	for v in vines:
		assert(v.global_position.x > p.global_position.x and v.global_position.y > p.global_position.y, "ellerin yere değdiği noktadan çıkar")
		v._process(0.4)
		v._process(0.1)
		assert(v.global_position.x > p.global_position.x + 4.0 and v._visual.size() > 0, "yaratığa doğru uzar")
	var cost: float = p._skill2_base_cost()
	assert(is_equal_approx(p.item_shield_hp, 1000.0 - cost), "ilk bedel eskisi kadar")
	p._process_skill2(p._skill2_duration + 0.01)
	assert(p.skill2_state == "active" and p.oakley_channeling(), "6 sn dolunca basılıysa sürer")
	assert(is_equal_approx(p.item_shield_hp, 1000.0 - cost), "döngü yenilenirken toplu bedel alınmaz (mana saniyelik akar)")
	## characters.gd skill2_desc: basılı tutulan her saniye azami mananın %2'si + 15
	var per_sec: float = (1000.0 * p.OAKLEY_HOLD_DRAIN_PERCENT + p.OAKLEY_HOLD_DRAIN_FLAT) * (1.0 - p.item_skill_shield_cost_reduction)
	assert(is_equal_approx(p.OAKLEY_HOLD_DRAIN_PERCENT, 0.02) and is_equal_approx(p.OAKLEY_HOLD_DRAIN_FLAT, 15.0), "açıklamadaki oranla aynı")
	p._process_oakley_hold(1.0)
	assert(p.oakley_channeling() and is_equal_approx(p.item_shield_hp, 1000.0 - cost - per_sec), "her saniye aynı bedel: %f" % p.item_shield_hp)
	Input.action_release("skill2")
	p._process_oakley_hold(p.OAKLEY_HOLD_MIN + 0.1)
	assert(not p.oakley_channeling() and p.skill2_state == "cooldown", "bırakınca biter, bekleme başlar")
	for v in vines:
		v._process(0.016)
		assert(v.is_queued_for_deletion(), "sarmaşık çekilir")
	_cleanup()


func test_oakley_hold_tap_stun_and_empty_mana() -> void:
	var p: Node = _make_player(OAKLEY)
	p.item_shield_max = 1000.0
	p.item_shield_hp = 70.0
	p._activate_skill2()
	p._process_oakley_hold(0.1)
	assert(p.oakley_channeling(), "kısa dokunuşta en az 1 sn sürer")
	p.is_stunned = true
	p._process_oakley_hold(0.01)
	assert(not p.oakley_channeling() and p.skill2_state == "cooldown", "sersemleme keser")
	p.is_stunned = false
	p.skill2_state = "ready"
	p.item_shield_hp = p._skill2_base_cost() + 1.0
	Input.action_press("skill2")
	p._activate_skill2()
	p._process_oakley_hold(1.0)
	Input.action_release("skill2")
	assert(not p.oakley_channeling() and p.skill2_state == "cooldown", "mana bitince yetenek kesilir")
	_cleanup()


func test_oakley_tree_bends_down_and_roots() -> void:
	var p: Node = _make_player(OAKLEY)
	p._skill_oakley_tree()
	assert(p.is_cast_rooted(), "Hayat Ağacı ekerken sabit")
	assert(str(p.anim.animation).begins_with("pickup_"))
	_cleanup()


func test_oakley_hand_magic_flows_while_posing_and_drains_after() -> void:
	var p: Node = _make_player(OAKLEY)
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	p._activate_skill2()
	var ivy: Node2D = null
	for c in p.get_children():
		if c.get_script() == preload("res://scripts/fx_oakley_hand_ivy.gd"):
			ivy = c
	assert(ivy != null and ivy._magic != null, "el efekti ve büyüsü oyuncuda")
	for i in 20:
		ivy._process(0.05)
	assert(ivy._magic._grow >= 1.0 and is_zero_approx(ivy._magic._fade), "basılıyken büyü tam akar")
	for k in ivy._magic.PALMS:
		for h in 2:
			assert(ivy._magic.PALMS[k][h].y >= -5.0 and ivy._magic.PALMS[k][h].y < ivy.HANDS[k][h].y, "akış koldan değil avuçtan başlar: %s" % k)
	assert(ivy._magic._veins.size() == ivy._magic.VEINS, "toprağa yayılan damarlar")
	p._oakley_end_hold()
	p.anim.play("idle_down")
	ivy._process(0.15)
	assert(ivy._magic._fade > 0.0, "bırakınca ellerden toprağa çekilir")
	for i in 10:
		ivy._process(0.05)
	assert(ivy.is_queued_for_deletion(), "sonra silinir")
	_cleanup()


func test_oakley_vines_keep_growing_out_of_her_hands() -> void:
	var p: Node = _make_player(OAKLEY)
	p.item_shield_max = 9000.0
	p.item_shield_hp = 9000.0
	for i in 8:
		_fake_enemy(p.global_position + Vector2.from_angle(TAU * float(i) / 8.0) * 170.0)
	p._activate_skill2()
	var vines: Array = get_tree().get_nodes_in_group("oakley_vines")
	var sprouted: int = 0
	var last: Dictionary = {}
	for step in 600:
		for v in vines:
			v._process(1.0 / 60.0)
			if v._visual.size() == 0:
				continue
			assert(not v._visual._cut, "boyu kırpılıp elden kopmaz")
			var root_px: Vector2 = Vector2(v._visual._x[0], v._visual._y[0]) * v._visual.TEXEL
			assert(root_px.distance_to(v._start) < 2.0, "10 sn boyunca kökü hep ellerinde: %s" % str(root_px - v._start))
			assert(v._dist <= v.REACH + 4.0, "boy sınırı")
			if float(last.get(v, 0.0)) > v._dist + 1.0:
				sprouted += 1
			last[v] = v._dist
	assert(get_tree().get_nodes_in_group("oakley_vines").size() == 3, "aynı anda yine 3 sarmaşık")
	assert(sprouted >= 3, "boyu yetmeyince ellerden yenisi çıkar: %d" % sprouted)
	p._oakley_end_hold()
	_cleanup()
