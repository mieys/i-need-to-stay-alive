extends SceneTree

## BOSS EFEKT PROTOTİPLERİ GERÇEK OYUNDA (2026-11-23). Gerçek Main + seçili harita (HARITA ortam değişkeni: bataklik / col), gerçek boss
## (EnemySpawner kurulumu), yetenek GERÇEK kitten tetiklenir. Kod "now" = oyunun bugünkü hali; A/B = oyunun çizimi gizlenir (hasar işler),
## yerine boss_fx_proto.gd aynı veriyle doğar. Eksik efektlerde (göç, kırbaç, süzülüş, zehir) prototip tetiklemeyle birlikte doğar.
## Ortam: BF_SET=gonca|medusa, BF_DIR=çıktı, BF_ONLY=ring,drain (isteğe bağlı). Kareler <klip>_<nnn>.png + zamanlar.json (OYUN ms).
## -s betikleri autoload'lardan ÖNCE derlenir: oyun betiklerini preload ETME.

const PROTO_PATH := "res://tools/proto_20261123/boss_fx/boss_fx_proto.gd"
const SLOW := 0.25
const MIN_GAP_MS := 30
const PRE := 0.12

var _dir: String = OS.get_environment("BF_DIR")
var _set: String = OS.get_environment("BF_SET")
var _only: Array = []
var _gm: Node = null
var _main: Node2D = null
var _player: Node2D = null
var _spawner: Node = null
var _proto: GDScript = null
var _boss: Node2D = null
var _kit: Object = null
var _home: Vector2 = Vector2.ZERO
var _seen: Array = []
var _times: Dictionary = {}
var _marks: Dictionary = {}
var _crops: Dictionary = {}
var _t0: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0 / Engine.time_scale):
		await process_frame


func _game_ms() -> int:
	return int(float(Time.get_ticks_msec() - _t0) * Engine.time_scale)


## world_center çevresinde world_size'lık kırpma (ekran pikseli)
func _shot(clip: String, idx: int, world_center: Vector2, world_size: Vector2) -> int:
	var img: Image = root.get_texture().get_image()
	var k: float = float(img.get_width()) / float(root.get_visible_rect().size.x)
	var ct: Transform2D = _main.get_viewport().get_canvas_transform()
	var c: Vector2 = (ct * world_center) * k
	var z: float = ct.x.x * k
	var sz := Vector2i(int(world_size.x * z), int(world_size.y * z))
	var r := Rect2i(int(c.x) - sz.x / 2, int(c.y) - sz.y / 2, sz.x, sz.y)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(_dir.path_join("%s_%03d.png" % [clip, idx]))
	return idx + 1


func _grab_for(clip: String, sec: float, idx: int, wc: Vector2, ws: Vector2, times: Array) -> int:
	var start: int = Time.get_ticks_msec()
	var last: int = -1000
	while Time.get_ticks_msec() - start < int(sec * 1000.0 / Engine.time_scale):
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_msec()
		if now - last < MIN_GAP_MS:
			continue
		last = now
		idx = _shot(clip, idx, wc, ws)
		times.append(_game_ms())
	return idx


## Oyunun yeni doğurduğu `script_path` efektini gizler (işlemeye devam eder: hasar / taşlaşma gerçek) ve yerine prototipi doğurur.
func _swap(script_path: String, effect: String, variant: String) -> Dictionary:
	var info: Dictionary = {}
	for c in current_scene.get_children():
		if _seen.has(c):
			continue
		var sc: Script = c.get_script()
		if sc == null or sc.resource_path != script_path:
			continue
		_seen.append(c)
		info = {"data": c.get("data"), "pos": (c as Node2D).global_position, "source": c.get("source")}
		if variant == "now":
			continue
		(c as CanvasItem).visible = false
		_spawn_proto(effect, variant, info["pos"], info["data"], info["source"], null)
	return info


func _spawn_proto(effect: String, variant: String, pos: Vector2, data: Dictionary, source: Variant, target: Node2D) -> Node2D:
	var fx: Node2D = _proto.new()
	fx.set("effect", effect)
	fx.set("variant", variant)
	fx.set("data", data)
	if source is Node2D and is_instance_valid(source):
		fx.set("source", source)
	if target != null:
		fx.set("target", target)
	current_scene.add_child(fx)
	fx.global_position = pos
	return fx


func _clear_summons() -> void:
	for g: String in ["summons"]:
		for e: Node in get_nodes_in_group(g):
			if is_instance_valid(e) and e != _boss:
				e.queue_free()


func _setup_main() -> void:
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_char_id", 13)
	_gm.set("selected_character", chars.get_def(13).get("skill", 1))
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	root.get_node("UISound").set("damage_numbers_mode", 2)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	_main = current_scene as Node2D
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.5)
	var intro: Node = _main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	_spawner = _main.get_node_or_null("EnemySpawner")
	if _spawner:
		_spawner.set("_spawn_timer", 1.0e9)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
	var hud: Node = _main.get_node_or_null("HUD")
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = false
	_player = _main.get_node("Player")
	_player.set("_oakley_flower_auto_timer", 1.0e9)
	_player.set("health", 1.0e6)
	while (_player.get("owned_weapon_nodes") as Array).size() > 0:
		_player.call("remove_owned_weapon", 0)
	await _wait(0.5)


