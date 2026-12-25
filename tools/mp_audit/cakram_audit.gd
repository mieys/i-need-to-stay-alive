extends SceneTree

## Çok oyunculu denetim: ÇAKRAM özelliği ÇELİK TESTERE + final İKİNCİ DURAK - kaster HOST OLMAYAN oyuncu (CLAUDE.md).
## İstemci çakram alır, özelliği tam (4 geliştirme + final) yapılır; host istemcinin sağına dayanıklı yaratıklar doğurur.
## Ölçülenler: istemcide gerçek testere / atlama sayısı (celik_testere.gd saws / hops), host'ta istemcinin çakram KOPYALARININ
## testere / atlama sayısı (saws_done / hops_done) + kopyanın durduğu yer ile kasterin noktası; host yaratıklarının can kaybı ve yavaşlaması.
## Beklenen: host'un gördüğü ~= istemcinin yaptığı.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode cakram

## preload YOK: -s betikleri autoload'lardan önce derlenir (GameManager bağımlılığı derlenemez) - adlar düz yazıldı.
const PROJ_SCRIPT := "res://scripts/boomerang_projectile.gd"
const HADIME := 14
const CLIENT_CHAR := 2

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _copy_saws: Dictionary = {}
var _copy_hops: Dictionary = {}
var _mill_shown: Dictionary = {}
var _slowed: Dictionary = {}
var _beh: Node = null
var _cuts: Dictionary = {}
var _trails: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _script_path(n: Node) -> String:
	var s: Script = n.get_script() as Script
	return s.resource_path if s != null else ""


