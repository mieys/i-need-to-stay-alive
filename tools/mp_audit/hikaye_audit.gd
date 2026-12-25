extends SceneTree

## Çok oyunculu denetim: HARİTA HİKAYESİ. İki süreç (host + istemci).
##  MP_HIKAYE=oy  : istemci 3. sn'de atlama oyu verir (1/2, hikaye sürmeli), host 6. sn'de verir -> iki tarafta da biter.
##  MP_HIKAYE=son : tek kısa sahne kendiliğinden biter -> iki taraf birlikte huzur evresine döner.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode hikaye | hikayeson

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _oy: bool = OS.get_environment("MP_HIKAYE") != "son"
var _nm: Node
var _gm: Node
var _last: Dictionary = {}
var _t0: int = 0


func _initialize() -> void:
	OS.set_environment("HIKAYE", "1")
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _note(key: String, value: Variant) -> void:
	if _last.has(key) and _last[key] == value:
		return
	_last[key] = value
	_log("%.2f %s = %s" % [float(Time.get_ticks_msec() - _t0) / 1000.0, key, str(value)])


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	_gm.set("selected_map", "dort_kose")
	## yalnız istemci "her oyunda" ister: host görmüş olsa da hikaye oynamalı
	load("res://scripts/meta_progress.gd").call("set_path_override", _dir.path_join("meta_%s.cfg" % _role))
	root.get_node("UISound").set("story_every_run", _role != "host")
	load("res://scripts/meta_progress.gd").call("mark_story_seen", "dort_kose")
	load("res://scripts/story/story_dort_kose.gd").set("only", PackedStringArray(["sea", "harbour"] if _oy else ["spring"]))
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", 4):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_nm.call("start_multiplayer_game")
	else:
		await _wait(1.0)
		if not _nm.call("join_lan", "127.0.0.1", _port, "Client", 6):
			_log("HATA join_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2, 30.0)
		_nm.call("set_local_ready", true)
	await _until(func(): return current_scene != null and current_scene.name == "Main", 60.0)
	if current_scene == null or current_scene.name != "Main":
		_log("HATA Main yok"); quit(1); return
	var intro: Node = current_scene.get_node("HouseInterior/HouseIntro")
	var player: CanvasItem = current_scene.get_node("Player")
	_t0 = Time.get_ticks_msec()
	await _until(func(): return intro.call("get_story") != null and bool(intro.call("get_story").get("running")), 30.0)
	var st: Node = intro.call("get_story")
	if st == null:
		_log("HATA hikaye acilmadi, evre %s" % str(intro.get("phase"))); quit(1); return
	_t0 = Time.get_ticks_msec()
	_log("hikaye basladi, oyuncular %s" % str((st.get("cast") as Array).map(func(c: Dictionary) -> int: return int(c["id"]))))
	var voted: bool = false
	var done_at: float = -1.0
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el > 30.0 or (done_at >= 0.0 and el - done_at > 5.0):
			break
		if _oy and not voted and el > (6.0 if _role == "host" else 3.0) and is_instance_valid(st):
			voted = true
			st.emit_signal("skip_requested")
			_log("%.2f oy verdi" % el)
		if is_instance_valid(st):
			_note("oy", "%d/%d" % [int(st.get("votes")), int(st.get("votes_needed"))])
		_note("evre", int(intro.get("phase")))
		_note("hikaye_acik", bool(_gm.get("story_active")))
		_note("oyuncu_gorunur", player.visible)
		_note("kukla_gorunur", get_nodes_in_group("remote_players").filter(func(n: Node) -> bool: return (n as CanvasItem).visible).size())
		_note("kamera_hikayede", root.get_camera_2d() != null and String(root.get_camera_2d().name) == "StoryCamera")
		_note("saldiri_bekliyor", bool(_gm.get("invasion_pending")))
		var atmo: Node = current_scene.get_node("Atmosphere")
		_note("hava", "%d yagmur=%.1f firtina=%.1f" % [int(atmo.get("weather")), float(atmo.get("rain_intensity")), float(atmo.get("storm_intensity"))])
		if done_at < 0.0 and int(intro.get("phase")) != 4:
			done_at = el
		await process_frame
	_log("bitti sure %.2f" % done_at)
	await _wait(1.0)
	quit()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _until(cond: Callable, timeout: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		paused = false
		await process_frame
