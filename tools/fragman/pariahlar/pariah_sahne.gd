extends SceneTree

const EKRAN := Vector2(1920, 1080)
const YAKINLIK := 5.0
const OYUNCU_EKRAN := Vector2(640, 610)
const KARE_US := 1000000.0 / 30.0
const EN_UZUN_SN := 14.0
const KUYRUK_SN := 0.5
const GIZLI_BETIK := ["damage_numbers.gd", "gold_gain_popup.gd", "floating_text.gd", "chat_bubble.gd", "overhead_bar.gd", "fear_emote.gd"]

var _out: String = OS.get_environment("PS_DIR")
var _gm: Node = null
var _main: Node = null
var _p: Node2D = null
var _cam: Camera2D = null
var _gizli: Array = []
var _is: Array = []
var _rec: AudioEffectRecord = null


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		paused = false
		await process_frame


func _run() -> void:
	await process_frame
	var sahneler: GDScript = load("res://tools/fragman/pariahlar/sahneler.gd")
	var only: PackedStringArray = OS.get_environment("PS_ONLY").split(",", false)
	RenderingServer.frame_pre_draw.connect(_cizim_oncesi)
	node_added.connect(_eklendi)
	for id: int in sahneler.SIRA:
		if only.is_empty() or only.has(str(id)):
			await _sahne(id, sahneler.SAHNE[id], sahneler.YARATIK)
	print("BITTI")
	quit()


func _cizim_oncesi() -> void:
	for n: Variant in _gizli:
		if is_instance_valid(n):
			(n as CanvasItem).visible = false


func _eklendi(n: Node) -> void:
	var sc: Variant = n.get_script()
	if sc != null and n is CanvasItem and str((sc as Script).resource_path).get_file() in GIZLI_BETIK:
		_gizli.append(n)


func _ac(id: int, s: Dictionary) -> bool:
	_gizli.clear()
	_gm = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_map", s["harita"])
	_gm.set("selected_char_id", id)
	_gm.set("selected_character", load("res://scripts/characters.gd").get_def(id).get("skill", 1))
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(3)
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	if current_scene == null or current_scene.name != "Main":
		return false
	_main = current_scene
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(EKRAN))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	await _frames(70)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = _main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	_gm.set("team_xp_needed", 1.0e12)
	await _frames(40)
	_p = _main.get_node("Player")
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", s["saat"])
		atmo.call("debug_set_weather", int(s.get("hava", 0)))
		atmo.call("debug_set_time_scale", 0.0)
	return true


func _temizle() -> void:
	var sp: Node = _main.get_node_or_null("EnemySpawner")
	if sp:
		sp.set("_spawn_timer", 1.0e9)
	for e in get_nodes_in_group("enemies"):
		if not e.has_meta(&"pariah"):
			e.queue_free()


func _arayuz_gizle() -> void:
	for nm in ["HouseInterior", "TravelingMerchant"]:
		var h: Node = _main.get_node_or_null(nm)
		if h:
			h.set_process(false)
	for n in root.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if not cl.has_meta("kk_ui") and (cl.name == "HUD" or cl.layer >= 5) and cl.name != "VignetteOverlay":
			cl.visible = false
			cl.offset = Vector2(100000, 100000)
	for n in _main.find_children("*", "Label", true, false):
		if _dunyada(n) and not _gizli.has(n):
			_gizli.append(n)
	for nm in ["NameLabel", "OverheadBar", "DownedTimerLabel"]:
		var n: Node = _p.get_node_or_null(nm)
		if n is CanvasItem and not _gizli.has(n):
			_gizli.append(n)


func _dunyada(n: Node) -> bool:
	var q: Node = n.get_parent()
	while q != null:
		if q is CanvasLayer:
			return false
		q = q.get_parent()
	return true


func _silahlar(keys: Array) -> void:
	while not (_gm.get("owned_weapons") as Array).is_empty():
		if (_p.call("take_weapon_for_stand", 0) as Dictionary).is_empty():
			print("UYARI silah alinamadi")
			break
	var defs: GDScript = load("res://scripts/enchant_defs.gd")
	for k: String in keys:
		_p.call("return_weapon_from_stand", defs.new_weapon_entry(k, 1, 0))


