extends Node

## Büyücü Kız yeni efektleri (2026-10-16, madde 188): Q elindeki kitap, Arcane Lanet gözü + mühür, Hortum sayfaları + çözülme,
## pasifin güçlendirilmiş mermisi. Mekanik testleri test_buyucu_slot_swap / test_buyucu_evolutions'ta; burası sadece görsel düğümler.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const FxPixelGlowScript := preload("res://scripts/fx_pixel_glow.gd")
const BounceScene: PackedScene = preload("res://scenes/fx_arcane_skull_bounce.tscn")
const TornadoScene: PackedScene = preload("res://scenes/fx_buyucu_tornado.tscn")
const ProjectileScene: PackedScene = preload("res://scenes/arcane_projectile.tscn")

var _spawned: Array = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 4
	GameManager.selected_character = 3
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(1000.0, 1000.0)
	return p


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _sheets_under(root: Node) -> Array:
	var out: Array = []
	for c in root.find_children("*", "Sprite2D", true, false):
		if c is BuyucuFxScript.Sheet:
			out.append(c)
	return out


func _world_sheets(name: String) -> Array:
	var out: Array = []
	for c in get_tree().current_scene.get_children():
		if c is BuyucuFxScript.Sheet and (c as Sprite2D).texture == BuyucuFxScript.tex(name):
			out.append(c)
	return out


## Sayfa adları/kare sayıları üretici ile aynı: doku genişliği kare sayısına tam bölünür, kareler kare boyunda (sayfa tablosu kaymasın).
func test_sheet_table_matches_textures() -> void:
	var sizes := {"lanet_eye": 16, "lanet_brand": 40, "hortum_loop": 48, "surge_wave": 128, "surge_hit": 32}
	for n in BuyucuFxScript.SHEETS:
		var t: Texture2D = BuyucuFxScript.tex(n)
		assert(t != null, "sayfa yüklenir: %s" % n)
		var count: int = int(BuyucuFxScript.SHEETS[n])
		assert(t.get_width() % count == 0, "%s: genişlik %d, %d kareye bölünür" % [n, t.get_width(), count])
		if sizes.has(n):
			assert(t.get_width() / count == int(sizes[n]), "%s kare genişliği %d" % [n, sizes[n]])


## Q (Büyü Değişimi): Lyra elindeki kitabı açar - kitaplı kareler 0,6 sn boyunca kendi idle / walk / run karelerinin yerine geçer
## (scripts/fx_mage_swap.gd, sayfa tools/gen_lyra_kitap.py); klip ve kare kopmaz, sonra asıl kareler geri gelir.
const MageSwap := preload("res://scripts/fx_mage_swap.gd")


func _swap_fx(p: Node) -> Node:
	for c in p.get_children():
		if str(c.scene_file_path).ends_with("fx_mage_swap.tscn") and not c.is_queued_for_deletion():
			return c
	return null


func test_q_book_frames_replace_and_restore() -> void:
	var p: Node = _make_player()
	p.set_physics_process(false)
	var anim: AnimatedSprite2D = p.anim
	var base: SpriteFrames = anim.sprite_frames
	for clip: String in ["idle_down", "walk_left", "run_right"]:
		anim.play(clip)
		anim.set_frame_and_progress(2, 0.4)
		p._skill_buyucu_switch_variation()
		var target: int = p.buyucu_variation_set
		var fx: Node = _swap_fx(p)
		assert(fx != null, "Q efekti karakterin çocuğu")
		assert(String(anim.animation) == clip and anim.frame == 2 and anim.is_playing(), "klip ve kare kopmaz: %s" % clip)
		assert((anim.sprite_frames.get_frame_texture(clip, 2) as AtlasTexture).atlas == MageSwap.Sheet, "kitaplı kare: %s" % clip)
		fx._process(0.4)
		var row: int = int((anim.sprite_frames.get_frame_texture(clip, 2) as AtlasTexture).region.position.y) / 48 / 3
		assert(row == 1 + target, "sayfalar yeni setin renginde: %d" % row)
		fx._process(0.3)
		assert(anim.sprite_frames == base and String(anim.animation) == clip and anim.is_playing(), "asıl kareler geri gelir: %s" % clip)
	_cleanup()


