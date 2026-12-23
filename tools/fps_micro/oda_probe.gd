extends Node

const HitchLogScript := preload("res://scripts/hitch_log.gd")

var _t0: int = 0
var _last: int = 0
var _stage: int = -1
var _f: FileAccess = null
var _scene_since: int = 0
var _scene_name: String = ""
var _seen_marks: Dictionary = {}
var _end_at: int = 0
var _detail_done: bool = false


func _ready() -> void:
	_f = FileAccess.open(OS.get_environment("ODA_OUT"), FileAccess.WRITE)
	_t0 = Time.get_ticks_msec()
	_last = Time.get_ticks_usec()
	_log("ready"); _go.call_deferred()


func _log(s: String) -> void:
	_f.store_line("%d ms | %s" % [Time.get_ticks_msec() - _t0, s])
	_f.flush()


func _process(_d: float) -> void:
	var now: int = Time.get_ticks_usec()
	var ms: float = float(now - _last) / 1000.0
	_last = now
	var cs: Node = get_tree().current_scene
	var scene_name: String = str(cs.name) if cs else "-"
	var t: int = Time.get_ticks_msec() - _t0
	if scene_name != _scene_name:
		_scene_name = scene_name
		_scene_since = t
	for m: Array in HitchLogScript._marks:
		var key: String = "%d/%s" % [int(m[0]), str(m[1])]
		if not _seen_marks.has(key):
			_seen_marks[key] = true
			_log("isaret %s @%d" % [str(m[1]), int(m[0]) - _t0])
	var run_mode: bool = OS.get_environment("ODA_RUN") == "1"
	if ms > (50.0 if _stage >= 1 else 150.0):
		_log("KARE %.0f ms sahne=%s" % [ms, scene_name])
	var settled: int = t - _scene_since
	if run_mode:
		_run_step(cs, scene_name, settled, t)
	elif _stage == -1 and scene_name == "MainMenu" and settled > 1500:
		_stage = 0
		_log("cok oyunculu basiliyor")
		cs.call("_on_multiplayer_pressed")
	elif _stage == 0 and scene_name == "RoomBrowser" and settled > 2000:
		if OS.get_environment("ODA_DETAIL") == "1" and not _detail_done:
			_detail_done = true
			_detail("res://scenes/lobby_menu.tscn")
			_scene_since = t
			return
		_stage = 1
		_log("oda kur basiliyor")
		cs.set("_use_online", OS.get_environment("ODA_ONLINE") == "1")
		cs.get("_room_name_input").text = "probe odasi"
		cs.call("_on_create_pressed")
		_log("_on_create_pressed dondu")
		_end_at = Time.get_ticks_msec() - _t0 + 6000
	if (_end_at > 0 and t > _end_at) or t > (55000 if run_mode else 40000):
		_log("BITTI sahne=%s" % scene_name)
		_end_at = 0
		if not run_mode:
			_report_cache()
		get_tree().quit()


func _run_step(cs: Node, scene_name: String, settled: int, t: int) -> void:
	if _stage == -1 and scene_name == "MainMenu" and settled > 1500:
		_stage = 1
		_log("hizli baslat basiliyor")
		cs.call("_on_quick_start_pressed")
	elif _stage == 1 and _end_at == 0:
		for m: Array in HitchLogScript._marks:
			if str(m[1]) == "yukleme_ekrani_kalkti":
				_log("harita=%s karakter=%d" % [str(get_node("/root/GameManager").get("selected_map")), int(get_node("/root/GameManager").get("selected_char_id"))])
				_end_at = t + 15000


func _report_cache() -> void:
	var lobby: Node = get_tree().root.get_node_or_null("LobbyMenu")
	if lobby != null:
		lobby.free()
	for path: String in ["res://scenes/lobby_menu.tscn", "res://scenes/room_lobby.tscn", "res://scripts/lobby_select_desktop.gd"]:
		_log("lobi kapandiktan sonra onbellekte: %s %s" % [str(ResourceLoader.has_cached(path)), path])


func _detail(root_path: String) -> void:
	var gen: GDScript = load("res://tools/gen_boot_order_list.gd")
	var seen: Dictionary = {}
	var stack: Array = [[root_path, false]]
	var total: float = 0.0
	var count: int = 0
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var path: String = e[0]
		if e[1]:
			if not ResourceLoader.has_cached(path):
				var t0: int = Time.get_ticks_usec()
				var r: Resource = ResourceLoader.load(path)
				var one: float = float(Time.get_ticks_usec() - t0) / 1000.0
				total += one
				count += 1
				if r != null:
					_held.append(r)
				if one >= 5.0:
					_log("YUK %.0f ms %s" % [one, path])
			continue
		if seen.has(path) or not ResourceLoader.exists(path):
			continue
		seen[path] = true
		stack.append([path, true])
		if gen.NO_DEP_EXT.has(path.get_extension().to_lower()):
			continue
		for dp: String in gen._deps(path):
			if dp != "" and not seen.has(dp):
				stack.append([dp, false])
	_log("YUK TOPLAM %s: %d kaynak onbellekte degildi, %.0f ms (bagimlilik %d)" % [root_path, count, total, seen.size()])


var _held: Array = []


func _go() -> void:
	if OS.get_environment("ODA_ADOPT") == "1":
		# Açılış ekranının yüklemesini taklit eder (madde 1312 / 1412): aynı listeler, aynı devir.
		var boot: GDScript = load("res://scripts/boot_screen.gd")
		var order: GDScript = load("res://scripts/boot_order_list.gd")
		var refs: Array = []
		for p: String in order.PATHS:
			if ResourceLoader.exists(p):
				refs.append(load(p))
		for p: String in boot.boot_paths():
			refs.append(load(p))
		var sp: GDScript = load("res://scripts/showcase_preload.gd")
		sp.adopt_boot(refs)
		_log("onizleme devralindi: %s (%d kaynak)" % [str(sp.is_done()), refs.size()])
	_log("load basliyor")
	var ps: PackedScene = load("res://scenes/main_menu.tscn")
	_log("load bitti")
	var n: Node = ps.instantiate()
	_log("instantiate bitti")
	get_tree().root.add_child(n)
	get_tree().current_scene = n
	_log("add_child bitti")
