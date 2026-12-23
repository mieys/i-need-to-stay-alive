extends Node

## Oyuncu parçalanması (madde 901, scripts/player_gibs.gd): karakterin kendi karesi kafa/gövde/kol/bacak + şapka/halka kesilir,
## ağır öldürücü darbede DOĞRUDAN kalıcı ölümde saçılır (darbenin tersine), aynı seed = aynı saçılma, ceset gizlenir ve
## diriltmede geri gelir; kukla "gib" ile aynısını kurar (MP iki-yer).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemoteScene: PackedScene = preload("res://scenes/remote_player.tscn")
const TALON_FRAMES := "res://assets/characters/talha_frames.tres"
const LYRA_FRAMES := "res://assets/characters/buyucu_frames.tres"
const SERAPHINE_FRAMES := "res://assets/characters/melek_frames.tres"

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _sprite(frames_path: String) -> AnimatedSprite2D:
	var holder := Node2D.new()
	add_child(holder)
	_spawned.append(holder)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = load(frames_path) as SpriteFrames
	spr.animation = &"idle_down"
	holder.add_child(spr)
	return spr


func _frame_image(frames_path: String, anim: StringName, frame: int) -> Image:
	var img: Image = (load(frames_path) as SpriteFrames).get_frame_texture(anim, frame).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _gibs_under(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is PlayerGibs:
			out.append(c)
	return out


func test_heavy_hit_threshold() -> void:
	assert(PlayerGibs.should_gib(25.0, 100.0), "azami canın %25'i ağır")
	assert(PlayerGibs.should_gib(8.0, 100.0), "eşik dahil (%8, madde 927)")
	assert(not PlayerGibs.should_gib(5.0, 100.0), "hafif öldürücü darbe parçalamaz")
	assert(not PlayerGibs.should_gib(50.0, 0.0), "azami can 0: parçalamaz")
	assert(PlayerGibs.should_gib(1.0, 100.0, true), "boss öldürürse hafif darbe de parçalar")
	## madde 925: hafif darbede zar LIGHT_GIB_CHANCE altındaysa yine parçalar
	assert(PlayerGibs.should_gib(5.0, 100.0, false, 0.0), "hafif darbe + şanslı zar parçalar")
	assert(PlayerGibs.should_gib(5.0, 100.0, false, PlayerGibs.LIGHT_GIB_CHANCE - 0.01), "zar şansın hemen altında")
	assert(not PlayerGibs.should_gib(5.0, 100.0, false, PlayerGibs.LIGHT_GIB_CHANCE), "zar şansa eşit/üstü parçalamaz")
	assert(PlayerGibs.should_gib(50.0, 100.0, false, 0.99), "ağır darbe zardan bağımsız")
	assert(not PlayerGibs.should_gib(10.0, 0.0, false, 0.0), "azami can 0: zar olsa da parçalamaz")


func test_boss_kill_always_gibs() -> void:
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	var world: Node = PlayerGibs.world_parent(p)
	var before: int = _gibs_under(world).size()
	var b := BossStub.new()
	add_child(b)
	_spawned.append(b)
	b.global_position = p.global_position + Vector2(30, 0)
	p.max_health = 100.0
	p.is_dead = true
	p.call("_note_killing_blow", 2.0, b)
	p.call("_try_gib")
	var gibs := _gibs_under(world)
	assert(gibs.size() == before + 1, "boss öldürünce hafif darbede de parçalanır")
	_spawned.append(gibs[before])
	_cleanup()


class BossStub extends Node2D:
	var is_boss := true


## madde 926: dirilme hakkı yokken doğrudan kalıcı ölüm (force) hafif darbede de hep parçalar.
func test_final_death_always_gibs() -> void:
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	var world: Node = PlayerGibs.world_parent(p)
	var before: int = _gibs_under(world).size()
	p.max_health = 100.0
	p.is_dead = true
	p.call("_note_killing_blow", 1.0, null)
	p.call("_try_gib", true)
	var gibs := _gibs_under(world)
	assert(gibs.size() == before + 1, "kalıcı ölümde hafif darbe de parçalanır")
	_spawned.append(gibs[before])
	_cleanup()


func test_hat_rows_per_character() -> void:
	assert(PlayerGibs.hat_rows_of(4) == 13, "Lyra cadı şapkası")
	assert(PlayerGibs.hat_rows_of(8) == 5, "Elara bere")
	assert(PlayerGibs.hat_rows_of(9) == 8, "Flint korsan şapkası")
	assert(PlayerGibs.hat_rows_of(10) == 5, "Seraphine halka")
	assert(PlayerGibs.hat_rows_of(12) == 9, "Ulric boynuzlu başlık")
	assert(PlayerGibs.hat_rows_of(1) == 0, "Talon: şapka yok")


func test_slices_body_and_hat() -> void:
	var g := PlayerGibs.new()
	add_child(g)
	_spawned.append(g)
	var img := _frame_image(LYRA_FRAMES, &"hurt_down", 1)
	var lab: PackedInt32Array = g.call("_label", img, 24.0, float(img.get_used_rect().end.y), 13)
	var seen := {}
	for v in lab:
		if v >= 0:
			seen[v] = true
	for part in [PlayerGibs.P_HEAD, PlayerGibs.P_TORSO, PlayerGibs.P_ARM_L, PlayerGibs.P_ARM_R, PlayerGibs.P_LEG_L, PlayerGibs.P_LEG_R, PlayerGibs.P_HAT]:
		assert(seen.has(part), "parça eksik: %d" % part)
	var top: int = img.get_used_rect().position.y
	for x in img.get_width():
		var v: int = lab[top * img.get_width() + x]
		assert(v < 0 or v == PlayerGibs.P_HAT, "şapkanın tepesi şapka parçasında")
	## Şapkasız ayarda aynı pikseller kafada kalır.
	var lab0: PackedInt32Array = g.call("_label", img, 24.0, float(img.get_used_rect().end.y), 0)
	assert(not lab0.has(PlayerGibs.P_HAT), "hat_rows 0: şapka parçası yok")
	_cleanup()


func test_seraphine_halo_is_its_own_piece() -> void:
	var g := PlayerGibs.new()
	add_child(g)
	_spawned.append(g)
	var img := _frame_image(SERAPHINE_FRAMES, &"hurt_down", 1)
	var lab: PackedInt32Array = g.call("_label", img, 24.0, float(img.get_used_rect().end.y), PlayerGibs.hat_rows_of(10))
	var top: int = img.get_used_rect().position.y
	var halo := 0
	for i in lab.size():
		if lab[i] == PlayerGibs.P_HAT:
			halo += 1
			assert(floori(float(i) / img.get_width()) < top + 5, "halka yalnız tepedeki 5 satır")
	assert(halo >= 10, "halka ayrı parça (%d px)" % halo)
	_cleanup()


## Kullanıcı: "shamanın kafası ve boynuzları ayrı kopmalı" - satır kesme kafanın üst yarısını da götürüyordu; boynuz kipi 4 yönde
## kafayı (alın kayışıyla) bütün bırakır, önden/arkadan iki boynuz iki ayrı parça.
func test_ulric_horns_split_from_whole_head() -> void:
	var opts: Dictionary = PlayerGibs.opts_of(12)
	assert(bool(opts.get("horns", false)) and int(opts.get("hat_rows", 0)) == 9, "Ulric boynuz kipi")
	var g := PlayerGibs.new()
	add_child(g)
	_spawned.append(g)
	for dir in ["down", "left", "right", "up"]:
		var img := _frame_image("res://assets/characters/shaman_frames.tres", StringName("hurt_" + dir), 1)
		var lab: PackedInt32Array = g.call("_label", img, 24.0, float(img.get_used_rect().end.y), 9, true)
		var head := 0
		var horn := 0
		var horn_pieces := {}
		for v in lab:
			if v == PlayerGibs.P_HEAD:
				head += 1
			elif v == PlayerGibs.P_HAT or v >= PlayerGibs.N_PARTS:
				horn += 1
				horn_pieces[v] = true
		assert(head >= 100, "%s: kafa bütün kalır (%d px)" % [dir, head])
		assert(horn >= 20, "%s: boynuz ayrı (%d px)" % [dir, horn])
		if dir == "down" or dir == "up":
			assert(horn_pieces.size() == 2, "%s: iki boynuz iki parça (%d)" % [dir, horn_pieces.size()])
	_cleanup()


## Kullanıcı: "bağırsak parçaları ... uzun uzun henüz kopmamış organlara veya kafaya bağlı" - her parçalanmada en az bir şerit;
## gerilince organ/kafa gövdeden şerit boyundan uzağa gidemez, uçlar parçalara iğneli, aynı seed = aynı şerit (MP).
func test_intestine_strands_stay_attached_and_deterministic() -> void:
	var gs: Array = []
	for k in 2:
		var g := PlayerGibs.new()
		add_child(g)
		_spawned.append(g)
		g.call("start", _frame_image(TALON_FRAMES, &"hurt_down", 1), Vector2(24, 41), 321, PlayerGibs.Mode.HIT, Vector2.RIGHT, {"variant": 0})
		g.advance(3.0)
		gs.append(g)
	var ropes: Array = gs[0].get("_ropes")
	var ropes2: Array = gs[1].get("_ropes")
	assert(ropes.size() >= 1 and ropes.size() == ropes2.size(), "en az bir bağırsak şeridi (%d)" % ropes.size())
	for i in ropes.size():
		var r: Dictionary = ropes[i]
		var a3 := Vector3((r["a"]["p"] as Vector2).x, (r["a"]["p"] as Vector2).y, r["a"]["z"])
		var b3 := Vector3((r["b"]["p"] as Vector2).x, (r["b"]["p"] as Vector2).y, r["b"]["z"])
		assert(a3.distance_to(b3) <= float(r["len"]) + 0.5, "şerit kopmaz: uçlar arası %.1f / boy %.1f" % [a3.distance_to(b3), r["len"]])
		var pos: PackedVector3Array = r["pos"]
		assert(pos[0].is_equal_approx(a3) and pos[pos.size() - 1].is_equal_approx(b3), "uçlar parçalara iğneli")
		for q in pos:
			assert(q.z >= 0.0, "şerit yerin altına inmez")
		var pos2: PackedVector3Array = ropes2[i]["pos"]
		for j in pos.size():
			assert(pos[j].is_equal_approx(pos2[j]), "aynı seed = aynı şerit")
	_cleanup()


## Varyasyonlar (madde 908): her biri kurulur, ayakta kalan gövdeler devrilip yatar, aynı seed = aynı sonuç; seçim seed'den.
func _run_variant(v: int, frames_path: String, seed_v: int, opts := {}) -> PlayerGibs:
	var g := PlayerGibs.new()
	add_child(g)
	_spawned.append(g)
	var o: Dictionary = opts.duplicate()
	o["variant"] = v
	g.call("start", _frame_image(frames_path, &"hurt_down", 1), Vector2(24, 41), seed_v, PlayerGibs.Mode.HIT, Vector2.RIGHT, o)
	g.advance(4.0)
	return g


func test_variants_build_fall_and_repeat() -> void:
	for v in PlayerGibs.N_VARIANTS:
		var g := _run_variant(v, TALON_FRAMES, 77)
		var g2 := _run_variant(v, TALON_FRAMES, 77)
		var bodies: Array = g.get("_bodies")
		var bodies2: Array = g2.get("_bodies")
		assert(bodies.size() >= 2 and bodies.size() == bodies2.size(), "%s: parçalar (%d)" % [PlayerGibs.VARIANT_NAMES[v], bodies.size()])
		for i in bodies.size():
			assert(not bodies[i].has("topple"), "%s: ayakta kalan gövde 4 sn içinde devrilir" % PlayerGibs.VARIANT_NAMES[v])
			assert((bodies[i]["p"] as Vector2).is_equal_approx(bodies2[i]["p"]), "%s: aynı seed = aynı sonuç" % PlayerGibs.VARIANT_NAMES[v])
	_cleanup()


func test_variant_shapes() -> void:
	var kafa := _run_variant(PlayerGibs.V_KAFA, TALON_FRAMES, 5)
	var parts := {}
	for b: Dictionary in kafa.get("_bodies"):
		parts[int(b.get("part", -9))] = b
	assert(parts.has(PlayerGibs.P_HEAD) and parts.has(PlayerGibs.P_TORSO) and not parts.has(PlayerGibs.P_LEG_L), "Kafa uçar: kafa + tek parça beden")
	assert(absf(absf(float(parts[PlayerGibs.P_TORSO]["rot"])) - PI * 0.5) < 0.01, "kafasız beden yana devrilip yatar")
	var dikey := _run_variant(PlayerGibs.V_DIKEY, TALON_FRAMES, 5)
	var halves := 0
	for b: Dictionary in dikey.get("_bodies"):
		if int(b.get("part", -9)) in [PlayerGibs.P_HALF_L, PlayerGibs.P_HALF_R]:
			halves += 1
	assert(halves == 2, "Boydan ikiye: iki yarım")
	## Kullanıcı: "sağa düştükten sonra sola ışınlanıyor" - şerit devrilmiş yarımı çekmemeli: yarımlar düştükleri yanda kalır.
	for b: Dictionary in dikey.get("_bodies"):
		var part: int = int(b.get("part", -9))
		if part == PlayerGibs.P_HALF_R:
			assert((b["p"] as Vector2).x > 4.0, "sağ yarım sağda yatar (x %.1f)" % (b["p"] as Vector2).x)
		elif part == PlayerGibs.P_HALF_L:
			assert((b["p"] as Vector2).x < -4.0, "sol yarım solda yatar (x %.1f)" % (b["p"] as Vector2).x)
	var bel := _run_variant(PlayerGibs.V_BEL, TALON_FRAMES, 9)
	for b: Dictionary in bel.get("_bodies"):
		if int(b.get("part", -9)) == PlayerGibs.P_LOWER:
			assert(absf((b["p"] as Vector2).x) < 20.0 and absf((b["p"] as Vector2).y) < 2.0, "belden: bacaklar devrildiği yerde kalır")
	var kiyma := _run_variant(PlayerGibs.V_KIYMA, TALON_FRAMES, 5)
	var chunks := 0
	for b: Dictionary in kiyma.get("_bodies"):
		if int(b.get("part", -9)) >= PlayerGibs.CHUNK_BASE:
			chunks += 1
	assert(chunks >= 10, "Kıyma: çok sayıda küçük parça (%d)" % chunks)
	var lyra := _run_variant(PlayerGibs.V_KAFA_PATLAR, LYRA_FRAMES, 5, {"hat_rows": 13})
	var hat := false
	for b: Dictionary in lyra.get("_bodies"):
		hat = hat or int(b.get("part", -9)) == PlayerGibs.P_HAT
	assert(hat, "Kafa patlar: şapka yine ayrı uçar")
	var seen := {}
	var rng := RandomNumberGenerator.new()
	for s in 600:
		rng.seed = s
		seen[PlayerGibs.pick_variant(rng)] = true
	assert(seen.size() == PlayerGibs.N_VARIANTS, "her varyasyon çıkar")
	_cleanup()


## "dirilme hakkı olsa bile yüksek hasarlarda parçalanılsın": yere düşerken de parçalanır, bir kez; diriltilince beden geri.
func test_downed_heavy_hit_gibs_once() -> void:
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	var world: Node = PlayerGibs.world_parent(p)
	var before: int = _gibs_under(world).size()
	p.max_health = 100.0
	p.is_dead = true
	p.is_downed = true
	p.call("_note_killing_blow", 60.0, null)
	p.call("_try_gib")
	var gibs := _gibs_under(world)
	assert(gibs.size() == before + 1, "yere düşerken ağır darbe parçalar")
	_spawned.append(gibs[before])
	p.call("_try_gib")
	assert(_gibs_under(world).size() == before + 1, "ikinci kez parçalanmaz (darbe tek kullanımlık)")
	p.call("_restore_gibbed_body")
	assert((p.get("anim") as AnimatedSprite2D).visible, "diriltmede beden geri")
	var src: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	assert(src.contains("_spawn_floating_text(\"DÜŞTÜN!\", Color(1.0, 0.3, 0.3))\n\tcall_deferred(\"_try_gib\")"), "_go_down parçalanmayı dener")
	assert(src.count("_restore_gibbed_body()") >= 4, "_complete_revive bedeni geri açar")
	_cleanup()


## Parçalanma sesleri (madde 910): kullanıcının dosyasından kesilen klipler yüklü, havuzlar dolu, uzunlar patlama / kısalar çarpma.
func test_gore_sound_pools() -> void:
	assert(PlayerGibs.SND_BURST.size() == 10, "patlama havuzu: 15 klipten kullanıcının eledikleri (6, 9, 11, 12, 13) hariç")
	for st: AudioStream in PlayerGibs.SND_BURST:
		for n in [6, 9, 11, 12, 13]:
			assert(not st.resource_path.ends_with("gore_%02d.wav" % n), "elenen klip kullanılmaz: %d" % n)
	for st: AudioStream in PlayerGibs.SND_BURST:
		assert(st != null and st.get_length() >= 0.8, "patlama klibi uzun (%s)" % st)
	assert(PlayerGibs.SND_IMPACT.size() == 4, "çarpma / devrilme: kalanların en kısaları (5, 8, 10, 15)")
	for st: AudioStream in PlayerGibs.SND_IMPACT:
		assert(st != null and st.get_length() < 1.0, "çarpma klibi kısa (%s)" % st)


func test_dead_face_has_clot_and_pallor() -> void:
	var g := PlayerGibs.new()
	add_child(g)
	_spawned.append(g)
	g.call("start", _frame_image(TALON_FRAMES, &"hurt_down", 1), Vector2(24, 41), 5, PlayerGibs.Mode.HIT, Vector2.RIGHT, {"variant": 0})
	var head: Image = ((g.get("_bodies") as Array)[0]["texs"][0] as Texture2D).get_image()
	var clot := 0
	for y in head.get_height():
		for x in head.get_width():
			var c := head.get_pixel(x, y)
			if c.a > 0.5 and absf(c.r - PlayerGibs.CLOT.r) < 0.01 and absf(c.g - PlayerGibs.CLOT.g) < 0.01 and absf(c.b - PlayerGibs.CLOT.b) < 0.01:
				clot += 1
	assert(clot >= 1, "kopan kafanın yüzünde pıhtı")
	_cleanup()


func test_same_seed_same_scatter_and_away_from_hit() -> void:
	var a := _sprite(TALON_FRAMES)
	var b := _sprite(TALON_FRAMES)
	var ga := PlayerGibs.spawn(a, &"hurt_down", 1, 1234, Vector2(1, 0), {"variant": 0}, a.get_parent())
	var gb := PlayerGibs.spawn(b, &"hurt_down", 1, 1234, Vector2(1, 0), {"variant": 0}, b.get_parent())
	assert(ga != null and gb != null, "parçalar kuruldu")
	for g in [ga, gb]:
		g.auto_run = false
		g.advance(3.0)
	var ba: Array = ga.get("_bodies")
	var bb: Array = gb.get("_bodies")
	assert(ba.size() == bb.size() and ba.size() >= 8, "aynı parça sayısı, gövde + organlar (%d)" % ba.size())
	var sum_x := 0.0
	for i in ba.size():
		assert((ba[i]["p"] as Vector2).is_equal_approx(bb[i]["p"]), "aynı seed = aynı konum (MP)")
		sum_x += (ba[i]["p"] as Vector2).x
	assert(sum_x / ba.size() > 8.0, "parçalar darbenin tersine (+x) saçılır: ort %.1f" % (sum_x / ba.size()))
	_cleanup()


func test_spawn_sits_on_sprite_feet_and_pixel_size() -> void:
	var spr := _sprite(TALON_FRAMES)
	spr.offset = Vector2(0, -5)
	spr.scale = Vector2(2, 2)
	spr.get_parent().position = Vector2(100, 50)
	var g := PlayerGibs.spawn(spr, &"hurt_down", 1, 7, Vector2.LEFT, {}, spr.get_parent())
	var img := _frame_image(TALON_FRAMES, &"hurt_down", 1)
	var feet := Vector2(100, 50) + (Vector2(0, -5) + Vector2(24, img.get_used_rect().end.y) - Vector2(24, 24)) * 2.0
	assert(g.global_position.is_equal_approx(feet), "ayak noktası: %s / %s" % [g.global_position, feet])
	assert(g.global_scale.is_equal_approx(Vector2(2, 2)), "sanat pikseli = sprite pikseli")
	assert(g.z_index == 0 and g.z_index < PlayerGibs.CORPSE_Z, "parçalar zemin katmanında, karakterlerin ALTINDA (madde 1413): z=%d" % g.z_index)
	g.advance(20.0)
	assert(g.is_done(), "solup biter")
	_cleanup()


## Sıradaki randf() en az `floor_v` olsun diye küresel tohumu ayarlar.
func _seed_roll_above(floor_v: float) -> void:
	for s in range(1, 1000):
		seed(s)
		if randf() >= floor_v:
			seed(s)
			return
	assert(false, "uygun tohum bulunamadı")


func test_local_player_gibs_on_heavy_direct_death_and_revives() -> void:
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	var body: AnimatedSprite2D = p.get("anim")
	var world: Node = PlayerGibs.world_parent(p)
	var before: int = _gibs_under(world).size()
	assert(body.visible, "başlangıçta beden görünür")
	p.max_health = 100.0
	## Hafif darbe: parçalanma yok. Madde 925: hafif darbede LIGHT_GIB_CHANCE şansla yine parçalanır - zarın üstte kaldığı tohum seçilir.
	p.is_dead = true
	p.call("_note_killing_blow", 5.0, null)
	_seed_roll_above(PlayerGibs.LIGHT_GIB_CHANCE)
	p.call("_try_gib")
	randomize()
	assert(_gibs_under(world).size() == before and body.visible, "hafif öldürücü darbe parçalamaz")
	## Ağır darbe soldan: parçalanır, ceset gizlenir.
	var src := Node2D.new()
	add_child(src)
	_spawned.append(src)
	src.global_position = p.global_position + Vector2(-50, 0)
	p.call("_note_killing_blow", 60.0, src)
	p.call("_try_gib")
	var gibs := _gibs_under(world)
	assert(gibs.size() == before + 1, "ağır darbe: parçalar sahnede")
	gibs = gibs.slice(before)
	_spawned.append(gibs[0])
	assert(not body.visible, "ceset gizli")
	assert(not (p.get_node("Shadow") as Node2D).visible, "gölge gizli")
	assert(((gibs[0] as PlayerGibs).get("_hit_dir") as Vector2).x > 0.9, "saçılma yönü saldırgandan kurbana (+x)")
	## Madde 928: dirilene kadar parçalar yerde (solmaz).
	var held := gibs[0] as PlayerGibs
	assert(held.is_held(), "ölüyken parçalar tutulur")
	## Dükkandan diriltme: beden geri, parçalar solmaya başlar.
	p.call("revive_from_permadeath")
	assert(body.visible and (p.get_node("Shadow") as Node2D).visible, "diriltmede beden + gölge geri")
	assert(not held.is_held(), "diriltmede parçalar bırakılır")
	held.advance(2.0)
	assert(held.is_done(), "dirilince kısa sürede solar")
	_cleanup()


## Madde 928: tutulan parçalar fade_at'i geçse de solmaz; sahip silinince bırakılır.
func test_gibs_held_until_revive() -> void:
	var spr := _sprite(TALON_FRAMES)
	var g := PlayerGibs.spawn(spr, &"hurt_down", 1, 7, Vector2.LEFT, {}, spr.get_parent())
	var owner_node := Node.new()
	add_child(owner_node)
	g.hold_for(owner_node)
	g.advance(30.0)
	assert(not g.is_done() and g.call("_alpha") == 1.0, "tutulurken solmaz")
	owner_node.free()
	g._process(0.016) ## sahip yok -> bırak
	assert(not g.is_held(), "sahip silinince bırakılır")
	g.advance(2.0)
	assert(g.is_done(), "bırakılınca solar")
	_cleanup()


func test_remote_puppet_applies_gib_and_restores() -> void:
	var r: Node2D = RemoteScene.instantiate()
	add_child(r)
	_spawned.append(r)
	var body: AnimatedSprite2D = r.get("anim")
	body.sprite_frames = load(TALON_FRAMES) as SpriteFrames
	r.set("char_id", 1)
	var world: Node = PlayerGibs.world_parent(r)
	var before: int = _gibs_under(world).size()
	r.call("apply_gib", &"hurt_down", 1, 99, Vector2.UP)
	var gibs := _gibs_under(world)
	assert(gibs.size() == before + 1, "kukla da parçalanır")
	_spawned.append(gibs[before])
	assert(not body.visible, "kukla cesedi gizli")
	r.call("apply_gib", &"hurt_down", 1, 99, Vector2.UP)
	assert(_gibs_under(world).size() == before + 1, "ikinci 'gib' paketi ikinci kez parçalamaz")
	_cleanup()


## MP iki-yer: yerel oyuncu yollar, ağ dalı kuklaya uygular; ölüm başına bir kez -> güvenilir kanal.
func test_network_wiring() -> void:
	var nm: String = FileAccess.get_file_as_string("res://scripts/network_manager.gd")
	assert(nm.contains("\"gib\": true"), "gib güvenilir listede")
	assert(nm.contains("rp.apply_gib("), "ağ dalı kuklaya uygular")
	var pl: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	assert(pl.contains("send_player_vfx(multiplayer.get_unique_id(), \"gib\""), "yerel oyuncu yollar")
	assert(pl.contains("if not is_downed and not _hadime_ghost_active:\n\t\tcall_deferred(\"_try_gib\", true)"), "doğrudan kalıcı ölümde kesin (madde 926)")
	var rp: String = FileAccess.get_file_as_string("res://scripts/remote_player.gd")
	assert(rp.contains("PlayerGibs.restore_body(self, anim)"), "kukla diriltmede bedeni geri açar")
