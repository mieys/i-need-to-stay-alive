extends Node

## MATTHEW REWORK (2026-10-12, madde 98): köpek gitti, kit şimşek oldu.
##   Pasif Yıldırım Hızı (hareketle %1/sn, en çok %30 hareket + saldırı hızı, dururken 5 sn'de söner; tam hızda iz sersemletir + %80 AP)
##   Q Şimşek Hücumu (köpek gerekmez), E Elektrik Topu (dokunulmaz, silahlar içeride, %200 AP + bilardo), R Yıldırım Kalkanı (parıltı).
## Kapsam: tek kaynaktaki formüller (matthew_lightning.gd), sprite sayfası sözleşmesi, player.gd mekanikleri, kukla (remote_player.gd).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const BoltScene: PackedScene = preload("res://scenes/fx_matthew_bolt.tscn")
const ML: GDScript = preload("res://scripts/matthew_lightning.gd")
const TrailScript: GDScript = preload("res://scripts/fx_matthew_trail.gd")
const MATTHEW := 3

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_fps: int = -1 ## hayalet izi testleri kareyi 60'a sabitler (iz hızı GERÇEK kare süresinden ölçer; başsızda kareler çok kısa)


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = MATTHEW
	GameManager.selected_character = int(Characters.DEFS[MATTHEW]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(3000.0, 3000.0)
	player.damage_bonus = 100.0
	player.crit_chance_bonus = -10.0 ## yetenek kritiği kapalı: hasar miktarları tam ölçülsün
	return player


func _enemy(pos: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.max_health = 600000.0
	e.health = 600000.0
	_spawned.append(e)
	return e


func _lost(e: Node2D) -> float:
	return 600000.0 - float(e.health)


func _cleanup() -> void:
	if _prev_fps >= 0:
		Engine.max_fps = _prev_fps
		_prev_fps = -1
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _phys(n: int) -> void:
	for _i in range(n):
		await get_tree().physics_frame


# ------------------------------------------------------------------ formüller

func test_momentum_formulas() -> void:
	var m: float = 0.0
	for _i in range(100):
		m = ML.step_momentum(m, true, 0.1) ## 10 sn hareket
	assert(is_equal_approx(m, 0.10), "10 sn harekette %%10: %s" % m)
	for _i in range(400):
		m = ML.step_momentum(m, true, 0.1)
	assert(is_equal_approx(m, ML.MOMENTUM_MAX), "tavan %%15: %s" % m)
	assert(ML.is_empowered(m) and ML.trail_level(m, true) == 2 and ML.trail_level(m, false) == 0, "tam hızda iz güçlenir, dururken iz yok")
	assert(ML.trail_level(0.12, true) == 1, "tavanın altında normal iz")
	var half: float = ML.step_momentum(m, false, 2.5)
	assert(is_equal_approx(half, ML.MOMENTUM_MAX * 0.5), "dururken 2,5 sn'de yarısı: %s" % half)
	assert(is_zero_approx(ML.step_momentum(m, false, 5.0)), "dururken tam bonus 5 sn'de biter")
	assert(is_equal_approx(ML.MOMENTUM_MAX, 0.15), "pasif tavanı %15 (2026-10-14)")
	assert(is_equal_approx(ML.fire_interval_mult(30), 1.0 / 1.15) and is_equal_approx(ML.fire_interval_mult(0), 1.0), "her %1 hareket hızı = %0,5 saldırı hızı")
	assert(is_equal_approx(ML.fire_interval_mult(100), 1.0 / 1.5), "%100 hareket hızı = %50 saldırı hızı")


func test_ball_and_shield_formulas() -> void:
	assert(is_equal_approx(ML.ball_damage_mult(252.0, false), 1.0), "evrimsiz hız hasarı etkilemez")
	assert(is_equal_approx(ML.ball_damage_mult(252.0, true), 1.25), "her 10 hareket hızı = +%%1: %s" % ML.ball_damage_mult(252.0, true))
	## Bilardo: fırlayanın yolundaki İLK yaratık; yolun dışındaki / arkadaki sayılmaz.
	var others: Array = [[Vector2(120, 0), 20.0, "uzak"], [Vector2(70, 4), 20.0, "yakin"], [Vector2(60, 90), 20.0, "yanda"], [Vector2(-50, 0), 20.0, "arkada"]]
	var found: Array = ML.first_on_path(Vector2.ZERO, Vector2.RIGHT, 140.0, 20.0, others)
	assert(found.size() == 2 and str(found[0]) == "yakin", "yoldaki ilk yaratık: %s" % str(found))
	assert(ML.first_on_path(Vector2.ZERO, Vector2.UP, 140.0, 20.0, others).is_empty(), "boş yolda çarpışma yok")
	assert(ML.first_on_path(Vector2.ZERO, Vector2.RIGHT, 10.0, 20.0, [[Vector2(120, 0), 20.0, "uzak"]]).is_empty(), "menzilin ötesi sayılmaz")
	var t_full: float = ML.push_travel_time(140.0, 140.0)
	var t_part: float = ML.push_travel_time(140.0, 34.0)
	assert(t_part > 0.0 and t_part < t_full and t_full < 0.6, "fırlayan yaratık yakındakine daha çabuk varır: %s / %s" % [t_part, t_full])
	## Madde 787 (2. tur): R şarjı GİDİLEN YOLDAN, tavansız: taban hızla 1 sn'lik yol = +%20 SG (r1 evrimiyle x1,5); ışınlanma sayılmaz.
	assert(is_equal_approx(ML.charge_gain(ML.GHOST_BASE_SPEED * 0.5), 0.075) and is_zero_approx(ML.charge_gain(0.0)), "şarj: yol / taban hız x %15")
	assert(is_equal_approx(ML.charge_gain(ML.GHOST_BASE_SPEED * 0.5, true), 0.1125) and is_zero_approx(ML.charge_gain(ML.GHOST_TELEPORT_DIST + 1.0)), "Yüksek Gerilim %50 hızlı, ışınlanma sayılmaz")
	assert(is_equal_approx(ML.path_charge(ML.GHOST_BASE_SPEED * 4.0), 0.6) and is_zero_approx(ML.path_charge(-5.0)), "Q yolu: ışınlanma sınırı yok, aynı oran")
	assert(is_equal_approx(ML.ult_speed_mult(0.0), 1.2) and is_equal_approx(ML.ult_speed_mult(15.0), 1.95) and is_equal_approx(ML.ult_speed_mult(-3.0), 1.2), "ulti hızı: %20 + her sn %5")
	assert(is_equal_approx(ML.ball_speed_mult(0), 1.2) and is_equal_approx(ML.ball_speed_mult(5), 1.45), "top hızı: %20 taban + çarpma başına %5")
	assert(is_equal_approx(ML.ult_visual(1.5), 0.5) and is_equal_approx(ML.ult_visual(9.0), 1.0), "görünüm +%300'de tam plazma, sonra en parlak kalır")
	assert(ML.glow_step(0.84) == 8 and ML.glow_step(1.0) == 10 and ML.glow_step(0.0) == 0, "ağ basamağı 0..10")
	assert(ML.pack_state(2, true, 7) == [2, 1, 7, -1] and ML.pack_state(0, false, 0, 5) == [0, 0, 0, 5], "ağ paketi [top, güçlenmiş, parıltı, ulti]")
	assert(ML.ult_step(false, 0.9) == -1 and ML.ult_step(true, 0.0) == 0 and ML.ult_step(true, 0.84) == 8, "ulti basamağı: kapalı -1, açık 0..10")


func test_sheets_match_the_table() -> void:
	for kind: String in ML.SHEETS:
		var cfg: Dictionary = ML.SHEETS[kind]
		var tex: Texture2D = ML.sheet_texture(kind)
		assert(tex != null, "sayfa yok: " + kind)
		var cols: int = int(cfg.get("cols", cfg["n"]))
		@warning_ignore("integer_division")
		var rows: int = (int(cfg["n"]) + cols - 1) / cols
		assert(tex.get_size() == Vector2(int(cfg["fw"]) * cols, int(cfg["fh"]) * rows), "%s sayfa boyutu tabloyla uyuşmuyor: %s" % [kind, str(tex.get_size())])
		var sf: SpriteFrames = ML.frames(kind)
		assert(sf != null and sf.get_frame_count(&"fx") == int(cfg["n"]), kind + " kare sayısı")
		assert(sf.get_animation_loop(&"fx") == bool(cfg.get("loop", false)), kind + " döngü ayarı")
	for icon: String in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon"]:
		assert(ResourceLoader.exists(str(Characters.DEFS[MATTHEW][icon])), "ikon yok: " + str(Characters.DEFS[MATTHEW][icon]))


## 2026-11-16 (kullanıcı: "matthewin tüm yıldırım efektleri hafiften parıldasın", Ateş Asası alevi gibi): her şimşek görseli
## fx_pixel_glow malzemesini taşır, kare boyu sayfanın karesiyle aynı (komşu kare haleye sızmasın). Pasif iz madde 781'den beri hayalet
## kopyalar (kendi halesi, matthew_ghost_echo.gdshader) - trail testinde.
func test_all_lightning_fx_carry_the_soft_glow() -> void:
	assert(ML.FX_GLOW > 0.0 and is_equal_approx(ML.FX_GLOW, 0.55), "Ateş Asası alevindeki parıltıyla aynı güç (madde 642)")
	for kind: String in ML.SHEETS:
		var spr: AnimatedSprite2D = ML.make_sprite(kind)
		var mat: ShaderMaterial = spr.material as ShaderMaterial
		assert(mat != null and mat.shader == ML.FX_GLOW_SHADER, kind + " parıltı malzemesi yok")
		var cfg: Dictionary = ML.SHEETS[kind]
		assert(mat.get_shader_parameter("cell_px") == Vector2(float(cfg["fw"]), float(cfg["fh"])), kind + " kare boyu")
		assert(is_equal_approx(float(mat.get_shader_parameter("glow")), ML.FX_GLOW), kind + " parıltı gücü")
		spr.free()
	assert(ML.make_sprite("impact").material == ML.make_sprite("impact").material, "aynı sayfa aynı malzemeyi paylaşır (toplu çizim)")
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var bolt: Node2D = BoltScene.instantiate()
	add_child(bolt)
	bolt.call("setup", 200.0, Color.WHITE)
	for t: Array in bolt.get("_tiles"):
		var m: ShaderMaterial = (t[0] as Sprite2D).material as ShaderMaterial
		assert(m != null and m.shader == ML.FX_GLOW_SHADER and m.get_shader_parameter("cell_px") == Vector2(float(ML.BOLT_TILE_W), float(ML.BOLT_TILE_H)), "Q şimşeği parçası parıldar")
	bolt.queue_free()


func test_bolt_fx_is_baked_tiles_laid_toward_the_target_and_frees_itself() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var bolt: Node2D = BoltScene.instantiate()
	bolt.rotation = 0.6
	add_child(bolt)
	bolt.global_position = Vector2(500.3, 400.7)
	bolt.call("setup", 180.0, Color.WHITE)
	assert(is_zero_approx(bolt.rotation), "düğüm döndürülmez, parçalar döner")
	var snapped_pos: Vector2 = (bolt.global_position / ML.WORLD_TEXEL).round() * ML.WORLD_TEXEL
	assert(bolt.global_position.distance_to(snapped_pos) < 0.01, "başlangıç texel ızgarasına oturur")
	var tiles: Array = (bolt.get("_tiles") as Array).duplicate()
	var expect_n: int = maxi(2, roundi(180.0 / ML.WORLD_TEXEL / float(ML.BOLT_TILE_LEN)))
	assert(tiles.size() == expect_n, "parça sayısı uzunluğa göre: %d / %d" % [tiles.size(), expect_n])
	assert(int(tiles[0][1]) < ML.BOLT_ROW_MID and int(tiles[tiles.size() - 1][1]) >= ML.BOLT_ROW_END, "baş ve son parça doğru satırdan")
	## Parçalar hedef doğrultusunda ve son parçanın ucu hedefe varıyor (uzunluk 180, açı 0,6 rad).
	var dir: Vector2 = Vector2.RIGHT.rotated(0.6)
	var last: Sprite2D = tiles[tiles.size() - 1][0]
	assert(is_equal_approx(last.rotation, dir.angle()), "parçalar hedefe dönük")
	var tip: Vector2 = last.position + dir * (float(ML.BOLT_TILE_LEN) * last.scale.x)
	assert(tip.distance_to(dir * 180.0) < 2.0, "şimşek hedefe varıyor: uç %s" % tip)
	var rect0: Rect2 = (tiles[0][0] as Sprite2D).region_rect
	await get_tree().create_timer(0.12).timeout
	assert(is_instance_valid(bolt) and (tiles[0][0] as Sprite2D).region_rect.position.x > rect0.position.x, "evre ilerleyince sayfada sağ sütuna kayar")
	await get_tree().create_timer(0.4).timeout
	assert(not is_instance_valid(bolt), "şimşek 6 evreden sonra kendini siler")


## Aynı konum + uzunluk iki ekranda AYNI parça dizisini seçer (ağda yalnız konum/uzunluk/açı gider).
func test_bolt_tile_choice_is_deterministic_for_remote_copies() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var rows: Array = []
	for _i in range(2):
		var bolt: Node2D = BoltScene.instantiate()
		bolt.rotation = 1.1
		add_child(bolt)
		bolt.global_position = Vector2(900.0, 700.0)
		bolt.call("setup", 260.0, Color.WHITE)
		var r: Array = []
		for t: Array in bolt.get("_tiles"):
			r.append(int(t[1]))
		rows.append(r)
		bolt.queue_free()
	assert(rows[0] == rows[1], "aynı tohum aynı parçalar: %s / %s" % [rows[0], rows[1]])


## Oyuncu kökü sahnede 0,5 ölçekli (main.tscn): dünya ofsetleri ve temas yarıçapı buna göre olmalı (testlerin geri kalanı ölçek 1 ile kurar).
func test_world_sizes_follow_the_half_scaled_player_root() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	player.scale = Vector2(0.5, 0.5)
	assert(player._matthew_body_center().is_equal_approx(player.global_position + ML.BODY_CENTER * 0.5), "gövde ortası kök ölçeğiyle çarpılır")
	## Top sayfası 17 px yarıçap, karaktere bağlı (TEXEL yerel x 0,5): temas yarıçapı görselle aynı.
	assert(absf(ML.BALL_REACH - 17.0 * ML.TEXEL * 0.5) < 0.5, "topun temas yarıçapı görsel yarıçapıyla aynı: %s" % ML.BALL_REACH)
	## Dünyada duran efektlerin pikseli = Matthew'in pikselinin dünyadaki boyu.
	var char_px: float = float(Characters.DEFS[MATTHEW]["scale"].x) * EntityScale.SIZE * 0.5
	assert(absf(ML.WORLD_TEXEL - char_px) < 0.005, "WORLD_TEXEL = Matthew pikseli: %s / %s" % [ML.WORLD_TEXEL, char_px])
	var spark: Node2D = (load("res://scenes/fx_matthew_spark.tscn") as PackedScene).instantiate()
	add_child(spark)
	_spawned.append(spark)
	assert(is_equal_approx((spark.get_child(0) as Node2D).scale.x, ML.WORLD_TEXEL), "isabet kıvılcımı dünya pikseliyle çizilir")
	_cleanup()


# ------------------------------------------------------------------ kit / pasif

func test_kit_has_no_dog_and_new_skill_ids() -> void:
	var def: Dictionary = Characters.DEFS[MATTHEW]
	assert(int(def["skill"]) == ML.Q_SKILL_ID and int(def["skill2"]) == ML.E_SKILL_ID and int(def["skill3"]) == ML.R_SKILL_ID, "Q 43 / E 50 / R 9")
	var player: Node = _make_player()
	await _phys(6)
	assert(player.get("_matthew_pet") == null and not bool(player.get("_matthew_pet_alive")), "köpek artık doğmuyor")
	assert(get_tree().get_nodes_in_group("player_ally").is_empty(), "sahnede evcil hayvan yok")
	assert(is_equal_approx(float(player._skill2_timing_for(ML.E_SKILL_ID)["duration"]), ML.BALL_DURATION), "E 3 sn")
	assert(is_equal_approx(float(player._skill2_timing_for(ML.E_SKILL_ID)["cooldown"]), ML.BALL_COOLDOWN), "E 20 sn bekleme")
	_cleanup()


func test_passive_gives_move_and_attack_speed() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	var move0: float = player.get_effective_move_speed()
	var iv0: float = player.get_attack_interval_mult()
	var over0: float = player.get_attack_speed_overflow_percent()
	## 10 sn kesintisiz hareket: %10
	player.velocity = Vector2(200.0, 0.0)
	for _i in range(100):
		player._process_matthew_lightning(0.1)
	assert(is_equal_approx(float(player._matthew_momentum), 0.10) and int(player._matthew_move_percent) == 10, "10 sn'de %%10: %s" % player._matthew_momentum)
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.10), "hareket hızı +%10")
	assert(is_equal_approx(player.get_attack_interval_mult(), iv0 / 1.05), "hareket hızı +%10 -> saldırı hızı +%5")
	for _i in range(300):
		player._process_matthew_lightning(0.1)
	assert(is_equal_approx(float(player._matthew_momentum), 0.15), "pasif tavanı %15")
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.15), "tavan: hareket hızı +%15")
	assert(is_equal_approx(player.get_attack_interval_mult(), iv0 / 1.075), "tavan: saldırı hızı +%7,5")
	assert(is_equal_approx(player.get_attack_speed_overflow_percent(), over0), "pasif saldırı hızı taşma->güç dönüşümüne girmez")
	assert(int(player.matthew_net_state()[1]) == 1, "tam hız ağa 'güçlenmiş' gider")
	## Durunca 5 sn'de söner.
	player.velocity = Vector2.ZERO
	for _i in range(25):
		player._process_matthew_lightning(0.1)
	assert(is_equal_approx(float(player._matthew_momentum), 0.075), "2,5 sn duruşta yarıya iner: %s" % player._matthew_momentum)
	for _i in range(26):
		player._process_matthew_lightning(0.1)
	assert(is_zero_approx(float(player._matthew_momentum)) and is_equal_approx(player.get_effective_move_speed(), move0), "5 sn duruşta bonus biter")
	assert(is_equal_approx(player.get_attack_interval_mult(), iv0), "saldırı hızı da geri döner")
	_cleanup()