func _spawn_boss(id: String, tier: int, at: Vector2) -> void:
	_boss = _spawner.call("_spawn_creature", id, at, 990001)
	_boss.add_to_group("boss")
	_spawner.call("_setup_boss_enemy", _boss, id, tier, 1)
	_boss.call("_init_abilities")
	_home = at
	var ab: Variant = _boss.get("_abilities")
	_kit = (ab as Object).get("_boss_kit") if ab != null else null
	await _wait(0.3)
	_hide_boss_ui()
	## Görüş sisi uzak bossu karartıyor (süzülüş 360 px'ten başlar) - önizlemede kapalı
	for fog in get_nodes_in_group("vision_fog"):
		if fog is CanvasLayer:
			(fog as CanvasLayer).visible = false


## Boss barı (HUD'dan ayrı katman) kırpmaya giriyor -> gizle
func _hide_boss_ui() -> void:
	for n in root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path.contains("boss_bar"):
			if n is CanvasItem:
				(n as CanvasItem).visible = false
			elif n is CanvasLayer:
				(n as CanvasLayer).visible = false


func _put_player(pos: Vector2) -> void:
	_player.global_position = pos
	_player.set("velocity", Vector2.ZERO)
	_player.set("health", 1.0e6)


func _want(effect: String) -> bool:
	return _only.is_empty() or _only.has(effect)


func _run() -> void:
	await process_frame
	var o: String = OS.get_environment("BF_ONLY")
	if o != "":
		_only = Array(o.split(","))
	_proto = load(PROTO_PATH)
	await _setup_main()
	Engine.time_scale = 1.0
	var base: Vector2 = _player.global_position
	if _set == "gonca":
		await _run_gonca(base)
	else:
		await _run_medusa(base)
	Engine.time_scale = 1.0
	## -Only ile kısmi çekim: önceki kliplerin zamanlarını koru
	var jp: String = _dir.path_join("zamanlar.json")
	if not _only.is_empty() and FileAccess.file_exists(jp):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(jp))
		if old is Dictionary:
			for key: String in ["times", "marks", "crops"]:
				var src: Dictionary = {"times": _times, "marks": _marks, "crops": _crops}[key]
				var merged: Dictionary = (old as Dictionary).get(key, {})
				merged.merge(src, true)
				src.merge(merged, false)
	var fa := FileAccess.open(jp, FileAccess.WRITE)
	fa.store_string(JSON.stringify({"times": _times, "marks": _marks, "crops": _crops}))
	fa.close()
	print("BITTI")
	quit()


func _record(clip: String, wc: Vector2, ws: Vector2, trigger: Callable, post: float) -> void:
	var times: Array = []
	_t0 = Time.get_ticks_msec()
	var idx: int = 0
	idx = await _grab_for(clip, PRE, idx, wc, ws, times)
	_marks[clip] = idx
	trigger.call()
	idx = await _grab_for(clip, post, idx, wc, ws, times)
	_times[clip] = times
	_crops[clip] = [ws.x, ws.y]
	print("SHOT ", clip, " kare=", idx)


# ---------------------------------------------------------------------------------------------------- ZEHİRLİ GONCA (bataklık)
func _gonca_quiet() -> void:
	if _kit:
		_kit.set("_seed_cd", 999.0)
		_kit.set("_ring_cd", 999.0)
		_kit.set("_migrate_cd", 999.0)
		_kit.set("_busy", 0.0)


