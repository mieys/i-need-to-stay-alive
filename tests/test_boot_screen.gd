extends Node


const BootScript: GDScript = preload("res://scripts/boot_screen.gd")
const BootArt: GDScript = preload("res://scripts/boot_art.gd")
const BootOrder := preload("res://scripts/boot_order_list.gd")


func test_boot_order_list_is_current() -> void:
	var gen: GDScript = load("res://tools/gen_boot_order_list.gd")
	var missing: Array[String] = []
	for p: String in gen.data_paths():
		if not BootOrder.PATHS.has(p):
			missing.append(p)
	assert(missing.is_empty(), "tools/gen_boot_order_list.gd yeniden koşulmalı, listede eksik: %s" % ", ".join(missing))


func test_boot_order_list_paths_exist() -> void:
	for p: String in BootOrder.PATHS:
		assert(ResourceLoader.exists(p), "açılış listesindeki dosya yok: %s" % p)


func test_boot_screen_is_first_autoload_and_loads_the_rest() -> void:
	var autos: Array[String] = []
	for prop: Dictionary in ProjectSettings.get_property_list():
		var key: String = prop["name"]
		if key.begins_with("autoload/"):
			autos.append(key)
	assert(autos[0] == "autoload/BootScreen", "BootScreen ilk autoload olmalı: %s" % autos[0])
	var paths: PackedStringArray = BootScript.boot_paths()
	assert(paths.has("res://scripts/game_manager.gd"))
	assert(paths.has("res://scenes/main_menu.tscn"))
	assert(paths.has("res://scenes/lobby_menu.tscn"), "lobi sahnesi açılışta yüklenmeli (madde 1439)")
	assert(paths.has("res://scenes/room_lobby.tscn"), "oda lobisi açılışta yüklenmeli (madde 1439)")
	assert(not paths.has("res://scripts/boot_screen.gd"))


func test_boot_screen_only_runs_on_a_normal_game_start() -> void:
	assert(BootScript.should_run("Windows", PackedStringArray(["--path", "x"])))
	assert(not BootScript.should_run("headless", PackedStringArray()))
	assert(not BootScript.should_run("Windows", PackedStringArray(["-s", "res://tools/x.gd"])))
	assert(not BootScript.should_run("Windows", PackedStringArray(["res://scenes/main.tscn"])))


func test_boot_splash_image_matches_first_frame() -> void:
	var splash: Texture2D = load(str(ProjectSettings.get_setting("application/boot_splash/image")))
	var a: Image = splash.get_image()
	a.convert(Image.FORMAT_RGBA8)
	var b: Image = BootArt.frame(0)
	assert(a.get_size() == b.get_size())
	assert(a.get_data() == b.get_data(), "açılış görseli eskimiş: tools/gen_acilis_kare.gd yeniden koşulmalı")


func test_spinner_cycles_through_eight_frames() -> void:
	var seen: Array[int] = []
	for i in 9:
		seen.append(BootArt.ring_frame(i * BootArt.RING_MSEC))
	assert(seen == [0, 1, 2, 3, 4, 5, 6, 7, 0], str(seen))
	assert(BootArt.RING.get_size() == Vector2(BootArt.RING_SIZE * BootArt.RING_FRAMES, BootArt.RING_SIZE))