## madde 781: pasif görseli HAYALET İZİ - gövdenin geçmiş konum/karesinden sarı silüet kopyaları + gövdeden çıkan elektrik çizgileri.
## Kopya sayısı ölçülen hızla artar; durunca kopyalar yavaşlayarak gövdeye girer; güçlenmişte vuruş noktaları kopyaların gövde ortaları.
func _ghost_owner() -> Array:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	if _prev_fps < 0:
		_prev_fps = Engine.max_fps
	Engine.max_fps = 60
	var owner_node := Node2D.new()
	add_child(owner_node)
	_spawned.append(owner_node)
	owner_node.global_position = Vector2(2000.0, 2000.0)
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load(str(Characters.DEFS[MATTHEW]["frames"])) as SpriteFrames
	spr.scale = Vector2.ONE * 1.5895
	spr.play("run_right")
	owner_node.add_child(spr)
	var trail := Node2D.new()
	trail.set_script(TrailScript)
	owner_node.add_child(trail)
	return [owner_node, trail]


func _visible_echoes(trail: Node) -> Array:
	var out: Array = []
	for e: Sprite2D in trail.get("_echoes"):
		if e.visible:
			out.append(e)
	return out


func test_ghost_trail_grows_with_speed_and_slides_in_on_stop() -> void:
	var pair: Array = _ghost_owner()
	var owner_node: Node2D = pair[0]
	var trail: Node2D = pair[1]
	assert(trail.get_index() < owner_node.get_node("AnimatedSprite2D").get_index(), "iz gövde sprite'ının ÖNÜNDE (çizimde arkasında)")
	trail.set("level", 1)
	## Taban hız (~82 birim/sn): iz YOK (kullanıcı: "hareket hızı gerçekten artmaya başlayınca çıksın").
	for _i in range(40):
		owner_node.global_position.x += ML.GHOST_BASE_SPEED / 60.0
		await get_tree().process_frame
	assert(_visible_echoes(trail).is_empty() and (trail.get("_lines") as Array).is_empty(), "taban hızda hayalet izi yok: %d" % _visible_echoes(trail).size())
	assert(TrailScript.ghost_count(1.0) == 0 and TrailScript.ghost_count(1.15) == 1 and TrailScript.ghost_count(1.5) == 5 and TrailScript.ghost_count(20.0) == ML.GHOST_MAX, "her +%10 hız bir kopya (pasif tavanı +%15 = 1)")
	## Pasif tavanı (+%15): az iz (1 kopya).
	for _i in range(40):
		owner_node.global_position.x += ML.GHOST_BASE_SPEED * 1.18 / 60.0
		await get_tree().process_frame
	var slow_n: int = _visible_echoes(trail).size()
	assert(slow_n >= 1 and slow_n <= 2, "pasif tavanında 1 kopya (kare titremesi payı 2): %d" % slow_n)
	var e0: Sprite2D = _visible_echoes(trail)[0]
	var mat: ShaderMaterial = e0.material as ShaderMaterial
	assert(mat != null and mat.shader == load("res://shaders/matthew_ghost_echo.gdshader"), "kopya hayalet shader'ı ile çizilir")
	assert(e0.position.x < 0.0, "sağa giderken kopyalar arkada (solda)")
	assert((trail.get("points") as Array).is_empty(), "normal iz vuruş noktası bırakmaz")
	## %150 hız: daha çok kopya + güçlenmiş vuruş noktaları.
	trail.set("level", 2)
	for _i in range(40):
		owner_node.global_position.x += ML.GHOST_BASE_SPEED * 1.5 / 60.0
		await get_tree().process_frame
	var fast_n: int = _visible_echoes(trail).size()
	assert(fast_n > slow_n, "hız artınca kopya artar: %d -> %d" % [slow_n, fast_n])
	assert(trail.call("live_points").size() >= 2, "güçlenmiş iz: kopyaların gövde ortaları vuruş noktası")
	assert(not (trail.get("_lines") as Array).is_empty(), "koşarken gövdeden elektrik çizgileri çıkar")
	## Dur: kopyalar yavaşlayarak gövdeye girer, sonunda gizlenir.
	var far0: float = 0.0
	for e: Sprite2D in _visible_echoes(trail):
		far0 = maxf(far0, absf(e.position.x))
	for _i in range(12):
		await get_tree().process_frame
	var far1: float = 0.0
	for e: Sprite2D in _visible_echoes(trail):
		far1 = maxf(far1, absf(e.position.x))
	assert(far1 > 0.0 and far1 < far0, "durunca kopyalar gövdeye yaklaşır ama hemen kaybolmaz: %s -> %s" % [far0, far1])
	await get_tree().create_timer(ML.GHOST_SLOW_IN_TIME + 0.1).timeout
	assert(_visible_echoes(trail).is_empty(), "girme bitince kopya kalmaz")
	assert((trail.get("_lines") as Array).is_empty(), "çizgiler de söner")
	assert(trail.call("live_points").is_empty(), "dururken vuruş noktası yok")
	_cleanup()


