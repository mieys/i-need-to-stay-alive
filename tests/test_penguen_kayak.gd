extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const Kayak := preload("res://scripts/penguen_kayak.gd")
const SlideFx := preload("res://scripts/penguen_kayak_fx.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")

var _nodes: Array = []


class FakeOwner extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var damage_bonus: float = 100.0


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var _body_radius: float = 10.0
	var hits: int = 0
	var taken: float = 0.0
	var frozen: float = 0.0

	func take_damage(amount: float, _crit: bool = false, _pen: float = 0.0, _area: bool = false) -> void:
		hits += 1
		taken += amount

	func apply_freeze_full(duration: float, _boss: bool = false) -> void:
		frozen = duration


func _end() -> void:
	for n in _nodes + get_tree().get_nodes_in_group("penguen_kayak"):
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()


func _owner(at: Vector2) -> FakeOwner:
	var o := FakeOwner.new()
	add_child(o)
	_nodes.append(o)
	o.global_position = at
	return o


func _enemy(at: Vector2, boss: bool = false) -> FakeEnemy:
	var e := FakeEnemy.new()
	add_child(e)
	_nodes.append(e)
	e.add_to_group("enemies")
	e.is_boss = boss
	e.global_position = at
	return e


func _pet(o: Node2D) -> Node2D:
	var pet: Node2D = SimplePetScript.new()
	o.add_child(pet)
	pet.setup(o, "penguen", false)
	pet.global_position = o.global_position
	return pet


func test_numbers_text_and_clips() -> void:
	assert(is_equal_approx(float(PetCatalog.stats("penguen")["item_shield_regen_percent"]), 0.15), "+%15 kalkan yenilenmesi")
	assert(PetCatalog.PENGUEN_SLIDE_EVERY == 10.0 and PetCatalog.PENGUEN_SLIDE_RATIO == 0.4 and PetCatalog.PENGUEN_FREEZE_TIME == 2.5, "10 sn, %40, 2,5 sn")
	var d: String = PetCatalog.description("penguen")
	assert(d.contains("+%15") and d.contains("10 saniye") and d.contains("%40") and d.contains("2,5 saniye"), "metin sayıları")
	assert(DamageStatsScript.PET_SOURCES["penguen"] == [Kayak.SRC], "sayaç kaynağı")
	var sf: SpriteFrames = PetCatalog.frames("penguen")
	for c: String in ["idle_", "walk_", "shake_"]:
		for y: String in ["down", "left", "right", "up"]:
			assert(sf.has_animation(StringName(c + y)), c + y)
	for i in 8:
		assert(sf.has_animation(StringName("slide_%d" % i)) and sf.has_animation(StringName("flap_%d" % i)), "kayma yönü %d" % i)
	for k: String in SimplePetScript.ACT_SCRIPTS:
		if k != "penguen":
			assert(not (SimplePetScript.ACT_SCRIPTS[k] as GDScript).get_script_constant_map().values().has(Kayak.ACT_SLIDE), "olay kodu %s ile çakışmaz" % k)


func test_passive_raises_shield_regen() -> void:
	var saved: String = GameManager.selected_pet
	GameManager.selected_pet = "penguen"
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(is_equal_approx(p.item_shield_regen_percent, 0.15), "pasif uygulandı: %f" % p.item_shield_regen_percent)
	GameManager.selected_pet = saved
	p.queue_free()


