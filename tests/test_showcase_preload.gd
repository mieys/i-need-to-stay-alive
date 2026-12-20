extends Node

## Karakter seçim önizlemesi açılışta ön yüklenir (madde 1321): main.tscn + antrenman haritası kendi iş parçacığında (load_threaded_request DEĞİL,
## madde 233) yüklenir; önizleme ekranından çıkış yükleme bitmeden BEKLEMEZ.

const PreloadScript: GDScript = preload("res://scripts/showcase_preload.gd")
const ShowcaseScript: GDScript = preload("res://scripts/character_showcase.gd")


func test_worker_loads_main_and_map() -> void:
	var t := Thread.new()
	t.start(PreloadScript._worker, Thread.PRIORITY_LOW)
	var waited: int = 0
	while t.is_alive() and waited < 6000:
		await get_tree().process_frame
		waited += 1
	assert(not t.is_alive(), "ön yükleme iş parçacığı takıldı")
	t.wait_to_finish()
	assert(PreloadScript.main_scene() != null, "main.tscn ön yüklenmeli")
	assert(PreloadScript.map_scene() != null, "antrenman haritası ön yüklenmeli")
	assert(PreloadScript.main_scene().can_instantiate(), "main.tscn örneklenebilir olmalı")


func test_showcase_never_blocks_on_threaded_load() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/character_showcase.gd")
	assert(not src.contains("load_threaded_get("), "önizleme çıkışta yüklemeyi BEKLEMEMELİ (3-4 sn donma)")
	assert(not src.contains("load_threaded_request("), "WorkerThreadPool yüklemesi kullanılmamalı (madde 233)")
	var menu: String = FileAccess.get_file_as_string("res://scripts/main_menu.gd")
	assert(menu.contains("ShowcasePreload.start("), "ana menü önizleme ön yüklemesini başlatmalı")