## madde 784 (kullanıcı: "yukarı doğru yürüyünce hız izi arkasında görünmüyor"): gövdenin altında kalan kopya gövdenin ÖNÜNE çizilir
## (yukarıdan bakışta güneydeki öndedir), alfası kısılır; yana giderken arkada kalır.
func test_ghost_below_the_body_draws_in_front() -> void:
	var pair: Array = _ghost_owner()
	var owner_node: Node2D = pair[0]
	var trail: Node2D = pair[1]
	trail.set("level", 1)
	for _i in range(40):
		owner_node.global_position.y -= ML.GHOST_BASE_SPEED * 1.5 / 60.0
		await get_tree().process_frame
	var up: Array = _visible_echoes(trail)
	assert(not up.is_empty(), "yukarı koşarken kopya var")
	for e: Sprite2D in up:
		assert(e.z_index == 1 and e.position.y > 0.0, "gövdenin altındaki kopya önde: z=%d y=%s" % [e.z_index, e.position.y])
		assert(e.self_modulate.a <= 0.55 * ML.GHOST_FRONT_ALPHA + 0.001, "öndeki kopyanın alfası kısık: %s" % e.self_modulate.a)
	for _i in range(40):
		owner_node.global_position.x += ML.GHOST_BASE_SPEED * 1.5 / 60.0
		await get_tree().process_frame
	for e: Sprite2D in _visible_echoes(trail):
		if absf(e.position.y) < 1.0:
			assert(e.z_index == 0, "yandaki kopya arkada")
	_cleanup()


