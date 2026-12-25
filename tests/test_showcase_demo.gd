extends Node

## Karakter seçimi GÖSTERİSİ (madde 1304, gerçek oyun sahnesi: madde 1314): yönetici giriş anlamı (tek kare basış, basılı tutma), oyuncunun girişi yöneticiden okuması,
## kuklanın ölmemesi, GameManager geri dönüşü (Başla'ya basıldıysa dönmez) ve harita önbelleği sıfırlama.
## Görsel / akış denetimi: tools/antrenman/gosteri_cekim.ps1 (gizli masaüstü, temas sayfası).

const DirectorScript := preload("res://scripts/showcase_director.gd")
const DummyScript := preload("res://scripts/showcase_dummy.gd")
const ShowcaseScript := preload("res://scripts/character_showcase.gd")


func test_director_press_is_one_physics_frame_and_hold_lasts() -> void:
	var d: Node = DirectorScript.new()
	add_child(d)
	d.call("_press", "skill2")
	var now: int = Engine.get_physics_frames()
	assert(not d.just_pressed(&"skill2"), "basış bu kareye değil, sonraki fizik karesine damgalanır")
	d._press_frame["skill2"] = now  ## sonraki kareyi beklemeden damgayı bu kareye çek
	assert(d.just_pressed(&"skill2"))
	assert(not d.just_pressed(&"skill"), "basılmayan tuş")
	assert(d.held(&"skill2"), "basılı tutma süresi içinde")
	assert(not d.held(&"skill3"))
	d.queue_free()


func test_player_reads_input_from_override() -> void:
	var d: Node = DirectorScript.new()
	add_child(d)
	d.spirit = "adc"
	d.pet = "slime"
	d._move = Vector2(1, 0)
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	p.set("input_override", d)
	assert(p.call("_in_move") == Vector2(1, 0))
	assert(p.call("get_spirit_id") == "adc", "ruhani seçimi GameManager yerine yöneticiden")
	d._press_frame["skill"] = Engine.get_physics_frames()
	assert(bool(p.call("_in_just", &"skill")))
	assert(not bool(p.call("_in_just", &"skill3")))
	p.set("input_override", null)
	assert(p.call("_in_move") == Input.get_vector("move_left", "move_right", "move_up", "move_down"), "override yokken gerçek Input")
	p.free()
	d.queue_free()


func test_dummy_never_dies_and_is_an_enemy() -> void:
	var k: Node2D = DummyScript.new()
	add_child(k)
	assert(k.is_in_group("enemies"))
	k.call("take_damage", 99999.0)
	assert(is_instance_valid(k) and not k.is_queued_for_deletion(), "kukla ölmez")
	assert(not bool(k.get("is_dead")))
	assert(float(k.get("health")) == float(k.get("max_health")), "can bitince dolar")
	k.call("take_damage", 50.0)
	assert(float(k.get("health")) < float(k.get("max_health")))
	k.call("apply_skill_push", Vector2.RIGHT, 40.0)  ## itme: yer değiştirmez, sarsılır
	k.queue_free()


func test_session_restores_selection_unless_run_started() -> void:
	var old_id: int = GameManager.selected_char_id
	var old_skill: int = GameManager.selected_character
	var sc: Control = ShowcaseScript.new()
	add_child(sc)
	GameManager.selected_char_id = 7
	GameManager.selected_character = 7
	sc.call("_begin_session")
	GameManager.selected_char_id = 14
	GameManager.selected_character = 14
	sc.call("_end_session")
	assert(GameManager.selected_char_id == 7 and GameManager.selected_character == 7, "gösteri kapanınca eski seçim")
	sc.call("_begin_session")
	GameManager.set_run_character(3)  ## oyuncu "Başla"ya bastı
	sc.call("_end_session")
	assert(GameManager.selected_char_id == 3, "Başla'dan sonra gösteri seçimi ezmez")
	sc.queue_free()
	GameManager.selected_char_id = old_id
	GameManager.selected_character = old_skill


func test_invalidate_map_caches_resets_search_flags() -> void:
	GameManager.get_forest_layer()
	GameManager.get_map_world_rect()
	GameManager.invalidate_map_caches()
	assert(GameManager.get("_terrain_layers_searched") == false)
	assert(GameManager.get("_map_world_rect_searched") == false)


