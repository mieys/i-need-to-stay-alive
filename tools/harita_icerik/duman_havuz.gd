extends SceneTree

const TIERS := [1, 2, 4, 7, 9]

var _errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _check(cond: bool, msg: String) -> void:
	print("DUMAN ", "OK   " if cond else "HATA ", msg)
	if not cond:
		_errors += 1


func _run() -> void:
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	var map_id: String = OS.get_environment("HAVUZ_HARITA")
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", map_id)
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	if main == null or main.name != "Main":
		print("DUMAN_SONUC HATA main açılmadı")
		quit(1)
		return
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(6.0)
	gm.set("invasion_pending", false)
	var pl: Node = main.get_node_or_null("Player")
	var hi: Node = main.get_node_or_null("HouseInterior")
	if pl != null and pl.get("is_indoors") == true and hi != null:
		hi.call("_do_exit_house")
		await _wait(0.5)
	var sp: Node = main.get_node("EnemySpawner")
	var profiles: GDScript = load("res://scripts/map_profiles.gd")
	_check(str(profiles.call("current_id")) == map_id, "harita %s: %s" % [map_id, profiles.call("current_id")])
	var pool: Dictionary = sp.call("roster_for_map", map_id)
	var elites: Array = (sp.call("elites_for_map", map_id) as Dictionary).values()
	var all_ids: Array = []
	for l: Array in pool.values():
		all_ids.append_array(l)
	for tier: int in TIERS:
		for e: Node in get_nodes_in_group("enemies"):
			e.queue_free()
		var dur: float = float(sp.get("tier_duration"))
		var raw: float = 0.0
		while float(sp.call("tier_clock_from_raw", raw, dur, gm.get("fast_early_tiers"))) < (float(tier) - 1.0) * dur + 2.0:
			raw += 0.5
		gm.set("game_time", raw + float(sp.get("_held_total")))
		sp.set("_spawn_timer", 0.0)
		var t1: int = Time.get_ticks_msec()
		while get_nodes_in_group("enemies").size() < 15 and Time.get_ticks_msec() - t1 < 40000:
			await _wait(1.0)
		await _wait(1.0)
		var seen: Dictionary = {}
		var foreign: Array = []
		for e: Node in get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or e.is_queued_for_deletion() or e.get("is_boss") == true:
				continue
			var id: String = str(e.get_meta("creature_id", "?")) + ("*" if e.get("is_elite") == true else "")
			seen[id] = int(seen.get(id, 0)) + 1
			if not (elites.has(id.trim_suffix("*")) if id.ends_with("*") else all_ids.has(id)):
				foreign.append(id)
		_check(not seen.is_empty() and foreign.is_empty(), "%s K%d (spawner K%d): %s yabancı: %s" % [map_id, tier, int(sp.call("_current_tier")), str(seen), str(foreign)])
	print("DUMAN_SONUC ", "ok" if _errors == 0 else "HATA %d" % _errors)
	quit(0 if _errors == 0 else 1)
