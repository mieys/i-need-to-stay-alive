extends SceneTree


const START := 5
const PICK := 10

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7801
var _nm: Node
var _entered: int = 0
var _refused: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_nm.connect("room_entered", func() -> void: _entered += 1)
	_nm.connect("character_refused", func() -> void: _refused += 1)
	_nm.connect("lobby_updated", func() -> void: print("MP[%s] t=%.3f %s" % [_role, Time.get_unix_time_from_system(), _table()]))
	var res: Dictionary = {}
	if _role == "host":
		await _run_host(res)
	else:
		await _run_client(res)
	if not res.has("table"):
		res["table"] = _table()
		res["local"] = int(_nm.get("local_char_id"))
	var out := FileAccess.open(_dir.path_join("%s.json" % _role), FileAccess.WRITE)
	out.store_string(JSON.stringify(res))
	out.close()
	_flag(_role + "_saved.flag")
	await _until(func(): return _has_flag("client_saved.flag") and _has_flag("stranger_saved.flag") and _has_flag("host_saved.flag"), 30.0)
	print("MP[%s] %s" % [_role, JSON.stringify(res)])
	quit()


func _table() -> Dictionary:
	var out: Dictionary = {}
	var players: Dictionary = _nm.get("lobby_players")
	for pid in players:
		out[str(pid)] = int(players[pid].get("char_id", -99))
	return out


func _run_host(res: Dictionary) -> void:
	_nm.call("configure_room", "Kahraman", "", 4)
	if not _nm.call("host_lan", _port, "Host", START):
		print("MP[host] HATA host_lan")
		return
	_flag("host.flag")
	await _until(func(): return _has_flag("client_joined.flag") and _has_flag("stranger_joined.flag"), 90.0)
	await _wait(1.5)
	res["after_join"] = _table()
	_flag("joined_checked.flag")
	await _until(func(): return _has_flag("stranger_done.flag"), 60.0)
	await _wait(2.0)
	res["table"] = _table()
	res["local"] = int(_nm.get("local_char_id"))


func _run_client(res: Dictionary) -> void:
	var second: bool = _role == "stranger"
	await _until(func(): return _has_flag("client_joined.flag" if second else "host.flag"), 90.0)
	if not _nm.call("join_lan", "127.0.0.1", _port, _role, START):
		return
	await _until(func(): return _entered > 0 and int(_nm.get("local_char_id")) != START, 20.0)
	res["joined_as"] = int(_nm.get("local_char_id"))
	_flag(_role + "_joined.flag")
	await _until(func(): return _has_flag("joined_checked.flag"), 60.0)
	if not second:
		res["picked"] = bool(_nm.call("update_local_character", PICK))
		_flag("client_picked.flag")
		await _until(func(): return _has_flag("stranger_done.flag"), 60.0)
		await _wait(1.0)
		return
	await _until(func(): return _has_flag("client_picked.flag"), 60.0)
	await _wait(1.0)
	var mine_before: int = int(_nm.get("local_char_id"))
	res["seen_taken"] = bool(_nm.call("update_local_character", PICK))
	var players: Dictionary = _nm.get("lobby_players")
	var holder: int = int(_nm.call("char_holder", PICK))
	if holder > 0:
		players[holder]["char_id"] = 0
	_refused = 0
	res["stale_sent"] = bool(_nm.call("update_local_character", PICK))
	await _until(func(): return _refused > 0, 15.0)
	res["refused"] = _refused
	res["kept"] = int(_nm.get("local_char_id")) == mine_before
	if holder > 0:
		players[holder]["char_id"] = PICK
	_flag("stranger_done.flag")
	await _wait(1.0)


func _flag(n: String) -> void:
	FileAccess.open(_dir.path_join(n), FileAccess.WRITE).close()


func _has_flag(n: String) -> bool:
	return FileAccess.file_exists(_dir.path_join(n))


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