## madde 1314: önizlemedeki gerçek oyun sahnesi (offline_root altı) çok oyunculuda da "tek oyunculu" davranır (ağ olayı yollamaz)
func test_net_active_is_false_under_offline_root() -> void:
	var old_mp: bool = NetworkManager.is_multiplayer_active
	var kok := Node2D.new()
	add_child(kok)
	var inside := Node2D.new()
	kok.add_child(inside)
	var outside := Node2D.new()
	add_child(outside)
	NetworkManager.is_multiplayer_active = true
	NetworkManager.offline_root = kok
	assert(not NetworkManager.net_active(kok), "kökün kendisi de ağdan bağımsız")
	assert(not NetworkManager.net_active(inside), "önizlemenin içi ağdan bağımsız")
	assert(NetworkManager.net_active(outside), "önizlemenin dışı çok oyunculu kalır")
	NetworkManager.offline_root = null
	assert(NetworkManager.net_active(inside))
	NetworkManager.is_multiplayer_active = false
	assert(not NetworkManager.net_active(outside))
	NetworkManager.is_multiplayer_active = old_mp
	kok.queue_free()
	outside.queue_free()


## madde 1305: harita kendi oyun alanını taşıyabilir (antrenman alanı; yoksa seçili dünya haritasının alanı sınırı kesiyordu)
func test_play_cells_of_prefers_map_meta() -> void:
	var MapFrame: GDScript = load("res://scripts/map_frame.gd")
	var h := Node2D.new()
	assert(MapFrame.play_cells_of(h) == MapFrame.play_cells())
	h.set_meta(&"oyun_alani", Rect2i(0, 0, 40, 24))
	assert(MapFrame.play_cells_of(h) == Rect2i(0, 0, 40, 24))
	h.free()


## madde 1314: gösteri oturumu lobi tuvalini ayırır (oyun sahnesi yalnız önizlemede çizilir), "gosteri" harita profilini açar;
## sahne değişmeden (scene_leaving) önce hepsi geri verilir
func test_session_masks_and_restores_on_scene_leaving() -> void:
	var MP: GDScript = load("res://scripts/map_profiles.gd")
	var real: Node = get_tree().current_scene
	var mask: int = get_tree().root.canvas_cull_mask
	var sc: Control = ShowcaseScript.new()
	add_child(sc)
	await get_tree().process_frame  ## alt görünüm root'a ertelenmiş eklenir
	var vp: SubViewport = sc.get("_vp")
	assert(vp.get_parent() == get_tree().root)
	assert(vp.world_2d == get_tree().root.world_2d, "önizleme oyunun dünyasını paylaşır (kopya değil)")
	sc.call("_begin_session")
	assert(bool(MP.showcase_on) and MP.current_id() == MP.SHOWCASE_ID)
	assert(get_tree().root.canvas_cull_mask & ShowcaseScript.WORLD_BIT == 0, "oyun sahnesi ana pencerede çizilmez")
	assert(vp.canvas_cull_mask & ShowcaseScript.WORLD_BIT != 0)
	GameManager.scene_leaving.emit()
	assert(get_tree().current_scene == real, "sahne değişmeden önce gerçek sahne")
	assert(not bool(sc.get("_session")) and not bool(MP.showcase_on))
	assert(get_tree().root.canvas_cull_mask == mask)
	sc.queue_free()
	await get_tree().process_frame
	assert(not is_instance_valid(vp) or vp.is_queued_for_deletion() or not vp.is_inside_tree(), "ekranla birlikte alt görünüm de silinir")