func test_slides_through_crowd_and_freezes_each_once() -> void:
	var o := _owner(Vector2(51000, 30000))
	var pet: Node2D = _pet(o)
	var crowd: Array = []
	for i in 5:
		crowd.append(_enemy(o.global_position + Vector2(-40.0 - 24.0 * i, 8.0 * (i % 3 - 1))))
	var boss: FakeEnemy = _enemy(o.global_position + Vector2(-90, 4), true)
	var side: FakeEnemy = _enemy(o.global_position + Vector2(-80, 60))
	var back: FakeEnemy = _enemy(o.global_position + Vector2(70, 0))
	var before: float = float((BalanceLogScript.util_snapshot().get(Kayak.SRC, {}) as Dictionary).get("freeze", 0.0))
	pet.act.timer = 0.0
	assert(pet.act.drive(0.016), "kayma başlar")
	assert(pet.act.dir_index == 4 and is_equal_approx(pet.act.timer, 10.0), "kalabalık solda, 10 sn bekleme")
	var clips: Dictionary = {}
	for i in 140:
		pet._process(1.0 / 60.0)
		clips[String(pet.current_clip()).get_slice("_", 0)] = true
		if i == 10:
			assert(crowd[0].hits == 0, "havadayken vurmaz")
		if i == 60:
			assert(pet.global_position.x < o.global_position.x - 120.0, "kalabalığın içinden kayar")
	for c: String in ["flap", "slide", "shake", "idle"]:
		assert(clips.has(c), "hareket: " + c)
	for e: FakeEnemy in crowd:
		assert(e.hits == 1 and is_equal_approx(e.taken, 40.0) and is_equal_approx(e.frozen, 2.5), "bir kez %%40 + 2,5 sn: %d / %f / %f" % [e.hits, e.taken, e.frozen])
	assert(boss.hits == 1 and boss.frozen == 0.0, "boss donmaz, hasar alır")
	assert(side.hits == 0 and back.hits == 0, "yolun dışındakiler etkilenmez")
	assert(pet.act.frozen == 5, "sayaç 5: %d" % pet.act.frozen)
	assert(is_equal_approx(float((BalanceLogScript.util_snapshot()[Kayak.SRC] as Dictionary)["freeze"]) - before, 5.0), "BU OYUNDA dondurulan")
	assert(pet.act.state_t < 0.0 and pet.clip == "" and pet.lift == 0.0 and pet.jitter == 0.0, "normale döner")
	_end()


func test_waits_for_crowd_but_not_forever_and_never_without_enemy() -> void:
	var o := _owner(Vector2(53000, 30000))
	var pet: Node2D = _pet(o)
	pet.act.timer = 0.0
	for i in 60:
		assert(not pet.act.drive(0.1), "boşa kaymaz")
	pet.act._wait = 0.0
	_enemy(o.global_position + Vector2(50, 0))
	var waited: float = 0.0
	while waited < 5.0 and not pet.act.drive(0.1):
		waited += 0.1
	assert(waited > 1.0 and waited < 4.0, "tek yaratık için biraz bekler: %f" % waited)
	_end()


func test_fx_frames_directions_and_wall() -> void:
	for i in 8:
		var w: Node2D = SlideFx.spawn(get_tree(), Vector2(55000, 30000), i, SlideFx.LENGTH)
		w._process(SlideFx.HOP + 0.3)
		var u: Vector2 = SlideFx.dir_vector(i)
		var mid: Vector2 = w._ground.get_rect().get_center()
		assert(mid.dot(u) > 60.0 and absf(mid.dot(u.orthogonal())) < 25.0, "iz kayma yönünde: %d %s" % [i, str(mid)])
		var cut: float = (w._ground.material as ShaderMaterial).get_shader_parameter("kesim")
		assert(is_equal_approx(cut, SlideFx.travelled(w.t) + SlideFx.HEAD_COVER), "iz penguenin önüne geçmez")
		w._process(1.0)
		assert(w._ground.visible, "duman sürer")
		w._process(1.0)
		assert(w.is_queued_for_deletion(), "kendiliğinden biter")
	var s: Node2D = SlideFx.spawn(get_tree(), Vector2(55000, 30000), 0, 120.0)
	s._process(1.5)
	assert(is_equal_approx((s._ground.material as ShaderMaterial).get_shader_parameter("kesim"), 120.0 + SlideFx.HEAD_COVER), "engelde kesilir")
	_end()


func test_remote_puppet_slides_and_shows_smoke_without_damage() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	rp.global_position = Vector2(57000, 30000)
	var e: FakeEnemy = _enemy(rp.global_position + Vector2(80, 0))
	rp.simple_pet_act("penguen", Kayak.ACT_SLIDE, rp.global_position, float(0 * 1000 + 192))
	var sp: Node2D = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.is_puppet and sp.act.state_t >= 0.0, "kukla kayar")
	for i in 60:
		sp._process(1.0 / 60.0)
	assert(sp.global_position.x > rp.global_position.x + 100.0, "kukla yol alır")
	var fx: Array = get_tree().get_nodes_in_group("penguen_kayak").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	assert(fx.size() == 1 and fx[0]._rings.size() == 1, "duman ve isabet halkası uzakta da görünür")
	assert(e.hits == 0 and e.frozen == 0.0, "kukla hasar vermez, dondurmaz")
	_end()