func test_q_book_keeps_other_clips_and_survives_spam() -> void:
	var p: Node = _make_player()
	p.set_physics_process(false)
	var anim: AnimatedSprite2D = p.anim
	var base: SpriteFrames = anim.sprite_frames
	for phase in 4:
		var v: SpriteFrames = MageSwap.variant(base, phase)
		for clip in base.get_animation_names():
			assert(v.get_frame_count(clip) == base.get_frame_count(clip), "kare sayısı aynı: %s" % clip)
		assert(v.get_frame_texture("hurt_down", 0) == base.get_frame_texture("hurt_down", 0), "diğer klipler aynı")
		assert(v.get_frame_texture("run_up", 0) == base.get_frame_texture("run_up", 0), "yukarı bakarken kitap yok")
	assert((base.get_frame_texture("run_right", 0) as AtlasTexture).atlas != MageSwap.Sheet, "asıl kareler değişmez")
	p._skill_buyucu_switch_variation()
	p._skill_buyucu_switch_variation()
	p._skill_buyucu_switch_variation()
	_swap_fx(p)._process(0.7)
	assert(anim.sprite_frames == base, "art arda Q'dan sonra asıl kareler")
	p._skill_buyucu_switch_variation()
	p.is_downed = true
	_swap_fx(p)._process(0.01)
	assert(anim.sprite_frames == base, "yere düşünce kitap kalkar")
	p.is_downed = false
	_cleanup()


func test_q_does_not_freeze_legs() -> void:
	var p: Node = _make_player()
	p.set_physics_process(false)
	p.anim.play("run_right")
	p.skill_state = "ready"
	p._activate_skill()
	assert(String(p.anim.animation) == "run_right", "Q koşu klibini kesmez: %s" % p.anim.animation)
	_cleanup()


## Arcane Lanet: göz uçar, varınca patlama + ayak mührü; ilk sekmede kalkış mührü; sonraki sekme büyük.
func test_lanet_eye_hop_and_impact() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var fx: Node2D = BounceScene.instantiate() as Node2D
	fx.set("hop", 2)
	get_tree().current_scene.add_child(fx)
	fx.call("setup_positions", Vector2(100, 100), Vector2(220, 130))
	var eye: Sprite2D = null
	for c in fx.get_children():
		if c is Sprite2D:
			eye = c
	assert(eye != null and eye.texture == BuyucuFxScript.tex("lanet_eye"), "lanet gözü sayfası")
	assert(is_equal_approx(eye.scale.x, BuyucuFxScript.PX * (1.0 + 0.12 * 2)), "3. sekme %%24 büyük: %.3f" % eye.scale.x)
	assert(_world_sheets("lanet_cast").is_empty(), "kalkış mührü sadece ilk sekmede")
	var mid_off: float = 0.0
	for i in 40: ## 124 birim / 600 = 0,21 sn (madde 563; başsız koşuda kare süresi değişken - zamanla bekle)
		await get_tree().create_timer(0.02).timeout
		if not is_instance_valid(fx):
			break
		if is_instance_valid(fx):
			var t: float = clampf((fx.global_position.x - 100.0) / 120.0, 0.0, 1.0)
			var line_y: float = 100.0 + 30.0 * t
			mid_off = maxf(mid_off, line_y - fx.global_position.y)
	assert(not is_instance_valid(fx), "göz hedefe varınca silinir")
	assert(mid_off > 3.0, "kavisli (yukarı şişen) yol: %.1f" % mid_off)
	await get_tree().process_frame
	assert(_world_sheets("lanet_burst").size() == 1 and _world_sheets("lanet_brand").size() == 1, "patlama + ayak mührü")
	var brand: Node2D = _world_sheets("lanet_brand")[0]
	assert(brand.global_position.y > 130.0 and is_equal_approx(brand.global_position.x, 220.0), "mühür hedefin ayağında")
	var first: Node2D = BounceScene.instantiate() as Node2D
	get_tree().current_scene.add_child(first)
	first.call("setup_positions", Vector2(0, 0), Vector2(200, 0))
	assert(_world_sheets("lanet_cast").size() == 1, "ilk sekmede kalkış mührü")
	for i in 20:
		await get_tree().create_timer(0.05).timeout
	for c in get_tree().current_scene.get_children():
		if c is BuyucuFxScript.Sheet:
			c.free()