## madde 1311 / 1314: yetenek işlevine göre sahne. Hasar alma / kitle kontrolü / destek -> saldıran yaratık; diğerleri -> yalnız kukla.
## Bir sahnede ikisi birden olmaz; silah / evcil / ruhani yalnız kukla (savunma ruhanileri hariç)
func test_stage_plan_follows_skill_purpose() -> void:
	var S: GDScript = load("res://scripts/showcase_scenes.gd")
	var sup: Dictionary = S.stage_for(10, "skill", ["skill"])
	assert(int(sup["ally"]) == 16, "Seraphine Freya'ya destek olur (hikaye bağı)")
	assert((sup["foes"] as Dictionary).is_empty() and not bool(sup["kukla"]), "Seraphine Q: müttefik var, yaratık / kukla yok")
	assert(not (S.stage_for(10, "skill", ["skill3"])["foes"] as Dictionary).is_empty(), "Seraphine R yaratıklı")
	var oak: Dictionary = S.stage_for(2, "skill", ["skill3"])
	assert(int(oak["ally"]) == 7, "Oakley Aldric'i iyileştirir")
	var guard: Dictionary = S.stage_for(3, "skill", ["skill2"])
	assert(int(guard["ally"]) == 0 and not (guard["foes"] as Dictionary).is_empty(), "savunma: karşılık veren yaratık")
	var cc: Dictionary = S.stage_for(2, "skill", ["skill2"])
	assert(bool(cc["kukla"]) and (cc["foes"] as Dictionary).is_empty(), "kitle kontrolü kuklada görünür")
	for dmg: Array in [[1, "skill"], [3, "skill"], [16, "skill3"], [11, "skill"], [12, "skill"], [4, "skill"]]:
		var d: Dictionary = S.stage_for(int(dmg[0]), "skill", [dmg[1]])
		assert(bool(d["kukla"]) and (d["foes"] as Dictionary).is_empty(), "salt hasar yeteneği yalnız kukla: %s" % [dmg])
	for kind: String in ["weapon", "pet"]:
		var w: Dictionary = S.stage_for(1, kind, [], 0, "x")
		assert(bool(w["kukla"]) and (w["foes"] as Dictionary).is_empty(), "%s önizlemesinde saldıran yaratık yok" % kind)
	assert(bool(S.stage_for(1, "spirit", [], 0, "adc")["kukla"]))
	var refl: Dictionary = S.stage_for(1, "spirit", [], 0, "tank")
	assert(not bool(refl["kukla"]) and not (refl["foes"] as Dictionary).is_empty(), "hasar yansıtma vuran yaratıkla")
	assert(int(S.stage_for(1, "spirit", [], 0, "kalkan_bagi")["ally"]) > 0, "kalkan bağı müttefikle")
	for key: String in S.SLOTS:
		var parts: PackedStringArray = key.split(":")
		var plan: Dictionary = S.stage_for(int(parts[0]), "skill", [parts[1]], int(parts[2]) if parts.size() > 2 else 0)
		assert(not (bool(plan["kukla"]) and not (plan["foes"] as Dictionary).is_empty()), "kukla ile saldıran yaratık birlikte: " + key)
	for cid: int in S.ALLY:
		assert(int(S.ALLY[cid]) != cid and Characters.get_def(int(S.ALLY[cid])) != null)


## madde 1311 / 1314: hikaye müttefiki = oyunun uzak oyuncu kuklası (RemotePlayer). Aktarım (Aldric E çevrimdışı yolu), kalkan önce,
## ölmez, iyileşme / kalkan sayaçları; ağ işlevleri (özel hasar, altın, XP) RPC yollamaz
func test_showcase_ally_redirect_shield_floor() -> void:
	var A: GDScript = load("res://scripts/showcase_ally.gd")
	var ally: Node2D = A.create(2, Vector2(40, 30))
	add_child(ally)
	assert(ally is RemotePlayer and ally.is_in_group("remote_players") and ally.is_in_group(A.GROUP))
	assert(int(ally.get("peer_id")) == A.FAKE_PEER and ally.global_position == Vector2(40, 30))
	var prot := Node.new()
	prot.set_script(_protector_script())
	add_child(prot)
	ally.call("set_damage_redirect", prot, 0.5, 5.0)
	ally.set("item_shield_hp", 10.0)
	ally.call("take_damage", 40.0)
	assert(is_equal_approx(float(prot.get("got")), 20.0), "yarısı koruyucuya")
	assert(is_equal_approx(float(ally.get("item_shield_hp")), 0.0), "kalkan önce emer")
	assert(is_equal_approx(float(ally.get("health")), A.MAX_HP - 10.0))
	ally.call("take_damage", 9999.0)
	ally.call("take_special_damage", 9999.0, null, "lich")
	assert(float(ally.get("health")) > 0.0 and not bool(ally.get("is_dead")), "gösteride müttefik ölmez")
	ally.call("collect_gold", 5)
	ally.call("add_xp", 5.0)
	ally.call("heal", 30.0)
	ally.call("heal_shield", 12.0)
	assert(float(ally.get("healed_total")) >= 30.0 and is_equal_approx(float(ally.get("shielded_total")), 12.0))
	ally.queue_free()
	prot.queue_free()
	await get_tree().process_frame


