extends SceneTree

## Dövüşçü Kedi gerçek Main'de (tek oyunculu, headless): yaratık doğurur, 3 kez yetenek isabeti tetikler, her 0,25 sn durum yazar.
## Kullanım: Godot --headless --path . -s res://tools/proto_20261208/dovuscu_kedi/kedi_smoke.gd   (ortam KEDI_LOG = günlük dosyası)

var _gm: Node = null
var _main: Node2D = null
var _log_f: FileAccess = null
var _shots: String = OS.get_environment("KEDI_SHOTS")
var _n_shot: int = 0
var _sounds: Dictionary = {}


func _shot(tag: String, center: Vector2) -> void:
	if _shots == "" or _n_shot >= 24:
		return
	var img: Image = root.get_texture().get_image()
	var k: float = float(img.get_width()) / float(root.get_visible_rect().size.x)
	var ct: Transform2D = _main.get_viewport().get_canvas_transform()
	var c: Vector2 = (ct * center) * k
	var z: float = ct.x.x * k
	var sz := Vector2i(int(110.0 * z), int(70.0 * z))
	var r := Rect2i(int(c.x) - sz.x / 2, int(c.y) - sz.y / 2, sz.x, sz.y).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(_shots.path_join("%02d_%s.png" % [_n_shot, tag]))
	_n_shot += 1


func _count_sound(n: Node) -> void:
	if n is AudioStreamPlayer2D:
		_listen.call_deferred(n)


func _listen(p: Variant) -> void:
	if is_instance_valid(p) and p.stream != null and p.stream.resource_path.contains("/pets/dovuscu/"):
		var k: String = p.stream.resource_path.get_file().get_basename()
		_sounds[k] = int(_sounds.get(k, 0)) + 1


func _initialize() -> void:
	node_added.connect(_count_sound)
	_run.call_deferred()


func _log(s: String) -> void:
	print("KEDI ", s)
	if _log_f:
		_log_f.store_line(s)
		_log_f.flush()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	if OS.get_environment("KEDI_MODE") == "ses":
		_shots = ""
	var lp: String = OS.get_environment("KEDI_LOG")
	if lp != "":
		_log_f = FileAccess.open(lp, FileAccess.WRITE)
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_char_id", 13)
	_gm.set("selected_character", chars.get_def(13).get("skill", 1))
	_gm.set("debug_immortal", true)
	_gm.set("selected_pet", "dovuscu")
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	_main = current_scene as Node2D
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	await _wait(2.5)
	var intro: Node = _main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	var player: Node2D = _main.get_node_or_null("Player") as Node2D
	var spawner: Node = _main.get_node_or_null("EnemySpawner")
	var cat: Node2D = player.get("dovuscu_pet") if player else null
	_log("oyuncu %s kedi %s" % [str(player != null), str(is_instance_valid(cat))])
	if player == null or not is_instance_valid(cat):
		quit(1)
		return
	spawner.set("_spawn_timer", 1.0e9)
	if OS.get_environment("KEDI_MODE") == "odak":
		await _odak(player, cat, spawner)
		_log("sesler %s" % str(_sounds))
		_log("bitti")
		quit()
		return
	_log("doğan %d" % int(spawner.call("debug_spawn_creature", "goblin1", 4, 10, player.global_position)))
	for e in get_nodes_in_group("enemies"):
		e.set("max_health", 9000.0)
		e.set("health", 9000.0)
	var start: int = Time.get_ticks_msec()
	var done: Dictionary = {}
	var next_log: float = 0.0
	while true:
		var el: float = float(Time.get_ticks_msec() - start) / 1000.0
		if el > 15.0:
			break
		spawner.set("_spawn_timer", 1.0e9)
		for tt: float in [4.0, 7.0, 10.0]:
			if el > tt and not done.has(tt):
				done[tt] = true
				var far: Node2D = null
				for e in get_nodes_in_group("enemies"):
					var d: float = e.global_position.distance_to(cat.global_position)
					if e.get("is_dead") != true and e != cat.call("target") and d < 150.0 and (far == null or d > far.global_position.distance_to(cat.global_position)):
						far = e
				cat.call("arm", "q")
				if far:
					player.call("on_skill_hit_enemy", far, "s:talon_spin")
				_log("%.2f TETİK hedef=%s atlama=%d" % [el, str(far != null), int(cat.get("pounces"))])
		var st: int = int(cat.get("state"))
		var want: bool = (st == 2 and int(cat.get("_fired")) == int(cat.get("_mi")) and cat.call("current_cell") in [8, 18, 38, 44, 50, 53, 11, 36, 41]) or (st == 1 and cat.call("is_pouncing") and int(Time.get_ticks_msec() / 60) % 2 == 0)
		if want and el > 1.0 and Time.get_ticks_msec() - int(done.get("shot_ms", 0)) > 140:
			done["shot_ms"] = Time.get_ticks_msec()
			await RenderingServer.frame_post_draw
			_shot("%s_%d" % [str(cat.get("_mv")), int(cat.call("current_cell"))], cat.global_position + Vector2(0, -10))
		if el >= next_log:
			next_log += 0.25
			var hp: float = 0.0
			for e in get_nodes_in_group("enemies"):
				hp += 9000.0 - float(e.get("health"))
			_log("%.2f durum=%d hareket=%s atlama=%d zincir=%d kare=%d yuz=%.0f hasar=%.0f" % [el, int(cat.get("state")), str(cat.get("_mv")),
					int(cat.get("pounces")), int(cat.get("chains")), int(cat.call("current_cell")), float(cat.call("facing")), hp])
		await process_frame
	_log("sesler %s" % str(_sounds))
	_log("bitti")
	quit()