## Madde 563: "Arcane Patlama" (E1) = Yıldız Tozu - ön + zemin sayfası TOPLAMALI, ölçek = yarıçap / DRAWN_RADIUS, zemin "Harita"nın hemen
## arkasında (haritanın üstü, yaratıkların altı), düğüm sayfa süresince yaşar. E1'de gözün çarpması küçük lanet_burst çizmez, ayak mührü
## zemin yuvasında.
func test_arcane_blast_star_dust_and_ground_slot() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var scene: Node = get_tree().current_scene
	var map_node := Node2D.new()
	map_node.name = "Harita"
	scene.add_child(map_node)
	scene.move_child(map_node, 0)
	var later := Node2D.new() ## haritadan sonra eklenmiş bir "yaratık"
	scene.add_child(later)
	var blast: Node2D = (load("res://scenes/fx_arcane_blast.tscn") as PackedScene).instantiate() as Node2D
	blast.scale = Vector2.ONE * 1.25 ## Efsunlu Büyü
	scene.add_child(blast)
	blast.global_position = Vector2(300, 200)
	await get_tree().process_frame
	var front: Array = _world_sheets("patlama_front")
	var ground: Array = _world_sheets("patlama_ground")
	assert(front.size() == 1 and ground.size() == 1, "ön + zemin sayfası: %d / %d" % [front.size(), ground.size()])
	for s in [front[0], ground[0]]:
		## Madde 739: toplamalı + hafif parıltı (fx_pixel_glow, additive) - ilk karede hazır (preload + fx_warmup), kare boyu sayfanın karesi.
		var gm: ShaderMaterial = (s as CanvasItem).material as ShaderMaterial
		assert(gm != null and gm.shader == FxPixelGlowScript.SHADER and bool(gm.get_shader_parameter("additive"))
			and FxPixelGlowScript.SHADER.code.contains("additive ? 0.0"), "toplamalı + hafif parıltı (madde 563/739)")
		var sheet_tex: Texture2D = (s as Sprite2D).texture
		assert(gm.get_shader_parameter("cell_px") == Vector2(float(sheet_tex.get_width()) / float((s as Sprite2D).hframes), float(sheet_tex.get_height())),
			"parıltı kare boyu = sayfanın bir karesi (komşu kare sızmaz)")
		assert(is_equal_approx(float(gm.get_shader_parameter("glow")), 0.55), "Ateş Asası / Matthew ile aynı parıltı gücü")
		assert(is_equal_approx((s as Node2D).scale.x, BuyucuFxScript.PX * 1.25), "ölçek PX x yarıçap oranı: %.3f" % (s as Node2D).scale.x)
		assert((s as Node2D).global_position.is_equal_approx(Vector2(300, 200)), "isabet noktasında")
	assert((front[0] as CanvasItem).z_index == FxArcaneBlast.FRONT_Z, "ön katman yaratıkların üstü")
	assert((ground[0] as CanvasItem).z_index == 0 and (ground[0] as Node).get_index() == map_node.get_index() + 1
		and (ground[0] as Node).get_index() < later.get_index(), "zemin haritanın hemen arkasında, sonradan eklenenlerin altında")
	for i in 20:
		await get_tree().create_timer(0.05).timeout
	assert(not is_instance_valid(blast) and _world_sheets("patlama_front").is_empty(), "patlama ~0,6 sn sonra silinir")
	## E1'de çarpma: lanet_burst yok, ayak mührü zemin yuvasında
	var impact := Node2D.new()
	impact.set_script(preload("res://scripts/fx_arcane_impact.gd"))
	impact.set("p0", Vector2(100, 200))
	impact.set("blast", true)
	scene.add_child(impact)
	impact.global_position = Vector2(300, 200)
	await get_tree().process_frame
	assert(_world_sheets("lanet_burst").is_empty(), "E1: küçük çarpma pufu çizilmez")
	var brand: Array = _world_sheets("lanet_brand")
	assert(brand.size() == 1 and (brand[0] as Node).get_index() == map_node.get_index() + 1, "ayak mührü zemin yuvasında")
	for c in scene.get_children():
		if c is BuyucuFxScript.Sheet:
			c.free()
	if is_instance_valid(impact):
		impact.free()
	map_node.free()
	later.free()


