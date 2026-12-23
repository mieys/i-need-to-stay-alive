extends Node

## Karakter seçim önizlemesi ön yüklenir (madde 1321) AMA İŞ PARÇACIĞI OLMADAN (madde 1411): iş parçacığı lobi / karakter
## seçimi ana iş parçacığında kaynak yüklerken Godot 4.7.2'de KİLİTLENİYORDU (iki iş parçacığı da Wait, CPU 0).
## main.tscn + antrenman haritası ana iş parçacığında kareye yayılmış zaman bütçesiyle yüklenir.

const PreloadScript: GDScript = preload("res://scripts/showcase_preload.gd")
const ShowcaseScript: GDScript = preload("res://scripts/character_showcase.gd")


func test_sliced_load_gets_main_and_map() -> void:
	var frames: int = 0
	while not PreloadScript.is_done() and frames < 6000:
		PreloadScript.run_slice(8000)
		await get_tree().process_frame
		frames += 1
	assert(PreloadScript.is_done(), "dilimli ön yükleme bitmeli")
	assert(PreloadScript.main_scene() != null, "main.tscn ön yüklenmeli")
	assert(PreloadScript.map_scene() != null, "antrenman haritası ön yüklenmeli")
	assert(PreloadScript.main_scene().can_instantiate(), "main.tscn örneklenebilir olmalı")


func test_preload_has_no_threads() -> void:
	# Eş zamanlı yükleme = kilitlenme (lobiye girince oyun donuyordu). Hiçbir yükleme iş parçacığı geri gelmemeli.
	for path: String in ["res://scripts/showcase_preload.gd", "res://scripts/character_showcase.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		assert(not src.contains("Thread.new"), "%s iş parçacığı açmamalı (madde 1411)" % path)
		assert(not src.contains("WorkerThreadPool"), "%s WorkerThreadPool kullanmamalı (madde 233)" % path)
		assert(not src.contains("load_threaded_request("), "%s load_threaded_request kullanmamalı (madde 233)" % path)
		assert(not src.contains("load_threaded_get("), "önizleme çıkışta yüklemeyi BEKLEMEMELİ (3-4 sn donma)")


func test_boot_screen_loads_the_preview_scenes() -> void:
	# Madde 1412: ağır betik derlemeleri açılış ekranının arkasında (tek yükleyici iş parçacığı) yapılır; yolları aynı olmalı.
	var boot: GDScript = load("res://scripts/boot_screen.gd")
	assert(boot.PREVIEW_MAIN == PreloadScript.MAIN_PATH, "açılış ekranı ve ön yükleyici main.tscn yolu ayrışmış")
	assert(boot.PREVIEW_MAP == PreloadScript.MAP_PATH, "açılış ekranı ve ön yükleyici harita yolu ayrışmış")
	var paths: PackedStringArray = boot.boot_paths()
	assert(paths.has(PreloadScript.MAIN_PATH) and paths.has(PreloadScript.MAP_PATH), "boot_paths önizleme sahnelerini içermeli")


func test_adopt_boot_takes_both_scenes() -> void:
	var main_ps: PackedScene = load(PreloadScript.MAIN_PATH)
	var map_ps: PackedScene = load(PreloadScript.MAP_PATH)
	PreloadScript.adopt_boot([main_ps, map_ps])
	assert(PreloadScript.is_done(), "iki sahne devralınınca ön yükleme bitmiş sayılmalı")
	assert(PreloadScript.main_scene() == main_ps and PreloadScript.map_scene() == map_ps)


func test_menu_starts_preload() -> void:
	var menu: String = FileAccess.get_file_as_string("res://scripts/main_menu.gd")
	assert(menu.contains("ShowcasePreload.start("), "ana menü önizleme ön yüklemesini başlatmalı")
