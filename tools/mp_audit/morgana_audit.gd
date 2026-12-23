extends SceneTree


const HADIME := 14
const CLIENT_CHAR := 11

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _t0: int = 0
var _out: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _who() -> Node2D:
	if _role == "client":
		return current_scene.get_node_or_null("Player") as Node2D
	var out: Node2D = null
	for r in get_nodes_in_group("remote_players"):
		out = r as Node2D
	return out


func _mark(key: String, val: Variant) -> void:
	if not _out.has(key):
		_out[key] = val


func _sample(el: float) -> void:
	var who: Node2D = _who()
	if who == null:
		return
	var clip: String = str((who.get("anim") as AnimatedSprite2D).animation)
	for pre in ["raise_", "command_"]:
		if clip.begins_with(pre):
			_mark("klip." + clip, "%.2f sn" % el)
	var by_kind: Dictionary = {"warrior": 0, "archer": 0}
	for u in get_nodes_in_group("necro_units"):
		if u.get("is_dead") == true or not (u as Node2D).visible:
			continue
		var k: String = str(u.get("kind"))
		by_kind[k] = int(by_kind.get(k, 0)) + 1
		var o: String = str(u.get("_order"))
		if not o.is_empty():
			_out["emir.%s.%s" % [k, o]] = int(_out.get("emir.%s.%s" % [k, o], 0)) + 1
		if o == "charge":
			var d: Vector2 = (u.get("_charge_to") as Vector2) - (u.get("_charge_from") as Vector2)
			_out["hucum.yol"] = d.round()
			_out["hucum.bitis_" + str(u.get("network_instance_id") if _role == "client" else _id_of(who, u))] = (u.get("_charge_to") as Vector2).round()
	_sample_raise(who.get("anim") as AnimatedSprite2D, clip)
	var lit: int = 0
	for u in get_nodes_in_group("necro_units"):
		var aura: Variant = u.get("_aura")
		if is_instance_valid(aura) and aura.call("is_lit"):
			lit += 1
			_out["sarma.kalkis"] = maxf(float(_out.get("sarma.kalkis", 0.0)), float(aura.get("lift")))
	_out["sarma.en_cok"] = maxi(int(_out.get("sarma.en_cok", 0)), lit)
	_out["sarma.son"] = lit
	for k in by_kind:
		_out["en_cok." + k] = maxi(int(_out.get("en_cok." + k, 0)), int(by_kind[k]))
		_out["son." + k] = by_kind[k]
	var arrows: int = 0
	for c in current_scene.get_children():
		if c is AudioStreamPlayer2D and c.stream != null and c.stream.resource_path.contains("/audio/necro/") and not c.has_meta("sayildi"):
			c.set_meta("sayildi", true)
			var sk: String = "ses." + c.stream.resource_path.get_file().get_basename()
			_out[sk] = int(_out.get(sk, 0)) + 1
		var sc: Script = c.get_script()
		if sc == null:
			continue
		if sc.resource_path.ends_with("necro_arrow.gd"):
			arrows += 1
		elif sc.resource_path.ends_with("fx_necro_command.gd"):
			_out["el.farki." + clip] = ((c.get("hand_world") as Vector2) - who.global_position).round()
			_out["el.birakildi"] = bool(c.get("released"))
	_out["ok.en_cok"] = maxi(int(_out.get("ok.en_cok", 0)), arrows)


func _sample_raise(spr: AnimatedSprite2D, clip: String) -> void:
	var Raise: GDScript = load("res://scripts/necro_raise.gd")
	if not Raise.is_raise_anim(clip) or not spr.is_playing():
		return
	var n: int = 0
	for u in get_nodes_in_group("necro_units"):
		if not u.call("is_rising") or not (u as Node2D).visible:
			continue
		n += 1
		var up: float = 1.0 - float(u.get("_aura").get("sink")) / float(u.get("_rise_depth"))
		var gap: float = absf(up - float(Raise.hand_lift(spr.frame)))
		_out["kaldir.fark_en_cok"] = snappedf(maxf(float(_out.get("kaldir.fark_en_cok", 0.0)), gap), 0.01)
		_out["kaldir._top"] = float(_out.get("kaldir._top", 0.0)) + gap
		_out["kaldir._say"] = int(_out.get("kaldir._say", 0)) + 1
		_out["kaldir.fark_ort"] = snappedf(float(_out["kaldir._top"]) / float(_out["kaldir._say"]), 0.01)
	_out["kaldir.birlikte"] = maxi(int(_out.get("kaldir.birlikte", 0)), n)
	for c in current_scene.get_children():
		var sc: Script = c.get_script()
		if sc != null and (sc.resource_path.ends_with("fx_necro_emerge.gd") or sc.resource_path.ends_with("fx_necro_raise.gd")):
			_out["kaldir.fx." + sc.resource_path.get_file()] = true