func test_ghost_trail_ignores_teleports_and_hides_in_ball_form() -> void:
	var pair: Array = _ghost_owner()
	var owner_node: Node2D = pair[0]
	var trail: Node2D = pair[1]
	trail.set("level", 1)
	for _i in range(10):
		owner_node.global_position.x += 2.0
		await get_tree().process_frame
	owner_node.global_position.x += 600.0 ## ışınlanma
	await get_tree().process_frame
	for e: Sprite2D in _visible_echoes(trail):
		assert(absf(e.position.x) < 200.0, "ışınlanma çizgisi boyunca kopya çekilmez")
	(owner_node.get_node("AnimatedSprite2D") as AnimatedSprite2D).visible = false
	for _i in range(3):
		owner_node.global_position.x += 3.0
		await get_tree().process_frame
	assert(_visible_echoes(trail).is_empty(), "top formunda (gövde gizli) iz yok")
	_cleanup()


## E topu sürerken (2026-11-18 kullanıcı isteği): hayalet kopya YOK, yalnız elektrik çizgileri - topun silüetinden, taban hızda da.
func test_ball_form_trail_is_electric_lines_only() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	if _prev_fps < 0:
		_prev_fps = Engine.max_fps
	Engine.max_fps = 60
	var holder := GDScript.new() ## sahip = player.gd / remote_player.gd gibi `_matthew_ball_fx` alanı olan düğüm
	holder.source_code = "extends Node2D\nvar _matthew_ball_fx: Node2D = null\n"
	holder.reload()
	var owner_node := Node2D.new()
	owner_node.set_script(holder)
	add_child(owner_node)
	_spawned.append(owner_node)
	owner_node.global_position = Vector2(2000.0, 2000.0)
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load(str(Characters.DEFS[MATTHEW]["frames"])) as SpriteFrames
	spr.scale = Vector2.ONE * 1.5895
	spr.play("run_right")
	owner_node.add_child(spr)
	var trail := Node2D.new()
	trail.set_script(TrailScript)
	owner_node.add_child(trail)
	spr.visible = false
	var ball: Node2D = (load("res://scenes/fx_matthew_ball.tscn") as PackedScene).instantiate() as Node2D
	owner_node.add_child(ball)
	owner_node.set("_matthew_ball_fx", ball)
	trail.set("level", 1)
	for _i in range(60):
		owner_node.global_position.x += ML.GHOST_BASE_SPEED / 60.0 ## taban hız: pasifte iz yok, topta çizgi var
		await get_tree().process_frame
	assert(_visible_echoes(trail).is_empty(), "top formunda hayalet kopya yok")
	assert(not (trail.get("_lines") as Array).is_empty(), "top formunda koşarken elektrik çizgileri çıkar")
	var lines_node: Node2D = trail.get_node("SpeedLines")
	var ball_spr: AnimatedSprite2D = ball.get("_sprite")
	assert(lines_node.position.is_equal_approx(ball.position + ball_spr.position) and lines_node.scale.is_equal_approx(ball_spr.scale), "çizgiler topun sprite'ına bağlı: %s" % lines_node.position)
	assert((trail.get("_history") as Array).is_empty(), "top sürerken geçmiş tutulmaz (bitince eski yerde hayalet çakmaz)")
	## Dur: çizgiler çekilip söner.
	await get_tree().create_timer(ML.GHOST_SLOW_IN_TIME + 0.15).timeout
	assert((trail.get("_lines") as Array).is_empty(), "top durunca çizgiler söner")
	## Top biter (gövde geri görünür): taban hızda pasif izi yine kapalı.
	ball.queue_free()
	owner_node.set("_matthew_ball_fx", null)
	spr.visible = true
	for _i in range(20):
		owner_node.global_position.x += ML.GHOST_BASE_SPEED / 60.0
		await get_tree().process_frame
	assert(_visible_echoes(trail).is_empty() and (trail.get("_lines") as Array).is_empty(), "top bitince taban hızda iz yok")
	_cleanup()

func test_empowered_trail_stuns_and_damages_once_per_three_seconds() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	player._process_matthew_lightning(0.016) ## iz düğümünü kurar
	var trail: Node = player.get("_matthew_trail")
	assert(is_instance_valid(trail), "iz düğümü kuruldu")
	var e: Node2D = _enemy(player.global_position + Vector2(200.0, 0.0))
	var far: Node2D = _enemy(player.global_position + Vector2(200.0, 300.0))
	(trail.get("points") as Array).append([e.global_position + Vector2(6.0, 0.0), float(trail.get("_clock"))])
	player._matthew_trail_scan(1.0)
	assert(is_equal_approx(_lost(e), 80.0), "güçlenmiş iz %%80 AP verir: %s" % _lost(e))
	assert(bool(e.is_stunned), "güçlenmiş iz sersemletir")
	assert(is_zero_approx(_lost(far)), "ize değmeyen yaratık etkilenmez")
	player._matthew_trail_scan(1.0)
	assert(is_equal_approx(_lost(e), 80.0), "aynı yaratık 3 sn içinde ikinci kez vurulmaz")
	_cleanup()


# ------------------------------------------------------------------ Q

