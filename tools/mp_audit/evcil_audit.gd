extends SceneTree

## Çok oyunculu denetim: yeni evciller Minik Cadı (slime) + Hayalet (madde 509) - sahip HOST OLMAYAN oyuncu (CLAUDE.md).
## İstemcinin evcili MP_CLIENT_PET (slime | hayalet; varsayılan slime). İstemci 3. sn'de tetikler: slime -> ulti kancası (_pet_on_ult_used),
## hayalet -> canı %20'ye çeker (düşük can tetiği). Ölçülenler (yükselen kenar zamanları):
##   istemci: own.slime_buyu / own.boy>1 / own.ortu / own.gorunmez
##   host   : pup.slime / pup.slime_buyu_klibi / pup.slime_efekt / pup.boy>1 / pup.hayalet / pup.hayalet_ortu / pup.gorunmez (yaratık hedeflemez)
## Kullanım: $env:MP_CLIENT_PET="hayalet"; powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode evcil

const HOST_CHAR := 14
const CLIENT_CHAR := 2

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _pet: String = OS.get_environment("MP_CLIENT_PET") if OS.get_environment("MP_CLIENT_PET") != "" else "slime"
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _first: Dictionary = {}
var _prev: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _edge(key: String, on: bool) -> void:
	if on and not bool(_prev.get(key, false)):
		_events.append([_now(), key + " AÇIK"])
		if not _first.has(key):
			_first[key] = _now()
	elif not on and bool(_prev.get(key, false)):
		_events.append([_now(), key + " kapalı"])
	_prev[key] = on


const AYI_STATES := ["yuru", "saldiri", "otur", "uyku", "kalk", "korku", "kacis", "sakli", "yok", "cali", "zipla"]


func _sample_ayi(b: Variant, onek: String) -> void:
	if not is_instance_valid(b):
		return
	for i in range(AYI_STATES.size()):
		_edge("%s.%s" % [onek, AYI_STATES[i]], int(b.get("state")) == i)
	_edge(onek + ".cali_gorunur", is_instance_valid(b.get("_bush")))
	if _role != "host":
		return
	var n: int = 0
	for e in get_nodes_in_group("enemies"):
		if e.get("is_dead") != true and float(e.get("_taunt_timer")) > 0.0 and e.get("_taunt_target") == b:
			n += 1
	_edge("host.yaratik_ayiya_dondu", n > 0)
	_max_taunt = maxi(_max_taunt, n)


var _max_taunt: int = 0
const KEDI_STATES := ["bekle", "sicra", "vurus", "toparlan"]
var _kedi_count: Dictionary = {}


func _sample_kedi(c: Variant, onek: String) -> void:
	if not is_instance_valid(c):
		return
	for i in range(KEDI_STATES.size()):
		var key: String = "%s.%s" % [onek, KEDI_STATES[i]]
		var on: bool = int(c.get("state")) == i
		if on and not bool(_prev.get(key, false)):
			_kedi_count[key] = int(_kedi_count.get(key, 0)) + 1
		_prev[key] = on
		if not _first.has(key) and on:
			_first[key] = _now()
	_edge(onek + ".atlama", bool(c.call("is_pouncing")))
	_edge(onek + ".kombo", int(c.get("state")) == 2 and str(c.get("_mv")) == "combo")
	var mi: int = int(c.get("_mi")) if int(c.get("state")) == 2 else -1
	var pm: int = int(_prev.get(onek + ".mi", -1))
	if mi >= 0 and (pm < 0 or mi < pm):
		_kedi_count[onek + ".hamle"] = int(_kedi_count.get(onek + ".hamle", 0)) + 1
	_prev[onek + ".mi"] = mi


func _leave_ward(player: Node2D) -> void:
	var hs: GDScript = load("res://scripts/house_siege.gd")
	for r in range(100, 2400, 50):
		for k in 16:
			var pos: Vector2 = player.global_position + Vector2.from_angle(TAU * k / 16.0) * r
			if not hs.call("ward_catches", pos, 80.0) and not _gm.call("is_position_blocked_by_walls", pos):
				player.global_position = pos
				_log("kalkandan çıktı: %s (%d birim)" % [str(pos), r])
				return


