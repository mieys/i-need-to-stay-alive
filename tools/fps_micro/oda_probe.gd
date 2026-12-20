extends Node

var _t0: int = 0
var _last: int = 0
var _worst: float = 0.0
var _stage: int = -1
var _f: FileAccess = null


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
	if ms > 150.0:
		_log("KARE %.0f ms sahne=%s" % [ms, str(get_tree().current_scene.name if get_tree().current_scene else "-")])
	var t: int = Time.get_ticks_msec() - _t0
	if _stage == -1 and t > 1500 and get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu":
		_stage = 0
		_log("cok oyunculu basiliyor")
		get_tree().current_scene.call("_on_multiplayer_pressed")
	if _stage == 0 and t > 3500 and get_tree().current_scene != null and get_tree().current_scene.name == "RoomBrowser":
		_stage = 1
		var rb: Node = get_tree().current_scene
		_log("oda kur basiliyor")
		rb.set("_use_online", OS.get_environment("ODA_ONLINE") == "1")
		rb.get("_room_name_input").text = "probe odasi"
		rb.call("_on_create_pressed")
		_log("_on_create_pressed dondu")
	if t % 1000 < 20:
		_log("hayatta sahne=%s" % str(get_tree().current_scene.name if get_tree().current_scene else "-"))
	if t > 50000:
		_log("BITTI")
		get_tree().quit()


func _go() -> void:
	_log("load basliyor")
	var ps: PackedScene = load("res://scenes/main_menu.tscn")
	_log("load bitti")
	var n: Node = ps.instantiate()
	_log("instantiate bitti")
	get_tree().root.add_child(n)
	get_tree().current_scene = n
	_log("add_child bitti")