## madde 781: Q = atıl - vur - dön. Görüşteki en yakın hedefler sırayla (her adımda yeniden seçilir), %110 AP, atılış boyunca dokunulmaz,
## son hedeften sonra cast noktasına döner; şimşek çakmaz.
func test_q_dashes_strikes_each_target_and_returns() -> void:
	var player: Node = _make_player()
	var origin: Vector2 = player.global_position
	var a: Node2D = _enemy(origin + Vector2(90.0, 0.0))
	var b: Node2D = _enemy(origin + Vector2(0.0, 140.0))
	var dmg0: float = float(player.match_damage_taken)
	player._skill_matthew_lightning_strike()
	assert(bool(player.is_matthew_q_dashing()), "Q atılışı başladı")
	assert(player._matthew_glow_level() >= ML.Q_GLOW_LEVEL - 0.001 and int(player.matthew_net_state()[2]) >= 9, "Q boyunca sarı parıltı (ağda da)")
	assert(player.anim.material != null, "parıltı malzemesi takıldı")
	player.take_damage(50.0)
	assert(is_equal_approx(float(player.match_damage_taken), dmg0), "atılırken hasar alınmaz")
	await _phys(3)
	assert(player.global_position.distance_to(origin) > 5.0, "Matthew hedefe doğru gidiyor")
	await get_tree().create_timer(1.2).timeout
	assert(is_equal_approx(_lost(a), 110.0) and is_equal_approx(_lost(b), 110.0), "her hedef bir kez, %%110 AP: %s / %s" % [_lost(a), _lost(b)])
	assert(not bool(player.is_matthew_q_dashing()), "atılış bitti")
	assert(is_zero_approx(player._matthew_glow_level()), "atılış bitince parıltı söndü")
	assert(player.global_position.distance_to(origin) < 1.0, "cast noktasına döndü: %s" % player.global_position)
	var bolts: int = 0
	for n: Node in get_tree().current_scene.get_children():
		if n.scene_file_path == BoltScene.resource_path:
			bolts += 1
	assert(bolts == 0, "Q artık şimşek çakmaz")
	player.take_damage(50.0)
	assert(float(player.match_damage_taken) > dmg0, "atılış bitince yeniden hasar alır")
	_cleanup()


func test_q_plays_trail_sound_on_every_leg_and_hit_sound_on_every_strike() -> void:
	var player: Node = _make_player()
	var origin: Vector2 = player.global_position
	_enemy(origin + Vector2(90.0, 0.0))
	_enemy(origin + Vector2(0.0, 140.0))
	var heard: Array = []
	var catch := func(n: Node) -> void:
		if n is AudioStreamPlayer2D:
			_note_stream.call_deferred(n, heard)
	get_tree().node_added.connect(catch)
	player._skill_matthew_lightning_strike()
	await get_tree().create_timer(1.2).timeout
	get_tree().node_added.disconnect(catch)
	var trail: int = 0
	var hit: int = 0
	var swing: int = 0
	for path: String in heard:
		if (player.MATTHEW_Q_TRAIL_SOUNDS as Array).has(path):
			trail += 1
		elif path == player.MATTHEW_Q_HIT_SOUND:
			hit += 1
		elif path == player.MATTHEW_Q_SWING_SOUND:
			swing += 1
	assert(trail == 3, "iki hedefe gidis + donus = 3 citirti: %d" % trail)
	assert(hit == 2, "her vurusta bir vurus sesi: %d" % hit)
	assert(swing == 2, "her hedefe gidiste bir savurma sesi, donuste yok: %d" % swing)
	assert(player.MATTHEW_Q_SWING_SOUND != player.MATTHEW_Q_HIT_SOUND, "savurma ve yumruk ayri parca")
	_cleanup()


func _note_stream(n: Variant, into: Array) -> void:
	if is_instance_valid(n) and (n as AudioStreamPlayer2D).stream != null:
		into.append((n as AudioStreamPlayer2D).stream.resource_path)


func test_q_path_feeds_ult_charge_once() -> void:
	var player: Node = _make_player()
	await _phys(2)
	var origin: Vector2 = player.global_position
	var e: Node2D = _enemy(origin + Vector2(90.0, 0.0))
	player._skill_shield_dome()
	player._skill_matthew_lightning_strike()
	await get_tree().create_timer(1.2).timeout
	assert(not bool(player.is_matthew_q_dashing()) and player.global_position.distance_to(origin) < 1.0, "Q bitti, başa döndü")
	var leg: float = 90.0 - (float(player._matthew_enemy_radius(e)) + ML.Q_STOP_GAP)
	var expect: float = ML.path_charge(leg * 2.0)
	var got: float = float(player._matthew_ult_charge)
	assert(leg > 5.0 and got >= expect * 0.99 and got <= expect * 1.3, "Q'nun gidiş + dönüş yolu şarj biriktirir (tek sayım; çarpışma itmesi birkaç px ekler): %s / %s" % [got, expect])
	player._pop_matthew_dome(false)
	player._skill_matthew_lightning_strike()
	await get_tree().create_timer(1.2).timeout
	assert(is_zero_approx(float(player._matthew_ult_charge)), "ulti kapalıyken Q şarj biriktirmez")
	_cleanup()


func test_q_without_targets_does_not_dash() -> void:
	var player: Node = _make_player()
	player._skill_matthew_lightning_strike()
	assert(not bool(player.is_matthew_q_dashing()), "hedef yoksa atılış yok")
	_cleanup()

# ------------------------------------------------------------------ E

func test_ball_form_cuts_damage_speeds_up_and_pulls_weapons_in() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player.set_physics_process(false)
	var move0: float = player.get_effective_move_speed()
	player.health = player.max_health
	player._last_damage_taken_at_msec = 0
	var hp_a: float = player.health
	player.take_damage(50.0)
	var normal_loss: float = hp_a - player.health
	assert(normal_loss > 0.0, "form dışında hasar alınır: %s" % normal_loss)
	player._skill_matthew_ball()
	assert(bool(player._matthew_ball_active) and not player.anim.visible, "top formunda karakter sprite'ı gizli")
	assert(is_instance_valid(player.get("_matthew_ball_fx")), "top görseli kuruldu")
	assert(player.is_ghost_now() and player._vampir_weapons_absorbed(), "yaratıkların içinden geçer, silahlar içeride")
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.2), "formun başında %%20 hız bonusu: %s" % (player.get_effective_move_speed() / move0))
	var dummy: Node2D = _enemy(player.global_position + Vector2(600.0, 0.0))
	for _i in range(7):
		player._matthew_ball_damage(dummy)
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.45), "çarptıkça ek hız, tavan %%25 (toplam %%45): %s" % (player.get_effective_move_speed() / move0))
	player._process_matthew_ball(ML.BALL_HIT_SPEED_TIME + 0.01)
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.2), "yığınlar 1 sn sonra düşer, %%20 taban kalır")
	player._matthew_ball_damage(dummy)
	player._process_matthew_ball(0.5)
	player._matthew_ball_damage(dummy)
	player._process_matthew_ball(0.6)
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.25), "her yığının kendi süresi var")
	player.health = player.max_health
	player._last_damage_taken_at_msec = 0
	var hp_b: float = player.health
	player.take_damage(50.0)
	var ball_loss: float = hp_b - player.health
	assert(ball_loss > 0.0 and absf(ball_loss - normal_loss * 0.2) < 0.001, "top formunda hasar %%80 azalır, dokunulmaz değil: %s / %s" % [ball_loss, normal_loss])
	assert(int(player.matthew_net_state()[0]) == 1, "ağ durumu: top açık")
	player._end_matthew_ball()
	assert(not bool(player._matthew_ball_active) and player.anim.visible, "form bitince karakter geri görünür")
	assert(not player.is_ghost_now() and not player._vampir_weapons_absorbed(), "form bitince silahlar geri çıkar")
	assert(is_equal_approx(player.get_effective_move_speed(), move0), "hız bonusu biter")
	player.health = player.max_health
	player._last_damage_taken_at_msec = 0
	var hp_c: float = player.health
	player.take_damage(50.0)
	assert(is_equal_approx(hp_c - player.health, normal_loss), "form bitince hasar azaltma biter")
	## Geliştirmeler: çarpma hızı tavanı %40, final büyük top.
	player.apply_skill_evolution("matthew_e4", true)
	player.apply_skill_evolution("matthew_ef", true)
	player._skill_matthew_ball()
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.2), "yeni formda yığın yok, taban %%20 var")
	for _i in range(10):
		player._matthew_ball_damage(dummy)
	assert(is_equal_approx(player.get_effective_move_speed(), move0 * 1.6), "Aşırı Yük: tavan %%40 (toplam %%60): %s" % (player.get_effective_move_speed() / move0))
	assert(bool(player.get("_matthew_ball_fx").get("big")) and int(player.matthew_net_state()[0]) == 2, "Dev Küre: büyük sayfa + ağda 2")
	assert(is_equal_approx(player._matthew_ball_radius(), ML.BALL_REACH * ML.BALL_BIG_MULT), "Dev Küre: temas %50 geniş")
	player._end_matthew_ball()
	_cleanup()