func _protector_script() -> GDScript:
	var g := GDScript.new()
	g.source_code = "extends Node\nvar got: float = 0.0\nfunc take_redirected_damage(a: float) -> void:\n\tgot += a\n"
	g.reload()
	return g


## madde 1313: karakter önizlemesinde silah yalnız silahla çalışan yetenekte (Talon hepsi, Elara Q/R, Felix E; Lyra istisna: hiç silah yok)
func test_weapon_only_for_weapon_skills() -> void:
	var S: GDScript = load("res://scripts/showcase_scenes.gd")
	for slot: String in ["skill", "skill2", "skill3"]:
		assert(S.wants_weapon(1, slot), "Talon'un üç yeteneği de silahla")
	assert(S.wants_weapon(8, "skill") and not S.wants_weapon(8, "skill2") and S.wants_weapon(8, "skill3"))
	assert(S.wants_weapon(5, "skill2") and not S.wants_weapon(5, "skill"))
	for cid: int in [2, 4, 7, 10, 11, 17]:
		for slot: String in ["skill", "skill2", "skill3"]:
			assert(not S.wants_weapon(cid, slot))


## madde 1314: oyun başlarken (Başla = set_run_character, çok oyunculu = önce reset()) önizleme ÖNCE kapanıp geri yükler;
## başlangıcın yazdığı haklar (azami dirilme...) önizlemenin anlık görüntüsüyle ezilmez
func test_run_start_is_not_clobbered_by_preview_restore() -> void:
	var old_id: int = GameManager.selected_char_id
	var old_skill: int = GameManager.selected_character
	var sc: Control = ShowcaseScript.new()
	add_child(sc)
	sc.call("_begin_session")
	GameManager.max_revives = 77  ## önizlemedeki oyun sahnesinin kirlettiği değer
	GameManager.set_run_character(3)
	assert(not bool(sc.get("_session")), "Başla önizleme oturumunu kapatır")
	assert(GameManager.selected_char_id == 3 and GameManager.max_revives != 77, "başlangıç hakları yazıldı, ezilmedi")
	var rights: int = GameManager.max_revives
	sc.call("_end_session")
	assert(GameManager.max_revives == rights)
	sc.call("_begin_session")
	GameManager.game_time = 123.0
	GameManager.reset()
	assert(not bool(sc.get("_session")) and GameManager.game_time == 0.0, "reset() önce önizlemeyi kapatır, sonra sıfırlar")
	sc.queue_free()
	GameManager.selected_char_id = old_id
	GameManager.selected_character = old_skill


func test_mixed_character_has_dummies_and_per_slot_scene() -> void:
	var S: GDScript = load("res://scripts/showcase_scenes.gd")
	var plan: Dictionary = S.stage_for(3, "char", ["skill", "skill2", "skill3"])
	assert(bool(plan["kukla"]) and not (plan["foes"] as Dictionary).is_empty(), "karma karakter: kukla da yaratık da")
	assert(bool(S.scene_of(S.for_slot(3, "skill"))["kukla"]) and (S.scene_of(S.for_slot(3, "skill"))["foes"] as Dictionary).is_empty())
	assert(not bool(S.scene_of(S.for_slot(3, "skill2"))["kukla"]) and not (S.scene_of(S.for_slot(3, "skill2"))["foes"] as Dictionary).is_empty())
	for key: String in ["13:skill2", "15:skill2", "17:skill3"]:
		var parts: PackedStringArray = key.split(":")
		assert(bool(S.stage_for(int(parts[0]), "skill", [parts[1]])["kukla"]), "saldırı/destek olmayan yetenek yalnız kukla: " + key)