## Hortum: doğuş -> döngü sayfası; ömür bitince "ending" + çözülme sayfası, hasar biter, düğüm kendini siler. Uzak kopya da begin_out'la.
func test_tornado_sheets_and_unravel() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var t: Node2D = TornadoScene.instantiate() as Node2D
	get_tree().current_scene.add_child(t)
	t.call("setup", null, Vector2(500, 500), 100.0, 1.0, 1.0, 0.3, 46.0)
	var sh: Sprite2D = t.get("_sheet")
	assert(sh != null and sh.texture == BuyucuFxScript.tex("hortum_in"), "doğuş sayfası")
	assert(sh.offset == Vector2(0, -28) and is_equal_approx(sh.scale.x, BuyucuFxScript.PX), "zemin satırı düğüm orijininde")
	var ended := [false]
	t.connect("ending", func() -> void: ended[0] = true)
	for i in 8:
		await get_tree().create_timer(0.1).timeout
	assert(ended[0], "ömür (0,3 sn) bitince ending")
	assert(is_instance_valid(t) and t.get("_ending") == true, "çözülürken düğüm duruyor")
	assert(is_instance_valid(sh) and sh.texture == BuyucuFxScript.tex("hortum_out"), "çözülme sayfası")
	for i in 12:
		await get_tree().create_timer(0.1).timeout
	assert(not is_instance_valid(t), "çözülme bitince silinir")
	var remote: Node2D = TornadoScene.instantiate() as Node2D
	remote.call("mark_as_network_visual")
	get_tree().current_scene.add_child(remote)
	remote.call("begin_out")
	assert((remote.get("_sheet") as Sprite2D).texture == BuyucuFxScript.tex("hortum_out"), "uzak kopya da çözülür")
	remote.free()


## Pasif: güçlendirilmiş mermi namlu parlaması + mor iz + meta; ilk isabette mor patlama, ikinci isabette yok.
func test_surge_projectile_look() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var proj: Node2D = ProjectileScene.instantiate() as Node2D
	get_tree().current_scene.add_child(proj)
	proj.global_position = Vector2(300, 300)
	BuyucuFxScript.style_surge_projectile(proj)
	assert(proj.has_meta("buyucu_surge"), "güçlendirme işareti")
	assert(_world_sheets("surge_muzzle").size() == 1, "namlu parlaması")
	var trail: Node = null
	for c in proj.get_children():
		if c.get("width_px") != null:
			trail = c
	assert(trail != null and is_equal_approx(float(trail.get("len_px")), BuyucuFxScript.SURGE_TRAIL_LEN), "uzun mor iz")
	assert((trail.get("pal") as Array)[2] == BuyucuFxScript.ARC[2], "iz menekşe")
	proj.call("_spawn_impact")
	proj.call("_spawn_impact")
	assert(_world_sheets("surge_hit").size() == 1, "mor patlama ilk isabette bir kez")
	proj.free()
	for c in get_tree().current_scene.get_children():
		if c is BuyucuFxScript.Sheet:
			c.free()
	## Uzak kopya: EnchantFx look["surge"] aynı fonksiyonu çağırır.
	var proj2: Node2D = ProjectileScene.instantiate() as Node2D
	get_tree().current_scene.add_child(proj2)
	preload("res://scripts/enchant_fx.gd").apply_projectile_look(proj2, {"surge": true})
	assert(proj2.has_meta("buyucu_surge"), "uzak kopya da mor iz")
	proj2.free()
	for c in get_tree().current_scene.get_children():
		if c is BuyucuFxScript.Sheet:
			c.free()


func _meteor_channel_fx(p: Node) -> Node:
	for c in p.get_children():
		if str(c.scene_file_path).ends_with("fx_buyucu_meteor_channel.tscn") and not c.is_queued_for_deletion():
			return c
	return null


func _skill_ring_count() -> int:
	var n: int = 0
	for c in get_tree().current_scene.get_children():
		if c is SkillRingFx and not c.is_queued_for_deletion():
			n += 1
	return n