func test_ball_hits_fling_and_the_flung_creature_burns_the_next() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	var center: Vector2 = player.global_position + ML.BODY_CENTER
	var a: Node2D = _enemy(center + Vector2(25.0, 0.0))
	var b: Node2D = _enemy(center + Vector2(115.0, 0.0))
	var side: Node2D = _enemy(center + Vector2(30.0, 220.0))
	player._skill_matthew_ball()
	player.velocity = Vector2(250.0, 0.0)
	var a_x0: float = a.global_position.x
	player._process_matthew_ball(0.016)
	assert(is_equal_approx(_lost(a), 200.0), "topun değdiği yaratık %%200 AP alır: %s" % _lost(a))
	assert(is_zero_approx(_lost(b)), "ikinci yaratık çarpışma ANINDA yanar, hemen değil")
	player._process_matthew_ball(0.016)
	assert(is_equal_approx(_lost(a), 200.0), "aynı yaratık 0,5 sn dolmadan tekrar vurulmaz")
	await _phys(20)
	assert(a.global_position.x > a_x0 + 20.0, "değdiği yaratık ileri fırlar: %s" % (a.global_position.x - a_x0))
	assert(is_equal_approx(_lost(b), 200.0), "fırlayanın çarptığı yaratık da %%200 AP alır: %s" % _lost(b))
	assert(is_zero_approx(_lost(side)), "yolun dışındaki yaratık etkilenmez")
	## 0,5 sn sonra aynı yaratık yeniden vurulabilir (hâlâ topa değiyorsa).
	a.global_position = center + Vector2(25.0, 0.0)
	player._process_matthew_ball(0.6)
	player._process_matthew_ball(0.016)
	assert(is_equal_approx(_lost(a), 400.0), "0,5 sn sonra tekrar vurur: %s" % _lost(a))
	player._end_matthew_ball()
	_cleanup()


func test_ball_evolutions_scale_damage_and_heal() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	player.apply_skill_evolution("matthew_e1", true)
	player.apply_skill_evolution("matthew_e3", true)
	player.max_health = 1000.0
	player.health = 400.0
	var e: Node2D = _enemy(player.global_position + ML.BODY_CENTER + Vector2(25.0, 0.0))
	player._skill_matthew_ball()
	var mult: float = ML.ball_damage_mult(player.get_effective_move_speed(), true)
	## Sayı = o anki gerçek hareket hızı (madde 787 2. turdan beri formun sabit hızı yok, çarpma yığınları); taban ~82 -> +%8.
	assert(mult > 1.0 and mult > ML.ball_damage_mult(player.get_base_move_speed() * 0.5, true), "top formundaki hızla çarpan büyür: %s" % mult)
	player._process_matthew_ball(0.016)
	assert(is_equal_approx(_lost(e), 200.0 * mult), "Hız Akımı: hasar hareket hızıyla artar: %s" % _lost(e))
	assert(player.health > 400.0, "Geri Besleme: verilen hasarın bir kısmı can olur: %s" % player.health)
	player._end_matthew_ball()
	_cleanup()


# ------------------------------------------------------------------ R

## Madde 787 (kullanıcı 2026-11-19: "dışındaki kalkan olmucak ... artık kalkan veren bir skill değil"): R "Plazma Yükü" kalkan VERMEZ
## (hasar emmez, halka yok); açılır açılmaz ulti görünümü (sarı gözler + şimşekli gövde, shader "ult"), şarj arttıkça plazma ("charge").
func test_ult_has_no_shield_and_lights_up_with_charge() -> void:
	var player: Node = _make_player()
	await _phys(2)
	var spd0: float = player.get_effective_move_speed()
	player._skill_shield_dome()
	assert(bool(player.matthew_dome_active), "R ultisi açılır")
	assert(is_equal_approx(player.get_effective_move_speed(), spd0 * ML.ULT_SPEED_MULT), "ulti açıkken %%20 toplam hareket hızı: %s -> %s" % [spd0, player.get_effective_move_speed()])
	player.set_physics_process(false)
	player._process_matthew_lightning(4.0)
	assert(is_equal_approx(player.get_effective_move_speed(), spd0 * (ML.ULT_SPEED_MULT + 4.0 * ML.ULT_SPEED_RAMP_PER_SEC)), "ulti sürdükçe hız her sn %%5 artar: %s" % (player.get_effective_move_speed() / spd0))
	player.set_physics_process(true)
	for c: Node in player.get_children():
		assert(c.scene_file_path != "res://scenes/fx_matthew_lightning_shield.tscn", "dış kalkan halkası yok")
	var mat: ShaderMaterial = player.anim.material as ShaderMaterial
	assert(mat != null and is_equal_approx(float(mat.get_shader_parameter("ult")), 1.0) and is_zero_approx(float(mat.get_shader_parameter("charge"))), "ulti görünümü açık, şarj 0")
	assert(int(player.matthew_net_state()[3]) == 0, "ağda ulti basamağı 0 (açık)")
	var hp0: float = player.health
	player.take_damage(30.0)
	assert(player.health < hp0 and bool(player.matthew_dome_active), "hasar emilmez, ulti sürer: %s -> %s" % [hp0, player.health])
	player._matthew_ult_charge = 1.5 ## +%150 -> görünüm yarı yolda (+%300 tam plazma)
	player._matthew_update_glow()
	assert(is_equal_approx(float(mat.get_shader_parameter("charge")), 0.5) and int(player.matthew_net_state()[3]) == 5, "görünüm + ağ basamağı şarjla büyür")
	## Ulti açıkken Q çalışır.
	var e: Node2D = _enemy(player.global_position + Vector2(80.0, 0.0))
	player._skill_matthew_lightning_strike()
	await get_tree().create_timer(0.5).timeout ## madde 781: Q atılıp vurur (eşzamanlı değil)
	assert(is_equal_approx(_lost(e), 110.0), "ulti açıkken Şimşek Hücumu vurur: %s" % _lost(e))
	player._pop_matthew_dome(false)
	assert(is_equal_approx(player.get_effective_move_speed(), spd0), "ulti bitince hız bonusu kalkar")
	## Q atılışından sonra Q parıltısı Q_GLOW_FADE_MSEC'te söner (madde 781, Q parıltısı); ulti görünümü ise hemen kalkar
	var after: ShaderMaterial = player.anim.material as ShaderMaterial
	assert(not bool(player.matthew_dome_active) and (after == null or is_zero_approx(float(after.get_shader_parameter("ult")))), "ulti kapanınca ulti görünümü söner")
	assert(int(player.matthew_net_state()[3]) == -1 and is_zero_approx(float(player._matthew_ult_charge)), "ağda ulti kapalı, şarj sıfır")
	await get_tree().create_timer(ML.Q_GLOW_FADE_MSEC / 1000.0 + 0.2).timeout
	assert(player.anim.material == null, "Q parıltısı da sönünce görünüm tamamen kalkar")
	_cleanup()