func _sample_penguen(body: Node, onek: String) -> void:
	var sp: Node = body.get_node_or_null("BasitEvcil")
	_edge(onek + ".penguen", sp != null)
	if sp != null and sp.get("act") != null:
		_edge(onek + ".kayar", float(sp.get("act").get("state_t")) >= 0.0)
	var halka: int = 0
	for fx in get_nodes_in_group("penguen_kayak"):
		halka = maxi(halka, (fx.get("_rings") as Array).size())
	_edge(onek + ".duman", not get_nodes_in_group("penguen_kayak").is_empty())
	_edge(onek + ".halka", halka > 0)
	var buz: int = 0
	for e in get_nodes_in_group("enemies"):
		if e.get("is_dead") != true and e.get("_freeze_status_fx") != null and is_instance_valid(e.get("_freeze_status_fx")):
			buz += 1
	_edge(onek + ".yaratik_buzu", buz > 0)


func _sample_ari(body: Node, onek: String) -> void:
	var sp: Node = body.get_node_or_null("BasitEvcil")
	_edge(onek + ".ari", sp != null)
	if sp != null and sp.get("act") != null:
		_edge(onek + ".ari_doner", float(sp.get("act").get("state_t")) >= 0.0)
	var fx: Node = body.get_node_or_null("AriBalFx")
	_edge(onek + ".kurdele", fx != null and fx.get("_front").visible)
	_edge(onek + ".altin_kenar", fx != null and is_instance_valid(fx.get("_rim")) and fx.get("_rim").visible)


func _sample_baykus(body: Node, onek: String) -> void:
	var sp: Node = body.get_node_or_null("BasitEvcil")
	_edge(onek + ".baykus", sp != null)
	if sp != null and sp.get("act") != null:
		_edge(onek + ".baykus_ucar", int(sp.get("act").get("state")) != 0)
	for e in get_nodes_in_group("enemies"):
		var m: Variant = e.get("owl_mark")
		_edge("%s.goz_net%d" % [onek, int(e.get_meta("network_enemy_id", 0))], is_instance_valid(m))