func test_meteor_channel_hands_only() -> void:
	var p: Node = _make_player()
	var rings: int = _skill_ring_count()
	p._skill_buyucu_meteor()
	assert(_skill_ring_count() == rings, "büyü başında yayılan halka çıkmaz")
	var fx: Node = _meteor_channel_fx(p)
	assert(fx != null, "kanal efekti karakterin çocuğu")
	var hands: Node = fx.get_node("Hands")
	assert(fx.get_child_count() == 1 and hands != null, "ayak altında çember yok, yalnız eller")
	var names: Array = []
	for s in _sheets_under(fx):
		names.append((s as Sprite2D).texture.resource_path.get_file())
	assert(names.has("r_hand_flame.png") and names.has("r_hand_draw.png"), "eldeki büyü: %s" % str(names))
	assert(p.modulate == Color.WHITE, "eski turuncu kanal rengi yok")
	p._buyucu_meteor_channel_active = false
	fx.set("duration", 0.3)
	for i in 6:
		await get_tree().create_timer(0.1).timeout
	assert(not is_instance_valid(fx), "süre bitince efekt silinir")
	p._skill_buyucu_meteor()
	fx = _meteor_channel_fx(p)
	assert(fx != null, "ikinci kanal efekti")
	p._buyucu_meteor_channel_active = false
	p.is_dead = true
	for i in 4:
		await get_tree().create_timer(0.1).timeout
	assert(not is_instance_valid(fx), "ölünce efekt silinir")
	p.is_dead = false
	_cleanup()


func test_meteor_hands_up_pose() -> void:
	var p: Node = _make_player()
	var sf: SpriteFrames = load("res://assets/characters/buyucu_frames.tres")
	for d in CharAnim.DIRECTIONS:
		assert(sf.has_animation(CharAnim.METEOR_PREFIX + d) and sf.get_frame_count(CharAnim.METEOR_PREFIX + d) == CharAnim.METEOR_HAND_Y.size(), "duran klip: " + d)
		assert(sf.has_animation(CharAnim.METEOR_WALK_PREFIX + d) and sf.get_frame_count(CharAnim.METEOR_WALK_PREFIX + d) == CharAnim.METEOR_WALK_HAND_Y.size(), "yürüyen klip: " + d)
	p.anim.sprite_frames = sf
	p.facing = "right"
	p._skill_buyucu_meteor()
	p._buyucu_meteor_spawn_timer = 999.0
	p.anim.play("idle_right")
	p._update_animation(false)
	assert(String(p.anim.animation) == "meteor_right", "dururken eller havada: " + String(p.anim.animation))
	p._update_animation(true)
	assert(String(p.anim.animation) == "meteorwalk_right", "yürürken eller havada: " + String(p.anim.animation))
	p._play_hurt_animation()
	assert(String(p.anim.animation) == "meteorwalk_right", "hasar klibi pozu bozmaz")
	assert(CharAnim.meteor_hands("meteor_down", 0).size() == 2 and CharAnim.meteor_hands("idle_down", 0).is_empty(), "el noktaları yalnız pozda")
	p._buyucu_meteor_channel_active = false
	p._update_animation(false)
	assert(String(p.anim.animation) == "idle_right", "kanal bitince eller iner: " + String(p.anim.animation))
	_cleanup()


## Meteor düşüşü: uyarı + düşen kaya, isabette patlama + hasar halkası + krater; ölçek (Efsunlu Büyü) halkayı büyütür; sonunda silinir.
func test_meteor_strike_sheets() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var m: Node2D = preload("res://scenes/fx_meteor_strike.tscn").instantiate() as Node2D
	m.scale = Vector2.ONE * 1.25
	get_tree().current_scene.add_child(m)
	m.call("setup", Vector2(400, 400))
	var tex_of := func() -> Array:
		var out: Array = []
		for s in _sheets_under(m):
			out.append((s as Sprite2D).texture.resource_path.get_file().get_basename())
		return out
	assert((tex_of.call() as Array).has("meteor_warn") and (tex_of.call() as Array).has("meteor_fall"), "uyarı + kaya")
	var rock: Sprite2D = m.get("_rock")
	assert(rock.position.y < -300.0, "kaya yukarıdan başlar: %.0f" % rock.position.y)
	for i in 12:
		await get_tree().create_timer(0.05).timeout
	var t: Array = tex_of.call()
	assert(t.has("meteor_burst") and t.has("meteor_ring") and t.has("meteor_crater") and not t.has("meteor_fall"), "isabet sayfaları: %s" % str(t))
	for i in 34:
		await get_tree().create_timer(0.1).timeout
	assert(not is_instance_valid(m), "krater bitince silinir")