## Gerçek tuş basışı: aksiyonu bas, bir fizik karesi bekle (oyuncunun _physics_process'i is_action_just_pressed görür), bırak.
func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame


## Madde 787 (2. tur): ulti açıkken GİDİLEN YOL tavansız şarj biriktirir (durunca sönmez, ulti kapalıyken ve ışınlanınca birikmez);
## R'ye tekrar basmak (1 sn spam korumasıyla) o anki şarjla patlatır, süre dolunca da patlar: SG x (%400 + şarj) x kritik. Patlamada
## yakındakilere şimşek çakar, Matthew tam parlar (madde 356, ağ basamağı 10), bekleme başlar.
func test_ult_charges_while_moving_and_bursts_on_r_or_timeout() -> void:
	assert(is_equal_approx(ML.burst_damage(50.0), 200.0) and is_equal_approx(ML.burst_damage(100.0, 1.0, 3.0), 700.0), "formül: %400 + şarj")
	assert(is_equal_approx(ML.burst_damage(100.0, 1.0, 8.0), 1200.0), "şarj tavansız")
	assert(is_equal_approx(ML.burst_damage(100.0, 2.0, 1.5), 1100.0), "kritik şarjlı SG payına biner")
	var player: Node = _make_player()
	player.level = 10
	player.item_shield_max = 1000.0
	player.item_shield_hp = 1000.0
	await _phys(2)
	var near: Node2D = _enemy(player.global_position + Vector2(100.0, 0.0))
	var far: Node2D = _enemy(player.global_position + Vector2(ML.BURST_RADIUS + 60.0, 0.0))
	## Ulti kapalıyken hareket şarj biriktirmez.
	player.set_physics_process(false)
	player._process_matthew_lightning(0.016)
	player.global_position.x += 50.0
	player._process_matthew_lightning(0.016)
	player.global_position.x -= 50.0
	player._process_matthew_lightning(0.016)
	assert(is_zero_approx(float(player._matthew_ult_charge)), "ulti kapalıyken şarj yok")
	player.set_physics_process(true)
	await _press("skill3")
	assert(player.skill3_state == "active" and bool(player.matthew_dome_active), "R ultiyi açar: %s" % player.skill3_state)
	await _press("skill3")
	assert(bool(player.matthew_dome_active), "spam koruması: açılıştan hemen sonraki basış patlatmaz")
	## Taban hızla 5 sn'lik yol (ileri-geri, 10 x 40,95 birim) -> +%75; durmak şarjı söndürmez; ışınlanma (tek karede 300 birim) sayılmaz.
	player.set_physics_process(false)
	player._process_matthew_lightning(0.016)
	for i in range(10):
		player.global_position.x += ML.GHOST_BASE_SPEED * 0.5 * (1.0 if i % 2 == 0 else -1.0)
		player._process_matthew_lightning(0.016)
	player._process_matthew_lightning(2.0)
	player.global_position.x += 300.0
	player._process_matthew_lightning(0.016)
	player.global_position.x -= 300.0
	player._process_matthew_lightning(0.016)
	assert(is_equal_approx(float(player._matthew_ult_charge), 0.75), "5 sn'lik yol = +%%75 (ışınlanma hariç): %s" % player._matthew_ult_charge)
	## R'ye tekrar basınca hemen patlar: 100 x (4 + 0,75) = 475.
	player._toggle_opened_msec["skill3"] = Time.get_ticks_msec() - 2000 ## 1 sn'lik koruma geçti
	player.set_physics_process(true)
	await _press("skill3")
	assert(not bool(player.matthew_dome_active) and player.skill3_state == "cooldown", "R'ye tekrar basınca patlar, bekleme başlar: %s" % player.skill3_state)
	assert(is_equal_approx(_lost(near), 475.0), "şarjlı patlama %%475 SG: %s" % _lost(near))
	assert(is_zero_approx(_lost(far)), "yarıçap dışı vurulmaz: %s" % _lost(far))
	var bolts: int = 0
	var novas: int = 0
	for n: Node in get_tree().current_scene.get_children():
		if n.scene_file_path == BoltScene.resource_path:
			bolts += 1
		elif n.scene_file_path == "res://scenes/fx_matthew_nova.tscn":
			novas += 1
	assert(bolts == 1 and novas == 1, "patlama sayfası + yarıçaptaki yaratığa şimşek: %d / %d" % [bolts, novas])
	assert(int(player.matthew_net_state()[2]) == 10 and int(player.matthew_net_state()[3]) == -1, "patlamada tam sarı parıltı, ulti görünümü kapalı (ağda da)")
	## Süre dolunca: şarjsız patlama %400.
	player.set_physics_process(false)
	player.skill3_state = "ready"
	near.global_position = player.global_position + Vector2(100.0, 0.0) ## itmeden geri
	var before: float = _lost(near)
	player._activate_skill3()
	assert(player.skill3_state == "active" and bool(player.matthew_dome_active), "R yeniden açıldı: %s" % player.skill3_state)
	player._process_skill3(15.1)
	assert(not bool(player.matthew_dome_active) and player.skill3_state == "cooldown", "süre dolunca kapanır, bekleme başlar")
	assert(is_equal_approx(_lost(near) - before, 400.0), "süre dolunca da patlar: %s" % (_lost(near) - before))
	## Garantili kritik (çarpan 1,5 + 0,5 = 2), +%300 şarj: 100 x 7 x 2 = 1400.
	player.crit_chance_bonus = 10.0
	player.crit_damage_bonus = 0.5
	player.skill3_state = "ready"
	near.global_position = player.global_position + Vector2(100.0, 0.0)
	before = _lost(near)
	player._activate_skill3()
	player._matthew_ult_charge = 3.0
	player._process_skill3(15.1)
	assert(is_equal_approx(_lost(near) - before, 1400.0), "şarj + kritik: %s" % (_lost(near) - before))
	await get_tree().create_timer(0.3).timeout
	_cleanup()


## 2026-12-09 (kullanıcı): ulti patlaması yaratıkları 1 sn sersemletir; Matthew da 1 sn sersem durur (yürüyemez, yetenek basamaz).
func test_ult_burst_stuns_creatures_and_dazes_matthew() -> void:
	var player: Node = _make_player()
	await _phys(2)
	var near: Node2D = _enemy(player.global_position + Vector2(100.0, 0.0))
	player._skill_shield_dome()
	player._pop_matthew_dome(true, true)
	assert(bool(player.is_matthew_dazed()) and bool(player._skill_keys_blocked()), "Matthew sersem: yetenek basamaz")
	var stars: int = 0
	for c in player.get_children():
		if c.scene_file_path == "res://scenes/fx_stun_stars.tscn":
			stars += 1
	assert(stars == 1, "başında sersemlik yıldızları")
	await get_tree().create_timer(ML.BURST_STUN_DELAY + 0.1).timeout
	assert(bool(near.get("is_stunned")), "patlama yaratığı sersemletir (itmeden sonra)")
	assert(near.global_position.x > player.global_position.x + 100.5, "sersemletme itmeyi bozmaz: %s" % (near.global_position.x - player.global_position.x))
	assert(player.velocity.length() < 0.01, "sersemken yürümez")
	player.set_physics_process(false)
	for _i in range(70):
		player._process_matthew_lightning(1.0 / 60.0)
	assert(not bool(player.is_matthew_dazed()), "1 sn sonra çözülür")
	player._skill_shield_dome()
	player._pop_matthew_dome(false, true)
	assert(not bool(player.is_matthew_dazed()), "patlamadan biten ulti (ölüm vb.) sersemletmez")
	_cleanup()