func _id_of(rp: Node, u: Node) -> String:
	var d: Dictionary = rp.get("_pet_visuals")
	for k in d:
		if d[k] == u:
			return str(k)
	return "?"


var _pad: _Pad = _Pad.new()


func _tap(action: String) -> void:
	_pad.press(action)


class _Pad extends RefCounted:
	var frames: Dictionary = {}

	func press(action: StringName) -> void:
		frames[action] = -1

	func move_vector() -> Vector2:
		return Vector2.ZERO

	func just_pressed(action: StringName) -> bool:
		if not frames.has(action):
			return false
		var now: int = Engine.get_physics_frames()
		if int(frames[action]) < 0:
			frames[action] = now
		if int(frames[action]) == now:
			return true
		frames.erase(action)
		return false

	func held(action: StringName) -> bool:
		return frames.has(action)

	func spirit_id() -> String:
		return ""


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
	var intro: Node = current_scene.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	await _wait(1.5)
	var player: Node2D = current_scene.get_node_or_null("Player") as Node2D
	for w in (player.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	if _role == "client":
		player.set("input_override", _pad)
		_leave_ward(player)
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= 16.0:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		if _role == "client":
			player.set("item_shield_max", 4000.0)
			player.set("item_shield_hp", 4000.0)
			player.set("max_health", 100000.0)
			player.set("health", 100000.0)
			player.set("level", 20)
			if el > 1.5 and not did.has("q1"):
				did["q1"] = true
				player.set("necro_souls", 80)
				player.set("facing", "right")
				_tap("skill")
			if el > 3.0 and not did.has("e1"):
				did["e1"] = true
				_tap("skill2")
			if el > 6.0 and not did.has("q2"):
				did["q2"] = true
				_tap("skill")
			if el > 8.5 and not did.has("e2"):
				did["e2"] = true
				_tap("skill2")
			if el > 10.5 and not did.has("olum"):
				did["olum"] = true
				player.set("necro_souls", 10)
				var sq: Array = (player.get("_necro_active_pets") as Array).filter(func(u: Variant) -> bool: return is_instance_valid(u) and u.get("is_dead") != true)
				for u in sq:
					u.set("health", u.get("max_health"))
				if not sq.is_empty():
					sq[0].call("_die")
				_log("eksilen: %d savasci" % int(player.call("necro_unit_count", "warrior")))
		elif el > 0.5 and not did.has("setup") and _who() != null:
			did["setup"] = true
			player.global_position = _who().global_position + Vector2(0.0, 120.0)
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				spawner.call("debug_spawn_creature", roster[0], 1, 4, _who().global_position + Vector2(300, 0))
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
		if _role == "host" and el > 10.0 and not did.has("temizle"):
			did["temizle"] = true
			_out["hasar.hostta"] = 0.0
			for e in get_nodes_in_group("enemies"):
				_out["hasar.hostta"] += snappedf(1.0e7 - float(e.get("health")), 0.1)
				if OS.get_environment("MP_KILL") != "kalsin":
					e.global_position += Vector2(3000.0, 0.0)
		if int(el) != int(did.get("sn", -1)):
			did["sn"] = int(el)
			var cans: Array = []
			for u in get_nodes_in_group("necro_units"):
				if u.get("is_dead") != true and (u as Node2D).visible:
					cans.append("%s%d" % [str(u.get("kind")).left(1), roundi(100.0 * float(u.get("health")) / maxf(1.0, float(u.get("max_health"))))])
			_log("SN %2d ruh %s can%% %s" % [int(el), str(player.get("necro_souls")), " ".join(cans)])
		_sample(el)
		await process_frame
	var keys: Array = _out.keys()
	keys.sort()
	for k in keys:
		_log("ÖZET %-34s %s" % [str(k), str(_out[k])])
	var f := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	f.store_string(str(_out))
	f.close()
	_log("bitti")
	await _wait(2.0)
	quit()


func _leave_ward(player: Node2D) -> void:
	var siege: GDScript = load("res://scripts/house_siege.gd")
	var from: Vector2 = player.global_position
	for ring in range(0, 40):
		for k in 16:
			var p: Vector2 = from + Vector2.from_angle(TAU * k / 16.0) * 40.0 * ring
			var open: bool = true
			for off: Vector2 in [Vector2.ZERO, Vector2(80, 0), Vector2(-80, 0), Vector2(0, 80), Vector2(0, -80), Vector2(300, 0)]:
				if siege.call("ward_catches", p + off + Vector2(0.0, 12.0)) or _gm.call("is_position_blocked_by_walls", p + off):
					open = false
					break
			if open:
				player.global_position = p
				player.reset_physics_interpolation()
				_log("alan disi: %s -> %s" % [from.round(), p.round()])
				return
	_log("HATA koruma alani disinda bos yer yok")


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
