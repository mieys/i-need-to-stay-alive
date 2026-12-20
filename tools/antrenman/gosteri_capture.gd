extends SceneTree

## KARAKTER SEÇİMİ GÖSTERİSİ denetimi (madde 1304): seçim ekranı açılır, GOSTERI_PLAN ortam değişkenindeki her gösteri
## ("char:1", "weapon:1:yay", "pet:1:slime", "spirit:1:can" ... virgülle) GOSTERI_SEC saniye oynatılır; önizleme alanı 0,5 sn'de bir
## kırpılıp tek bir temas sayfasına dizilir -> tools/antrenman/out/gosteri_<n>.png. Ayrıca: en uzun kare, oyuncunun yetenek
## durumları, kuklaların aldığı vuruş sayısı, oturum kapanınca GameManager geri dönüşü ve harita önbelleği.
## Plan kısayolları: "allchars" / "allweapons" / "allpets" / "allspirits" (hepsi karakter 1 ile; karakterler kendi yetenekleriyle).
## "skill:<char>:<skill|skill2|skill3>" = tek yetenek. GOSTERI_SHOTS=0 -> görüntü alma (yalnız ölçüm). GOSTERI_MP=1 -> çok oyunculu
## lobi benzetimi (NetworkManager.is_multiplayer_active = true; gösteri yine çevrimdışı koşmalı, madde 1305). NetworkManager'da
## "_mp_audit" sözlüğü varsa (geçici denetim yaması) sonunda okuma yerlerini basar.
## Gizli masaüstünde: tools/antrenman/gosteri_cekim.ps1. Sahneler preload EDİLMEZ (-s betiği derlenirken autoload'lar yok).

const COLS := 6
const STEP_SEC := 0.5

var _out: String = ProjectSettings.globalize_path("res://").path_join("tools/antrenman/out")


func _initialize() -> void:
	## bekçi: betik hatası bir await'i sonsuza dek bekletirse süreç kapanmazdı
	create_timer(float(OS.get_environment("GOSTERI_TIMEOUT")) if OS.get_environment("GOSTERI_TIMEOUT") != "" else 240.0).timeout.connect(func() -> void:
		print("GOSTERI zaman_asimi")
		quit(1))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _crop(sc: Control) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var k: float = float(img.get_width()) / 1920.0
	var r: Rect2 = sc.get_global_rect()
	var c: Image = img.get_region(Rect2i(Rect2(r.position * k, r.size * k)))
	if OS.get_environment("GOSTERI_TAM") != "1":  ## tam boy yakın çekim için yarıya indirme
		c.resize(int(c.get_width() / 2), int(c.get_height() / 2), Image.INTERPOLATE_NEAREST)
	return c