func _sample() -> void:
	var pre: String = "own" if _role == "client" else "pup"
	var air: int = 0
	for n in current_scene.get_children():
		if _script_path(n) == PROJ_SCRIPT and not n.is_queued_for_deletion():
			air += 1
	_count[pre + ".ayni_anda"] = maxi(air, int(_count.get(pre + ".ayni_anda", 0)))
	_count[pre + ".havada_yok_ms"] = int(_count.get(pre + ".havada_yok_ms", 0)) + (int(root.get_process_delta_time() * 1000.0) if air == 0 else 0)
	for n in current_scene.get_children():
		if n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames != null and (n as AnimatedSprite2D).sprite_frames.resource_path.ends_with("chakram/bite_frames.tres"):
			_cuts[n.get_instance_id()] = true
		elif _script_path(n) == PROJ_SCRIPT and n.get("_trail") != null and (n.get("_trail") as CanvasItem).visible:
			_trails[n.get_instance_id()] = true
	_count[pre + ".kesik"] = _cuts.size()
	_count[pre + ".izli_cakram"] = _trails.size()
	if _role == "client":
		if is_instance_valid(_beh):
			_count["own.testere"] = int(_beh.get("saws"))
			_count["own.atlama"] = int(_beh.get("hops"))
		return
	for n in current_scene.get_children():
		if _script_path(n) != PROJ_SCRIPT or not n.get_meta("network_spawned", false):
			continue
		var id: int = n.get_instance_id()
		var b: int = int(n.get("saws_done"))
		if b > int(_copy_saws.get(id, 0)):
			_events.append([_now(), "pup.testere", b, str(n.get("_saw_at"))])
		_copy_saws[id] = maxi(b, int(_copy_saws.get(id, 0)))
		_copy_hops[id] = maxi(int(n.get("hops_done")), int(_copy_hops.get(id, 0)))
		var mill: CanvasItem = n.get("_mill") as CanvasItem
		if mill != null and mill.visible:
			_mill_shown[id] = true
	var saws: int = 0
	var hops: int = 0
	for id in _copy_saws:
		saws += int(_copy_saws[id])
		hops += int(_copy_hops[id])
	var lost: float = 0.0
	for e in get_nodes_in_group("enemies"):
		lost += maxf(0.0, float(e.get("max_health")) - float(e.get("health")))
		if float(e.get("_slow_timer")) > 0.0:
			_slowed[e.get_instance_id()] = true
	_count["pup.kopya_cakram"] = _copy_saws.size()
	_count["pup.testere"] = saws
	_count["pup.atlama"] = hops
	_count["pup.disli_gorunen"] = _mill_shown.size()
	_count["host.can_kaybi"] = int(lost)
	_count["host.yavaslayan"] = _slowed.size()


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", HADIME):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_nm.call("start_multiplayer_game")
	else:
		await _wait(1.0)
		if not _nm.call("join_lan", "127.0.0.1", _port, "Client", CLIENT_CHAR):
			_log("HATA join_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2, 30.0)
		_nm.call("set_local_ready", true)
	await _until(func(): return current_scene != null and current_scene.name == "Main", 60.0)
	if current_scene == null or current_scene.name != "Main":
		_log("HATA Main yok"); quit(1); return
	await _wait(2.0)
	var ws: Node = _find_by_method(current_scene, "_auto_pick_random_card")
	if ws:
		ws.call("_auto_pick_random_card")
	await _wait(1.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	_finish_house_intro()
	await _wait(1.5)
	var player: Node2D = current_scene.get_node_or_null("Player") as Node2D
	if player == null:
		_log("HATA Player yok"); quit(1); return
	if _role == "client":
		## Yalnız çakram: diğer silahlar sekme hedeflerini öldürmesin / sayımı kirletmesin.
		for w in (player.get("owned_weapon_nodes") as Array).duplicate():
			if is_instance_valid(w):
				w.queue_free()
		(player.get("owned_weapon_nodes") as Array).clear()
		## Defter ÖNCE yazılır (buy_weapon_copy kaydın efsununu aynı sıradan uygular); tipli dizi yerinde temizlenir (set ile [] atamak tutmaz).
		var owned: Array = _gm.get("owned_weapons")
		owned.clear()
		var entry: Dictionary = load("res://scripts/enchant_defs.gd").call("new_weapon_entry", "boomerang", 1, 0)
		entry["enchant"] = {"id": "celik_testere", "ups": [0, 1, 2, 3], "final": true}
		owned.append(entry)
		player.call("buy_weapon_copy", "boomerang", 1)
		for w in player.get("owned_weapon_nodes"):
			if is_instance_valid(w) and is_instance_valid(w.get("enchant_behavior")):
				_beh = w.get("enchant_behavior")
		_log("davranış %s" % (_script_path(_beh) if _beh else "YOK"))
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	## Ev koruma alanında silah kılıfta kalır (HouseSiege.sheltered) - açık alanda ölç (bram_audit.gd ile aynı yer)
	var start := Vector2(974.0, 876.0)
	player.global_position = start if _role == "client" else start + Vector2(0.0, -120.0)
	await _wait(1.0)
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 24.0
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= total:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		var rp: Node2D = null
		for r in get_nodes_in_group("remote_players"):
			rp = r as Node2D
		if _role == "client":
			player.set("item_shield_max", 4000.0)
			player.set("item_shield_hp", 4000.0)
			player.set("max_health", 100000.0)
			player.set("health", 100000.0)
		elif el > 1.0 and not did.has("setup") and rp != null:
			## host: istemcinin sağına (çakram menzili ~167 içinde) birbirine yakın (sekme 140 birim) dayanıklı yaratıklar
			did["setup"] = true
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var n: int = int(spawner.call("debug_spawn_creature", roster[0], 1, 6, rp.global_position + Vector2(110, 0)))
				_events.append([el, "ev.yaratik", n])
			var ei: int = 0
			for e in get_nodes_in_group("enemies"):
				## köklü türler 160-260 birim uzağa doğar (çakram menzili dışı) - yerlerini elle ver
				e.call("teleport_to", start + Vector2(80.0, -60.0 + 24.0 * float(ei % 3)) + Vector2(0.0, 90.0) * float(ei / 3))
				ei += 1
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				e.set("speed", 0.0)
		if _role == "client" and el > 6.0 and not did.has("teshis"):
			did["teshis"] = true
			var near: float = INF
			var can: int = 0
			var wp: Node = (player.get("owned_weapon_nodes") as Array)[0] if not (player.get("owned_weapon_nodes") as Array).is_empty() else null
			for e in get_nodes_in_group("enemies"):
				near = minf(near, (e as Node2D).global_position.distance_to(player.global_position))
				if wp != null and bool(wp.call("_can_target", e)):
					can += 1
			_log("TEŞHİS yaratık %d en yakın %.0f hedeflenebilir %d silah %s menzil %s görünür %s istila %s içeride %s konum %s" % [get_nodes_in_group("enemies").size(), near, can,
				wp, wp.get("attack_range") if wp else "-", player.visible, _gm.get("invasion_pending"), _gm.get("is_in_house"), player.global_position])
		_sample()
		await process_frame
	var out := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	out.store_string(JSON.stringify({"role": _role, "events": _events, "count": _count}))
	out.close()
	var keys: Array = _count.keys()
	keys.sort()
	for k in keys:
		_log("ÖZET sayı %-28s %d" % [str(k), int(_count[k])])
	_log("bitti: %d olay" % _events.size())
	await _wait(2.0)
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


func _find_by_method(n: Node, method: String) -> Node:
	if n.has_method(method):
		return n
	for c in n.get_children():
		var r: Node = _find_by_method(c, method)
		if r:
			return r
	return null


## Açılış sahnesini (madde 313, HouseIntro) bitirir - madde 419: yoksa GameManager.invasion_pending true kalır, yaratık senkronu çalışmaz.
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0) ## HouseIntro.Phase.DONE
	root.get_node("GameManager").set("invasion_pending", false)