func test_forward_pattern_stops_before_target_and_never_flips() -> void:
	var d: Node = DirectorScript.new()
	add_child(d)
	var pl := Node2D.new()
	add_child(pl)
	var tgt := Node2D.new()
	add_child(tgt)
	d.player = pl
	d.dummies = [tgt]
	d._face = Vector2.RIGHT
	pl.global_position = Vector2(0, 0)
	tgt.global_position = Vector2(200, 0)
	assert((d.call("_pattern", "ileri", 3.0) as Vector2).is_equal_approx(Vector2.RIGHT), "uzaktayken hedefe yürür")
	tgt.global_position = Vector2(20, 0)
	assert(d.call("_pattern", "ileri", 3.0) == Vector2.ZERO, "yakınken durur")
	tgt.global_position = Vector2(-80, 0)
	assert(d.call("_pattern", "ileri", 3.0) == Vector2.ZERO, "hedefi geçince geri dönüp titremez")
	d.home = Vector2(10, 0)
	assert((d.call("_toward_home") as Vector2).length() < 1.0, "eve yaklaşırken yavaşlar (aşıp sağa sola gitmez)")
	d.dummies = []
	d.queue_free()
	pl.queue_free()
	tgt.queue_free()


func test_dummy_shows_status_fx_and_aims_at_chest() -> void:
	var k: Node2D = DummyScript.new()
	add_child(k)
	assert(float(k.call("get_aim_lift")) > 5.0, "kukla göğüs yüksekliği")
	k.call("apply_element", "burn", {"tick": 1.0, "dur": 3.0})
	k.call("apply_element", "poison", {"dps": 1.0, "dur": 3.0})
	k.call("apply_element", "shock", {"dur": 3.0})
	k.call("apply_element", "freeze", {"dur": 2.0})
	k.call("_sync_status_fx")
	for key: String in ["burn", "poison", "shock", "freeze"]:
		assert(is_instance_valid(k._status_fx.get(key)), "durum efekti görünür: " + key)
	assert(k.is_shocked() and k.is_burning() and k.is_poisoned())
	k.queue_free()


func test_camera_is_locked_to_the_player() -> void:
	var sc: Control = ShowcaseScript.new()
	add_child(sc)
	var m := Node2D.new()
	var p := Node2D.new()
	p.name = "Player"
	m.add_child(p)
	add_child(m)
	sc.set("_main", m)
	var cam: Camera2D = sc.get("_cam")
	for at: Vector2 in [ShowcaseScript.HOME, Vector2(0, 200), Vector2(640, 384), Vector2(70, 10)]:
		p.position = at
		sc.call("_follow_player")
		assert(cam.position.is_equal_approx(at + ShowcaseScript.CAM_LEAD), "kamera karakterle gider: %s -> %s" % [at, cam.position])
	p.position = ShowcaseScript.HOME
	sc.call("_follow_player")
	assert(cam.position.is_equal_approx(ShowcaseScript.CENTER), "yerindeyken kadraj eskisi gibi")
	sc.set("_main", null)
	m.queue_free()
	sc.queue_free()


func test_preview_map_grass_covers_view_at_play_edges() -> void:
	var h: Node = (load("res://scenes/antrenman_baked.tscn") as PackedScene).instantiate()
	var used: Rect2i = (h.get_node("Yer/Zemin Çimen") as TileMapLayer).get_used_rect()
	var ground := Rect2(Vector2(used.position) * 16.0, Vector2(used.size) * 16.0)
	var half := Vector2(200, 130)
	for corner: Vector2 in [Vector2.ZERO, Vector2(640, 384)]:
		var view := Rect2(corner + ShowcaseScript.CAM_LEAD - half, half * 2.0)
		assert(ground.encloses(view), "kenarda boşluk görünür: %s / %s" % [view, ground])
	h.free()


func test_dummy_body_reaches_the_aim_point() -> void:
	var k: Node2D = DummyScript.new()
	add_child(k)
	var shape: CollisionShape2D = null
	for c: Node in k.get_children():
		if c is CollisionShape2D:
			shape = c
	assert(shape != null and shape.shape is CapsuleShape2D, "kukla gövdesi ayaktan göğse uzanmalı")
	var chest_local: float = k.get_aim_lift() / k.scale.y
	var top: float = shape.position.y - (shape.shape as CapsuleShape2D).height * 0.5
	assert(top <= -chest_local, "göğse nişanlı mermi gövdeye değmeli (yoksa üstünden geçip arkadaki kuklaya vurur)")
	k.queue_free()