func test_ball_turns_hot_while_ult_is_on() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	player.item_shield_max = 1000.0
	player.item_shield_hp = 1000.0
	player._skill_shield_dome()
	player._activate_skill2()
	var ball: Node = player._matthew_ball_fx
	assert(is_instance_valid(ball) and bool(ball.get("hot")), "ulti açıkken top sıcak (turuncu, kıvılcımlı)")
	for _i in range(30):
		ball._process(1.0 / 60.0)
	var sparks: int = 0
	for n in get_tree().current_scene.get_children():
		if n.get_script() == preload("res://scripts/fx_matthew_ground_spark.gd"):
			sparks += 1
			n.free()
	assert(sparks >= 3, "sıcak top etrafına şimşek saçar: %d" % sparks)
	player._pop_matthew_dome(false, true)
	player._process_matthew_lightning(1.0 / 60.0)
	assert(not bool(ball.get("hot")), "ulti bitince top normale döner")
	_cleanup()


## Tuş akışı: yetenekler standart skill/skill2/skill3 makinelerinden geçer (bedel, süre, bekleme, bitiş temizliği).
func test_skills_run_through_the_standard_state_machines() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	player.item_shield_max = 1000.0
	player.item_shield_hp = 1000.0
	## Q: hedef yokken de çökmez, bekleme süresine girer.
	player._activate_skill()
	assert(player.skill_state != "ready", "Q kullanıldı: %s" % player.skill_state)
	## E: 3 sn top, sonra insan formu + 20 sn bekleme.
	player._activate_skill2()
	assert(player.skill2_state == "active" and bool(player._matthew_ball_active), "E top formunu açar: %s" % player.skill2_state)
	player._process_skill2(ML.BALL_DURATION - 0.1)
	assert(bool(player._matthew_ball_active), "süre dolmadan form sürer")
	player._process_skill2(0.2)
	assert(not bool(player._matthew_ball_active) and player.anim.visible, "3 sn sonunda form biter")
	assert(player.skill2_state == "cooldown" and is_equal_approx(float(player._skill2_cooldown), ML.BALL_COOLDOWN), "E 20 sn beklemeye girer")
	## Yere düşünce form hemen kapanır (silahlar geri çıkabilsin).
	player.skill2_state = "ready"
	player._activate_skill2()
	assert(bool(player._matthew_ball_active), "E yeniden açıldı")
	player.is_downed = true
	player._process_matthew_form(0.016)
	assert(not bool(player._matthew_ball_active) and player.skill2_state == "cooldown", "düşünce top formu kapanır, bekleme başlar")
	player.is_downed = false
	## R: 15 sn ulti (Plazma Yükü), süre dolunca kapanır.
	player._activate_skill3()
	assert(player.skill3_state == "active" and bool(player.matthew_dome_active), "R ultiyi açar: %s" % player.skill3_state)
	player._process_skill3(15.1)
	assert(not bool(player.matthew_dome_active), "15 sn sonunda ulti kapanır")
	await get_tree().create_timer(0.3).timeout
	_cleanup()


# ------------------------------------------------------------------ kukla (diğer oyuncuların ekranı)

func test_remote_copy_builds_ball_trail_and_glow_from_net_state() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.global_position = Vector2(4000.0, 4000.0)
	rp.set_physics_process(false) ## kukla ağ hedefine doğru çekilmesin - hareketi test sürüyor
	rp._apply_matthew_net_state(null)
	assert(not bool(rp.get("_matthew_has_mt")), "Matthew olmayan kuklada hiçbir şey kurulmaz")
	rp._apply_matthew_net_state(ML.pack_state(2, true, 6))
	assert(int(rp.get("_matthew_ball")) == 2 and not rp.anim.visible, "kuklada top formu: sprite gizli")
	var ball: Node = rp.get("_matthew_ball_fx")
	assert(is_instance_valid(ball) and bool(ball.get("big")), "kuklada büyük top görseli")
	assert(rp.is_ghost_now(), "host'taki yaratıklar toptaki kuklanın içinden geçer")
	var mat: ShaderMaterial = rp.anim.material as ShaderMaterial
	assert(mat != null and is_equal_approx(float(mat.get_shader_parameter("level")), 0.6), "kuklada sarı parıltı")
	## Kukla hareket ettikçe kendi izini bırakır (güçlenmiş). madde 781: top formunda gövde gizli -> iz de yok; top kapanınca çizilir.
	rp._apply_matthew_net_state(ML.pack_state(0, true, 6))
	for _i in range(10):
		rp.global_position.x += 8.0
		rp._process_matthew_remote(1.0 / 60.0)
		await get_tree().process_frame
	var trail: Node = rp.get("_matthew_trail")
	assert(is_instance_valid(trail) and int(trail.get("level")) == 2, "kuklada güçlenmiş iz seviyesi")
	assert(_visible_echoes(trail).size() >= 1, "kukla kendi hareketinden hayalet kopyaları çizer: %d" % _visible_echoes(trail).size())
	## Madde 787: ulti basamağı kuklada aynı shader'ı kurar (sarı gözler + şimşek, şarjla plazma); eski 3'lü paket "ulti kapalı".
	rp._apply_matthew_net_state(ML.pack_state(0, false, 0, 8))
	var umat: ShaderMaterial = rp.anim.material as ShaderMaterial
	assert(umat != null and is_equal_approx(float(umat.get_shader_parameter("ult")), 1.0) and is_equal_approx(float(umat.get_shader_parameter("charge")), 0.8), "kuklada ulti görünümü")
	rp._apply_matthew_net_state([0, 0, 0])
	assert(rp.anim.material == null, "eski 3'lü paket ulti açmaz")
	rp._apply_matthew_net_state(ML.pack_state(0, false, 0))
	assert(int(rp.get("_matthew_ball")) == 0 and rp.anim.visible and rp.anim.material == null, "durum kapanınca kukla normale döner")
	assert(not rp.is_ghost_now(), "top bitince kukla yeniden katı")
	_cleanup()


## 2026-10-14: saldırı hızı TOPLAM hareket hızından gelir (her kaynak): kart/eşya hızı da sayılır, her %1 = %0,5; Matthew dışında etki yok; %600 sınırı korunur.
func test_attack_speed_follows_total_move_speed_from_any_source() -> void:
	var player: Node = _make_player()
	player.set_physics_process(false)
	var iv0: float = player.get_attack_interval_mult()
	var over0: float = player.get_attack_speed_overflow_percent()
	player.speed_card_percent = 0.40 ## hız kartları +%40
	player.item_speed_percent = 0.20 ## eşya +%20
	player._matthew_refresh_move_percent()
	assert(int(player._matthew_move_percent) == 60, "toplam %%60: %d" % player._matthew_move_percent)
	assert(is_equal_approx(player.get_attack_interval_mult(), iv0 / 1.30), "%%60 hareket hızı -> %%30 saldırı hızı: %s" % (iv0 / player.get_attack_interval_mult()))
	assert(is_equal_approx(player.get_attack_speed_overflow_percent(), over0), "pasifin saldırı hızı taşma->güç dönüşümüne girmez")
	## Çok büyük hız: saldırı hızı genel sınırda (%600) durur.
	player.speed_card_percent = 20.0
	player._matthew_refresh_move_percent()
	assert(is_equal_approx(1.0 / player.get_attack_interval_mult() - 1.0, GameManager.ATTACK_SPEED_CAP_PERCENT / 100.0), "toplam saldırı hızı %%600'ü aşmaz")
	player.speed_card_percent = 0.0
	player.item_speed_percent = 0.0
	player._matthew_refresh_move_percent()
	assert(int(player._matthew_move_percent) == 0 and is_equal_approx(player.get_attack_interval_mult(), iv0), "bonus kalkınca saldırı hızı geri döner")
	_cleanup()
