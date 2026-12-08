extends Node

## YETENEK DURUŞU + ELDEN ÇIKIŞ (madde 976, 2026-12-05). Kullanıcı: "yerinde durup büyü yaptığı sihirli atışları ellerinden
## çıkarması gerekiyor", "kısa süreliğine sabit durmalı", "fırlatacağı yöne doğru dönüp". player.gd _begin_cast_root /
## _cast_hand_pos + CharAnim.HAND_ART_PX / facing_of; Oakley sarmaşığı oakley_vine.gd set_launch.
## Klip eşlemesi (kullanıcı onayı): shrug_ = Lyra E-1, Morgana R (Q/E 2026-12-07'den beri throw_ / command_, test_necro_evolutions.gd), Oakley sarmaşık, Damian Q; pickup_ = Flint bombası, Ulric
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


func test_oakley_vines_leave_the_hand_and_fan_toward_the_enemy() -> void:
	var p: Node = _make_player(OAKLEY)
	p.facing = "left"
	_fake_enemy(p.global_position + Vector2(200.0, 0.0))
	p._skill_oakley_vines()
	assert(p.is_cast_rooted(), "sarmaşık gönderirken sabit")
	assert(p.facing == "right", "sarmaşıkların gittiği yöne döner: %s" % p.facing)
	var feet: Vector2 = p.global_position + VineScript.CASTER_FEET_OFFSET
	var vines: Array = get_tree().get_nodes_in_group("oakley_vines")
	assert(vines.size() == 3)
	for v in vines:
		assert(v.is_launching(), "önce elden fırlar")
		assert(v._launch_from.y < feet.y - 10.0 and v._launch_from.x > p.global_position.x, "çıkış noktası sağdaki el, ayak değil")
		assert(v._launch_to.x > feet.x + 30.0, "iniş hedef yönünde - elden çıkınca ters yöne gitmez")
		v._process(VineScript.LAUNCH_MAX_TIME + 0.01)
		assert(not v.is_launching() and v.global_position.distance_to(v._launch_to) < 0.01, "yere inince normal sarmaşık")
	_cleanup()


func test_oakley_tree_bends_down_and_roots() -> void:
	var p: Node = _make_player(OAKLEY)
	p._skill_oakley_tree()
	assert(p.is_cast_rooted(), "Hayat Ağacı ekerken sabit")
	assert(str(p.anim.animation).begins_with("pickup_"))
	_cleanup()