func test_combo_skills_press_their_follow_ups_in_order() -> void:
	var S: GDScript = load("res://scripts/showcase_scenes.gd")
	var presses: Callable = func(key: String) -> Array:
		var out: Array = []
		var last: float = 0.0
		for link: Array in (S.SLOTS[key] as Dictionary).get("dizi", []):
			assert(float(link[0]) > last and float(link[0]) < float(S.SLOTS[key]["sure"]), "sıra artan ve sahne süresi içinde: " + key)
			last = float(link[0])
			out.append(str(link[1]))
		return out
	assert(presses.call("18:skill") == ["skill", "skill"], "Arashi Q üç vuruş")
	assert(presses.call("18:skill2") == ["skill", "skill2", "skill", "skill2", "skill"], "Arashi takla + Q: üç hava vuruşu")
	assert(presses.call("12:skill") == ["skill"], "kaya geri çağrılır")
	assert(presses.call("12:skill3") == ["skill", "skill2"], "golemin Q ve E'si")
	assert(presses.call("13:skill3") == ["skill3"] and presses.call("17:skill") == ["skill"])


func test_bram_bulldozer_scene_has_carriable_crowd_and_stays_off_the_edge() -> void:
	var S: GDScript = load("res://scripts/showcase_scenes.gd")
	var cfg: Dictionary = S.for_slot(17, "skill2")
	var plan: Dictionary = S.stage_for(17, "skill", ["skill2"])
	assert(not bool(plan["kukla"]) and not (plan["foes"] as Dictionary).is_empty(), "kukla taşınamaz: Buldozer gerçek yaratıkla gösterilir")
	for off: Vector2 in cfg["yol"]:
		assert(Rect2(0, 0, 640, 384).grow(-60.0).has_point(ShowcaseScript.HOME + off), "yol harita kenarına yaklaşmaz: %s" % off)
	var d: Node = DirectorScript.new()
	add_child(d)
	var pl := Node2D.new()
	add_child(pl)
	d.player = pl
	d.home = ShowcaseScript.HOME
	d._cfg = cfg
	pl.global_position = ShowcaseScript.HOME + (cfg["yer"] as Vector2)
	assert((d.call("_pattern", "yol", 3.4) as Vector2).x > 0.9 and not bool(d.call("_path_done")))
	for off: Vector2 in cfg["yol"]:
		pl.global_position = ShowcaseScript.HOME + off
		d.call("_pattern", "yol", 3.4)
	assert(bool(d.call("_path_done")), "yol bitince yığın çakılır")
	assert(d.call("_pattern", "yol", 3.4) == Vector2.ZERO)
	d.queue_free()
	pl.queue_free()


func test_scene_change_keeps_living_foes_instead_of_killing_them() -> void:
	var g := GDScript.new()
	g.source_code = "extends Node2D\nvar is_dead := false\nvar max_health := 10.0\nvar health := 10.0\nfunc dismiss_without_reward() -> void:\n\tis_dead = true\n"
	g.reload()
	var f: Node2D = (load("res://scripts/showcase_foes.gd") as GDScript).new()
	f.set_physics_process(false)
	add_child(f)
	f.want = {"iskelet1": 2, "lich1": 1}
	var nodes: Array = []
	for kind: String in ["iskelet1", "iskelet1", "lich1"]:
		var n: Node2D = g.new()
		f.add_child(n)
		nodes.append(n)
		f._live.append({"node": n, "kind": kind, "hp": 10.0})
	f.call("set_scene", {"iskelet1": 8}, 5.0)
	assert(not nodes[0].is_dead and not nodes[1].is_dead, "yeni sahnede de olan yaratık yaşar")
	assert(nodes[2].is_dead, "yeni sahnede olmayan gider")
	assert(f.live().size() == 2 and is_equal_approx(nodes[0].health, 50.0) and is_equal_approx(nodes[0].max_health, 50.0), "canı yeni sahneye göre")
	nodes[0].health = 3.0
	f.call("refill")
	assert(is_equal_approx(nodes[0].health, 50.0), "her turda can tazelenir")
	f.queue_free()