func _odak(player: Node2D, cat: Node2D, spawner: Node) -> void:
	_log("doğan %d" % int(spawner.call("debug_spawn_creature", "goblin1", 4, 10, player.global_position)))
	for e in get_nodes_in_group("enemies"):
		e.set("max_health", 9000.0)
		e.set("health", 9000.0)
	var start: int = Time.get_ticks_msec()
	var last: Node2D = null
	var from: Vector2 = Vector2.ZERO
	var switches: int = 0
	var next_log: float = 0.0
	var kills: Dictionary = {}
	while true:
		var el: float = float(Time.get_ticks_msec() - start) / 1000.0
		if el > 9.0:
			break
		spawner.set("_spawn_timer", 1.0e9)
		var f: Node2D = cat.call("focus")
		if f != last:
			if last != null:
				switches += 1
			last = f
			from = f.global_position if f else Vector2.ZERO
			_log("%.2f ODAK %s" % [el, f.name if f else "yok"])
		for kt: float in [4.0, 6.5]:
			if el > kt and not kills.has(kt) and f != null:
				kills[kt] = true
				f.call("take_damage", 99999.0)
				_log("%.2f ODAK ÖLDÜRÜLDÜ" % el)
		if el >= next_log and f != null:
			next_log += 0.5
			var mv: Vector2 = f.global_position - from
			_log("%.2f odak=%s durum=%d hamle=%s itme=%.1f dikey=%.1f hasar=%.0f" % [el, f.name, int(cat.get("state")), str(cat.get("_mv")),
					mv.x * float(cat.call("facing")), mv.y, 9000.0 - float(f.get("health"))])
		await process_frame
	_log("odak değişimi=%d (2 öldürme)" % switches)
	_log("temizlenen %d" % int(spawner.call("debug_clear_creatures")))
	await _wait(2.0)
	for seg: Array in [["move_right", 3.0], ["", 1.2], ["move_left", 2.5], ["move_up", 2.0], ["", 1.5]]:
		if seg[0] != "":
			Input.action_press(seg[0])
		var t0: int = Time.get_ticks_usec()
		var prev_t: int = t0
		var prev: Vector2 = cat.global_position
		var prev_v: float = 0.0
		var stops: int = 0
		var frames: int = 0
		var max_jump: float = 0.0
		var vmax: float = 0.0
		var pmax: float = 0.0
		var cmin: float = 1.0e9
		var cmax: float = 0.0
		while Time.get_ticks_usec() - t0 < int(float(seg[1]) * 1.0e6):
			await process_frame
			var now: int = Time.get_ticks_usec()
			var dt: float = maxf(0.001, float(now - prev_t) / 1.0e6)
			prev_t = now
			var v: float = prev.distance_to(cat.global_position) / dt
			prev = cat.global_position
			frames += 1
			if seg[0] != "" and float(now - t0) / 1.0e6 > 0.6 and v < 20.0:
				stops += 1
			max_jump = maxf(max_jump, absf(v - prev_v) / dt)
			prev_v = v
			vmax = maxf(vmax, v)
			pmax = maxf(pmax, (player.get("velocity") as Vector2).length())
			if seg[0] != "" and float(now - t0) / 1.0e6 > 1.0:
				var cv: float = (cat.get("_vel") as Vector2).length()
				cmin = minf(cmin, cv)
				cmax = maxf(cmax, cv)
		if seg[0] != "":
			Input.action_release(seg[0])
		_log("TAKİP %s kare=%d duruş=%d kedi_hız(1sn sonra)=%.0f..%.0f oyuncu_hız=%.0f mesafe=%.1f durum=%d yürüyor=%s" % [seg[0] if seg[0] != "" else "bekle",
				frames, stops, cmin if cmax > 0.0 else 0.0, cmax, pmax, cat.global_position.distance_to(player.global_position),
				int(cat.get("state")), str(cat.get("_moving"))])