func _sheet(shots: Array, path: String) -> void:
	if shots.is_empty():
		return
	var w: int = (shots[0] as Image).get_width()
	var h: int = (shots[0] as Image).get_height()
	var rows: int = int(ceil(shots.size() / float(COLS)))
	var sheet := Image.create(w * COLS, h * rows, false, Image.FORMAT_RGBA8)
	for i in range(shots.size()):
		var s: Image = shots[i]
		s.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(s, Rect2i(0, 0, w, h), Vector2i((i % COLS) * w, (i / COLS) * h))
	sheet.save_png(path)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	var gm: Node = root.get_node("GameManager")
	gm.set("selected_char_id", 7)
	gm.set("selected_character", 7)
	var plan_s: String = OS.get_environment("GOSTERI_PLAN")
	if plan_s == "":
		plan_s = "char:1"
	var sec: float = float(OS.get_environment("GOSTERI_SEC")) if OS.get_environment("GOSTERI_SEC") != "" else 11.0
	var shots_on: bool = OS.get_environment("GOSTERI_SHOTS") != "0"
	var nm: Node = root.get_node("NetworkManager")
	if OS.get_environment("GOSTERI_MP") == "1":
		nm.set("is_multiplayer_active", true)
		if OS.get_environment("GOSTERI_PVP") == "1":
			load("res://scripts/pvp/game_mode.gd").call("set_room_mode", "pvp")
		nm.set("lobby_players", {1: {"char_id": 1, "name": "A"}, 2: {"char_id": 3, "name": "B"}, 3: {"char_id": 5, "name": "C"}})
	var items: Array[String] = []
	for tok: String in plan_s.split(",", false):
		match tok:
			"allchars":
				for cid in load("res://scripts/characters.gd").DEFS:
					items.append("char:%d" % int(cid))
			"allskills":
				for cid in load("res://scripts/characters.gd").DEFS:
					for slot: String in ["skill", "skill2", "skill3"]:
						items.append("skill:%d:%s" % [int(cid), slot])
			"allweapons":
				for k: String in load("res://scripts/weapon_catalog.gd").KEYS:
					items.append("weapon:1:" + k)
			"allpets":
				for k: String in load("res://scripts/pet_catalog.gd").KEYS:
					items.append("pet:1:" + k)
			"allspirits":
				for k: String in load("res://scripts/spiritual_skills.gd").ORDER:
					items.append("spirit:1:" + k)
			_:
				items.append(tok)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(2)
	var gm_before: Dictionary = {}  ## lobi açıldıktan sonraki GameManager; önizleme bitince buna dönmeli
	for prop: Dictionary in gm.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			var v0: Variant = gm.get(prop["name"])
			gm_before[prop["name"]] = v0.duplicate(true) if v0 is Array or v0 is Dictionary else v0
	var desk: Node = scene.get("_desk")
	var sc: Control = desk.get("_showcase")
	var t0: int = Time.get_ticks_msec()
	while not bool(sc.call("is_ready_world")) or sc.call("demo_player") == null:
		await process_frame
		if Time.get_ticks_msec() - t0 > 60000:
			print("GOSTERI hazir_olmadi world=", sc.call("is_ready_world"))
			break
	print("GOSTERI hazir_ms=", Time.get_ticks_msec() - t0)
	var n: int = 0
	for item: String in items:
		var parts: PackedStringArray = item.split(":")
		var kind: String = parts[0]
		var cid: int = int(parts[1]) if parts.size() > 1 else 1
		var key: String = parts[2] if parts.size() > 2 else ""
		var old_main: Variant = sc.call("demo_main")
		var tb: int = Time.get_ticks_msec()
		sc.call("show_demo", cid, kind, key)
		while (sc.call("demo_main") == null or sc.call("demo_main") == old_main) and Time.get_ticks_msec() - tb < 15000:
			await process_frame
		print("GOSTERI kurulum %s ms=%d sahne=%s" % [item, Time.get_ticks_msec() - tb, current_scene.name if current_scene else "yok"])
		var p: Node = sc.call("demo_player")
		var deneme: Array = []  ## GOSTERI_YARATIK="rat1:3" -> önizlemeye GERÇEK yaratık (deneme)
		var yr: String = OS.get_environment("GOSTERI_YARATIK")
		if yr != "":
			var scenes: Dictionary = load("res://scripts/enemy_spawner.gd").SCENES
			var yp: PackedStringArray = yr.split(":")
			for i in range(int(yp[1]) if yp.size() > 1 else 1):
				var e: Node2D = (scenes[yp[0]] as PackedScene).instantiate()
				current_scene.get_tree().current_scene.add_child(e)
				e.global_position = Vector2(400 + i * 14, 200 + i * 18)
				deneme.append(e)
		var shots: Array = []
		var worst: float = 0.0
		var last: int = Time.get_ticks_usec()
		var t_start: int = Time.get_ticks_msec()
		var next_shot: int = t_start
		var hp_low: Dictionary = {}
		var states: Array = []
		var foe_max: int = 0
		var foe_dead: int = 0
		var foe_seen: Dictionary = {}
		var p_low: float = INF
		while Time.get_ticks_msec() - t_start < int(sec * 1000.0):
			await process_frame
			var now: int = Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			if (now - last) / 1000.0 > 40.0:
				print("GOSTERI uzun_kare %s t=%.1f ms=%.1f" % [item, (Time.get_ticks_msec() - t_start) / 1000.0, (now - last) / 1000.0])
			last = now
			for d: Node in sc.call("demo_dummies"):
				var hl: float = float(d.get("health")) / float(d.get("max_health"))
				hp_low[d.name] = minf(float(hp_low.get(d.name, 1.0)), hl)
			var fl: Array = sc.call("demo_foes")
			foe_max = maxi(foe_max, fl.size())
			for fe: Node in fl:
				foe_seen[fe.get_instance_id()] = true
			foe_dead = maxi(0, foe_seen.size() - fl.size())
			if is_instance_valid(p):
				p_low = minf(p_low, float(p.get("health")))
			if is_instance_valid(p):
				var wn: int = 0
				for w: Variant in p.get("owned_weapon_nodes"):
					if is_instance_valid(w):
						wn += 1
				var st: String = "%s/%s/%s s%d" % [p.get("skill_state"), p.get("skill2_state"), p.get("skill3_state"), wn]
				if states.is_empty() or states[-1].split("@")[0] != st:
					states.append("%s@%.1f" % [st, (Time.get_ticks_msec() - t_start) / 1000.0])
			if not deneme.is_empty() and Engine.get_process_frames() % 30 == 0:
				for e: Variant in deneme:
					if is_instance_valid(e):
						print("GOSTERI yaratik t=%.1f pos=%s can=%s durum=%s oyuncu_can=%s" % [(Time.get_ticks_msec() - t_start) / 1000.0,
								e.global_position, e.get("health"), e.get("_state"), p.get("health") if is_instance_valid(p) else -1])
			if OS.get_environment("GOSTERI_SILAH") == "1" and is_instance_valid(p) and Engine.get_process_frames() % 20 == 0:
				for w: Variant in p.get("owned_weapon_nodes"):
					if is_instance_valid(w):
						print("GOSTERI silah t=%.1f oyuncu=%s silah=%s ust=%s rim=%s hedef=%s vis=%s" % [(Time.get_ticks_msec() - t_start) / 1000.0,
								p.global_position, w.global_position, w.get_parent().name, w.get("_rim_active"), w.get("_target_local_offset"), w.get("_wf_vis")])
					if OS.get_environment("GOSTERI_HEDEF") == "1" and w.has_method("_get_target_enemy"):
						var tg: Node2D = w.call("_get_target_enemy") as Node2D
						var tf: Node2D = w.call("_make_facing_direction_target") as Node2D if w.get("fire_in_facing_direction") == true else null
						var near: Node2D = null
						for dd: Variant in sc.call("demo_dummies"):
							if is_instance_valid(dd) and (near == null or p.global_position.distance_to((dd as Node2D).global_position) < p.global_position.distance_to(near.global_position)):
								near = dd
						if tg != near or (tf != null and tf != near):
							print("GOSTERI hedef SAPMA %s facing=%s secilen=%s yuzyonu=%s en_yakin=%s" % [item, w.get("fire_in_facing_direction"), tg.global_position if tg != null else "yok", tf.global_position if tf != null else "-", near.global_position if near != null else "yok"])
			if shots_on and Time.get_ticks_msec() >= next_shot:
				next_shot += int(STEP_SEC * 1000.0)
				shots.append(await _crop(sc))
		var path: String = _out.path_join("gosteri_%d.png" % n) if shots_on else "-"
		if shots_on:
			_sheet(shots, path)
		var ally: Node = sc.call("demo_ally")
		print("GOSTERI %s en_uzun_ms=%.1f kukla_en_dusuk_can=%s durumlar=%s pos=%s yaratik_en_cok=%d yaratik_olen=%d muttefik=%s oyuncu_en_dusuk_can=%.0f -> %s" % [item, worst, hp_low, states,
				p.get("global_position") if is_instance_valid(p) else "yok", foe_max, foe_dead,
				("can+%.0f kalkan+%.0f aktarilan=%.0f" % [ally.get("healed_total"), ally.get("shielded_total"), ally.get("redirected_total")]) if ally != null else "-", p_low, path])
		n += 1
	var audit = nm.get("_mp_audit")
	if audit is Dictionary:
		var keys: Array = (audit as Dictionary).keys()
		keys.sort()
		for k in keys:
			print("MPDENETIM ", k, " x", audit[k])
	print("GOSTERI gm_once char=", gm.get("selected_char_id"), " skill=", gm.get("selected_character"))
	var gm_after_open: Dictionary = gm_before
	desk.call("_set_hero_mode", "story")
	await _frames(3)
	print("GOSTERI gm_sonra char=", gm.get("selected_char_id"), " skill=", gm.get("selected_character"),
			" terrain_arandi=", gm.get("_terrain_layers_searched"), " rect_arandi=", gm.get("_map_world_rect_searched"),
			" sahnede_kalan_node2d=", scene.get_children().filter(func(c: Node) -> bool: return c is Node2D).size(),
			" kokte_main=", root.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("Main")).size(),
			" current=", current_scene.name if current_scene else "yok", " kok_maske=", root.canvas_cull_mask)
	var diff: Array = []
	for k: String in gm_after_open:
		var v1: Variant = gm.get(k)
		if typeof(v1) != typeof(gm_after_open[k]) or v1 != gm_after_open[k]:
			diff.append(k)
	print("GOSTERI gm_fark=", diff)
	quit(0)