func _run_gonca(base: Vector2) -> void:
	var B: Vector2 = base + Vector2(120.0, -70.0)
	await _spawn_boss("gonca1", 5, B)
	_gonca_quiet()
	await _wait(1.5)
	Engine.time_scale = SLOW
	for v: String in ["now", "A", "B"]:
		if not _want("ring"):
			break
		_gonca_quiet()
		_put_player(B + Vector2(-95.0, 45.0))
		await _wait(1.0)
		var trig := func() -> void:
			_kit.call("_begin_ring")
			_swap("res://scripts/gonca_ring.gd", "ring", v)
		await _record("ring_" + v, B + Vector2(0, -12), Vector2(380, 300), trig, 1.25)
		await _wait(0.4)
	for v2: String in ["now", "A", "B"]:
		if not _want("drain"):
			break
		_gonca_quiet()
		_clear_summons()
		_put_player(B + Vector2(40.0, 110.0))
		var f: Node = _spawner.call("spawn_summon", "filiz1", B + Vector2(175.0, 15.0), _boss)
		if f:
			f.call("_init_abilities")
		await _wait(1.8)
		var trig := func() -> void:
			if is_instance_valid(f):
				f.call("die")
			_swap("res://scripts/gonca_drain.gd", "drain", v2)
		await _record("drain_" + v2, B + Vector2(90, -20), Vector2(340, 220), trig, 1.15)
		await _wait(0.6)
	for v3: String in ["now", "A", "B"]:
		if not _want("blink"):
			break
		_gonca_quiet()
		_clear_summons()
		if _boss.global_position.distance_to(B) > 4.0:
			_boss.call("teleport_to", B)
		_put_player(B + Vector2(110.0, 55.0))
		var F: Vector2 = B + Vector2(-190.0, 40.0)
		var f2: Node = _spawner.call("spawn_summon", "filiz1", F, _boss)
		if f2:
			f2.call("_init_abilities")
		await _wait(1.8)
		var trig := func() -> void:
			var ok: bool = bool(_kit.call("_begin_migrate"))
			_kit.set("_seed_cd", 999.0) ## göç tohum sayacını 0,8'e çeker - sonraki klibe tohum karışmasın
			if not ok:
				print("GOC BASARISIZ")
			if v3 != "now":
				_spawn_proto("blink", v3, B, {"to": F, "sink": 0.6, "rise": 0.45}, _boss, null)
		await _record("blink_" + v3, (B + F) * 0.5 + Vector2(0, -15), Vector2(430, 230), trig, 1.7)
		await _wait(0.6)
		_boss.call("teleport_to", B)
		await _wait(0.4)
	for v4: String in ["now", "A", "B"]:
		if not _want("poison"):
			break
		_gonca_quiet()
		_clear_summons()
		var P: Vector2 = B + Vector2(-230.0, 90.0)
		_put_player(P)
		await _wait(1.0)
		var trig := func() -> void:
			_player.call("apply_enemy_poison", 30.0)
			if v4 != "now":
				_spawn_proto("poison", v4, P, {"life": 2.3, "tick": 0.5}, null, _player)
		await _record("poison_" + v4, P + Vector2(0, -6), Vector2(150, 110), trig, 2.2)
		await _wait(2.5)


# ---------------------------------------------------------------------------------------------------- MEDUSA (çöl)
func _medusa_quiet() -> void:
	if _kit:
		_kit.set("_gaze_cd", 999.0)
		_kit.set("_snake_cd", 999.0)
		_kit.set("_dash_cd", 999.0)
		_kit.set("_busy", 0.0)
	_boss.set("speed", 0.0)


func _medusa_home() -> void:
	if _kit:
		_kit.set("_dash_left", 0.0)
	_boss.call("set_gate_rush", 1.0)
	if _boss.global_position.distance_to(_home) > 4.0:
		_boss.call("teleport_to", _home)


func _run_medusa(base: Vector2) -> void:
	var M: Vector2 = base + Vector2(0.0, -150.0)
	await _spawn_boss("medusa1", 10, M)
	_medusa_quiet()
	await _wait(1.5)
	Engine.time_scale = SLOW
	for v: String in ["now", "A", "B"]:
		if not _want("gaze"):
			break
		_medusa_quiet()
		_medusa_home()
		_put_player(M + Vector2(40.0, 175.0))
		await _wait(1.0)
		var trig := func() -> void:
			_kit.call("_begin_gaze", _player)
			_swap("res://scripts/medusa_gaze.gd", "gaze", v)
		await _record("gaze_" + v, M + Vector2(0, 92), Vector2(720, 400), trig, 1.7)
		await _wait(0.8)
	for v2: String in ["now", "A", "B"]:
		if not _want("snake"):
			break
		_medusa_quiet()
		_medusa_home()
		var P: Vector2 = M + Vector2(25.0, 115.0)
		_put_player(P)
		await _wait(1.0)
		var trig := func() -> void:
			_kit.call("_begin_snake", _player)
			if v2 != "now":
				_spawn_proto("snake", v2, _boss.global_position, {"dir": (P - _boss.global_position).normalized(), "range": 170.0, "cone": 80.0, "hit_at": 0.38}, _boss, null)
		await _record("snake_" + v2, M + Vector2(10, 30), Vector2(360, 280), trig, 1.0)
		await _wait(0.6)
	for v3: String in ["now", "A", "B"]:
		if not _want("dash"):
			break
		_medusa_quiet()
		_medusa_home()
		var P2: Vector2 = M + Vector2(360.0, 20.0) ## _begin_dash doğrudan çağrılır: 420 alt sınırı kitin kendi tetiğinde
		_put_player(P2)
		await _wait(1.2)
		var trig := func() -> void:
			_boss.set("speed", 85.0)
			_kit.call("_begin_dash")
			if v3 != "now":
				_spawn_proto("dash", v3, _boss.global_position, {"windup": 0.35, "life": 2.3}, _boss, null)
		await _record("dash_" + v3, M + Vector2(190, -12), Vector2(540, 230), trig, 2.0)
		_medusa_quiet()
		_medusa_home()
		await _wait(0.8)
	for v4: String in ["now", "A"]:
		if not _want("petrify"):
			break
		_medusa_quiet()
		_medusa_home()
		var P3: Vector2 = M + Vector2(-60.0, 230.0)
		_put_player(P3)
		await _wait(1.0)
		var trig := func() -> void:
			_player.call("apply_petrify", 2.0)
			if v4 != "now":
				_spawn_proto("petrify", v4, P3, {"duration": 2.0}, null, _player)
		await _record("petrify_" + v4, P3 + Vector2(0, -4), Vector2(140, 110), trig, 2.75)
		await _wait(1.0)
