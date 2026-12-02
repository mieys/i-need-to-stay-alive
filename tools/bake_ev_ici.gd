extends SceneTree

## "Ev içi" (house interior) TMX'ini res://scenes/ev_ici_baked.tscn'e "bake"
## eder - bkz. tools/bake_harita.gd ile AYNI yöntem (YATI'nin TilemapCreator'ı
## elle çalıştırılıyor), çünkü bu tmx de proje içinde normal import akışına
## sokulmamış, kaynak Tiled dosyası olarak duruyor.

## Kullanıcı isteği: ev içi haritası artık "harita/ev içi.tmx" dosyasından güncelleniyor
## (eskiden "harita/Ev içi/ev denemesi.tmx"). Tileset'ler "Ev içi/" klasöründe kalıyor.
## 2026-10-19 (madde 302/310): COZY EV oyuna alındı - kaynak artık "harita/cozy_ev.tmx" (üreticisi
## tools/proto_20261019/cozy_ev/gen_cozy_ev.py; Tiled'da da düzenlenebilir). Eski "ev içi.tmx" dosyası duruyor, bake edilmiyor.
const TMX_PATH := "res://harita/cozy_ev.tmx"
## 2026-11-19 (madde 790): B YERLEŞİMİ (sol yatak odası dış sol duvarda, mutfak salona açık) AYRI dosyalarda:
## "-- b" argümanıyla harita/cozy_ev_b.tmx -> scenes/ev_ici_baked_b.tscn. Oyunda hangisi: house_interior.gd EV_YERLESIMI_B.
##   Godot --headless --path . -s res://tools/bake_ev_ici.gd [-- b]
const TMX_PATH_B := "res://harita/cozy_ev_b.tmx"
const OUT_PATH := "res://scenes/ev_ici_baked.tscn"
const OUT_PATH_B := "res://scenes/ev_ici_baked_b.tscn"


func _init() -> void:
	var b: bool = OS.get_cmdline_user_args().has("b")
	var tmx: String = TMX_PATH_B if b else TMX_PATH
	var out: String = OUT_PATH_B if b else OUT_PATH
	var creator_script: GDScript = preload("res://addons/YATI/TilemapCreator.gd")
	var creator: RefCounted = creator_script.new()
	var map_node: Node = creator.create(tmx) as Node
	if map_node == null:
		printerr("Ev içi bake başarısız: TilemapCreator boş node döndürdü.")
		quit(1)
		return
	var packed_scene: PackedScene = PackedScene.new()
	var pack_result: Error = packed_scene.pack(map_node)
	map_node.free()
	if pack_result != OK:
		printerr("Ev içi bake başarısız: PackedScene.pack sonucu %s" % pack_result)
		quit(1)
		return
	var save_result: Error = ResourceSaver.save(packed_scene, out)
	if save_result != OK:
		printerr("Ev içi bake başarısız: ResourceSaver sonucu %s" % save_result)
		quit(1)
		return
	print("Ev içi bake tamamlandı: %s" % out)
	quit(0)