func _baykus_step(player: Node2D, spawner: Node, el: float, did: Dictionary) -> void:
	if _role == "host":
		if el > 2.0 and not did.has("dogur"):
			did["dogur"] = true
			for rp in get_nodes_in_group("remote_players"):
				spawner.call("debug_spawn_creature", "goblin1", 3, 4, rp.global_position + Vector2(90, 0))
			var hp: float = 5000.0
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", hp)
				e.set("health", hp)
				hp += 1000.0
		for e in get_nodes_in_group("enemies"):
			var hk: String = "can%d" % int(e.get_meta("network_enemy_id", 0))
			if did.has(hk) and float(e.get("health")) < float(did[hk]) - 0.5:
				_log("t=%.1f %s kayip=%.1f" % [el, hk, float(did[hk]) - float(e.get("health"))])
			did[hk] = float(e.get("health"))
		return
	player.set("health", player.get("max_health"))
	for w: Variant in player.get("owned_weapon_nodes"):
		(w as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for sn: float in [3.4, 7.0, 7.6]:
		if el <= sn or did.has(sn):
			continue
		for e in get_nodes_in_group("enemies"):
			if e.get("is_dead") != true and (is_instance_valid(e.get("owl_mark")) or sn < 4.0):
				did[sn] = true
				e.call("take_damage", 100.0, true)
				_log("t=%.1f kritik net=%d isaret=%s" % [el, int(e.get_meta("network_enemy_id", 0)), str(is_instance_valid(e.get("owl_mark")))])
				break


func _sample(player: Node2D) -> void:
	if _pet == "baykus":
		if _role == "client":
			_sample_baykus(player, "own")
		else:
			for rp in get_nodes_in_group("remote_players"):
				_sample_baykus(rp, "pup")
		return
	if _pet == "penguen":
		if _role == "client":
			_sample_penguen(player, "own")
		else:
			for rp in get_nodes_in_group("remote_players"):
				_sample_penguen(rp, "pup")
		return
	if _pet == "ari":
		if _role == "client":
			_sample_ari(player, "own")
			_edge("own.bal", bool(player.call("honey_active")))
		else:
			for rp in get_nodes_in_group("remote_players"):
				_sample_ari(rp, "pup")
		return
	if _pet == "dovuscu":
		if _role == "client":
			_sample_kedi(player.get("dovuscu_pet"), "own")
		else:
			for rp in get_nodes_in_group("remote_players"):
				_sample_kedi(rp.get("dovuscu_pet"), "pup")
		return
	if _pet == "ayi":
		if _role == "client":
			_sample_ayi(player.get("ayi_pet"), "own")
		else:
			for rp in get_nodes_in_group("remote_players"):
				_sample_ayi(rp.get("ayi_pet"), "pup")
		return
	if _role == "client":
		_edge("own.slime_buyu", bool(player.call("slime_buff_active")))
		_edge("own.boy>1", float(player.call("get_pet_size_mult")) > 1.01)
		_edge("own.ortu", bool(player.call("ghost_cover_active")))
		_edge("own.gorunmez", bool(player.call("is_invisible_now")))
		return
	for rp in get_nodes_in_group("remote_players"):
		var s: Node = rp.get_node_or_null("Slime")
		_edge("pup.slime", s != null)
		if s != null:
			_edge("pup.slime_buyu_klibi", String(s.call("current_clip")).begins_with("cast_"))
		_edge("pup.slime_efekt", rp.get_node_or_null("SlimeSpellFx") != null)
		_edge("pup.slime_buff_gorunusu", rp.get_node_or_null("SlimeBuffFx") != null)
		_edge("pup.boy>1", float(rp.get("_pet_size_mult")) > 1.01)
		var g: Node = rp.get_node_or_null("Hayalet")
		_edge("pup.hayalet", g != null)
		if g != null:
			_edge("pup.hayalet_ortu", bool(g.call("is_covering")))
		_edge("pup.gorunmez", rp.get("is_invisible") == true)


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	_gm.set("selected_pet", "kopek" if _role == "host" else _pet)
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", HOST_CHAR):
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
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	_log("peer %d" % _nm.multiplayer.get_unique_id())
	_log("evcil %s, karakter %s" % [str(_gm.get("selected_pet")), str(_gm.get("selected_char_id"))])
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 16.0 if _pet != "ayi" else 24.0
	if _pet == "dovuscu":
		total = 20.0
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= total:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		if _pet == "dovuscu":
			if int(el * 2.0) != int(did.get("ilerleme", -1)):
				did["ilerleme"] = int(el * 2.0)
				var pf := FileAccess.open(_dir.path_join(_role + "_ilerleme.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(_dir.path_join(_role + "_ilerleme.txt")) else FileAccess.WRITE)
				if pf:
					pf.seek_end()
					var kc: Variant = player.get("dovuscu_pet")
					if _role == "host":
						for rp in get_nodes_in_group("remote_players"):
							kc = rp.get("dovuscu_pet")
					pf.store_line("%.1f kedi=%s durum=%s" % [el, str(is_instance_valid(kc)), str(kc.get("state")) if is_instance_valid(kc) else "-"])
					pf.close()
			if _role == "host" and el > 1.0 and not did.has("dogur"):
				did["dogur"] = true
				for rp in get_nodes_in_group("remote_players"):
					_log("doğan: %d" % int(spawner.call("debug_spawn_creature", "goblin1", 3, 10, rp.global_position)))
				for e in get_nodes_in_group("enemies"):
					e.set("max_health", 9000.0)
					e.set("health", 9000.0)
			if _role == "client":
				player.set("health", player.get("max_health"))
				var cat: Node = player.get("dovuscu_pet")
				for tt: float in [6.0, 9.0, 12.0]:
					if el > tt and not did.has(tt) and is_instance_valid(cat):
						did[tt] = true
						var best: Node2D = null
						for e in get_nodes_in_group("enemies"):
							var dd: float = e.global_position.distance_to(cat.global_position)
							if e.get("is_dead") != true and e != cat.call("target") and dd < 150.0 and (best == null or dd > best.global_position.distance_to(cat.global_position)):
								best = e
						cat.call("arm", "q")
						var ok: Variant = player.call("on_skill_hit_enemy", best, "s:talon_spin") if best != null else null
						_events.append([_now(), "TETİK yetenek isabeti (%s) atlama=%d" % [str(best != null), int(cat.get("pounces"))]])
			if el > 19.0 and not did.has("son"):
				did["son"] = true
				for e in get_nodes_in_group("enemies"):
					_log("yaratik net=%d can=%.0f" % [int(e.get_meta("network_enemy_id", 0)), float(e.get("health"))])
				var c2: Variant = player.get("dovuscu_pet")
				if _role == "host":
					for rp in get_nodes_in_group("remote_players"):
						c2 = rp.get("dovuscu_pet")
				_log("kedi düğümü: %s, sayımlar %s" % [str(is_instance_valid(c2)), str(_kedi_count)])
				if is_instance_valid(c2):
					_log("kedi atlama=%d zincir=%d" % [int(c2.get("pounces")), int(c2.get("chains"))])
			_sample(player)
			await process_frame
			continue
		if _pet == "ayi":
			if _role == "host" and el > 1.0 and not did.has("dogur"):
				did["dogur"] = true
				for rp in get_nodes_in_group("remote_players"):
					_log("doğan: %d" % int(spawner.call("debug_spawn_creature", "goblin1", 3, 10, rp.global_position)))
				for e in get_nodes_in_group("enemies"):
					e.set("max_health", 9000.0)
					e.set("health", 9000.0)
			if _role == "client" and is_instance_valid(player.get("ayi_pet")):
				player.set("health", player.get("max_health"))
				var bear: Node = player.get("ayi_pet")
				if el > 9.0 and not did.has("tetik"):
					did["tetik"] = true
					bear.set("health", float(bear.get("max_health")) * 0.21)
					_events.append([_now(), "TETİK ayı canı az"])
				if int(bear.get("state")) == 8 and float(bear.get("_cooldown")) > 2.0:
					bear.set("_cooldown", 2.0)
			if el > 8.6 and not did.has("dokum"):
				did["dokum"] = true
				var bb: Variant = player.get("ayi_pet")
				if _role == "host":
					for rp in get_nodes_in_group("remote_players"):
						bb = rp.get("ayi_pet")
				for e in get_nodes_in_group("enemies"):
					_log("yaratik net=%d d=%.0f tahrik=%.1f hedef=%s can=%.0f" % [int(e.get_meta("network_enemy_id", 0)), e.global_position.distance_to(bb.global_position), float(e.get("_taunt_timer")), str(e.get("_taunt_target")), float(e.get("health"))])
			_sample(player)
			await process_frame
			continue
		if _pet == "penguen" and _role == "host" and el > 1.8 and not did.has("dogur"):
			did["dogur"] = true
			for rp in get_nodes_in_group("remote_players"):
				_log("doğan: %d" % int(spawner.call("debug_spawn_creature", "goblin1", 6, 10, rp.global_position)))
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 9000.0)
				e.set("health", 9000.0)
		if _pet == "penguen" and _role == "host" and el > 14.0 and not did.has("dokum"):
			did["dokum"] = true
			for e in get_nodes_in_group("enemies"):
				_log("yaratik can=%.0f" % float(e.get("health")))
		if _pet == "penguen" and _role == "client":
			player.set("health", player.get("max_health"))
		if _pet == "baykus":
			_baykus_step(player, spawner, el, did)
		if _pet in ["ari", "penguen", "baykus"] and _role == "client" and el > 1.0 and not did.has("disari"):
			did["disari"] = true
			_leave_ward(player)
		if _role == "client" and el > (4.0 if _pet == "baykus" else 3.0) and not did.has("tetik"):
			did["tetik"] = true
			if _pet == "slime":
				player.call("_pet_on_ult_used")
			elif _pet in ["ari", "penguen", "baykus"]:
				player.get_node("BasitEvcil").get("act").set("timer", 0.0)
				_log("engel: muted=%s zone=%s limbo=%s ici=%s gizli=%s konum=%s" % [str((load("res://scripts/house_siege.gd") as GDScript).call("muted", player, player.get_node("BasitEvcil"))), str(player.get("is_in_merchant_zone")), str(player.get("in_limbo")), str(player.call("is_indoors_now")), str((load("res://scripts/hide_brush.gd") as GDScript).call("is_hidden", player)), str(player.global_position)])
			else:
				player.set("health", float(player.get("max_health")) * 0.2)
			_events.append([_now(), "TETİK " + _pet])
			_first["TETİK"] = _now()
		_sample(player)
		await process_frame
	var out := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	out.store_string(JSON.stringify({"role": _role, "pet": _pet, "events": _events, "first": _first}))
	out.close()
	for e in _events:
		_log("olay %6.2f %s" % [float(e[0]), str(e[1])])
	if _pet == "ayi" and _role == "host":
		_log("ayıya dönen en çok yaratık: %d" % _max_taunt)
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


## Açılış sahnesini bitirir (madde 419 / 349 tuzağı; sarjor_audit.gd ile aynı).
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	root.get_node("GameManager").set("invasion_pending", false)