func _sahne(id: int, s: Dictionary, yaratik: Dictionary) -> void:
	if not await _ac(id, s):
		print("UYARI acilamadi ", id)
		return
	TranslationServer.set_locale("en")
	load("res://scripts/localization.gd").call("apply", "en")
	var yer: Vector2 = s["yer"]
	_temizle()
	_p.set("level", 20)
	_p.global_position = yer
	_p.reset_physics_interpolation()
	_silahlar(s.get("silah", []))
	_cam = Camera2D.new()
	_cam.zoom = Vector2.ONE * YAKINLIK
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.position = yer + (EKRAN * 0.5 - (s.get("ekran", OYUNCU_EKRAN) as Vector2)) / YAKINLIK
	_main.add_child(_cam)
	_cam.make_current()
	_arayuz_gizle()
	var suru: Node2D = load("res://tools/fragman/pariahlar/suru.gd").new()
	suru.merkez = yer
	suru.oyuncu = _p
	suru.turler = s.get("yaratik", yaratik[s["harita"]])
	suru.can = float(s.get("can", 3.0))
	_main.add_child(suru)
	var yon: Node = load("res://tools/fragman/pariahlar/yonetmen.gd").new()
	yon.char_id = id
	yon.slots = s.get("sirala", ["skill", "skill2", "skill3"])
	yon.sureler = s.get("sure", {})
	yon.hareketler = s.get("hareket", {})
	yon.home = yer
	yon.foes = suru
	if int(s.get("dost", 0)) > 0:
		var ally: Node2D = load("res://scripts/showcase_ally.gd").create(int(s["dost"]), yer + (s.get("dost_yer", Vector2(34, 20)) as Vector2))
		ally.z_index = load("res://scripts/creature_depth.gd").base_z_of(_p)
		_main.add_child(ally)
		(_main.get("_remote_players") as Dictionary)[9001] = ally
		yon.ally = ally
	_main.add_child(yon)
	yon.set_physics_process(false)
	_p.set("input_override", yon)
	_p.call("refresh_shield_stats")
	_p.set("item_shield_hp", _p.get("item_shield_max"))
	yon.player = _p
	var panel: CanvasLayer = load("res://tools/fragman/pariahlar/panel.gd").new()
	root.add_child(panel)
	panel.kur(id)
	for k in 5:
		await _frames(16)
		_temizle()
		_arayuz_gizle()
	print("SAHNE ", id, " ", s["harita"], " yer=", _p.global_position, " kapali=", _gm.call("is_position_blocked_by_walls", yer))
	suru.basla()
	await _frames(12)
	var olay: Dictionary = {}
	var bas: Array = [0]
	yon.yetenek.connect(func(slot: String) -> void:
		panel.yak(slot)
		olay[slot] = float(Time.get_ticks_usec() - int(bas[0])) / 1.0e6)
	yon.set_physics_process(true)
	await _kaydet(id, yon, olay, bas)
	panel.queue_free()
	await _frames(2)


func _jpg(img: Image, yollar: PackedStringArray) -> void:
	img.save_jpg(yollar[0], 0.94)
	for i in range(1, yollar.size()):
		DirAccess.copy_absolute(yollar[0], yollar[i])


func _ses_basla() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i).to_lower() in ["music", "muzik", "müzik"]:
			AudioServer.set_bus_mute(i, true)
	if _rec == null:
		_rec = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, _rec)
	_rec.set_recording_active(true)


func _kaydet(id: int, yon: Node, olay: Dictionary, bas: Array) -> void:
	var dir: String = _out.path_join("%02d" % id)
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	_ses_basla()
	var t0: int = Time.get_ticks_usec()
	bas[0] = t0
	var kare: int = 0
	var kayip: int = 0
	var takilma: Array = []
	var bitis: float = -1.0
	var isler: Array = []
	while true:
		await RenderingServer.frame_post_draw
		var gecen: int = Time.get_ticks_usec() - t0
		var simdi: int = int(float(gecen) / KARE_US)
		if simdi >= kare:
			var yollar: PackedStringArray = []
			for k in range(kare, simdi + 1):
				yollar.append(dir.path_join("f_%04d.jpg" % k))
			kayip += simdi - kare
			if simdi - kare >= 3:
				takilma.append([kare, simdi - kare])
			kare = simdi + 1
			isler.append(WorkerThreadPool.add_task(_jpg.bind(root.get_texture().get_image(), yollar)))
		if kare % 15 == 0:
			_temizle()
			_arayuz_gizle()
		var sn: float = float(gecen) / 1.0e6
		if bitis < 0.0 and (bool(yon.get("bitti")) or sn > EN_UZUN_SN):
			bitis = sn + KUYRUK_SN
		if bitis > 0.0 and sn >= bitis:
			break
		paused = false
	_rec.set_recording_active(false)
	var w: AudioStreamWAV = _rec.get_recording()
	if w != null:
		w.save_to_wav(dir.path_join("ses.wav"))
	for t: int in isler:
		WorkerThreadPool.wait_for_task_completion(t)
	var f := FileAccess.open(dir.path_join("olay.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"kare": kare, "kayip": kayip, "olay": olay}))
	f.close()
	print("KLIP ", id, " kare=", kare, " kayip=", kayip, " takilma=", takilma, " olay=", olay)
