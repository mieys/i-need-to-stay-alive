extends CanvasLayer


const Art := preload("res://scripts/boot_art.gd")
const Order := preload("res://scripts/boot_order_list.gd")
const SPLASH_SCENE := "res://scenes/splash_screen.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"
## Karakter seçimi / lobi önizlemesinin sahneleri (madde 1412): açılış ekranının ARKASINDA yüklenir (tek yükleyici iş
## parçacığı, ana iş parçacığı yalnız halkayı çizer = kilitlenme yok). `showcase_preload.gd` sabitleriyle aynı olmalı
## (tests/test_showcase_preload.gd denetler); burada preload etmek ana iş parçacığında ağır derleme yapardı.
const PREVIEW_MAIN := "res://scenes/main.tscn"
const PREVIEW_MAP := "res://scenes/antrenman_baked.tscn"
const LOBBY_MENU_SCENE := "res://scenes/lobby_menu.tscn"
const ROOM_LOBBY_SCENE := "res://scenes/room_lobby.tscn"
const POLL_MSEC := 15
const FADE_TIME := 0.25
const SETTLE_FRAMES := 2
const GIVE_UP_SEC := 60.0
const HANG_MSEC := 90000
const PLAIN_ARG := "--acilis-sade"

var _active: bool = false
var _held: Array = []
var _root: Control = null
var _tex: ImageTexture = null
var _key: String = ""
var _pumped: int = 0
var _settle: int = SETTLE_FRAMES
var _age: float = 0.0


static func should_run(display: String, args: PackedStringArray) -> bool:
	if display == "headless":
		return false
	for a: String in args:
		if a == "-s" or a == "--script" or a.ends_with(".tscn") or a.ends_with(".scn"):
			return false
	return true


static func boot_paths() -> PackedStringArray:
	var out := PackedStringArray()
	for p: Dictionary in ProjectSettings.get_property_list():
		var key: String = p["name"]
		if key.begins_with("autoload/") and key != "autoload/BootScreen":
			out.append(str(ProjectSettings.get_setting(key)).trim_prefix("*"))
	out.append(SPLASH_SCENE)
	out.append(MENU_SCENE)
	out.append(PREVIEW_MAIN)
	out.append(PREVIEW_MAP)
	out.append(LOBBY_MENU_SCENE)
	out.append(ROOM_LOBBY_SCENE)
	return out


func _init() -> void:
	_active = should_run(DisplayServer.get_name(), OS.get_cmdline_args())
	if _active and not OS.has_feature("mobile") and not OS.get_cmdline_user_args().has(PLAIN_ARG):
		_load_behind_animation()


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _active:
		set_process(false)
		return
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var now: int = Time.get_ticks_msec()
	_key = Art.key_at(now)
	_tex = ImageTexture.create_from_image(Art.frame(now))
	var view := TextureRect.new()
	view.texture = _tex
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(view)


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var key: String = Art.key_at(now)
	if key != _key:
		_key = key
		_tex.update(Art.frame(now))
	_age += delta
	var scene: Node = get_tree().current_scene
	if scene != null and scene.scene_file_path != SPLASH_SCENE:
		_settle -= 1
	if _settle <= 0 or _age >= GIVE_UP_SEC:
		dismiss(true)


func dismiss(fade: bool = false) -> void:
	set_process(false)
	if not _held.is_empty():
		# Açılışta yüklenen önizleme sahneleri bırakılırsa önbellekten düşer: ön yükleyiciye devret (madde 1412).
		var sp: GDScript = load("res://scripts/showcase_preload.gd")
		if sp != null:
			sp.adopt_boot(_held)
			print("boot_screen: önizleme sahneleri devralındı: %s" % str(sp.is_done()))
	_held.clear()
	if _root == null:
		return
	var old: Control = _root
	_root = null
	if not fade:
		old.queue_free()
		return
	old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in old.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(old, "modulate:a", 0.0, FADE_TIME)
	tw.tween_callback(old.queue_free)


func _load_behind_animation() -> void:
	for p: String in Order.PATHS:
		if ResourceLoader.exists(p):
			_held.append(ResourceLoader.load(p))
			_draw_boot()
	var thread := Thread.new()
	var started: int = Time.get_ticks_msec()
	thread.start(_load_all.bind(boot_paths()))
	while thread.is_alive():
		if Time.get_ticks_msec() - started > HANG_MSEC:
			_restart_plain()
		_draw_boot()
		RenderingServer.force_sync()
		OS.delay_msec(POLL_MSEC)
	_held.append_array(thread.wait_to_finish())
	print("boot_screen: açılış yüklemesi: iş parçacığı %d ms, motor başlangıcından toplam %d ms (önizleme sahneleri dahil)" % [Time.get_ticks_msec() - started, Time.get_ticks_msec()])


func _restart_plain() -> void:
	push_warning("boot_screen: açılış yüklemesi takıldı, animasyonsuz yeniden başlatılıyor (tools/gen_boot_order_list.gd eskimiş olabilir)")
	var args := PackedStringArray(OS.get_cmdline_args())
	args.append("--")
	args.append(PLAIN_ARG)
	if OS.has_feature("editor"):
		args = PackedStringArray(["--path", ProjectSettings.globalize_path("res://")]) + args
	OS.create_process(OS.get_executable_path(), args)
	OS.kill(OS.get_process_id())
	OS.delay_msec(5000)


func _draw_boot() -> void:
	var now: int = Time.get_ticks_msec()
	var next: String = Art.key_at(now)
	if next != _key:
		_key = next
		RenderingServer.set_boot_image_with_stretch(Art.frame(now), Color.BLACK, RenderingServer.SPLASH_STRETCH_MODE_KEEP, false)
	if now - _pumped >= POLL_MSEC:
		_pumped = now
		DisplayServer.process_events()


static func _load_all(paths: PackedStringArray) -> Array:
	var out: Array = []
	for p: String in paths:
		var r: Resource = ResourceLoader.load(p)
		if r:
			out.append(r)
	return out
