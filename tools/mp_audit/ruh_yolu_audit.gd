extends SceneTree

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7802
var _nm: Node
var _menu: Node
var _checks: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _flag(n: String, text: String = "") -> void:
	var f := FileAccess.open(_dir.path_join(n), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _has_flag(n: String) -> bool:
	return FileAccess.file_exists(_dir.path_join(n))


func _read(n: String) -> String:
	return FileAccess.get_file_as_string(_dir.path_join(n))


func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks[name] = ok
	_log("KONTROL %s %s %s" % [name, "ok" if ok else "HATA", detail])


func _save() -> void:
	var out := FileAccess.open(_dir.path_join("%s.json" % _role), FileAccess.WRITE)
	out.store_string(JSON.stringify({"role": _role, "checks": _checks}))
	out.close()


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	var tmp: String = _dir.path_join("_meta_%s.cfg" % _role)
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	MP.set_path_override(tmp)
	MP.set_unlock_all(true)
	var data: Dictionary = MP.load_all()
	data["mastery_xp"] = MU.xp_for_level(12)
	MP.commit(data)
	if _role == "host":
		await _run_host()
	else:
		await _run_client()
	_save()
	var bad: Array = []
	for k in _checks:
		if not bool(_checks[k]):
			bad.append(k)
	_log("ÖZET %d kontrol, hata: %s" % [_checks.size(), str(bad)])
	quit()


func _lobby() -> void:
	_menu = (load("res://scenes/lobby_menu.tscn") as PackedScene).instantiate()
	root.add_child(_menu)
	current_scene = _menu
	await _wait(0.5)


func _screen() -> Node:
	return _menu.get("_soul_path") if is_instance_valid(_menu) else null


func _run_host() -> void:
	_nm.call("configure_room", "Ruh Yolu", "", 2)
	if not _nm.call("host_lan", _port, "Host", 5):
		_log("HATA host_lan")
		return
	await _until(func(): return _nm.get("lobby_players").size() >= 2, 40.0)
	await _lobby()
	await _until(func(): return _has_flag("c_lobby.flag"), 20.0)
	for pid in _nm.get("lobby_players"):
		_nm.get("lobby_players")[pid]["is_ready"] = true
	_menu.call("_on_start_game_pressed")
	await _wait(0.3)
	_check("1_hostta_ekran", _screen() != null and bool(_nm.get("soul_path_open")))
	_check("1_harita_henuz_yok", _menu.get("_world_map") == null)
	await _until(func(): return _nm.get("soul_path_ready").size() == 1, 15.0)
	_check("1_istemci_hazir_goruldu", _nm.get("soul_path_ready").size() == 1)
	_nm.call("set_soul_path_ready", true)
	await _wait(0.5)
	_check("1_harita_acildi", _menu.get("_world_map") != null and bool(_nm.get("world_map_open")) and _screen() == null)
	_flag("map.flag")
	await _until(func(): return _has_flag("c_map.flag"), 15.0)
	_menu.call("_close_world_map")
	await _wait(0.5)
	_menu.call("_on_start_game_pressed")
	await _wait(0.5)
	_flag("r2.flag")
	await _until(func(): return _has_flag("c_r2.flag"), 15.0)
	_menu.call("_close_soul_path")
	_flag("iptal.flag")
	await _until(func(): return _has_flag("c_iptal.flag"), 15.0)
	_check("2_iptalde_harita_yok", _menu.get("_world_map") == null)
	_log("bitti")


func _run_client() -> void:
	await _wait(1.0)
	if not _nm.call("join_lan", "127.0.0.1", _port, "Client", 1):
		_log("HATA join_lan")
		return
	await _until(func(): return _nm.get("lobby_players").size() >= 2, 30.0)
	await _lobby()
	_flag("c_lobby.flag")
	await _until(func(): return _screen() != null, 30.0)
	var left: float = float(_nm.get("soul_path_time_left"))
	_check("1_istemcide_ekran_sureli", _screen() != null and left > 20.0 and left <= 30.0, "%.1f" % left)
	_nm.call("set_soul_path_ready", true)
	await _until(func(): return _has_flag("map.flag"), 20.0)
	await _until(func(): return _menu.get("_world_map") != null, 10.0)
	_check("1_istemcide_harita", _menu.get("_world_map") != null and _screen() == null)
	var v: float = float(_nm.get("world_map_vote_time_left"))
	_check("1_harita_10_sn", v > 0.0 and v <= 10.0, "%.1f" % v)
	_flag("c_map.flag")
	await _until(func(): return _has_flag("r2.flag"), 20.0)
	await _until(func(): return _screen() != null, 10.0)
	_check("2_yeniden_acildi_hazir_sifir", _screen() != null and _nm.get("soul_path_ready").is_empty())
	_flag("c_r2.flag")
	await _until(func(): return _has_flag("iptal.flag"), 20.0)
	await _until(func(): return _screen() == null, 10.0)
	_check("2_iptalde_kapandi", _screen() == null and not bool(_nm.get("soul_path_open")))
	_flag("c_iptal.flag")
	await _wait(1.0)
	_log("bitti")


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
